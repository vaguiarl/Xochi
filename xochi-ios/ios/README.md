# Xochi native iOS build

This is a native Godot 4.7 iOS application with a small Swift/Objective-C++ plugin. It uses the Compatibility renderer, an iOS 26 minimum, and arm64 device and simulator libraries. The Swift plugin and a complete device app have been compiled against Xcode 26.6; Speech recognition explicitly requires on-device recognition.

## Build

1. Install Godot 4.7 stable and its iOS export template, and Xcode 26 with its iOS Simulator runtime. Use `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`; no system developer-selection change is required.
2. The prebuilt `plugins/xochi_voice/XochiVoice.debug.xcframework` and `.release.xcframework` match the official Godot 4.7 template. Each includes iPhone arm64 and Simulator arm64 slices. Do not mix Godot engine versions or debug/release plugin variants: the C++ object layout is different.
3. From the project directory, run `./ios/export_simulator.sh`. The first run builds the missing arm64 engine slice from Godot 4.7-stable and downloads the pinned ANGLE frameworks. It keeps those dependencies in `ios/build/simulator-gpu/`. The resulting unsigned app is `ios/build/SimulatorDerivedData/Build/Products/Debug-iphonesimulator/Xochi.app`. Run this wrapper when rebuilding the simulator app so it embeds both frameworks and checks which library serves the GL calls.
4. For a physical iPhone, run `./ios/export_device.sh` to export and compile the release engine and release plugin at `ios/build/device-release/Xochi.xcodeproj`. The unsigned release app is `ios/build/ReleaseDerivedData/Build/Products/Release-iphoneos/Xochi.app`. The verified developer team is configured in the export preset; private certificates and provisioning profiles are never stored here. Archive this release project with Xcode automatic signing for TestFlight.

The Godot exporter requires a nonempty Team ID even for simulator project export. When the preset has no team, `export_project.sh` temporarily uses the literal `UNSIGNED`, immediately clears it from the generated Xcode project, and restores the original preset. A verified real team in the preset is preserved. Debug/simulator and unsigned device build commands use `CODE_SIGNING_ALLOWED=NO`; the script never guesses a team.

To rebuild the plugin, download the official `4.7-stable` Godot source; generate `core/version_generated.gen.h`, `core/disabled_classes.gen.h`, and the extension interface header with the source's Python generators (or SCons). Set `GODOT_SOURCE` to that directory and run `./ios/build_native.sh`. The script creates separate debug/release XCFrameworks using the official template's ABI flags.

## Voice contract

GDScript accesses the `XochiVoice` singleton via `scripts/voice_support.gd`. `begin_listening(locale, checkpoint, attempt, session)` emits `cheer(checkpoint, attempt, session)` and `status(state, message, checkpoint, attempt, session)`. State is STOPPED=0, REQUESTING=1, LISTENING=2, UNAVAILABLE=3 or AWARDED=4. A new session ID is allocated for every start and stop, so old callbacks cannot affect a new request even within the same attempt. The script exposes requesting separately from listening, invalidates consumed sessions and never derives lifecycle state by parsing localized text. Game code grants one Second Wind per checkpoint and restores it on retries. The quiet Courage button grants the same power with no microphone requirement.

The microphone is opt-in, listens for at most 20 seconds, and stops on app focus loss, route changes, interruption, manual stop and game pause/death. Capture buffers, transcripts and model output are not saved. No cloud service or network client is used. `SFSpeechAudioBufferRecognitionRequest.requiresOnDeviceRecognition` is always true; unsupported devices/locales explicitly fall back to Courage.

Common English and Spanish encouragement phrases use a fast deterministic match. A final novel utterance may be classified using a typed `@Generable` Boolean decision by Apple's on-device Foundation Models model only when available. This is asynchronous, optional, cannot block movement and cannot stack rewards. Model unavailability does not disable ordinary phrases. Responses are limited to an encouragement decision; no generated story text or enemy frame logic is executed.

The shared AVAudioSession stays in PlayAndRecord with mixing and speaker output; Godot project category is `2`, and the plugin never deactivates the audio session when stopping capture. Music playback is never stopped or restarted by this service. Physical-device validation remains required for microphone recognition, Apple Intelligence availability, speaker feedback, headset routing and interruption continuity; simulator execution cannot establish those properties.

## Companion Apple Intelligence contract (build 4)

`companion_voice.gd` uses `prepare_intelligence(locale)` while the player speaks/types to warm one empty fixed-prompt session; a request consumes it exactly once. Backgrounding and model unavailability discard it. It uses `intelligence_status(locale)` to obtain `available`, `disabled`, `not_ready`, `unsupported_device`, `unsupported_locale` or `unavailable`. This query never opens the microphone. `interpret_intent(text, locale, checkpoint, attempt, session)` returns through `interpretation(intent, language, checkpoint, attempt, session)`.

An anchored request-shape gate rejects non-guidance before inference. The Swift model uses `@Generable` enums for one finite intent (including rejection) and actual utterance language. An empty intent rejects a request; an English or uncertain utterance never becomes Spanish evidence merely because the recognizer was set to Spanish. The model receives neither the scene state nor its expected answer. Each natural direction has its own session after capture finishes; the old microphone terminal status cannot cancel that session. New input, stop, interruption and backgrounding cancel inference. Swift returns a rejection after five seconds; an independent six-second adapter watchdog keeps the UI usable if a native callback is missing.

