#!/usr/bin/env bash
set -eu
src="$(cd "$(dirname "$0")" && pwd)"
dest="$src/../../build/chart_bench"
if [[ ! -f "$dest/android/app/build.gradle.kts" ]]; then
  flutter create --platforms web,android --no-pub --org dev.compreinotopo --project-name chart_bench "$dest"
fi
cp "$src"/pubspec.{yaml,lock} "$dest/"
cp "$src"/lib/*.dart "$dest/lib/"
# Replace Flutter's generated counter test with the actual POC tests.
cp "$src/test/widget_test.dart" "$dest/test/"
cd "$dest"
flutter pub get --enforce-lockfile
