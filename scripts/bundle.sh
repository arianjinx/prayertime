#!/usr/bin/env bash
# Builds dist/PrayerTime.app. With --install, copies it to /Applications and starts it.
# On its first run the app adds itself to Login Items, so it starts after every restart.
set -euo pipefail
cd "$(dirname "$0")/.."

name="PrayerTime"
app="dist/$name.app"
version=$(bun -e 'console.log((await Bun.file("package.json").json()).version ?? "0.1.0")')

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

# The hardened runtime stops another process from loading code into the app, such as through
# DYLD_INSERT_LIBRARIES. Under it, pausing Music or Spotify and reading Location Services each need an entitlement.
entitlements=$(mktemp)
cat >"$entitlements" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>com.apple.security.automation.apple-events</key><true/>
  <key>com.apple.security.personal-information.location</key><true/>
</dict>
</plist>
PLIST

# A stable identity keeps privacy grants, such as Accessibility or Location, across rebuilds; an ad hoc
# signature changes the code identity on every build. Developer ID comes first, as the release builds use it.
ids=$(security find-identity -v -p codesigning 2>/dev/null || true)
identity=$(awk '/Developer ID Application/ { print $2; exit }' <<<"$ids")
[ -n "$identity" ] || identity=$(awk '/Apple Development/ { print $2; exit }' <<<"$ids")
codesign --force --options runtime --entitlements "$entitlements" --timestamp=none --sign "${identity:--}" "$app"
rm -f "$entitlements"
codesign --verify --strict "$app"
grep -q '^CodeDirectory .*flags=.*runtime' <<<"$(codesign --display --verbose "$app" 2>&1)" \
  || { echo "bundle: $app is not signed with the hardened runtime" >&2; exit 1; }
granted=$(codesign --display --entitlements - "$app" 2>/dev/null)
for e in com.apple.security.automation.apple-events com.apple.security.personal-information.location; do
  grep -q "$e" <<<"$granted" || { echo "bundle: $app lacks the $e entitlement" >&2; exit 1; }
done
echo "built $app"

if [ "${1:-}" = "--install" ]; then
  pkill -x "$name" 2>/dev/null || true
  pkill -x status-item 2>/dev/null || true
  rm -rf "/Applications/$name.app"
  ditto "$app" "/Applications/$name.app"
  open "/Applications/$name.app"
  echo "installed /Applications/$name.app"
fi
