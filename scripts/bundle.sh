#!/usr/bin/env bash
# Builds dist/PrayerTime.app. With --install, copies it to /Applications and starts it.
# On its first run the app adds itself to Login Items, so it starts after every restart.
set -euo pipefail
cd "$(dirname "$0")/.."

name="PrayerTime"
app="dist/$name.app"
version="0.2.0"

swift build --package-path apps/app -c release --arch arm64 --product "$name" >/dev/null
bin=$(swift build --package-path apps/app -c release --arch arm64 --show-bin-path)/$name

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/sounds"
cp apps/app/assets/Assets.car apps/app/assets/AppIcon.icns "$app/Contents/Resources/"
cp apps/app/assets/sounds/*.m4a "$app/Contents/Resources/sounds/"
cp "$bin" "$app/Contents/MacOS/$name"
strip -x "$app/Contents/MacOS/$name"

cat >"$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$name</string>
  <key>CFBundleDisplayName</key><string>$name</string>
  <key>CFBundleIdentifier</key><string>me.arianpradana.prayertime</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIconName</key><string>AppIcon</string>
  <key>CFBundleExecutable</key><string>$name</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>fr</string><string>ar</string></array>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSLocationUsageDescription</key><string>PrayerTime uses your location to work out the prayer times where you are.</string>
  <key>NSLocationWhenInUseUsageDescription</key><string>PrayerTime uses your location to work out the prayer times where you are.</string>
  <key>NSAppleEventsUsageDescription</key><string>PrayerTime pauses Music or Spotify while the adhan plays, and starts it again after.</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 Arian Pradana · arianpradana.me</string>
</dict>
</plist>
PLIST

# Ad-hoc signature. Enough for this Mac; another Mac needs a Developer ID and notarization.
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "built $app"

if [ "${1:-}" = "--install" ]; then
  pkill -x "$name" 2>/dev/null || true
  pkill -x status-item 2>/dev/null || true
  rm -rf "/Applications/$name.app"
  ditto "$app" "/Applications/$name.app"
  open "/Applications/$name.app"
  echo "installed /Applications/$name.app"
fi
