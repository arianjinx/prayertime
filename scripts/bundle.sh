#!/usr/bin/env bash
# Builds dist/PrayerTime.app. With --install, copies it to /Applications and starts it.
# On its first run the app adds itself to Login Items, so it starts after every restart.
set -euo pipefail
cd "$(dirname "$0")/.."

name="PrayerTime"
app="dist/$name.app"
version=$(bun -e 'console.log((await Bun.file("package.json").json()).version ?? "0.1.0")')

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp assets/Assets.car "$app/Contents/Resources/Assets.car"
cp assets/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
swiftc -O host/*.swift -o "$app/Contents/MacOS/status-item"
bun build --compile --minify src/main.ts --outfile "$app/Contents/MacOS/prayer-core" >/dev/null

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
  <key>CFBundleExecutable</key><string>status-item</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 Arian Pradana · arianpradana.me</string>
</dict>
</plist>
PLIST

# Ad-hoc signature, inner binary first. Enough for this Mac; another Mac needs a Developer ID and notarization.
codesign --force --sign - "$app/Contents/MacOS/prayer-core"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "built $app"

if [ "${1:-}" = "--install" ]; then
  pkill -x status-item 2>/dev/null || true
  rm -rf "/Applications/$name.app"
  ditto "$app" "/Applications/$name.app"
  open "/Applications/$name.app"
  echo "installed /Applications/$name.app"
fi
