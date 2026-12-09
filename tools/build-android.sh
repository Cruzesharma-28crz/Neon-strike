#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
if ! command -v gradle >/dev/null 2>&1; then
  echo "Gradle 8.9+ is required. Install Gradle, then run this script again."
  exit 1
fi
cd android
gradle --no-daemon assembleDebug
echo "APK: android/app/build/outputs/apk/debug/app-debug.apk"
