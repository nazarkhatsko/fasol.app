#!/usr/bin/env bash
# Removes Fasol.app. Your stars (progress.json) are kept unless you pass --purge.
set -euo pipefail

DEST="${DEST:-$HOME/Applications}"
pkill -x Fasol 2>/dev/null || true
rm -rf "$DEST/Fasol.app" "/Applications/Fasol.app" 2>/dev/null || true

if [[ "${1:-}" == "--purge" ]]; then
    rm -rf "$HOME/Library/Application Support/Fasol"
    defaults delete local.fasol.app 2>/dev/null || true
    tccutil reset Microphone local.fasol.app 2>/dev/null || true
    echo "✓ Fasol and all of its data have been removed."
else
    echo "✓ Fasol removed. Your progress is kept in ~/Library/Application Support/Fasol/progress.json"
fi
