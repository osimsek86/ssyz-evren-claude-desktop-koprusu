#!/usr/bin/env bash
set -euo pipefail

RAW_BASE="https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main"
APP_DIR="$HOME/Library/Application Support/evren-claude-bridge"
PLIST="$HOME/Library/LaunchAgents/tr.org.ssyz.evren.claude-bridge.plist"
PYBIN="$(command -v python3 || true)"

if [ -z "$PYBIN" ] || ! "$PYBIN" --version >/dev/null 2>&1; then
  echo "HATA: Calisan bir python3 bulunamadi. Once Python 3 (veya xcode-select --install) kurup tekrar deneyin." >&2
  exit 1
fi

mkdir -p "$APP_DIR" "$HOME/Library/LaunchAgents"
curl -fsSL "$RAW_BASE/bridge.py" -o "$APP_DIR/bridge.py"
chmod +x "$APP_DIR/bridge.py"

cat << PLISTEOF > "$PLIST"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>tr.org.ssyz.evren.claude-bridge</string>
  <key>ProgramArguments</key>
  <array>
    <string>$PYBIN</string>
    <string>$APP_DIR/bridge.py</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>$APP_DIR/bridge.log</string>
  <key>StandardErrorPath</key><string>$APP_DIR/bridge.log</string>
</dict>
</plist>
PLISTEOF

launchctl bootout "gui/$(id -u)/tr.org.ssyz.evren.claude-bridge" 2>/dev/null || true
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"

HEALTH=""
for _ in 1 2 3 4 5 6; do
  if HEALTH="$(curl -fsS http://127.0.0.1:4318/health 2>/dev/null)"; then
    break
  fi
  sleep 0.5
done
if [ -z "$HEALTH" ]; then
  echo "HATA: Kopru 127.0.0.1:4318 uzerinde baslatilamadi. Gunluk: $APP_DIR/bridge.log" >&2
  exit 1
fi
echo "Saglik kontrolu: $HEALTH"

OUT_JSON="$HOME/Desktop/evren-claude-desktop.json"
curl -fsSL "$RAW_BASE/evren-claude-desktop.json" -o "$OUT_JSON"
echo "HAZIR: $OUT_JSON olusturuldu."
echo "Artik Terminal penceresini kapatabilirsiniz; kopru arka planda calisiyor."
