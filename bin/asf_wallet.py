"""Steam wallet ledger for ASF bots. Stdlib only.
All wallet money comes from card sales, so a rise of balance + pending (WalletBalanceDelayed) = income, a drop = spent.
A sale first shows up as pending and later moves to the balance; the total stays the same, so it is counted once.
Ledger: $ASF_DATA/wallet.jsonl, one row per bot whenever its total changes: {"ts", "bot", "balance", "pending", "cur"} (cents)."""
import json, os
from datetime import datetime

F = os.environ.get("ASF_DATA", "/var/lib/homelab-bot/asf") + "/wallet.jsonl"
CUR = {1: "USD", 2: "GBP", 3: "EUR"}
SIGN = {"USD": "$", "GBP": "£", "EUR": "€"}


def rows():
    try:
        return [json.loads(l) for l in open(F) if l.strip()]
    except OSError:
        return []


def record(bots):
    """Append a row per bot whose balance or pending amount changed. bots = /Api/Bot/ASF result."""
    last = {}
    for r in rows():
        last[r["bot"]] = r
    now = datetime.now().astimezone().isoformat(timespec="seconds")
    new = []
    for name, b in bots.items():
        if b.get("WalletCurrency") is None or not b.get("IsConnectedAndLoggedOn", True):
            continue  # offline bots report 0, which would look like spending
        r = {"ts": now, "bot": name, "balance": b.get("WalletBalance", 0), "pending": b.get("WalletBalanceDelayed", 0),
             "cur": CUR.get(b.get("WalletCurrency"), str(b.get("WalletCurrency")))}
        p = last.get(name)
        if not p or (p["balance"], p["pending"]) != (r["balance"], r["pending"]):
            new.append(r)
    if new:
        os.makedirs(os.path.dirname(F), exist_ok=True)
        with open(F, "a") as f:
            f.writelines(json.dumps(r) + "\n" for r in new)
    return new


def changes(since="", until="~"):
    """-> (earned, spent, cur) in cents over rows with since <= ts < until (ISO strings compare chronologically
    within one UTC offset; a date prefix like '2026-12' works too)."""
    earned = spent = 0
    cur, prev = "", {}
    for r in rows():
        p, prev[r["bot"]] = prev.get(r["bot"]), r
        cur = r["cur"]
        if p is None or not (since <= r["ts"] < until):
            continue
        d = (r["balance"] + r["pending"]) - (p["balance"] + p["pending"])
        earned, spent = earned + max(d, 0), spent + max(-d, 0)
    return earned, spent, cur


def money(cents, cur, plus=False, comma=False):
    s = f"{SIGN.get(cur, cur + ' ')}{abs(cents) / 100:.2f}"
    s = s.replace(".", ",") if comma else s
    return ("+" if cents >= 0 else "-") + s if plus else s
