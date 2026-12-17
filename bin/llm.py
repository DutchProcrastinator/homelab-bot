"""Shared LLM helper: tries CLI backends in order and returns the first non-empty answer.

llm(prompt, data, timeout, order) -> str, "" when every backend failed.
Env: LLM_ORDER (default "codex,claude,agy,grok"), CODEX_BIN, CLAUDE_BIN, AGY_BIN, GROK_BIN, CLAUDE_MODEL (default haiku).
`data` is passed as data on stdin (agy ignores stdin, so it is appended to the prompt). Backends run
tool-less or read-only in an empty temp dir. Never raises.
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


def _codex(prompt, data, timeout):
    p = _run([_bin("CODEX_BIN", "codex"), "exec", "--skip-git-repo-check", "--ephemeral", "-s", "read-only", "--json", prompt], data, timeout)
    text = ""
    for line in p.stdout.splitlines():
        try: e = json.loads(line)
        except ValueError: continue
        if e.get("type") == "item.completed" and (e.get("item") or {}).get("type") == "agent_message":
            text = e["item"].get("text", "")
    return text


def _claude(prompt, data, timeout):
    p = _run([_bin("CLAUDE_BIN", "claude"), "-p", prompt, "--model", os.environ.get("CLAUDE_MODEL", "haiku"), "--tools", "",
              "--system-prompt", SYSTEM], data, timeout)
    return p.stdout if p.returncode == 0 else ""


def _agy(prompt, data, timeout):
    p = _run([_bin("AGY_BIN", "agy"), "-p", f"{prompt}\n\n{data}", "--output-format", "json"], None, timeout)
    j = json.loads(p.stdout)
    return j.get("response", "") if j.get("status") == "SUCCESS" else ""


def _grok(prompt, data, timeout):
    # xAI Grok Build CLI (`grok login --device-auth` once on the host). stdin is undocumented, so data goes in the prompt.
    # No --always-approve: tool calls are not auto-approved in headless mode.
    p = _run([_bin("GROK_BIN", "grok"), "-p", f"{prompt}\n\n{data}", "--output-format", "plain", "--max-turns", "1",
              "--no-auto-update", "--no-subagents", "--no-memory", "--no-plan", "--disable-web-search"], None, timeout)
    return p.stdout if p.returncode == 0 else ""


BACKENDS = {"codex": _codex, "claude": _claude, "agy": _agy, "grok": _grok}


def llm(prompt, data, timeout=90, order=None):
    for name in (order or os.environ.get("LLM_ORDER", DEFAULT_ORDER)).split(","):
        fn = BACKENDS.get(name.strip())
        if not fn: continue
        try:
            out = fn(prompt, data, timeout).strip()
        except (subprocess.TimeoutExpired, OSError, ValueError, KeyError) as e:
            print(f"llm: {name} failed: {e!r}", file=sys.stderr, flush=True); continue
        if out: return out
        print(f"llm: {name} gave no answer", file=sys.stderr, flush=True)
    return ""
