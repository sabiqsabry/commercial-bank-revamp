#!/bin/sh
# Usage: tool/screenshots.sh <simulator-udid> <output-dir>
cd "$(dirname "$0")/.." || exit 1
UDID="$1"; OUT="$2"; mkdir -p "$OUT"
flutter test integration_test/screenshots_test.dart -d "$UDID" 2>&1 | while IFS= read -r line; do
  case "$line" in
    *SHOT:*) name="${line##*SHOT:}"; xcrun simctl io "$UDID" screenshot "$OUT/$name.png" >/dev/null 2>&1; echo "captured $name" ;;
    *) echo "$line" ;;
  esac
done
