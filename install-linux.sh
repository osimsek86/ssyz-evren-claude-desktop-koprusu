#!/usr/bin/env bash
set -euo pipefail

RAW_BASE="https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main"
APP_DIR="$HOME/.local/share/evren-claude-bridge"
UNIT_DIR="$HOME/.config/systemd/user"
UNIT_FILE="$UNIT_DIR/evren-claude-bridge.service"
PYBIN="$(command -v python3 || true)"

if [ -z "$PYBIN" ] || ! "$PYBIN" --version >/dev/null 2>&1; then
  echo "HATA: Calisan bir python3 bulunamadi. Once Python 3 kurup tekrar deneyin." >&2
  exit 1
fi

mkdir -p "$APP_DIR" "$UNIT_DIR"
curl -fsSL "$RAW_BASE/bridge.py" -o "$APP_DIR/bridge.py"
chmod +x "$APP_DIR/bridge.py"

cat << UNITEOF > "$UNIT_FILE"
[Unit]
Description=EVREN Claude Desktop Local Gateway Bridge
After=network-online.target

[Service]
Type=simple
ExecStart="$PYBIN" "$APP_DIR/bridge.py"
Restart=always
RestartSec=2

[Install]
WantedBy=default.target
UNITEOF

if command -v systemctl >/dev/null 2>&1 && systemctl --user daemon-reload 2>/dev/null; then
  systemctl --user enable --now evren-claude-bridge.service
else
  pkill -f "$APP_DIR/bridge.py" 2>/dev/null || true
  nohup "$PYBIN" "$APP_DIR/bridge.py" >"$APP_DIR/bridge.log" 2>&1 &
fi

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

OUT_DIR="$HOME/Desktop"
[ -d "$OUT_DIR" ] || OUT_DIR="$HOME"
OUT_JSON="$OUT_DIR/evren-claude-desktop.json"
curl -fsSL "$RAW_BASE/evren-claude-desktop.json" -o "$OUT_JSON"
echo "HAZIR: $OUT_JSON olusturuldu."
