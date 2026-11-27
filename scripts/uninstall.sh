#!/usr/bin/env bash
set -euo pipefail

LABEL="io.github.caterinadev.hushmic"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$PLIST" "$HOME/.local/bin/hushmic"
echo "✓ hushmic desinstalado (tu config en ~/.config/hushmic se conserva)."
