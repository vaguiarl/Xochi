#!/usr/bin/env python3
"""Profile the four deliveries on a booted iOS Simulator using the local unsigned build."""

import argparse
import configparser
import csv
import json
import os
from pathlib import Path
import plistlib
import shutil
import statistics
import subprocess
import tempfile
import time
import uuid

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "ios/build/SimulatorDerivedData/Build/Products/Debug-iphonesimulator/Xochi.app"
DRIVER = ("delivery_profile", "delivery_soak", "trenza_canal_spec", "salta_perspective_spec", "salta_route_spec")
# proc_pid_rusage reports physical footprint on macOS, including the simulator process.
# CSV columns: Unix seconds, current physical footprint bytes, lifetime peak bytes.
SAMPLER = r"""
#include <libproc.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/resource.h>
#include <time.h>
#include <unistd.h>

int main(int argc, char **argv) {
    if (argc != 2) return 2;
    int pid = atoi(argv[1]);
    struct rusage_info_v4 usage;
    struct timespec now;
    while (proc_pid_rusage(pid, RUSAGE_INFO_V4, (rusage_info_t *)&usage) == 0) {
        clock_gettime(CLOCK_REALTIME, &now);
        printf("%ld.%03ld,%llu,%llu\n", now.tv_sec, now.tv_nsec / 1000000,
               usage.ri_phys_footprint, usage.ri_lifetime_max_phys_footprint);
        fflush(stdout);
        usleep(100000);
    }
    return 0;
}
"""


def build_fixture(work, output, bundle_id, first_race, soak_seconds=0):
    project = work / "project"
    project.mkdir()
    for name in ("assets", "scripts", "addons"):
        shutil.copytree(ROOT / name, project / name)
    for scene in ROOT.glob("*.tscn"):
        shutil.copy2(scene, project)
    (project / "tests").mkdir()
    for name in DRIVER:
        for file in (ROOT / "tests").glob(f"{name}.gd*"):
            shutil.copy2(file, project / "tests")
    # Hash-keyed editor textures can be reused between isolated fixture exports.
    for cache in ("imported", "canal_astc8_v1"):
        source = ROOT / ".godot" / cache
        if source.is_dir():
            shutil.copytree(source, project / ".godot" / cache)

    # Godot accepts repeated sections; later values override the production entry point.
    settings = (ROOT / "project.godot").read_text()
    if soak_seconds:
        settings += f"\n[xochi_profile]\nsoak_seconds={soak_seconds}\n"
    elif first_race:
        settings += "\n[xochi_profile]\nfirst_race=true\n"
    (project / "project.godot").write_text(settings + '\n[application]\n'
        'run/main_loop_type="NativeDeliveryProfile"\nrun/main_scene="res://ProfileStart.tscn"\n')
    driver = "delivery_soak" if soak_seconds else "delivery_profile"
    (project / "NativeDeliveryProfile.gd").write_text(
        f'class_name NativeDeliveryProfile extends "res://tests/{driver}.gd"\n')
    (project / "ProfileStart.tscn").write_text('[gd_scene format=3]\n[node name="Start" type="Node"]\n')
    presets = configparser.ConfigParser(interpolation=None)
    presets.optionxform = str
    presets.read(ROOT / "export_presets.cfg")
    ios = next(presets[s] for s in presets if presets[s].get("name") == '"iOS"')
    ios["custom_features"] = '"xochi_simulator"'
    excludes = ios["exclude_filter"].strip('"').split(",")
    ios["exclude_filter"] = '"' + ",".join(e for e in excludes if e.strip() != "tests/*") + '"'
    with (project / "export_presets.cfg").open("w") as file:
        presets.write(file, space_around_delimiters=False)

    fixture = work / "DeliveryProfile.app"
    shutil.copytree(APP, fixture, symlinks=True)
    godot = [os.environ.get("GODOT_BIN", "godot"), "--headless", "--path", project]
    with (output / "build.log").open("w") as log:
        for args in (["--editor", "--import"], ["--export-pack", "iOS", fixture / "Xochi.pck"]):
            subprocess.run(godot + args, stdout=log, stderr=subprocess.STDOUT, check=True)
    info = fixture / "Info.plist"
    plist = plistlib.loads(info.read_bytes())
    plist.update(CFBundleIdentifier=bundle_id, CFBundleDisplayName="Xochi Delivery Profile")
    info.write_bytes(plistlib.dumps(plist, fmt=plistlib.FMT_BINARY))
    return fixture


