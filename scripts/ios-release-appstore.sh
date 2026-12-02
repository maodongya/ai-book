#!/usr/bin/env bash
# Archive AIBookIOS (iPhone + iPad) and upload to App Store Connect (→ TestFlight).
# Prereqs: Xcode signed into team 762PH5F88T, bundle com.mdy2010life.aibook.AI-BOOK registered, ASC app 6834988997.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
SCHEME="AIBookIOS"
ARCHIVE="$ROOT/build/AIBookIOS.xcarchive"
EXPORT_PLIST="$ROOT/AIBookIOS/ExportOptions-AppStore.plist"
EXPORT_DIR="$ROOT/build/AppStoreExport"

mkdir -p "$ROOT/build"

echo "==> Archive (Release, generic iOS)…"
xcodebuild \
  -project "$ROOT/AIBookIOS.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  -allowProvisioningDeviceRegistration \
  archive

echo "==> Export & upload to App Store Connect…"
rm -rf "$EXPORT_DIR"
xcodebuild \
  -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$EXPORT_PLIST" \
  -allowProvisioningUpdates

echo "Done. Check App Store Connect → TestFlight for processing status."
echo "Archive: $ARCHIVE"