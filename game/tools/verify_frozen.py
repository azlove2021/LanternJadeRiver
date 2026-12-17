#!/usr/bin/env python3
"""Recheck the exact Lantern230.apk payload on desktop with a single command.

This does not install an app, use ADB, access a real player's saves, or measure
physical tablet performance. Network checks are optional and loopback only.
"""
from __future__ import annotations

import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
from native_check import EXPECTED, inspect

BASE = Path(__file__).resolve().parent.parent
WITNESS = BASE / "docs" / "ROUTE-WITNESSES-v2.3.0.json"
RECORD = "ed1633dca66a6755e7fc47b995282aa6e8745d8c4d939479e1a5c0908ccc25c1"
SIZES = ("1600x720", "1440x1080", "1200x1110", "900x900")


def isolated(directory):
    env = {k: v for k, v in os.environ.items()
           if k in ("PATH", "LD_LIBRARY_PATH", "LANG", "LC_ALL")}
    for k in ("HOME", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"):
        target = directory / k
        target.mkdir()
        env[k] = str(target)
    env.update(GODOT_SILENCE_ROOT_WARNING="1", JADERIVER_TEST_PROFILE="isolated",
               PYTHONDONTWRITEBYTECODE="1")
    return env


def checked(cmd, cwd, env, final, seconds=400):
    proc = subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, text=True, timeout=seconds)
    text = proc.stdout.strip()
    if (proc.returncode or "ERROR:" in text or "FAIL " in text or not text
            or final not in text.splitlines()[-1]):
        raise SystemExit("Verification failed:\n" + text[-2600:])
    return text.splitlines()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--godot", default="godot", help="Godot 4.7.2 standard editor")
    parser.add_argument("--lan", action="store_true",
                        help="add local TCP recovery tests (two real 65 s waits) and 24 matches")
    a = parser.parse_args()
    apk = a.apk.resolve(strict=True)
    engine = shutil.which(a.godot)
    if not sys.platform.startswith("linux") or not engine:
        raise SystemExit("Use Linux/WSL, Python 3.9+ and a Linux Godot 4.7.2 executable.")
    engine = str(Path(engine).resolve())
    if hashlib.sha256(WITNESS.read_bytes()).hexdigest() != RECORD:
        raise SystemExit("The release witness document changed.")
    try:
        native = inspect(apk)
    except ValueError as err:
        raise SystemExit(str(err))
    print("APK", EXPECTED, "native_libraries", len(native["libraries"]),
          "ELF_loads", native["total_loads"], flush=True)
    with tempfile.TemporaryDirectory(prefix="night-verify-") as td:
        work = Path(td)
        env = isolated(work)
        version = subprocess.check_output([engine, "--version"], cwd=work,
                                          env=env, text=True, timeout=30).strip()
        if not version.startswith("4.7.2.stable"):
            raise SystemExit("This verifier requires Godot 4.7.2 stable.")
        print("EDITOR", version, flush=True)
        pack = work / "game.zip"
        py = [sys.executable, "-B"]
        copied = checked(py + [str(BASE / "tools/apk_payload.py"), str(apk), str(pack),
                               "--sha256", EXPECTED], work, env, "Verified 141 unchanged entries")
        print(copied[-1], flush=True)

        def replay(key, driver, expected, arguments, size=None):
            run = work / key
            run.mkdir()
            selected = isolated(run)
            if size:
                selected["TEST_SIZE"] = size
            cmd = [engine, "--headless", "--main-pack", str(pack),
                   "--script", str(BASE / driver), "--", *arguments]
            result = checked(cmd, run, selected, expected)
            if size and not any("TOUCH_RECT requested_px=" + size + " " in line for line in result):
                raise SystemExit("Viewport mismatch: " + size)
            for line in result:
                if line.startswith("IDLE "):
                    print(line, flush=True)
            print(key, result[-1], flush=True)

        data = [str(WITNESS)]
        replay("routes", "tools/witness.gd",
               "WITNESSES routes=49 strokes=204 levels=32 marks=46 coins=1190 checks=2273 failures=0", data)
        replay("saves", "checks/profile_matrix.gd",
               "PROFILE_MATRIX checks=981 rejected=950 failures=0", data)
        for dims in SIZES:
            replay("camera-" + dims, "checks/twist_routes.gd",
                   "TWIST checks=6014 failures=0 cleared=150 dual_gestures=558 valid_launches=558 "
                   "precision_confirms=279 undo_repeats=408", data, dims)
        if a.lan:
            print("LOOPBACK waiting for two real idle timeouts (about 65 s each)", flush=True)
            replay("disconnects", "checks/lan_recovery.gd",
                   "rooms=54 pauses=26 closes=26 real_timeouts=2 restored=54 checks=870 errors=0",
                   ["--idle"])
            matches = checked(py + [str(BASE / "tools/tide_test.py"), str(apk),
                                    "--godot", engine, "--lan"], work, env,
                              "TIDES PASS: 24 matches, 96 boards, 384 releases, 480 settled snapshots", 680)
            print(matches[-1], flush=True)
    print("FROZEN PASS: native packing, routes, save schema, camera x4; local TCP "
          + ("checked" if a.lan else "omitted (add --lan)") + ". Not a physical device test.")


if __name__ == "__main__":
    main()
