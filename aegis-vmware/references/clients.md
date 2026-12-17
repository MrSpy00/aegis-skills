# Client Integration

## Detection

A client exists when its config directory exists. A missing CLI is not a
failure: GUI-only clients still read their config files. Detect, never invent.

| Client | Config dir (runtime) | MCP file | Skills dir |
|---|---|---|---|
| OpenCode | `$env:USERPROFILE\.config\opencode` | `opencode.json` → `mcp` | `skills` |
| Command Code | `$env:USERPROFILE\.commandcode` | `mcp.json` → `mcpServers` | `skills` |
| Hermes | `$env:LOCALAPPDATA\hermes` | `config.yaml` → `mcp_servers` (use CLI) | `skills` |
| agy | `$env:USERPROFILE\.gemini\antigravity-cli` | `agy mcp add` | `skills` |
| Antigravity | `$env:USERPROFILE\.gemini\antigravity` | `mcp_config.json` → `mcpServers` | `skills` |
| Antigravity IDE | `$env:USERPROFILE\.gemini\antigravity-ide` | `mcp_config.json` → `mcpServers` | `skills` |
| Gemini | `$env:USERPROFILE\.gemini` | `settings.json` → `mcpServers` | `skills` |
| Codex | `$env:USERPROFILE\.codex` | `config.toml` → `[mcp_servers]` | `skills` |
| Claude | `$env:USERPROFILE\.claude` | `$env:USERPROFILE\.claude.json` → `mcpServers` | `skills` |
| Cursor | `$env:USERPROFILE\.cursor` | `mcp.json` → `mcpServers` | `skills` |
| Goose | `$env:USERPROFILE\.config\goose` | no standard MCP file detected | `skills` |
| Crush | `$env:USERPROFILE\.config\crush` | no standard MCP file detected | `skills` |
| Kilo | `$env:USERPROFILE\.config\kilo` | `kilo.json` → `mcp` | `skills` |
| Devin | `$env:USERPROFILE\.config\devin` | no standard MCP file detected | `skills` |

## Shapes

### OpenCode
```json
{
  "mcp": {
    "<name>": {
      "type": "local",
      "command": ["<python>", "-m", "vmware_mcp.server"],
      "cwd": "<server-dir>",
      "environment": { "PYTHONUNBUFFERED": "1" },
      "enabled": true
    }
  }
}
```

### Command Code
```json
{
  "mcpServers": {
    "<name>": {
      "transport": "stdio",
      "enabled": true,
      "command": "<python>",
      "args": ["-m", "vmware_mcp.server"],
      "env": { "PYTHONUNBUFFERED": "1" }
    }
  }
}
```

### Gemini / Antigravity / Antigravity IDE
```json
{
  "mcpServers": {
    "<name>": {
      "command": "<python>",
      "args": ["-m", "vmware_mcp.server"],
      "env": { "PYTHONUNBUFFERED": "1" }
    }
  }
}
```

### Claude
```json
{
  "mcpServers": {
    "<name>": {
      "type": "stdio",
      "command": "<python>",
      "args": ["-m", "vmware_mcp.server"],
      "env": { "PYTHONUNBUFFERED": "1" }
    }
  }
}
```

### Cursor
```json
{
  "mcpServers": {
    "<name>": {
      "command": "<python>",
      "args": ["-m", "vmware_mcp.server"],
      "env": { "PYTHONUNBUFFERED": "1" }
    }
  }
}
```

### Codex (TOML)
```toml
[mcp_servers.<name>]
command = '<python>'
args = ['-m', 'vmware_mcp.server']
enabled = true
startup_timeout_sec = 60

  [mcp_servers.<name>.env]
  PYTHONUNBUFFERED = '1'
```

### Kilo
```json
{
  "mcp": {
    "<name>": {
      "type": "local",
      "command": ["<python>", "-m", "vmware_mcp.server"],
      "enabled": true
    }
  }
}
```
Kilo's env schema is not verified on every build. Register the primary server
without env (it reads `.env`) and leave provisioning out unless the user
explicitly needs it.

### Hermes
Use the CLI; do not hand-edit the large YAML:
```powershell
"Y" | hermes mcp add <name> --command "<python>" `
  --env PYTHONUNBUFFERED=1 --connect-timeout 60 `
  --args -m vmware_mcp.server
```
The CLI performs discovery and writes `mcp_servers`. `--args` must be last.

### agy
```powershell
agy mcp add --env PYTHONUNBUFFERED=1 <name> -- "<python>" -m vmware_mcp.server
```
Flags must precede the server name. `--` ends flag parsing.

## Rules

1. **Back up first.** Copy to `<file>.bak-<topic>-<timestamp>` in the same
   directory.
2. **No BOM.** Write UTF-8 without BOM; a BOM breaks JSON/TOML parsers.
3. **Idempotent.** Compare the existing entry; skip if identical, update if
   different. Never duplicate keys.
4. **No secrets in client configs.** The primary server reads `.env`; the
   provision server gets only paths. Guest credentials live in its credential
   store.
5. **Verify.** A config that parses is not a working server. Run the client's
   own list/test command or the MCP handshake.

## When VM_ROOT or ISO_LIBRARY changes

The values are written into every JSON/TOML client. Changing the user
environment alone does not update them, and a running stdio server keeps the
environment it started with.

1. Run `scripts/set-paths.ps1 -VmRoot <path> -IsoLibrary <path>` (it validates,
   writes user env, and re-registers).
2. Re-add `vmware-provision` in CLI-managed clients (Hermes, agy) with the new
   env.
3. Restart GUI clients. OpenCode may reload the MCP config; confirm with
   `list_isos` / `list_vms` rather than assuming.

## Verification

| Client | Command | Pass |
|---|---|---|
| OpenCode | `opencode mcp list` | `connected` |
| Command Code | `commandcode mcp list` | enabled checkmark |
| Hermes | `hermes mcp test <name>` | `Connected`, tools discovered |
| agy | `agy mcp list` | enabled |
| Codex | parse `config.toml` with a TOML parser | both tables present |
| Gemini/Antigravity/Antigravity IDE/Claude/Cursor/Kilo | parse JSON | entry present; GUI restart |

GUI-only clients load MCP servers at startup. Do not claim a GUI client is
connected when only its file was verified; say “config validated, restart
required”.

## Script

`scripts/register-clients.ps1` implements the JSON/TOML clients, backups,
idempotency, and optional Hermes/agy CLI registration. Use `-WhatIf` first.
`scripts/link-skill.ps1` installs the skill into every present client and verifies
the frontmatter name and `SKILL.md` resolution.
