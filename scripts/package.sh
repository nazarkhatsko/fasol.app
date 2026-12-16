#!/usr/bin/env bash
# Builds Fasol.app and packs it for distribution into build/dist/:
#   Fasol-<version>.zip  — archive
#   Fasol-<version>.dmg  — drag-and-drop disk image
#   SHA256SUMS.txt       — checksums
# Accepts the same variables as build.sh (VERSION, ARCHS, SIGN_IDENTITY, …).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Fasol"
VERSION="${VERSION:-1.0.0}"
export VERSION

"$ROOT/scripts/build.sh"

DIST="$ROOT/build/dist"
APP="$ROOT/build/$APP_NAME.app"
ZIP="$DIST/$APP_NAME-$VERSION.zip"
DMG="$DIST/$APP_NAME-$VERSION.dmg"

rm -rf "$DIST"
mkdir -p "$DIST"

echo "▸ Creating $(basename "$ZIP")…"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

echo "▸ Creating $(basename "$DMG")…"
# The styled installer window (background, icon layout, volume icon) is written by dmgbuild,
# kept in its own virtual environment under build/. Without it, a plain DMG is made instead.
DMG_DIR="$ROOT/build/dmg"
VENV="$ROOT/build/.dmgbuild"
if [[ ! -x "$VENV/bin/dmgbuild" ]]; then
    # Xcode's Python ships with pip; some Homebrew builds don't.
    PYTHON="/usr/bin/python3"; [[ -x "$PYTHON" ]] || PYTHON="python3"
    rm -rf "$VENV"
    { "$PYTHON" -m venv "$VENV" \
        && "$VENV/bin/python" -m pip install --quiet --disable-pip-version-check "dmgbuild>=1.6,<2"; } >/dev/null 2>&1 || true
fi
if [[ -x "$VENV/bin/dmgbuild" ]]; then
    swift "$ROOT/scripts/make_dmg_background.swift" "$DMG_DIR" >/dev/null
    # One TIFF with both resolutions, so the window is sharp on Retina screens.
    tiffutil -cathidpicheck "$DMG_DIR/background.png" "$DMG_DIR/background@2x.png" -out "$DMG_DIR/background.tiff" 2>/dev/null
    "$VENV/bin/dmgbuild" -s "$ROOT/scripts/dmg_settings.py" \
        -D app="$APP" -D background="$DMG_DIR/background.tiff" -D icon="$ROOT/build/AppIcon.icns" \
        "$APP_NAME $VERSION" "$DMG" >/dev/null
else
    echo "  (dmgbuild unavailable — making a plain DMG)"
    STAGING="$(mktemp -d)"
    trap 'rm -rf "$STAGING"' EXIT
    ditto "$APP" "$STAGING/$APP_NAME.app"
    ln -s /Applications "$STAGING/Applications"
    hdiutil create -quiet -volname "$APP_NAME $VERSION" -srcfolder "$STAGING" -fs HFS+ -format UDZO -ov "$DMG"
fi

echo "▸ Checksums…"
(cd "$DIST" && shasum -a 256 "$(basename "$ZIP")" "$(basename "$DMG")" > SHA256SUMS.txt)

echo "✓ Packages ready in $DIST:"
ls -lh "$DIST" | tail -n +2
