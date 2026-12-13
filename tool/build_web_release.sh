#!/usr/bin/env bash
# Produce build/web for static hosting. The release output is gitignored, so a
# host that deploys this repo has to compile it. Uses Flutter on PATH when it
# is already the tested SDK, and otherwise downloads that SDK.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

FLUTTER_VERSION="3.50.3"
FLUTTER_SHA256="2e33e549e2dc61593bad95296ca55da2bae072c2d84e9c010d80a982037364ce"

if command -v flutter >/dev/null 2>&1; then
  installed_version="$(flutter --version --machine | python3 -c 'import json,sys; print(json.load(sys.stdin)["frameworkVersion"])')"
  if [[ "$installed_version" != "$FLUTTER_VERSION" ]]; then
    echo "Flutter $installed_version encontrado; esperado $FLUTTER_VERSION." >&2
    exit 1
  fi
else
  sdk_parent="${HOME}/.cache/flutter-sdk"
  sdk="${sdk_parent}/flutter"
  if [[ ! -x "${sdk}/bin/flutter" ]]; then
    mkdir -p "$sdk_parent"
    archive="$(mktemp)"
    curl -fL --retry 3 -o "$archive" \
      "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
    echo "${FLUTTER_SHA256}  ${archive}" | sha256sum -c -
    tar -C "$sdk_parent" -xf "$archive"
    rm -f "$archive"
  fi
  if command -v git >/dev/null 2>&1; then
    git config --global --add safe.directory "$sdk" || true
  fi
  export PATH="${sdk}/bin:${PATH}"
fi

export CI="${CI:-true}"
flutter config --no-analytics --enable-web >/dev/null
flutter pub get
flutter build web --release --base-href /