def run_profile(work, output, udid, first_race, soak_seconds=0):
    bundle_id = "dev.local.xochi.profile-" + uuid.uuid4().hex
    fixture = build_fixture(work, output, bundle_id, first_race, soak_seconds)
    sampler = work / "footprint"
    subprocess.run(["xcrun", "--sdk", "macosx", "clang", "-x", "c", "-", "-o", sampler],
                   input=SAMPLER, text=True, check=True)
    sim = ["xcrun", "simctl"]
    subprocess.run(sim + ["install", udid, fixture], check=True)
    checkpoint = None
    events = None
    try:
        data = subprocess.check_output(sim + ["get_app_container", udid, bundle_id, "data"], text=True).strip()
        report = Path(data) / "Documents/delivery-profile.json"
        events = report.with_name("delivery-events.log")
        if soak_seconds:
            checkpoint = report.with_suffix(".json.progress")
        launch = subprocess.check_output(sim + ["launch", f"--stdout={output / 'stdout.log'}",
                                               f"--stderr={output / 'stderr.log'}", udid, bundle_id], text=True)
        pid = int(launch.rsplit(":", 1)[1].strip())
        samples_path = output / "foot.csv"
        with samples_path.open("w") as file, subprocess.Popen([sampler, str(pid)], stdout=file) as proc:
            try:
                deadline = time.monotonic() + max(180, soak_seconds + 180)
                while time.monotonic() < deadline:
                    try:
                        result = json.loads(report.read_bytes())
                        break
                    except (FileNotFoundError, json.JSONDecodeError):
                        if proc.poll() is not None:
                            raise RuntimeError("Simulator app exited before the touch-run report arrived.")
                    time.sleep(.25)
                else:
                    raise RuntimeError("Timed out waiting for the touch-run report.")
            finally:
                if proc.poll() is None:
                    proc.terminate()
        if samples_path.stat().st_size:
            with samples_path.open() as samples_file:
                samples = [(float(t), int(current), int(peak)) for t, current, peak in csv.reader(samples_file)]
            result["peak_footprint_bytes"] = max(peak for _, _, peak in samples)
            for visit in result["quays"]:
                # A scene transition can start immediately after the engine's
                # timestamp. Take the steady samples just before it.
                stop = visit["unix_s"]
                settled = [current for t, current, _ in samples if stop - .45 < t < stop - .04]
                if settled:
                    visit["settled_footprint_bytes"] = round(statistics.median(settled))
        if soak_seconds and result.get("completed"):
            races = result["races"]
            result["early_late"] = {}
            for phase, race in [("early", races[0]), ("late", races[-1])]:
                quays = {q["route"]: q["settled_footprint_bytes"] for q in result["quays"]
                         if q["visit"] == race["round"] and "settled_footprint_bytes" in q}
                result["early_late"][phase] = {"race": race, "quay_footprint_bytes": quays}
            if any(len(v["quay_footprint_bytes"]) != 4 for v in result["early_late"].values()):
                result["completed"] = False
                result["failure"] = "Missing a settled early or late simulated-process footprint."
        (output / "result.json").write_text(json.dumps(result, indent=2) + "\n")
        if not result.get("completed") or "peak_footprint_bytes" not in result:
            raise RuntimeError(f"Incomplete touch run or footprint sample. See {output}.")
    finally:
        try:
            if events is not None and events.exists():
                shutil.copy2(events, output / "scene-entries.log")
            if checkpoint is not None and checkpoint.exists():
                shutil.copy2(checkpoint, output / "last-complete-round.json")
        finally:
            subprocess.run(sim + ["uninstall", udid, bundle_id], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("udid", help="booted iPhone simulator UDID")
    parser.add_argument("output", type=Path, help="new directory for result.json, foot.csv and the build log")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--soak-seconds", type=int, default=0, help="sustain repeated four-quay visits and touch races for this many wall seconds")
    modes.add_argument("--first-race", action="store_true", help="play Trenza immediately with an empty app cache")
    args = parser.parse_args()
    if args.soak_seconds < 0:
        parser.error("--soak-seconds must be positive.")
    if not APP.is_dir():
        parser.error("Build the simulator host first with ios/export_simulator.sh.")
    default_xcode = "/Applications/Xcode.app/Contents/Developer"
    if Path(default_xcode).is_dir():
        os.environ.setdefault("DEVELOPER_DIR", default_xcode)
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="xochi-delivery-profile-") as tmp:
        run_profile(Path(tmp), output, args.udid, args.first_race, args.soak_seconds)
    print(f"Completed delivery profile in {output}")


if __name__ == "__main__":
    main()
