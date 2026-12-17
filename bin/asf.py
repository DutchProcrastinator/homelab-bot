#!/usr/bin/env python3
"""Read-only ArchiSteamFarm stats via its IPC API. Stdlib only.
Reads ASF_URL and ASF_PASSWORD (header `Authentication`) from the environment."""
import json, os, sys, urllib.request
from datetime import datetime, timezone

base, pw = os.environ.get("ASF_URL", "").rstrip("/"), os.environ.get("ASF_PASSWORD", "")
if not base or not pw:
    print("ASF_URL/ASF_PASSWORD not set"); sys.exit()


def get(path):
    req = urllib.request.Request(base + "/Api" + path, headers={"Authentication": pw})
    with urllib.request.urlopen(req, timeout=15) as r:
        return json.load(r)["Result"]


try:
    asf, bots = get("/ASF"), get("/Bot/ASF")
except Exception as e:
    print(f"ASF not reachable: {type(e).__name__}"); sys.exit()

start = datetime.fromisoformat(asf["ProcessStartTime"].replace("Z", "+00:00"))
up = datetime.now(timezone.utc) - start
print(f"ASF {asf['Version']}{' (update available)' if asf.get('CanUpdate') else ''}, up {up.days}d {up.seconds // 3600}h, {asf['MemoryUsage'] / 1024:.0f} MiB")
for name, b in bots.items():
    cf = b["CardsFarmer"]
    state = "offline" if not b["IsConnectedAndLoggedOn"] else "farming" if cf["NowFarming"] else "paused" if cf["Paused"] else "idle"
    line = f"{name}: {state}"
    if cf["NowFarming"]:
        games = ", ".join(g["GameName"] for g in cf["CurrentGamesFarming"][:3])
        line += f" ({games}), {len(cf['GamesToFarm'])} games left, ~{cf['TimeRemaining']} to go"
    elif b["IsConnectedAndLoggedOn"]:
        line += f", {len(cf['GamesToFarm'])} games with cards left"
    print(line)
    if b.get("WalletBalance"):
        cur = {1: "USD", 2: "GBP", 3: "EUR"}.get(b.get("WalletCurrency"), "")
        print(f"  Wallet: {b['WalletBalance'] / 100:.2f} {cur}".rstrip())
