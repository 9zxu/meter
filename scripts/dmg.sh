#!/bin/sh
# Package an ad-hoc signed Meter.app into dist/Meter-<version>.dmg. Usage: scripts/dmg.sh <version>
set -e
cd "$(dirname "$0")/.."
VERSION=${1:?usage: scripts/dmg.sh <version>}
SIGN_ID= scripts/bundle.sh "$VERSION"

STAGE=.build/dmg
rm -rf "$STAGE"
mkdir -p "$STAGE" dist
cp -R .build/Meter.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "dist/Meter-$VERSION.dmg"
hdiutil create -quiet -volname Meter -srcfolder "$STAGE" -format UDZO "dist/Meter-$VERSION.dmg"
shasum -a 256 "dist/Meter-$VERSION.dmg"
