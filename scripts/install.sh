#!/bin/sh
# Build Meter.app, install it to ~/Applications, and launch it. Signs with SIGN_ID, else "me-dev" when present, else ad-hoc.
set -e
cd "$(dirname "$0")/.."
if [ -z "$SIGN_ID" ] && security find-identity -p codesigning | grep -q '"me-dev"'; then
  export SIGN_ID=me-dev
fi
scripts/bundle.sh "$@"

APP="$HOME/Applications/Meter.app"
pkill -x Meter 2>/dev/null || true
rm -rf "$APP"
cp -R .build/Meter.app "$APP"
open "$APP"
echo "Installed $APP"
