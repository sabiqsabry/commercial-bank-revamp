#!/bin/sh
# Usage: tool/record.sh <simulator-udid> <output.mp4>
cd "$(dirname "$0")/.." || exit 1
UDID="$1"; OUT="$2"; PID=""
set -m # job control, so the background recorder receives SIGINT and finalises the file
flutter test integration_test/motion_test.dart -d "$UDID" 2>&1 | while IFS= read -r line; do
  case "$line" in
    *REC:start*) xcrun simctl io "$UDID" recordVideo --codec=h264 --force "$OUT" >/dev/null 2>&1 & PID=$! ;;
    *REC:stop*) kill -INT "$PID"; wait "$PID" 2>/dev/null; echo "saved $OUT" ;;
    *) echo "$line" ;;
  esac
done
