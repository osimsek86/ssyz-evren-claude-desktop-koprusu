# EVREN + Claude Desktop Local Gateway Bridge

Official **Claude Desktop** supports Third-Party Inference (**Gateway** mode) without signing in to `claude.ai` or holding a Claude subscription. However, Claude Desktop validates `Model ID` entries to match `claude-*` names, whereas the **EVREN LLM API** (`https://evren-llmapi.ssyz.org.tr`) expects EVREN model IDs (`deepseek-v4.1-flash`, `qwen3.8-flash-next`, `gemma-4-31b`, `glm-5.3`).

This tiny, zero-dependency Python 3 local bridge (`127.0.0.1:4318`) translates model IDs on the fly and cleans unsupported `tool_reference` blocks so **Chat**, **Vision**, **Interactive Artifacts**, and the **Code (`</>`)** tab work cleanly on EVREN without patching Claude Desktop.

## Security

- Listens strictly on **`127.0.0.1:4318`** (localhost only).
- **Zero external dependencies** (Python 3 standard library only).
- **Never writes your EVREN API key to disk** — your key stays encrypted inside Claude Desktop's own OS credential store (macOS Keychain / Windows DPAPI) and is forwarded over HTTPS to `evren-llmapi.ssyz.org.tr`.
- **Does not modify or patch Claude Desktop files.**

## Included EVREN Models

| Picker Label | Alias Sent by Claude Desktop | EVREN Model ID |
|---|---|---|
| DeepSeek V4.1 Flash *(default)* | `claude-sonnet-5` | `deepseek-v4.1-flash` |
| Qwen 3.8 Flash Next | `claude-sonnet-4-6` | `qwen3.8-flash-next` |
| Gemma 4 31B | `claude-haiku-4-5` | `gemma-4-31b` |
| GLM 5.3 | `claude-opus-5` | `glm-5.3` |

## One-Line Installation

### macOS (Terminal — `launchd` background service)
```bash
curl -fsSL https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main/install-macos.sh | bash
```

### Windows (PowerShell 5.1 / 7+ — background Startup shortcut)
```powershell
irm https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main/install-windows.ps1 | iex
```

### Linux (`systemd --user` background service)
```bash
curl -fsSL https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main/install-linux.sh | bash
```

## Connect Claude Desktop (30 seconds)

1. Open **Claude Desktop** without signing in to `claude.ai` (if already signed in, click **Log out** first — your subscription and cloud chats stay untouched).
2. Enable Developer Mode:
   - **macOS:** `Yardım → Sorun giderme → Geliştirici modunu etkinleştir…` (`Help → Troubleshooting → Enable Developer Mode`)
   - **Windows / Linux:** Top-left `☰` menu → `Help → Troubleshooting → Enable Developer Mode`
3. Open **Geliştirici → Üçüncü taraf çıkarımı yapılandır…** (`Developer → Configure Third-Party Inference…`).
4. Click top-right **`Default ▾` → `Import configuration…`** and pick `evren-claude-desktop.json` from your Desktop.
5. Paste your **`evren_llm_...`** key into **Gateway API key**, click **Test connection**, then **Apply Changes → Save & Restart**.

## One-Line Uninstall

- **macOS:** `curl -fsSL https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main/uninstall-macos.sh | bash`
- **Windows:** `irm https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main/uninstall-windows.ps1 | iex`
- **Linux:** `curl -fsSL https://raw.githubusercontent.com/osimsek86/ssyz-evren-claude-desktop-koprusu/main/uninstall-linux.sh | bash`

## License

MIT
