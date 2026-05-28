---
name: android-ui-loop
description: Use when developing or reviewing Android UI from WSL/Codex CLI while watching a Windows Android Emulator or device. Helps create a fast visual feedback loop for Compose UI changes, APK build/install, emulator startup, screenshots, and Novelbox/TBird Android UI replica checks without repeatedly manual installing.
---

# Android UI Loop

Use this skill when the user wants a WSL-based Codex workflow for Android UI iteration while viewing the app in a separate Windows emulator/device window.

Primary goal: keep code and Codex in WSL, keep visual feedback on Windows, and reduce manual reinstall/reopen friction.

## Default Workflow

1. Work from a WSL-native Android UI lab clone or worktree, for example:
   `/mnt/d/CodexW/Novelbox_android_ui_lab_wsl`
2. Keep Android Studio or the Android Emulator visible on the second screen.
3. Use the bundled script for repeatable actions:
   `~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh <command>`
4. After UI edits, run `build-install`, then `screenshot`.
5. Review the screenshot against Web pure-version UI rules before declaring success.

## Commands

Run from the project root unless passing `--root`.

```bash
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh env
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh start
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh build
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh install
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh build-install
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh screenshot
~/.codex/skills/android-ui-loop/scripts/android-ui-loop.sh open-last
```

Useful environment variables:

- `ANDROID_UI_AVD`: AVD name, default `openlessApi34`.
- `ANDROID_UI_PACKAGE`: app package, default `com.ccbili30.tbird.android`.
- `ANDROID_UI_ACTIVITY`: launcher activity, default `com.ccbili30.tbird.android/com.qinglan.chatnovel.NativeActivity`.
- `ANDROID_UI_SERIAL`: adb device serial, default auto-picks the first connected emulator/device after trying `127.0.0.1:5555`.
- `ANDROID_UI_OUTPUT_DIR`: screenshot folder, default `<repo>/outputs/android-ui`.
- `ANDROID_HOME` or `ANDROID_SDK_ROOT`: Linux Android SDK for Gradle build. If unset, the script tries `/home/travelb/.android-sdk`.
- `ANDROID_UI_WINDOWS_SDK`: Windows SDK path mounted in WSL, default auto-detected under `/mnt/c/Users/*/AppData/Local/Android/Sdk`.

## WSL/Windows Split

- Build APKs with Linux Gradle from WSL.
- Launch the visible emulator and install/screenshot with Windows `emulator.exe`/`adb.exe`.
- The script writes ignored `android-app/local.properties` for the active WSL SDK before building.
- Do not rely on Windows ChatGPT Desktop Work-with-Apps for this loop; use Codex CLI plus emulator screenshots.
- Avoid worktrees created by Windows Git for WSL Codex development. Their `.git` file can point at a Windows absolute path and break WSL Git. Prefer `git clone` or `git worktree add` executed from WSL.

## Review Rules For Novelbox/TBird

Use these checks when judging screenshots:

- Short chat bubbles must hug text, not become wide slabs.
- Roundtable should feel like chat under a manuscript sheet, not a dashboard.
- Paper reveal/collapse should visually match Web pure version as closely as possible.
- User-provided names and session titles should remain readable; compress action buttons first.
- Picker, attachment, participant, and session lists must keep all items reachable.
- Prefer structural layout fixes before colors, spacing, or animation polish.

## When Remote Android Branch Is Unstable

- Keep a local lab branch/worktree such as `codex/android-ui-lab`.
- Do experiments in the lab; do not force-push or rewrite the remote Android branch.
- When remote updates, fetch and compare first, then rebase/merge only if the lab work still applies.
- Keep generated screenshots and local SDK files ignored.
