"""Verify visible movement on a simulator recording independently of Godot and XCTest."""
import json
import re
from datetime import datetime
from pathlib import Path
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

WIDTH, HEIGHT, FPS = 520, 240, 20
FRAME_BYTES = WIDTH * HEIGHT * 3


def hero_center(pixels):
    # The first one-finger flick is straight up along the starting centerline.
    # Measure her contiguous pink silhouette against the stone and water.
    frame = np.frombuffer(pixels, dtype=np.uint8).reshape(HEIGHT, WIDTH, 3)
    x, y = round(WIDTH * .447), round(HEIGHT * .19)
    roi = frame[y:round(HEIGHT * .88), x:round(WIDTH * .55)]
    red, green, blue = roi.transpose(2, 0, 1).astype(np.int16)
    pink = ((red > 180) & (red - green > 40) & (blue > 75) &
            (np.abs(green - blue) < 29) & (green > 52))
    labels, count = ndimage.label(ndimage.binary_closing(pink, structure=np.ones((3, 3))))
    if not count:
        return 0., 0., 0
    areas = np.bincount(labels.ravel())
    areas[0] = 0
    index = areas.argmax()
    if areas[index] < 78 or areas[index] > 1800:
        return 0., 0., 0
    cy, cx = ndimage.center_of_mass(labels == index)
    return (cx + x) / WIDTH, (cy + y) / HEIGHT, int(areas[index])


def find_arc(poses):
    for start in range(5, len(poses) - 27):
        ground = poses[start - 5:start + 1]
        base = np.median([y for _, y, _ in ground])
        if not .69 < base < .79:
            continue
        if any(area < 150 or abs(y - base) > .02 or abs(x - .5) > .024 for x, y, area in ground):
            continue
        for landing in range(start + 4, start + 28):
            span = poses[start:landing + 1]
            if any(area < 90 or abs(x - .5) > .03 or not .2 < y < .83 for x, y, area in span):
                break
            apex = min(range(len(span)), key=lambda i: span[i][1])
            if not 2 <= apex <= len(span) - 3 or base - span[apex][1] < .11:
                continue
            if len({int((base - y) / .032) for _, y, _ in span}) < 4:
                continue
            settled = poses[landing:landing + 4]
            if len(settled) == 4 and all(area > 150 and abs(y - base) < .02 for _, y, area in settled):
                return start, start + apex, landing
    return None


def verify_arc(output):
    video = output / "jump.mp4"
    size = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0",
                                    "-show_entries", "stream=width,height:format_tags=creation_time:format=duration",
                                    "-of", "json", video])
    metadata = json.loads(size)
    stream = metadata["streams"][0]
    rotations = ("transpose=clock,", "transpose=cclock,") if stream["height"] > stream["width"] else ("", "hflip,vflip,")
    # Seek into the landscape game after the portrait launcher. A simulator
    # movie can contain display-mode changes before the indicated gesture.
    offset = 0
    clip = []
    created = metadata.get("format", {}).get("tags", {}).get("creation_time")
    log = output / "xctest.log"
    cue = re.search(r"XOCHI_OS open-water upward flick at (\d+(?:\.\d+)?)", log.read_text()) if log.exists() else None
    if cue and created:
        seconds = float(cue.group(1)) - datetime.fromisoformat(created.replace("Z", "+00:00")).timestamp()
        if 0 < seconds < float(metadata["format"]["duration"]):
            offset = max(0, int(seconds) - 2)
            clip = ["-ss", str(offset), "-t", "8"]
    read = ["ffmpeg", "-v", "error", *clip, "-noautorotate", "-i", video, "-vf"]
    output_args = ["-pix_fmt", "rgb24", "-f", "rawvideo", "-"]
    for rotation in rotations:
        filters = rotation + f"fps={FPS},scale={WIDTH}:{HEIGHT}"
        poses = []
        with subprocess.Popen(read + [filters] + output_args, stdout=subprocess.PIPE) as process:
            while pixels := process.stdout.read(FRAME_BYTES):
                poses.append(hero_center(pixels))
            if process.wait():
                raise RuntimeError("Could not decode the simulator recording.")
        indices = find_arc(poses)
        if not indices:
            continue
        select = "+".join(f"eq(n\\,{i})" for i in indices)
        frames = subprocess.check_output(read + [filters + ",select=" + select, "-fps_mode", "passthrough",
                                                "-frames:v", "3"] + output_args)
        sheet = Image.new("RGB", (WIDTH * 3, HEIGHT + 24))
        for j, (phase, index) in enumerate(zip(("On quay", "Airborne", "Landed"), indices)):
            image = Image.frombytes("RGB", (WIDTH, HEIGHT), frames[j * FRAME_BYTES:(j + 1) * FRAME_BYTES])
            sheet.paste(image, (WIDTH * j, 0))
            ImageDraw.Draw(sheet).text((WIDTH * j + 10, HEIGHT + 4), f"{phase}   {offset + index / FPS:.2f}s", fill="white")
        sheet.save(output / "native-jump.jpg", quality=92)
        heights = [poses[i][1] for i in indices]
        result = {"video_times_s": [offset + i / FPS for i in indices], "hero_center_y_fraction": heights,
                  "visible_rise_pct_height": round((heights[0] - heights[1]) * 100, 1)}
        (output / "jump-result.json").write_text(json.dumps(result, indent=2) + "\n")
        return result
    raise RuntimeError("Could not verify a standing, airborne and landed Xochi. Inspect jump.mp4.")


if __name__ == "__main__":
    print(json.dumps(verify_arc(Path(sys.argv[1])), indent=2))
