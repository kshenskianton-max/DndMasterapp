#!/usr/bin/env bash
# Единая проверка: bootstrap → pub get (если менялся pubspec) → format →
# analyze → test. Аргументы передаются в `flutter test`.
# Пример: scripts/verify.sh test/treasury_test.dart
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

"$ROOT/scripts/bootstrap_flutter.sh"
export PATH="$ROOT/.toolcache/flutter/bin:$PATH"

STAMP="$ROOT/.toolcache/pubspec.stamp"
if [ ! -f .dart_tool/package_config.json ] || [ ! -f "$STAMP" ] \
   || ! cmp -s pubspec.yaml "$STAMP"; then
  flutter pub get
  cp pubspec.yaml "$STAMP"
fi

# Формат: только изменённые или новые .dart-файлы относительно HEAD.
CHANGED=$( { git diff --name-only HEAD; git ls-files --others --exclude-standard; } \
  | grep -E '\.dart$' | sort -u || true)
if [ -n "$CHANGED" ]; then
  # shellcheck disable=SC2086
  dart format --output=none --set-exit-if-changed $CHANGED
fi

flutter analyze

if [ "$#" -gt 0 ]; then
  flutter test "$@"
else
  flutter test
fi
