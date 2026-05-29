#!/usr/bin/env bash
#
# Push section videos from kiosk_content/ to a connected Android device/emulator's
# app-private external storage, where the runtime ContentRepository expects them.
#
# Usage:
#   ./scripts/push_videos.sh                 # uses default Android serial
#   ./scripts/push_videos.sh emulator-5554   # explicit device
#   ANDROID_SERIAL=emulator-5554 ./scripts/push_videos.sh
#
# Prerequisites:
#   - The app must have been installed at least once (so its data dir exists).
#   - `adb` on PATH (ships with Android SDK platform-tools).
set -euo pipefail

PKG="zm.org.livingstonemuseum.livingstone_museum"
REMOTE_ROOT="/storage/emulated/0/Android/data/${PKG}/files/content"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOCAL_ROOT="${PROJECT_ROOT}/kiosk_content"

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

if [[ ! -d "${LOCAL_ROOT}" ]]; then
  echo "ERROR: ${LOCAL_ROOT} does not exist" >&2
  exit 1
fi

echo "Target package: ${PKG}"
echo "Remote root:    ${REMOTE_ROOT}"
echo

# Make sure the app's external dir exists. It's created the first time the app runs.
$ADB shell "mkdir -p '${REMOTE_ROOT}'" || {
  echo "ERROR: could not create ${REMOTE_ROOT}. Has the app been installed and launched at least once?" >&2
  exit 1
}

for section_dir in "${LOCAL_ROOT}"/*/; do
  section_id="$(basename "${section_dir}")"
  video="${section_dir}video.mp4"
  if [[ ! -f "${video}" ]]; then
    echo "skip ${section_id} (no video.mp4)"
    continue
  fi
  size=$(du -h "${video}" | cut -f1)
  echo "push ${section_id}/video.mp4  (${size})"
  $ADB shell "mkdir -p '${REMOTE_ROOT}/${section_id}'"
  $ADB push "${video}" "${REMOTE_ROOT}/${section_id}/video.mp4"
done

echo
echo "Done. Restart the app (or pull-to-refresh / kill+reopen) to pick up the videos."
