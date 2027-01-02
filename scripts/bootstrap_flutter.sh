#!/usr/bin/env bash
# Ставит Flutter SDK запиненной версии в .toolcache/flutter (игнорируется Git).
# Версия берётся из .github/workflows/ci.yml (flutter-version). Повторно не качает.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FLUTTER_VERSION="${FLUTTER_VERSION:-$(grep -m1 'flutter-version:' "$ROOT/.github/workflows/ci.yml" | awk '{print $2}')}"
SDK="$ROOT/.toolcache/flutter"

if [ ! -x "$SDK/bin/flutter" ]; then
  mkdir -p "$ROOT/.toolcache"
  git clone --depth 1 --branch "$FLUTTER_VERSION" \
    https://github.com/flutter/flutter.git "$SDK"
fi

export PATH="$SDK/bin:$PATH"
flutter --version
