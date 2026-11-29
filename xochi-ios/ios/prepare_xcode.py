#!/usr/bin/env python3
"""Finalize generated project metadata; never applies a real signing identity."""
from pathlib import Path
import filecmp
import json
import plistlib
import re
import subprocess
import sys
from xml.etree import ElementTree

project = Path(sys.argv[1])
app = Path(sys.argv[2])
export_mode = sys.argv[3] if len(sys.argv) > 3 else "debug"


def compress_duplicate_launch_painting(app):
    # One resolution-independent image serves the edge-to-edge landscape storyboard.
    splash = app / 'Images.xcassets' / 'SplashImage.imageset'
    double, triple = splash / 'splash@2x.png', splash / 'splash@3x.png'
    if not double.is_file() or not triple.is_file() or not filecmp.cmp(double, triple, shallow=False):
        return
    storyboard = ElementTree.parse(app / 'Launch Screen.storyboard')
    views = storyboard.findall(".//imageView[@image='SplashImage']")
    if not views or any(view.get('contentMode') != 'scaleAspectFill' for view in views):
        return
    alpha = subprocess.check_output(['/usr/bin/sips', '-g', 'hasAlpha', str(triple)], text=True)
    if 'hasAlpha: no' not in alpha:
        return
    catalog = splash / 'Contents.json'
    contents = json.loads(catalog.read_text())
    # Preserve catalogs with additional appearances or device-specific artwork.
    if contents['images'] != [
        {'idiom': 'universal', 'scale': '1x'},
        {'idiom': 'universal', 'scale': '2x', 'filename': double.name},
        {'idiom': 'universal', 'scale': '3x', 'filename': triple.name},
    ]:
        return
    painting = splash / 'canal.jpg'
    subprocess.run(['/usr/bin/sips', '-s', 'format', 'jpeg', '-s', 'formatOptions', '94',
                    str(triple), '--out', str(painting)], check=True, stdout=subprocess.DEVNULL)
    contents['images'] = [{'idiom': 'universal', 'filename': painting.name}]
    catalog.write_text(json.dumps(contents, indent=2) + '\n')
    double.unlink()
    triple.unlink()


compress_duplicate_launch_painting(app)
pbx = project / 'project.pbxproj'
text = pbx.read_text()
text = re.sub(r'DEVELOPMENT_TEAM = "?(UNSIGNED|SIMULATOR)"?;', 'DEVELOPMENT_TEAM = "";', text)
# Automatic archive provisioning uses Apple Development; export re-signs for distribution.
text = text.replace('CODE_SIGN_IDENTITY = "Apple Distribution";', 'CODE_SIGN_IDENTITY = "Apple Development";')
# Godot's recursive search expands DerivedData and old build products on a rebuild.
# Dependencies are explicitly referenced in the Xcode project; a flat inherited path is sufficient.
text = text.replace('"$(PROJECT_DIR)/**"', '"$(PROJECT_DIR)"')
# Release exports replace only the device engine with a GLES build. The stock
# simulator slice still needs the XCFramework's simulator library.
if export_mode == 'release':
    exclude = '"EXCLUDED_SOURCE_FILE_NAMES[sdk=iphoneos*]" = "$(inherited) MoltenVK.xcframework";'
    if exclude not in text:
        text = text.replace('SDKROOT = iphoneos;', exclude + '\n\t\t\t\tSDKROOT = iphoneos;')
es_id = '58BC40A76FB64CE6A357018D'
if es_id not in text:
    text = text.replace('/* End PBXFileReference section */', f'\t\t{es_id} /* es */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.strings; name = es; path = es.lproj/InfoPlist.strings; sourceTree = "<group>"; }};\n/* End PBXFileReference section */')
    text = re.sub(r'(D0BCFE4418AEBDA2004A7AAE /\* InfoPlist.strings \*/ = \{\s*isa = PBXVariantGroup;\s*children = \()', r'\1\n\t\t\t\t' + es_id + ' /* es */,', text)
    text = text.replace('knownRegions = (', 'knownRegions = (\n\t\t\t\tes,')
pbx.write_text(text)
info = app / f'{app.name}-Info.plist'
with info.open('rb') as stream:
    data = plistlib.load(stream)
data['ITSAppUsesNonExemptEncryption'] = False
data['CFBundleLocalizations'] = ['en', 'es']
with info.open('wb') as stream:
    plistlib.dump(data, stream, sort_keys=False)
# Godot already includes localized InfoPlist strings via variant groups when exported.
# These permission strings are also copied directly into each built app by Xcode.
for locale, mic, speech in [
    ("en", 'Use your voice to guide Xochi, practice Spanish, or cheer. This app requests on-device recognition and does not save recordings. You can use touch instead.', 'Recognize spoken directions, Spanish practice, and encouragement on your device. This app does not send your recordings to a server. Touch controls are always available.'),
    ("es", 'Usa tu voz para guiar a Xochi, practicar español o darle ánimo. La app solicita reconocimiento local y no guarda grabaciones. También puedes usar los controles táctiles.', 'Reconoce indicaciones, práctica de español y palabras de ánimo en tu dispositivo. La app no envía tus grabaciones a un servidor. Siempre puedes usar los controles táctiles.'),
]:
    folder = app / f'{locale}.lproj'
    folder.mkdir(exist_ok=True)
    target = folder / 'InfoPlist.strings'
    base = target.read_text() if target.exists() else ''
    base = re.sub(r'^"NS(?:MicrophoneUsageDescription|SpeechRecognitionUsageDescription)".*;\n?', '', base, flags=re.M)
    base += f'\n"NSMicrophoneUsageDescription" = "{mic}";\n"NSSpeechRecognitionUsageDescription" = "{speech}";\n'
    target.write_text(base)
