#!/usr/bin/env bash
set -euo pipefail

PLIST="$HOME/Library/LaunchAgents/tr.org.ssyz.evren.claude-bridge.plist"
launchctl bootout "gui/$(id -u)/tr.org.ssyz.evren.claude-bridge" 2>/dev/null || true
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
rm -f "$PLIST"
rm -rf "$HOME/Library/Application Support/evren-claude-bridge"
rm -f "$HOME/Desktop/evren-claude-desktop.json"
echo "EVREN Claude Desktop koprusu kaldirildi."
