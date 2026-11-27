#!/usr/bin/env bash
# Compila hushmic, lo instala en ~/.local/bin y lo registra como LaunchAgent
# para que arranque solo al iniciar sesión.
set -euo pipefail

cd "$(dirname "$0")/.."

LABEL="io.github.caterinadev.hushmic"
BIN_DIR="$HOME/.local/bin"
BIN="$BIN_DIR/hushmic"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/hushmic.log"

echo "→ Compilando (release)…"
swift build -c release

echo "→ Instalando en $BIN"
mkdir -p "$BIN_DIR" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
cp .build/release/hushmic "$BIN"

echo "→ Creando LaunchAgent $PLIST"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$BIN</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>ProcessType</key>
    <string>Interactive</string>
    <key>StandardOutPath</key>
    <string>$LOG</string>
    <key>StandardErrorPath</key>
    <string>$LOG</string>
</dict>
</plist>
EOF

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo "✓ hushmic instalado y en marcha."
echo "  Logs: tail -f $LOG"
echo "  La primera vez que pause la música, macOS te pedirá permiso de Automatización."
