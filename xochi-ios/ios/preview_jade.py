"""Build a separate, unsigned simulator preview of a side-on Jade opening."""
from pathlib import Path
from tempfile import TemporaryDirectory
import os
import plistlib
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "ios/build"
BASE = BUILD / "SimulatorDerivedData/Build/Products/Debug-iphonesimulator/Xochi.app"
PREVIEW = BUILD / "JadeFirst.app"


def replace_once(path, old, new):
    text = path.read_text()
    if text.count(old) != 1:
        raise ValueError(f"Check the preview against the current game. Missing unique text in {path.name}: {old}")
    path.write_text(text.replace(old, new))


def build():
    if not (BASE / "Xochi").is_file():
        subprocess.run([ROOT / "ios/export_simulator.sh"], cwd=ROOT, check=True)
    with TemporaryDirectory(dir=BUILD, prefix="jade-preview-") as temp:
        work = Path(temp)
        # Never patch the project or the QA app. Reuse the simulator engine
        # and the imported textures, then export just the alternative pack.
        for name in ("assets", ".godot", "addons", "scripts", "ios/plugins"):
            shutil.copytree(ROOT / name, work / name)
        for source in [*ROOT.glob("*.tscn"), ROOT / "project.godot", ROOT / "export_presets.cfg"]:
            shutil.copy2(source, work)
        replace_once(work / "export_presets.cfg", "[preset.0]", '[preset.0]\ncustom_features="xochi_simulator"')
        replace_once(work / "project.godot", "res://flower_run.tscn", "res://jade_run.tscn")
        replace_once(work / "scripts/jade_run.gd", "func _ready() -> void:\n\tsuper()",
                     "func _ready() -> void:\n\tsuper()\n\tif depth.active: toggle_canal_view()")
        subprocess.run([os.environ.get("GODOT_BIN", "godot"), "--headless", "--path", work,
                        "--export-pack", "iOS", work / "Xochi.pck"], check=True)
        app = work / "JadeFirst.app"
        shutil.copytree(BASE, app, symlinks=True)
        shutil.copy2(work / "Xochi.pck", app / "Xochi.pck")
        info = app / "Info.plist"
        meta = plistlib.loads(info.read_bytes())
        meta["CFBundleIdentifier"] += ".jadepreview"
        meta["CFBundleDisplayName"] = "Jade"
        info.write_bytes(plistlib.dumps(meta))
        if PREVIEW.exists():
            old = plistlib.loads((PREVIEW / "Info.plist").read_bytes())
            if old["CFBundleIdentifier"] != meta["CFBundleIdentifier"]:
                raise ValueError("Unexpected app in the preview destination")
            shutil.rmtree(PREVIEW)
        app.rename(PREVIEW)


if __name__ == "__main__":
    build()
