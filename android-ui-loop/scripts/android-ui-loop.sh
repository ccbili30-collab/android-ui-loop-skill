#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
android-ui-loop.sh <command> [--root PATH]

Commands:
  env            Show detected WSL/Windows Android tool paths and devices
  start          Start the Windows Android Emulator visibly
  wait           Wait for a device through Windows adb
  build          Build debug APK from WSL Gradle
  install        Install debug APK through Windows adb and launch app
  build-install  Build, install, and launch
  screenshot     Capture screenshot to outputs/android-ui
  open-last      Open latest screenshot in Windows Explorer

Environment:
  ANDROID_UI_AVD=openlessApi34
  ANDROID_UI_PACKAGE=com.ccbili30.tbird.android
  ANDROID_UI_ACTIVITY=com.ccbili30.tbird.android/com.qinglan.chatnovel.NativeActivity
  ANDROID_UI_SERIAL=emulator-5554
  ANDROID_UI_OUTPUT_DIR=<repo>/outputs/android-ui
  ANDROID_UI_WINDOWS_SDK=/mnt/c/Users/<user>/AppData/Local/Android/Sdk
EOF
}

cmd="${1:-env}"
if [[ $# -gt 0 ]]; then shift; fi

root=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)
      root="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

find_root() {
  if [[ -n "$root" ]]; then
    cd "$root"
  fi
  git rev-parse --show-toplevel 2>/dev/null || pwd
}

repo="$(find_root)"
android_dir="$repo/android-app"
avd="${ANDROID_UI_AVD:-openlessApi34}"
pkg="${ANDROID_UI_PACKAGE:-com.ccbili30.tbird.android}"
activity="${ANDROID_UI_ACTIVITY:-com.ccbili30.tbird.android/com.qinglan.chatnovel.NativeActivity}"
out_dir="${ANDROID_UI_OUTPUT_DIR:-$repo/outputs/android-ui}"
serial="${ANDROID_UI_SERIAL:-}"

detect_linux_sdk() {
  if [[ -n "${ANDROID_HOME:-}" && -d "${ANDROID_HOME:-}" ]]; then
    printf '%s\n' "$ANDROID_HOME"
    return
  fi
  if [[ -n "${ANDROID_SDK_ROOT:-}" && -d "${ANDROID_SDK_ROOT:-}" ]]; then
    printf '%s\n' "$ANDROID_SDK_ROOT"
    return
  fi
  if [[ -d "$HOME/.android-sdk" ]]; then
    printf '%s\n' "$HOME/.android-sdk"
    return
  fi
  if [[ -d "/mnt/c/Users/${USER}/AppData/Local/Android/Sdk" ]]; then
    printf '%s\n' "/mnt/c/Users/${USER}/AppData/Local/Android/Sdk"
    return
  fi
  return 1
}

detect_windows_sdk() {
  if [[ -n "${ANDROID_UI_WINDOWS_SDK:-}" && -d "${ANDROID_UI_WINDOWS_SDK:-}" ]]; then
    printf '%s\n' "$ANDROID_UI_WINDOWS_SDK"
    return
  fi
  local candidate
  for candidate in /mnt/c/Users/*/AppData/Local/Android/Sdk; do
    if [[ -d "$candidate" && -x "$candidate/platform-tools/adb.exe" ]]; then
      printf '%s\n' "$candidate"
      return
    fi
  done
  return 1
}

linux_sdk="$(detect_linux_sdk || true)"
windows_sdk="$(detect_windows_sdk || true)"
win_adb="${windows_sdk:+$windows_sdk/platform-tools/adb.exe}"
win_emulator="${windows_sdk:+$windows_sdk/emulator/emulator.exe}"

require_project() {
  [[ -d "$android_dir" ]] || {
    echo "missing android-app directory under $repo" >&2
    exit 1
  }
}

check_wsl_git_layout() {
  if [[ -f "$repo/.git" ]] && grep -Eq 'gitdir: [A-Za-z]:' "$repo/.git"; then
    echo "warning: this looks like a Windows-created worktree; WSL Git may fail." >&2
    echo "warning: prefer a WSL-native clone/worktree, e.g. /mnt/d/CodexW/Novelbox_android_ui_lab_wsl" >&2
  fi
}

check_gradlew_line_endings() {
  if [[ -f "$android_dir/gradlew" ]] && file "$android_dir/gradlew" | grep -q 'CRLF'; then
    echo "error: android-app/gradlew has CRLF line endings and will not run reliably in WSL." >&2
    echo "error: use a WSL-native clone or normalize gradlew to LF in this lab workspace." >&2
    exit 1
  fi
}

require_windows_tools() {
  [[ -n "$windows_sdk" && -x "$win_adb" && -x "$win_emulator" ]] || {
    echo "missing Windows Android SDK tools. Set ANDROID_UI_WINDOWS_SDK." >&2
    exit 1
  }
}

require_linux_sdk() {
  [[ -n "$linux_sdk" && -d "$linux_sdk" ]] || {
    echo "missing Linux Android SDK. Set ANDROID_HOME or ANDROID_SDK_ROOT." >&2
    exit 1
  }
}

ensure_local_properties() {
  require_project
  require_linux_sdk
  python3 - "$android_dir/local.properties" "$linux_sdk" <<'PY'
from pathlib import Path
import sys
target = Path(sys.argv[1])
sdk = sys.argv[2]
target.write_text(f"sdk.dir={sdk}\n", encoding="utf-8")
PY
}

winpath() {
  wslpath -w "$1"
}

adb() {
  require_windows_tools
  if [[ -n "$serial" ]]; then
    "$win_adb" -s "$serial" "$@"
  else
    "$win_adb" "$@"
  fi
}

adb_any() {
  require_windows_tools
  "$win_adb" "$@"
}

start_emulator() {
  require_windows_tools
  local emu_win
  emu_win="$(winpath "$win_emulator")"
  powershell.exe -NoProfile -Command "Start-Process -FilePath '$emu_win' -ArgumentList @('-avd','$avd')" >/dev/null
}

wait_device() {
  if [[ -z "$serial" ]]; then
    adb_any connect 127.0.0.1:5555 >/dev/null 2>&1 || true
    serial="$(adb_any devices | awk 'NR > 1 && $0 ~ /[[:space:]]device/ { print $1; exit }')"
    if [[ -z "$serial" ]]; then
      echo "missing adb device; start the emulator or set ANDROID_UI_SERIAL" >&2
      adb_any devices >&2 || true
      exit 1
    fi
    export ANDROID_UI_SERIAL="$serial"
  fi
  adb wait-for-device
  adb shell getprop sys.boot_completed >/dev/null || true
}

build_apk() {
  check_wsl_git_layout
  check_gradlew_line_endings
  ensure_local_properties
  (cd "$android_dir" && ./gradlew :app:assembleDebug)
}

install_apk() {
  require_project
  local apk="$android_dir/app/build/outputs/apk/debug/app-debug.apk"
  [[ -f "$apk" ]] || {
    echo "missing APK: $apk; run build first" >&2
    exit 1
  }
  wait_device
  adb install -r "$(winpath "$apk")"
  adb shell am start -n "$activity"
}

screenshot() {
  mkdir -p "$out_dir"
  wait_device
  local stamp out remote
  stamp="$(date +%Y%m%d-%H%M%S)"
  out="$out_dir/android-ui-$stamp.png"
  remote="/sdcard/android-ui-$stamp.png"
  adb shell screencap -p "$remote"
  adb pull "$remote" "$(winpath "$out")" >/dev/null
  adb shell rm "$remote" >/dev/null || true
  printf '%s\n' "$out"
}

open_last() {
  local latest
  latest="$(ls -1t "$out_dir"/*.png 2>/dev/null | head -n 1 || true)"
  [[ -n "$latest" ]] || {
    echo "no screenshots in $out_dir" >&2
    exit 1
  }
  explorer.exe "$(winpath "$latest")" >/dev/null
}

case "$cmd" in
  env)
    echo "repo=$repo"
    echo "android_dir=$android_dir"
    echo "linux_sdk=${linux_sdk:-missing}"
    echo "windows_sdk=${windows_sdk:-missing}"
    echo "avd=$avd"
    echo "package=$pkg"
    echo "activity=$activity"
    echo "serial=${serial:-auto}"
    echo "out_dir=$out_dir"
    check_wsl_git_layout
    if [[ -f "$android_dir/gradlew" ]]; then
      echo "gradlew=$(file "$android_dir/gradlew")"
    fi
    if [[ -n "$windows_sdk" ]]; then
      echo "--- Windows AVDs ---"
      "$win_emulator" -list-avds || true
      echo "--- Windows adb devices ---"
      "$win_adb" connect 127.0.0.1:5555 >/dev/null 2>&1 || true
      "$win_adb" devices || true
    fi
    ;;
  start)
    start_emulator
    ;;
  wait)
    wait_device
    ;;
  build)
    build_apk
    ;;
  install)
    install_apk
    ;;
  build-install)
    build_apk
    install_apk
    ;;
  screenshot)
    screenshot
    ;;
  open-last)
    open_last
    ;;
  -h|--help|help)
    usage
    ;;
  *)
    echo "unknown command: $cmd" >&2
    usage >&2
    exit 2
    ;;
esac