Exact phrases bypass the model. Unsupported devices retain normal speech when their on-device recognizer is available, plus touch and typed short phrases. Pause exposes **Type a plan** even when mic permission was denied. Native recognition and natural-language availability are independent. Transcripts exceeding 240 characters are rejected without truncation, so a trailing negation or second command cannot be silently discarded.

The final host-model probe did not establish usable latency: with five seconds of preparation, all six inference-backed cases still hit the app's five-second deadline. Nine deterministic rejected-input cases and all 15 separate request-filter tests passed. Natural guidance is experimental; use the reproducible host probe with `--guard-only`, `--prewarm-seconds 5`, or `--timeout 15` to distinguish grammar checks, app-deadline behavior and extended semantic diagnosis. A Mac test is not an iPhone benchmark.

## Primary references

- https://docs.godotengine.org/en/stable/tutorials/platform/ios/ios_plugin.html
- https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html
- https://developer.apple.com/documentation/speech/sfspeechaudiobufferrecognitionrequest
- https://developer.apple.com/documentation/speech/sfspeechrecognitionrequest/requiresondevicerecognition
- https://developer.apple.com/documentation/foundationmodels/languagemodelsession
- https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/playandrecord

## Native verification record

- Corrected Swift service, Foundation Models macros and Objective-C++ singleton compile cleanly for debug/release × physical iPhone/simulator arm64.
- Complete unsigned physical-device Debug app linked successfully with the official Godot 4.7 device engine and the native plugin (`ios/build/device-build.log`).
- The release Xcode project contains the release engine and byte-verified release plugin. Project plist, localized Spanish permission strings and Info.plist validate with `plutil`.
- Native state regressions are covered without microphone access by `tests/voice_spec.gd`, including permission-request state, stale same-attempt sessions, stop/restart races, duplicate rewards and reversed terminal-status ordering.
- Physical microphone recognition, Foundation Models runtime availability, speaker feedback and Bluetooth routes require an actual device session. Successful compilation is not evidence for those runtime behaviors.

The generated privacy manifest lives at the Xcode output root (`ios/build/device-release/PrivacyInfo.xcprivacy`) and is explicitly included in the app's Resources build phase. The opaque 1024×1024 App Store icon is generated by Godot from the source icon. `prepare_xcode.py` preserves verified team IDs, uses Apple Development for automatic archive provisioning (distribution signing happens during export), and adds both English and Spanish permission resources.

Privacy access reasons are explicitly narrowed in `export_presets.cfg`: C617.1 for local app-container file metadata, 35F9.1 for elapsed-time game/audio scheduling, and E174.1 for the save preflight that avoids writing when storage is low. The app does not display file timestamps or general disk-space information, so the broader default Godot display reasons are disabled. Apple documents these meanings at https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons .

Final TestFlight project: `ios/build/testflight/Xochi.xcodeproj`. Version 0.1.0 (4) adds natural companion directions using Apple Intelligence. The latest verified distribution result is recorded in [the upload receipt](TESTFLIGHT-UPLOAD.md); physical model and microphone behavior remain separate from build validation.

For a new upload, increment `application/version` in `export_presets.cfg` and run `./ios/upload_testflight.sh`. If the candidate already has a signed archive, run `./ios/upload_testflight.sh --archive /path/to/Xochi.xcarchive`. This verifies its bundle ID and signature and uploads that exact archive with the existing Xcode account.

The simulator uses ANGLE to run Godot’s Compatibility renderer on its Metal GPU. Its default OpenGL driver rendered even the side view in software on the tested iPhone 12 mini simulator. `build_simulator_engine.sh` applies the simulator display-layer patch in a build-directory copy of Godot. The wrapper checks the SHA-256 of the Godot source, SCons wheel, ANGLE release and license. A prebuilt compatible engine can be supplied with `GODOT_SIMULATOR_ARM64_LIBRARY`. The simulator decodes the iPhone pack’s ASTC paintings before uploading the pixels to ANGLE. The build script fingerprints the renderer patches and decoder. The iPhone release exporter builds a pinned Godot 4.7 arm64 engine on first use and reuses it on subsequent exports. It uses the Compatibility renderer, 3D scenes, 2D physics, GDScript, advanced text shaping, FreeType, WebP and Ogg/Vorbis. The device uploads ASTC textures directly. Its release link excludes the unused MoltenVK library for the iPhone SDK. The engine is compiled with size optimization and ThinLTO. The source and build products stay under `ios/build`. [Godot size optimization](https://docs.godotengine.org/en/stable/engine_details/development/compiling/optimizing_for_size.html)

The iOS exporter encodes nine opaque canal paintings and surfaces with native ASTC 8×8 and full-resolution mipmaps. The source artwork, including cutout transparency, stays in `assets`. The editor caches these encodings in `.godot/canal_astc8_v1`. Route selection asks Godot to load the stage and its assigned painting and song on a background thread. Retries reset the live scene and its playback. [Godot background loading](https://docs.godotengine.org/en/stable/tutorials/io/background_loading.html)

To inspect frame pacing, launch the installed simulator app with `xcrun simctl launch booted com.vaguiarl.xochi.songhome --print-fps`, tap **Canal view** and read the engine’s **Project FPS** messages in Console. The first switch warms up shaders. The [playtest record](../TEST-RESULTS.md) includes frame intervals measured from the simulator display.
