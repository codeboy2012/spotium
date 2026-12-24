#!/usr/bin/env python3
"""Run the Phase 21 UI harness app on a booted simulator and print its result file."""
from __future__ import annotations

import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUNDLE = "com.vojta.phase21uiharness"


def simctl(*args: str, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["xcrun", "simctl", *args], check=check, text=True, capture_output=True)


def booted_udid() -> str:
    wanted = os.environ.get("PHASE21_SIM_UDID")
    for line in simctl("list", "devices", "booted").stdout.splitlines():
        match = re.search(r"\(([0-9A-F-]{36})\) \(Booted\)", line)
        if match and (not wanted or match.group(1) == wanted):
            return match.group(1)
    return ""


def main() -> int:
    udid = booted_udid()
    if not udid:
        print("SKIP: no booted simulator (boot one first, or set PHASE21_SIM_UDID).", file=sys.stderr)
        return 2
    app = ROOT / "harness" / "phase21" / "build" / "Phase21UIHarness.app"
    simctl("install", udid, str(app))
    data = simctl("get_app_container", udid, BUNDLE, "data").stdout.strip()
    result = Path(data) / "tmp" / "phase21-ui-result.txt"
    try:
        result.unlink()
    except FileNotFoundError:
        pass
    simctl("launch", "--terminate-running-process", udid, BUNDLE)
    deadline = time.time() + 25
    text = ""
    while time.time() < deadline:
        if result.is_file():
            text = result.read_text(encoding="utf-8", errors="replace")
            if "phase21 UI tests:" in text:
                break
        time.sleep(0.2)
    if not text:
        print("FAIL: UI harness did not write its result file", file=sys.stderr)
        logs = simctl("spawn", udid, "log", "show", "--last", "20s", "--style", "compact",
                      "--predicate", 'process == "Phase21UIHarness"', check=False)
        print("\n".join(logs.stdout.splitlines()[-30:]), file=sys.stderr)
        return 1
    print(text)
    failures = [line for line in text.splitlines() if line.startswith("FAIL:")]
    return 1 if failures or "0 failures" not in text else 0


if __name__ == "__main__":
    sys.exit(main())
