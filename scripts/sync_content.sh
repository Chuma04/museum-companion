#!/usr/bin/env bash
#
# Wipe the device's content folder and push a fresh copy of everything from
# the project's local assets/content/ + kiosk_content/. Use this after running
# extract_content.py or any time you want the device to mirror the project's
# current content state exactly.
#
# Usage:
#   ./scripts/sync_content.sh
#   ./scripts/sync_content.sh emulator-5554
#   ANDROID_SERIAL=emulator-5554 ./scripts/sync_content.sh
#
# Requirements: adb on PATH, app installed at least once.
set -euo pipefail

PKG="zm.org.livingstonemuseum.livingstone_museum"
REMOTE_ROOT="/storage/emulated/0/Android/data/${PKG}/files/content"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ASSETS_CONTENT="${PROJECT_ROOT}/assets/content"
KIOSK_CONTENT="${PROJECT_ROOT}/kiosk_content"

if [[ -n "${1:-}" ]]; then
  ADB="adb -s $1"
elif [[ -n "${ANDROID_SERIAL:-}" ]]; then
  ADB="adb -s ${ANDROID_SERIAL}"
else
  ADB="adb"
fi

if ! command -v adb >/dev/null 2>&1; then
  echo "ERROR: adb not found on PATH" >&2
  exit 1
fi

echo "Target package: ${PKG}"
echo "Remote root:    ${REMOTE_ROOT}"
echo

echo "wiping remote content folder…"
$ADB shell "rm -rf '${REMOTE_ROOT}'"
$ADB shell "mkdir -p '${REMOTE_ROOT}'"

if [[ -d "${ASSETS_CONTENT}" ]]; then
  echo "pushing assets/content/ → device  ($(du -sh "${ASSETS_CONTENT}" | cut -f1))"
  $ADB push "${ASSETS_CONTENT}/." "${REMOTE_ROOT}/" >/dev/null
fi

if [[ -d "${KIOSK_CONTENT}" ]]; then
  echo "pushing kiosk_content/ → device   ($(du -sh "${KIOSK_CONTENT}" | cut -f1))"
  $ADB push "${KIOSK_CONTENT}/." "${REMOTE_ROOT}/" >/dev/null
fi

echo
echo "Done. In the flutter run terminal, press R (hot-restart) to load the new content."
