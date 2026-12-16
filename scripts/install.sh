#!/usr/bin/env bash
# Builds and installs Fasol into ~/Applications (or DEST=/Applications ./scripts/install.sh) and launches it.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="${DEST:-$HOME/Applications}"
APP_NAME="Fasol"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

"$ROOT/scripts/build.sh"

echo "▸ Stopping the running $APP_NAME (if any)…"
pkill -x "$APP_NAME" 2>/dev/null || true
sleep 0.5

echo "▸ Installing into ${DEST}…"
mkdir -p "$DEST"
rm -rf "$DEST/$APP_NAME.app"
ditto "$ROOT/build/$APP_NAME.app" "$DEST/$APP_NAME.app"
"$LSREGISTER" -f "$DEST/$APP_NAME.app"

open "$DEST/$APP_NAME.app"

cat <<EOF

✓ Fasol is installed and running.

  Pick a melody, press Listen, then Start Playing (space) and play it on your piano.
  The first time you start, macOS asks for microphone access — allow it.
EOF
