"""Check that an Android APK and its in-game changelog identify the same release."""

import argparse
import configparser
import json
from pathlib import Path
import re
import subprocess
from zipfile import ZipFile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--aapt", default="aapt", help="path to Android SDK aapt")
    args = parser.parse_args()

    root = Path(__file__).resolve().parent
    notes = (root / "release_notes.json").read_bytes()
    releases = json.loads(notes)["releases"]
    if not releases:
        parser.error("release history is empty")

    previous_build = None
    for release in releases:
        version, build, changes = release["version"], release["build"], release["changes"]
        if not re.fullmatch(r"\d+(?:\.\d+)+", version) or type(build) is not int or build < 1:
            parser.error("each changelog entry needs a version and a positive integer build")
        if previous_build is not None and build >= previous_build:
            parser.error("changelog builds must be in descending order")
        if not 1 <= len(changes) <= 4 or any(not isinstance(line, str) or not line.strip() for line in changes):
            parser.error("each release needs one to four changelog entries")
        previous_build = build

    current = releases[0]
    expected = (current["version"], str(current["build"]))
    preset = configparser.ConfigParser()
    preset.read(root / "export_presets.cfg", encoding="utf-8")
    android = preset["preset.0.options"]
    if (android["version/name"].strip('"'), android["version/code"]) != expected:
        parser.error("Android export preset does not match the current changelog entry")

    output = subprocess.check_output([args.aapt, "dump", "badging", str(args.apk)], text=True)
    manifest = re.search(r"^package: .*versionCode='([^']+)' versionName='([^']+)'", output, re.M)
    if not manifest or (manifest[2], manifest[1]) != expected:
        parser.error("APK manifest does not match the current changelog entry")

    with ZipFile(args.apk) as apk:
        if "assets/release_notes.json" not in apk.namelist():
            parser.error("the APK is missing its in-game changelog")
        if apk.read("assets/release_notes.json") != notes:
            parser.error("the APK contains a different changelog from the current checkout")

        for field in ("pass.f32", "island.f32", "erosion.f32", "network.json", "regions.u8", "flora/grove.dat", "land/shelf.f32", "gear/NOTICE.txt"):
            path = f"assets/{field}"
            if path not in apk.namelist() or apk.read(path) != (root / field).read_bytes():
                parser.error(f"the APK has missing or stale map data in {field}")
        if not any("pass.glb-" in name and name.endswith(".scn") for name in apk.namelist()):
            parser.error("the APK is missing the imported highland terrain")

    print(f"APK and in-game changelog match version {expected[0]}, build {expected[1]}")


if __name__ == "__main__":
    main()
