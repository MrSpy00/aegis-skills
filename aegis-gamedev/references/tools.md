# Tools, MCPs and runtime discovery

Nothing here is a hardcoded absolute path. Everything is resolved by
`scripts/discover.ps1` (env var → `Get-Command` → vendor config/registry → bounded scan).

---

## 1. Discovery

```powershell
# Human-readable (Windows PowerShell 5.1 fallback when pwsh is unavailable)
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.agents\skills\aegis-gamedev\scripts\discover.ps1"

# Machine-readable (agents)
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.agents\skills\aegis-gamedev\scripts\discover.ps1" -Json

# Extra roots to scan (semicolon separated), e.g. a tools drive
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.agents\skills\aegis-gamedev\scripts\discover.ps1" -Json -Roots "D:\Tools;E:\Apps"
```

Output shape: `{ tool: { found, path, version, source } }` plus `mcp` config presence per host.
`source` tells you why it was chosen (`env`, `path`, `registry`, `hub`, `scan`, `command`).

Never copy a path from this document into code. Copy the **resolution order**, not the value.

---

## 2. Environment variables used by discovery

| Variable | Meaning |
|---|---|
| `GODOT_BIN` | Godot console executable |
| `GODOT_PROJECTS` | Root folder of Godot projects (contains studio `AGENTS.md`) |
| `ASEPRITE_BIN` | Aseprite executable |
| `BLENDER_BIN` | Optional; otherwise resolved by command/registry |
| `UE_ROOT` | Optional; Unreal engine root |
| `AEGIS_TOOL_ROOTS` | Optional; extra roots for discovery (`;` separated) |

If an env var points to a missing file, discovery falls through to the next source and reports it.

---

## 3. MCP inventory (game-dev relevant)

| MCP server | Purpose | Precondition | Failure mode |
|---|---|---|---|
| `godot-ai` | Live Godot editor: scenes, nodes, signals, UI, animation, screenshot, `game_run` | Godot open with the addon | returns empty, **does not error** |
| `godot` | Godot CLI: run project, export, headless | Godot binary resolves | spawn/exit error |
| `unityMCP` | Unity Editor: play mode, GameObjects, components, scripts, console | Unity Editor open | connection error |
| `unreal-engine` | Unreal Editor: actors, blueprints, assets, levels | Unreal Editor open | `NOT_CONNECTED` until editor runs |
| `blender` | Blender scene, modeling, materials, animation (port 9877) | Blender + addon | timeout/no addon |
| `blender-lab` | Official Blender Lab MCP (port 9876) | Blender + addon | timeout |
| `aseprite` | May be registered; verify with a handshake | server installed | silent empty; CLI is source of truth |
| `artemis` | Android device/emulator UI automation for on-device playtests | device connected | no device |
| `playwright` / `puppeteer` | Browser verification for web games | browser available | launch error |
| `google-play-console` / `google-play-developer` | Store listing, bundles, tracks | credentials | auth error |
| `browse` | Real browser for store pages / web build inspection | extension/browser | not connected |

Verify with the host's own command before work:

```powershell
opencode mcp list            # OpenCode
commandcode mcp list          # Command Code
hermes mcp test <name>        # Hermes
agy mcp list                  # Antigravity CLI
```

No CLI → start the client and check its MCP panel; say that a headless check was impossible
instead of claiming success.

---

## 4. MCP config locations (resolved from env)

| Host | File |
|---|---|
| OpenCode | `$env:XDG_CONFIG_HOME\opencode\opencode.json` (default `%USERPROFILE%\.config\opencode`) |
| Command Code | `%USERPROFILE%\.commandcode\mcp.json` |
| Codex CLI | `%USERPROFILE%\.codex\config.toml` (`[mcp_servers.*]`) |
| Gemini CLI | `%USERPROFILE%\.gemini\settings.json` |
| Antigravity / config | `%USERPROFILE%\.gemini\config\mcp_config.json` |
| Antigravity IDE | `%USERPROFILE%\.gemini\antigravity-ide\mcp_config.json` |
| Claude Code | `%USERPROFILE%\.claude.json` |
| Cursor | `%USERPROFILE%\.cursor\mcp.json` |
| Hermes | `$env:LOCALAPPDATA\hermes\config.yaml` |
| Cline | `%USERPROFILE%\.cline\data\settings\cline_mcp_settings.json` |

Adding or repairing a server is the `aegis-installer` skill's job: backup → mutate → verify
handshake → report. Do not hand-edit several hosts in one go without that discipline.

---

## 5. CLI fallbacks

| Capability | Preferred | Fallback |
|---|---|---|
| Godot run/export | `godot` MCP | `& $env:GODOT_BIN --headless --path <proj> ...` |
| Unity batch | `unityMCP` | `Unity.exe -batchmode -quit -projectPath ... -logFile -` |
| Unreal cook/package | `unreal-engine` MCP | `UnrealEditor-Cmd.exe <proj> -run=...` |
| Pixel art | `aseprite-cli-pixel-art` skill | `& $env:ASEPRITE_BIN -b --script <lua>` |
| 3D asset | `blender` / `blender-lab` MCP | `blender --background --python <script>` |
| Video probe | `ffprobe` | — |
| Screenshot | MCP `screenshot` / Playwright | OS screenshot + open it |

Every fallback must produce evidence: log tail, screenshot, or probe output.

---

## 6. Diagnostics ladder (when an MCP looks dead)

1. Is the **editor/app open**? (godot-ai, unityMCP, unreal-engine are editor-bound.)
2. Does the executable path resolve? `Test-Path`.
3. Handshake manually (stdio: `initialize` → `tools/list`; expect ≥1 tool).
4. Read the host's error verbatim; do not guess-fix the config.
5. Restart the host once. If it still fails, report the exact command + stderr and stop —
   never try a third variation.

---

## 7. Cost and safety boundaries

- Image/video/voice generation, paid asset services and HeyGen spend money: user consent first.
- Blender/ComfyUI heavy jobs: one at a time; free VRAM after; never run two renders in parallel.
- `supabase` MCP does not see the studio projects — use the project's `supabaseconnect.py`
  (IPv4 pooler) as the single authoritative path.
- Never paste `.env`, keystores or service keys into logs or chat.
