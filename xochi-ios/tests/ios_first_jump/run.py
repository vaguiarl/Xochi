#!/usr/bin/env python3
"""Check Xochi's first jump through XCTest and the iOS Simulator framebuffer.

Run from xochi-ios with a booted simulator, the regular simulator .app, and a new
output directory. Requires full Xcode, xcodegen, FFmpeg, Pillow, NumPy and SciPy.

    python3 tests/ios_first_jump/run.py UDID path/to/Xochi.app ios/build/first-jump

The runner clones the install under a fresh bundle ID and removes it on exit.
The game executable and pack keep their original bytes. The result directory
contains their hashes, the XCTest result, the video and a three-frame jump strip.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import shutil
import signal
import subprocess
import tempfile
import time
import uuid

from verify_video import verify_arc

HERE = Path(__file__).resolve().parent


def build_test(work, output, bundle):
    for name in ("FirstJumpTests.swift", "project.yml"):
        shutil.copy2(HERE / name, work / name)
    derived = work / "DerivedData"
    with (output / "build.log").open("w") as log:
        for command in (
            ["xcodegen", "generate"],
            ["xcodebuild", "build-for-testing", "-project", "FirstJump.xcodeproj",
             "-scheme", "FirstJump", "-sdk", "iphonesimulator", "-destination",
             "generic/platform=iOS Simulator", "-derivedDataPath", derived, "CODE_SIGNING_ALLOWED=NO"],
        ):
            subprocess.run(command, check=True, cwd=work, stdout=log, stderr=subprocess.STDOUT)
    target, = (derived / "Build/Products").glob("*.xctestrun")
    plan = plistlib.loads(target.read_bytes())
    plan["FirstJumpTests"]["EnvironmentVariables"]["XOCHI_TEST_GAME_BUNDLE"] = bundle
    target.write_bytes(plistlib.dumps(plan))
    return target


def run(work, udid, app, output):
    bundle = "dev.local.xochi.jump-" + uuid.uuid4().hex
    plan = build_test(work, output, bundle)
    fixture = work / "Xochi.app"
    shutil.copytree(app, fixture, symlinks=True)
    info = fixture / "Info.plist"
    props = plistlib.loads(info.read_bytes())
    props.update(CFBundleIdentifier=bundle, CFBundleDisplayName="Xochi Jump")
    info.write_bytes(plistlib.dumps(props, fmt=plistlib.FMT_BINARY))
    hashes = {}
    for name in ("Xochi.pck", props["CFBundleExecutable"]):
        with (fixture / name).open("rb") as stream:
            hashes[name] = hashlib.file_digest(stream, "sha256").hexdigest()
    (output / "package.json").write_text(json.dumps(hashes, indent=2) + "\n")

    sim = ["xcrun", "simctl"]
    subprocess.run(sim + ["install", udid, fixture], check=True)
    try:
        with (output / "video.log").open("w") as video_log, (output / "xctest.log").open("w") as log:
            recorder = subprocess.Popen(sim + ["io", udid, "recordVideo", "--codec=h264",
                                        "--mask=ignored", output / "jump.mp4"], stderr=video_log)
            try:
                time.sleep(.5)
                if recorder.poll() is not None:
                    raise RuntimeError(f"Simulator recording failed. See {output / 'video.log'}.")
                subprocess.run(["xcodebuild", "test-without-building", "-xctestrun", plan, "-destination",
                                "platform=iOS Simulator,id=" + udid, "-parallel-testing-enabled", "NO",
                                "-resultBundlePath", output / "native.xcresult"], stdout=log,
                               stderr=subprocess.STDOUT, check=True)
            finally:
                if recorder.poll() is None:
                    recorder.send_signal(signal.SIGINT)
                try:
                    recorder.wait(timeout=30)
                except subprocess.TimeoutExpired:
                    recorder.kill()
                    recorder.wait()
                    raise
    finally:
        subprocess.run(sim + ["uninstall", udid, bundle], check=True)
    return verify_arc(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("udid")
    parser.add_argument("app", type=Path, help="built iOS Simulator Xochi.app")
    parser.add_argument("output", type=Path, help="new result directory")
    args = parser.parse_args()
    os.environ.setdefault("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer")
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="xochi-native-jump-") as tmp:
        report = run(Path(tmp), args.udid, args.app.resolve(), output)
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
