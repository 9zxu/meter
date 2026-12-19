#!/bin/sh
# Build a universal Meter.app into .build/. Usage: scripts/bundle.sh [version]
# Signs with SIGN_ID if set, else ad-hoc.
set -e
cd "$(dirname "$0")/.."
VERSION=${1:-$(git describe --tags --abbrev=0 2>/dev/null | sed 's/^v//')}
VERSION=${VERSION:-0.0.0}

for ARCH in arm64 x86_64; do
  swift build -c release --product Meter --triple "$ARCH-apple-macosx14.0"
done

APP=.build/Meter.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
lipo -create -output "$APP/Contents/MacOS/Meter" \
  .build/arm64-apple-macosx/release/Meter .build/x86_64-apple-macosx/release/Meter
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>Meter</string>
  <key>CFBundleIdentifier</key><string>app.meter.Meter</string>
  <key>CFBundleName</key><string>Meter</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
codesign -s "${SIGN_ID:--}" --force "$APP"
echo "$APP"
