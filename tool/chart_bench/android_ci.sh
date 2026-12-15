#!/usr/bin/env bash
# Disposable GitHub-hosted runner only. Never target an attached phone.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
cd "$(dirname "$0")/../../build/chart_bench"
apk=build/app/outputs/flutter-apk/app-profile.apk
test -s "$apk"
sdk_root="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [[ -z "$sdk_root" || ! -d "$sdk_root" ]]; then
  echo "::error::Android SDK root not found"
  exit 1
fi
export ANDROID_HOME="$sdk_root"
export PATH="$sdk_root/emulator:$sdk_root/platform-tools:$PATH"

# Hosted runner images may install versioned command-line tools without
# exporting their bin directory. Prefer latest, then installed versions.
tools_bin="$sdk_root/cmdline-tools/latest/bin"
if [[ ! -x "$tools_bin/sdkmanager" || ! -x "$tools_bin/avdmanager" ]]; then
  tools_bin=""
  while IFS= read -r candidate; do
    if [[ -x "$candidate/sdkmanager" && -x "$candidate/avdmanager" ]]; then
      tools_bin="$candidate"
      break
    fi
  done < <(find "$sdk_root/cmdline-tools" -maxdepth 2 -type d -name bin 2>/dev/null | sort -Vr)
fi
if [[ -z "$tools_bin" ]]; then
  echo "::error::Android SDK command-line tools not installed under $sdk_root/cmdline-tools"
  exit 1
fi
export PATH="$tools_bin:$PATH"
command -v sdkmanager
command -v avdmanager
sdkmanager --version
command -v adb
if [[ ! -c /dev/kvm ]]; then
  echo "::error::KVM device unavailable on hosted runner"
  exit 1
fi
image='system-images;android-34;google_apis;x86_64'
sdkmanager --sdk_root="$sdk_root" --install 'emulator' "$image"
command -v emulator
avdmanager create avd --name cnt002 --package "$image" --device pixel_6 <<< no
sudo setfacl -m "u:$(id -un):rw" /dev/kvm
emulator -avd cnt002 -port 5556 -no-window -no-audio -no-snapshot \
  -no-boot-anim -gpu swiftshader_indirect -memory 4096 -cores 2 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
export ANDROID_SERIAL=emulator-5556
timeout 240 adb wait-for-device
timeout 240 bash -c 'until adb shell getprop sys.boot_completed | grep -q 1; do sleep 2; done'
adb shell input keyevent 82
adb install -r "$apk"
{
  flutter --version
  echo "Android API 34 x86_64 / profile / SwiftShader / 2 cores / 4096 MiB"
  adb shell getprop ro.build.fingerprint
  adb shell wm size
  adb shell wm density
  stat --printf='APK bytes %s\n' "$apk"
} > environment.txt
adb logcat -c
adb shell am start -W -n dev.compreinotopo.chart_bench/.MainActivity
timeout 750 python3 ../../tool/chart_bench/collect_android.py || {
  adb logcat -d -t 30 -v raw -s flutter AndroidRuntime
  exit 1
}
