#!/usr/bin/env bash
# Disposable GitHub-hosted runner only. Never target an attached phone.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
cd "$(dirname "$0")/../../build/chart_bench"
apk=build/app/outputs/flutter-apk/app-profile.apk
test -s "$apk"
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"
image='system-images;android-34;google_apis;x86_64'
sdkmanager --install 'emulator' "$image"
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
