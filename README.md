# Android UI Loop Skill

`android-ui-loop` is a Codex skill for developing and reviewing Android UI from WSL while watching the app in a visible Windows Android Emulator or device window.

It is designed for a two-screen workflow:

- WSL terminal: Codex CLI, Git, Gradle, Android source edits.
- Windows screen: Android Emulator / Android Studio for visual interaction.

The skill helps shorten the UI feedback loop by wrapping common tasks: environment detection, emulator startup, debug APK build/install, app launch, screenshot capture, and screenshot opening.

## Repository Layout

```text
android-ui-loop/
  SKILL.md
  agents/openai.yaml
  scripts/android-ui-loop.sh
```

## Install

From WSL:

```bash
mkdir -p ~/.codex/skills
cp -r android-ui-loop ~/.codex/skills/android-ui-loop
chmod +x ~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh
```

Then start a new Codex CLI session, or ask Codex explicitly:

```text
Use the android-ui-loop skill to build, install, and screenshot the Android UI.
```

## Requirements

- WSL2 with Codex CLI.
- Android project accessible from WSL.
- Linux Android SDK for Gradle builds, typically `~/.android-sdk`.
- Windows Android SDK with `emulator.exe` and `adb.exe`, typically under `/mnt/c/Users/<user>/AppData/Local/Android/Sdk`.
- A Windows AVD such as `openlessApi34`, or a connected Android device.

## Quick Start

Run these commands from the Android project root in WSL:

```bash
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh env
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh start
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh build-install
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh screenshot
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh open-last
```

Screenshots are written to:

```text
<repo>/outputs/android-ui/
```

## Common Environment Variables

```bash
export ANDROID_UI_AVD=openlessApi34
export ANDROID_UI_PACKAGE=com.ccbili30.tbird.android
export ANDROID_UI_ACTIVITY=com.ccbili30.tbird.android/com.qinglan.chatnovel.NativeActivity
export ANDROID_UI_SERIAL=emulator-5554
export ANDROID_UI_OUTPUT_DIR="$PWD/outputs/android-ui"
```

If `ANDROID_UI_SERIAL` is not set, the script tries to connect to `127.0.0.1:5555` and auto-pick the first connected device.

## Why This Exists

Windows ChatGPT Desktop does not currently provide the same macOS-style app/IDE collaboration loop. This skill gives Codex CLI a practical alternative for Android UI work:

1. Codex edits Compose code in WSL.
2. Gradle builds the APK from WSL.
3. Windows `adb.exe` installs and launches it in the visible emulator.
4. The script captures screenshots that Codex can review.

For Novelbox/TBird-style UI work, use screenshots to check that chat bubbles hug text, writing surfaces stay calm, roundtable paper sits above discussion, and user-provided names remain readable.
