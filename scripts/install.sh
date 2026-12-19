#!/bin/sh
# Build Meter.app, install it to ~/Applications, and launch it. Signs with SIGN_ID, else "me-dev" when present, else ad-hoc.
set -e
cd "$(dirname "$0")/.."

swift build -c release --product Meter
BIN=$(swift build -c release --show-bin-path)

APP="$HOME/Applications/Meter.app"
pkill -x Meter 2>/dev/null || true
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN/Meter" "$APP/Contents/MacOS/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>Meter</string>
  <key>CFBundleIdentifier</key><string>local.meter</string>
  <key>CFBundleName</key><string>Meter</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
if [ -z "$SIGN_ID" ] && security find-identity -p codesigning | grep -q '"me-dev"'; then
  SIGN_ID=me-dev
fi
codesign -s "${SIGN_ID:--}" --force "$APP"
open "$APP"
echo "Installed $APP"
