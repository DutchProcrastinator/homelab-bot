"""Shared LLM helper: tries CLI backends in order and returns the first non-empty answer.

llm(prompt, data, timeout, order, images) -> str, "" when every backend failed.
Env: LLM_ORDER (default "codex,claude,agy,grok"), CODEX_BIN, CLAUDE_BIN, AGY_BIN, GROK_BIN (the Cursor `agent` CLI), GROK_MODEL (default grok-4.7-medium), CLAUDE_MODEL (default haiku).
`data` is passed as data on stdin (agy ignores stdin, so it is appended to the prompt). Backends run
tool-less or read-only in an empty temp dir. Never raises.
`images`: optional list of image file paths. Only codex (`-i`) and claude (Read tool limited to those
files) support them; agy and grok are skipped when images are given.
"""
import json, os, shutil, subprocess, sys, tempfile

DEFAULT_ORDER = "codex,claude,agy,grok"
SYSTEM = "Je bent een beknopte assistent."


def _bin(env, name):
    return os.environ.get(env) or shutil.which(name) or os.path.expanduser(f"~/.local/bin/{name}")


def _run(cmd, data, timeout):
    with tempfile.TemporaryDirectory() as cwd:
        p = subprocess.run(cmd, input=data, capture_output=True, text=True, timeout=timeout, cwd=cwd)
    return p


def _codex(prompt, data, timeout, images=None):
    # -i takes several values, so it must come after the prompt
    img = ["-i", *images] if images else []
    p = _run([_bin("CODEX_BIN", "codex"), "exec", "--skip-git-repo-check", "--ephemeral", "-s", "read-only", "--json", prompt, *img], data, timeout)
    text = ""
    for line in p.stdout.splitlines():
        try: e = json.loads(line)
        except ValueError: continue
        if e.get("type") == "item.completed" and (e.get("item") or {}).get("type") == "agent_message":
            text = e["item"].get("text", "")
    return text


def _claude(prompt, data, timeout, images=None):
    tools = ["--tools", ""]
    if images:
        dirs = sorted({os.path.dirname(os.path.abspath(i)) for i in images})
        tools = ["--tools", "Read", "--allowedTools", *[f"Read({os.path.abspath(i)})" for i in images],
                 "--add-dir", *dirs]
        prompt = prompt + "\n\nImages (read each with the Read tool):\n" + "\n".join(os.path.abspath(i) for i in images)
    p = _run([_bin("CLAUDE_BIN", "claude"), "-p", prompt, "--model", os.environ.get("CLAUDE_MODEL", "haiku"), *tools,
              "--system-prompt", SYSTEM], data, timeout)
    return p.stdout if p.returncode == 0 else ""


def _agy(prompt, data, timeout):
    p = _run([_bin("AGY_BIN", "agy"), "-p", f"{prompt}\n\n{data}", "--output-format", "json"], None, timeout)
    j = json.loads(p.stdout)
    return j.get("response", "") if j.get("status") == "SUCCESS" else ""


def _grok(prompt, data, timeout):
    # Cursor Agent CLI (`agent`, logged in on the host) with a Grok model; ask mode = read-only Q&A.
    p = _run([_bin("GROK_BIN", "agent"), "-p", "--mode", "ask", "--trust", "--output-format", "text",
              "--model", os.environ.get("GROK_MODEL", "grok-4.7-medium"), f"{prompt}\n\n{data}"], None, timeout)
    return p.stdout if p.returncode == 0 else ""


BACKENDS = {"codex": _codex, "claude": _claude, "agy": _agy, "grok": _grok}


IMAGE_BACKENDS = {"codex", "claude"}


def llm(prompt, data, timeout=90, order=None, images=None):
    for name in (order or os.environ.get("LLM_ORDER", DEFAULT_ORDER)).split(","):
        name = name.strip()
        fn = BACKENDS.get(name)
        if not fn or (images and name not in IMAGE_BACKENDS): continue
        try:
            out = (fn(prompt, data, timeout, images) if images else fn(prompt, data, timeout)).strip()
        except (subprocess.TimeoutExpired, OSError, ValueError, KeyError) as e:
            print(f"llm: {name} failed: {e!r}", file=sys.stderr, flush=True); continue
        if out: return out
        print(f"llm: {name} gave no answer", file=sys.stderr, flush=True)
    return ""
