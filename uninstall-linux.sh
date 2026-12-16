#!/usr/bin/env bash
set -euo pipefail

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user disable --now evren-claude-bridge.service 2>/dev/null || true
fi
rm -f "$HOME/.config/systemd/user/evren-claude-bridge.service"
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload 2>/dev/null || true
fi
pkill -f "evren-claude-bridge/bridge.py" 2>/dev/null || true
rm -rf "$HOME/.local/share/evren-claude-bridge"
rm -f "$HOME/Desktop/evren-claude-desktop.json" "$HOME/evren-claude-desktop.json"
echo "EVREN Claude Desktop koprusu kaldirildi."
