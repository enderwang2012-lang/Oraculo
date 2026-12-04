#!/usr/bin/env python3
"""Seed genuine Oraculo content in the simulator for reproducible captures."""

import argparse
import datetime as dt
import json
import plistlib
from pathlib import Path
import subprocess
import time
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
DEVICE = "E07B5A73-7C4D-45C3-A3C1-F0D0D0685F9E"
APP = "ai.oraculo.app"
GROUP = "group.ai.oraculo.shared"


def simctl(*args, check=True):
    return subprocess.run(
        ["xcrun", "simctl", *args], check=check, capture_output=True, text=True
    )


def update_plist(path, values):
    path.parent.mkdir(parents=True, exist_ok=True)
    current = plistlib.loads(path.read_bytes()) if path.exists() else {}
    current.update(values)
    path.write_bytes(plistlib.dumps(current, fmt=plistlib.FMT_BINARY))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--phrase", default="好事将至")
    parser.add_argument("--color", default="AB3B3A")
    parser.add_argument("--capture", help="Filename stem; launches the real app.")
    parser.add_argument(
        "--capture-surface", help="Filename stem; captures the current system surface."
    )
    args = parser.parse_args()
    phrases = json.loads((ROOT / "ios/Shared/Resources/phrases.json").read_text())
    colors = json.loads((ROOT / "ios/Shared/Resources/nippon_colors.json").read_text())
    phrase = next(p for p in phrases if p["text"] == args.phrase)
    color = next(c for c in colors if c["hex"] == args.color)
    meta = json.loads((ROOT / "ios/Shared/Resources/corpus_bundled_meta.json").read_text())
    now = dt.datetime.now(ZoneInfo("Asia/Shanghai"))
    moment = {
        "phraseId": phrase["id"],
        "phraseText": phrase["text"],
        "phraseTextEn": phrase["textEn"],
        "colorHex": color["hex"],
        "colorName": color["name"],
        "colorCname": color["cname"],
        "colorForeground": color["foreground"],
        "colorFamily": color["family"],
        "colorTextMode": color["textMode"],
        "dayKey": now.strftime("%Y-%m-%d"),
        "shownAt": now.timestamp() - 978307200,
        "source": "appInteraction",
        "corpusVersion": meta["corpusVersion"],
    }
    data = Path(simctl("get_app_container", DEVICE, APP, "data").stdout.strip())
    group_line = simctl("get_app_container", DEVICE, APP, "groups").stdout.strip()
    group = Path(group_line.split("\t", 1)[1])
    simctl("terminate", DEVICE, APP, check=False)
    simctl("spawn", DEVICE, "killall", "-9", "OraculoWidget", check=False)
    simctl("spawn", DEVICE, "killall", "-9", "cfprefsd", check=False)
    # Seed only simulator preferences, leaving production resources untouched.
    update_plist(
        group / "Library/Preferences" / f"{GROUP}.plist",
        {"currentOracleMoment.v1": json.dumps(moment, ensure_ascii=False).encode()},
    )
    update_plist(
        data / "Library/Preferences" / f"{APP}.plist",
        {
            "hasLaunchedApp.v1": True,
            "interactionHintCompleted.v1": True,
            "interactionHintHighlightShown.v1": True,
        },
    )
    sources = HERE / "sources"
    sources.mkdir(exist_ok=True)
    if args.capture or args.capture_surface:
        if args.capture:
            simctl("launch", DEVICE, APP)
            time.sleep(5)
        app = Path(simctl("get_app_container", DEVICE, APP, "app").stdout.strip())
        info = plistlib.loads((app / "Info.plist").read_bytes())
        target = sources / f"{args.capture or args.capture_surface}.png"
        simctl("io", DEVICE, "screenshot", str(target))
        record = {
            "device": DEVICE,
            "runtime": "iOS 26.5",
            "appVersion": (
                f"{info['CFBundleShortVersionString']} ({info['CFBundleVersion']})"
            ),
            "capturedAt": now.isoformat(),
            "content": moment,
            "method": "Real simulator screenshot; seeded existing phrase and palette.",
        }
        target.with_suffix(".json").write_text(
            json.dumps(record, ensure_ascii=False, indent=2) + "\n"
        )
        print(target)
    else:
        print(f"Seeded {phrase['text']} / {color['cname']} in simulator.")


if __name__ == "__main__":
    main()
