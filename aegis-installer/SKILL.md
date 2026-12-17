---
name: aegis-installer
description: "Aegis Fleet Installer. Detects every installed AI client on this machine (OpenCode, Command Code, Hermes, Antigravity, agy, Gemini, Codex, Claude, Cursor, Goose, Crush, Kilo, Devin) and installs, verifies, repairs or removes MCP servers, skills and CLI tools across all of them without collisions. Use whenever the user says install/set up/add a skill, MCP server, tool, plugin or CLI and expects it to work in every agent, or asks to check/fix/repair existing MCP or skill setup."
version: 1.1.0
author: aegisCode
triggers:
  - "install"
  - "kur"
  - "kurmak"
  - "setup"
  - "mcp ekle"
  - "add mcp"
  - "skill ekle"
  - "add skill"
  - "tüm istemciler"
  - "all clients"
  - "tüm agentlar"
  - "fleet"
  - "repair"
  - "onar"
  - "doğrula"
  - "verify"
---

# Aegis Fleet Installer

One skill for installing anything agent-related across every client on the machine, the same way, every time, with verification and rollback.

## Core Contract

1. **Never hardcode absolute paths.** Resolve `$HOME`, `$env:USERPROFILE`, `$env:LOCALAPPDATA`, `$env:APPDATA` at runtime. A skill that only works on one machine is broken.
2. **Detect, never assume.** A client exists only if its config directory exists AND its CLI resolves. Never create a config directory for a client the user does not have.
3. **One source of truth for skills.** `~/.agents/skills/<name>` is canonical; every client gets a symlink, not a copy. Copies drift, symlinks cannot.
4. **Back up before writing any config.** `<file>.bak-<topic>-<timestamp>`. Never overwrite a config without a backup in the same directory.
5. **Idempotent.** Running the same install twice must change nothing the second time. Check before write.
6. **Verify with a real handshake, not a file check.** A config file that parses proves nothing. Run the client's own list/test command, or an MCP `initialize` + `tools/list`.
7. **No leftovers.** If an install fails, remove what it created. Never leave a half-installed skill dir or an orphan symlink.
8. **Report what changed** — added, already present, repaired, removed, skipped (with reason).

## Phase 1 — Detect the Fleet

Run this and treat the output as the only truth about what exists.

```powershell
$ErrorActionPreference = 'Stop'
$Home_ = $env:USERPROFILE
$Local_ = $env:LOCALAPPDATA
$AppData_ = $env:APPDATA

# name = @{ cli = exe name; dir = config dir; skills = skill dir; mcp = mcp config file | $null }
$Clients = [ordered]@{
  opencode      = @{ cli='opencode';    dir="$Home_\.config\opencode";              skills="$Home_\.config\opencode\skills";              mcp="$Home_\.config\opencode\opencode.json" }
  commandcode   = @{ cli='commandcode'; dir="$Home_\.commandcode";                  skills="$Home_\.commandcode\skills";                  mcp="$Home_\.commandcode\mcp.json" }
  hermes        = @{ cli='hermes';      dir="$Local_\hermes";                       skills="$Local_\hermes\skills";                       mcp="$Local_\hermes\config.yaml" }
  agy           = @{ cli='agy';         dir="$Home_\.gemini\antigravity-cli";        skills="$Home_\.gemini\antigravity-cli\skills";        mcp=$null }
  antigravity   = @{ cli=$null;         dir="$Home_\.gemini\antigravity";            skills="$Home_\.gemini\antigravity\skills";            mcp="$Home_\.gemini\antigravity\mcp_config.json" }
  antigravityide= @{ cli=$null;         dir="$Home_\.gemini\antigravity-ide";        skills="$Home_\.gemini\antigravity-ide\skills";        mcp="$Home_\.gemini\antigravity-ide\mcp_config.json" }
  gemini        = @{ cli='gemini';      dir="$Home_\.gemini";                       skills="$Home_\.gemini\skills";                       mcp="$Home_\.gemini\settings.json" }
  codex         = @{ cli='codex';       dir="$Home_\.codex";                        skills="$Home_\.codex\skills";                        mcp="$Home_\.codex\config.toml" }
  claude        = @{ cli='claude';      dir="$Home_\.claude";                       skills="$Home_\.claude\skills";                       mcp="$Home_\.claude.json" }
  cursor        = @{ cli='cursor';      dir="$Home_\.cursor";                       skills="$Home_\.cursor\skills";                       mcp="$Home_\.cursor\mcp.json" }
  goose         = @{ cli='goose';       dir="$Home_\.config\goose";                 skills="$Home_\.config\goose\skills";                 mcp=$null }
  crush         = @{ cli='crush';       dir="$Home_\.config\crush";                 skills="$Home_\.config\crush\skills";                 mcp=$null }
  kilo          = @{ cli='kilo';        dir="$Home_\.config\kilo";                  skills="$Home_\.config\kilo\skills";                  mcp=$null }
  devin         = @{ cli='devin';       dir="$Home_\.config\devin";                 skills="$Home_\.config\devin\skills";                 mcp=$null }
}

$Fleet = foreach ($name in $Clients.Keys) {
  $c = $Clients[$name]
  $hasDir = Test-Path -LiteralPath $c.dir
  $exe    = if ($c.cli) { (Get-Command $c.cli -ErrorAction SilentlyContinue).Source } else { $null }
  [pscustomobject]@{
    Name    = $name
    Present = $hasDir
    Cli     = $exe
    Skills  = $c.skills
    Mcp     = $c.mcp
    HasMcp  = if ($c.mcp) { Test-Path -LiteralPath $c.mcp } else { $false }
  }
}
$Fleet | Format-Table Name, Present, Cli, HasMcp -AutoSize
```

Rules:
- `Present = $true` → install here.
- `Present = $false` → skip silently, list under "not installed".
- A client whose dir exists but whose CLI does not resolve is still valid (GUI-only clients such as Antigravity). Install and note that it takes effect after restart.

## Phase 2 — Install a Skill

Canonical copy first, then link.

```powershell
param($SkillName, $SourcePath)   # SourcePath = the skill dir containing SKILL.md

$Central = Join-Path $env:USERPROFILE '.agents\skills'
$Target  = Join-Path $Central $SkillName

# 1. validate the source
if (-not (Test-Path -LiteralPath (Join-Path $SourcePath 'SKILL.md'))) { throw "No SKILL.md in $SourcePath" }

# 2. canonical copy (only if absent or forced)
if (-not (Test-Path -LiteralPath $Target)) {
  New-Item -ItemType Directory -Force -Path $Central | Out-Null
  Copy-Item -LiteralPath $SourcePath -Destination $Target -Recurse -Force
}

# 3. link into every present client
foreach ($c in $Fleet | Where-Object Present) {
  if (-not (Test-Path -LiteralPath $c.Skills)) { New-Item -ItemType Directory -Force -Path $c.Skills | Out-Null }
  $link = Join-Path $c.Skills $SkillName
  if (Test-Path -LiteralPath $link) { Write-Host "present: $link"; continue }
  try   { New-Item -ItemType SymbolicLink -Path $link -Target $Target -ErrorAction Stop | Out-Null }
  catch { Copy-Item -LiteralPath $Target -Destination $link -Recurse -Force }  # no symlink privilege
}
```

Symlink fallback matters: without Developer Mode or elevation Windows refuses `New-Item -ItemType SymbolicLink`. The copy fallback keeps the install working. Record which clients got a copy so a later repair can convert them.

**Never** write into a client's skills directory that did not exist at Phase 1 — that would invent a client.

## Phase 3 — Install an MCP Server

Three transports, three shapes. Write the smallest entry that the client understands, always inside the client's existing `mcpServers`/`mcp` object, never replacing the file.

### Local stdio (npx / uvx / python -m)

```powershell
# canonical definition, reused for every client
$Mcp = @{
  name    = 'example'
  command = 'npx'
  args    = @('-y', 'example-mcp-server')
  env     = @{ EXAMPLE_API_KEY = '{env:EXAMPLE_API_KEY}' }   # never inline a literal secret
}
```

Per-client shape:

| Client | Location | Shape |
|---|---|---|
| OpenCode | `opencode.json` → `mcp.<name>` | `{type:"local", command:[exe, ...args], environment:{...}}` |
| Command Code | `mcp.json` → `mcpServers.<name>` | `{transport:"stdio", command:"exe", args:[...], env:{...}}` |
| Gemini / Antigravity / Antigravity IDE | `settings.json` / `mcp_config.json` → `mcpServers.<name>` | `{command:"exe", args:[...], env:{...}}` |
| Claude | `.claude.json` → `mcpServers.<name>` | `{command:"exe", args:[...], env:{...}}` |
| Cursor | `.cursor/mcp.json` → `mcpServers.<name>` | `{command:"exe", args:[...], env:{...}}` |
| Hermes | `config.yaml` → `mcp_servers.<name>` | YAML `command:` / `args:` / `env:` / `enabled: true` |
| agy | `agy mcp add` CLI | `agy mcp add --env K=V <name> <cmd> <args...>` |

### Remote HTTP

| Client | Shape |
|---|---|
| OpenCode | `{type:"remote", url:"https://…", oauth:false, headers:{Authorization:"Bearer {env:TOKEN}"}}` |
| Command Code | `{transport:"http", url:"https://…", headers:{...}}` |
| Gemini | `{httpUrl:"https://…", type:"http", headers:{...}}` |
| Antigravity IDE | `{serverUrl:"https://…", type:"http", headers:{...}}` |
| Hermes | `url: https://…` + `headers:` block |
| agy | `agy mcp add --header "Authorization: Bearer …" <name> <url>` |

### Writing rules

- JSON: read → mutate → `ConvertTo-Json -Depth 10` → write **without BOM** (`[IO.File]::WriteAllText($p,$json,(New-Object Text.UTF8Encoding($false)))`). A BOM breaks OpenCode, Codex and Docker's parser.
- YAML (Hermes): insert under `mcp_servers:` preserving indentation. Validate with a parser before saving.
- Always `Copy-Item $file "$file.bak-<topic>-$(Get-Date -Format yyyyMMddHHmmss)"` first.
- Idempotency: if `mcpServers.<name>` already exists, compare and skip, do not duplicate.
- **Secrets**: prefer `{env:NAME}` substitution where the client supports it (OpenCode). Where a client has no substitution, write the literal into the user-scope config only, and confirm the file ACL grants nothing beyond `SYSTEM`, `Administrators`, the user. Never commit these files to a repo.

## Phase 4 — CLI Tools and Applications

For anything outside MCP/skills:

1. Check whether it already exists (`Get-Command`, `Test-Path`) before installing.
2. Prefer the tool's own package manager in this order: `winget` → `uv tool install` → `npm i -g` → direct installer.
3. **Respect the user's install root.** If the machine keeps applications on a non-system drive, pass the installer's directory flag (for example `--location` or `--installation-dir`) rather than accepting `C:\Program Files`. Ask before installing into the system drive.
4. After install: run the tool's own `--version` and a smoke command. Record the version and install path.
5. If the tool needs a Windows feature (WSL, Hyper-V, a service), enable it, then verify the feature state — never assume the enable call worked.

## Phase 5 — Verify

Never report success from a file write. Run the client's own verification.

```powershell
# skills: every present client must resolve the skill
foreach ($c in $Fleet | Where-Object Present) {
  $p = Join-Path $c.Skills $SkillName
  $ok = Test-Path -LiteralPath (Join-Path $p 'SKILL.md')
  "{0,-16} {1}" -f $c.Name, ($(if($ok){'OK'}else{'MISSING'}))
}

# broken symlinks anywhere in the fleet
foreach ($c in $Fleet | Where-Object Present) {
  Get-ChildItem $c.Skills -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.LinkType -eq 'SymbolicLink' -and -not (Test-Path $_.Target) } |
    ForEach-Object { "BROKEN {0} -> {1}" -f $_.FullName, ($_.Target -join ',') }
}
```

MCP verification per client:

| Client | Command |
|---|---|
| OpenCode | `opencode mcp list` |
| Command Code | `commandcode mcp list` |
| Hermes | `hermes mcp test <name>` |
| agy | `agy mcp list` |
| Others | start the client and check its MCP panel; a headless check is not possible, say so instead of claiming success |

**Handshake test** for any stdio server when no client CLI exists — send `initialize` then `tools/list` over stdin and require a JSON-RPC response with a tool count:

```powershell
$probe = @'
const {spawn}=require('child_process');
const p=spawn(process.argv[2],process.argv.slice(3),{stdio:['pipe','pipe','pipe']});
let b='';
p.stdout.on('data',d=>{b+=d;for(const l of b.split('\n')){try{const m=JSON.parse(l);
if(m.id===1){p.stdin.write(JSON.stringify({jsonrpc:'2.0',method:'notifications/initialized',params:{}})+'\n');
p.stdin.write(JSON.stringify({jsonrpc:'2.0',id:2,method:'tools/list',params:{}})+'\n');}
if(m.id===2){console.log('TOOLS',m.result.tools.length);p.kill();process.exit(0);}}catch{}}});
p.stderr.on('data',d=>process.stderr.write(d));
p.on('exit',c=>{console.log('EXIT',c);process.exit(c||1)});
p.stdin.write(JSON.stringify({jsonrpc:'2.0',id:1,method:'initialize',params:{protocolVersion:'2025-06-18',capabilities:{},clientInfo:{name:'probe',version:'1'}}})+'\n');
setTimeout(()=>{console.log('TIMEOUT');p.kill();process.exit(1)},30000);
'@
$probe | Set-Content "$env:TEMP\mcp-probe.cjs" -Encoding UTF8
node "$env:TEMP\mcp-probe.cjs" <exe> <args...>
Remove-Item "$env:TEMP\mcp-probe.cjs"
```

A server that exits non-zero, times out, or lists zero tools is a failure. Report the actual stderr, never "should work".

### Config write self-test

Before touching a real client config, prove the write path against every client. This is non-destructive: each file is backed up, mutated with a dummy key, verified, and restored byte-for-byte.

```powershell
$TestName = 'aegis-selftest'
foreach ($t in $Targets) {           # $Targets from Phase 1, with a Kind per client
  Copy-Item $t.Path "$($t.Path).bak-selftest" -Force
  try {
    $j = (([IO.File]::ReadAllText($t.Path)) -replace '^\uFEFF','') | ConvertFrom-Json
    # add $TestName using the client's shape (see the transport table)
    [IO.File]::WriteAllText($t.Path, ($j | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
    $check = (([IO.File]::ReadAllText($t.Path)) -replace '^\uFEFF','') | ConvertFrom-Json
    $bytes = [IO.File]::ReadAllBytes($t.Path)
    if ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { throw 'BOM written' }
    # assert the key is present
  }
  finally { Copy-Item "$($t.Path).bak-selftest" $t.Path -Force; Remove-Item "$($t.Path).bak-selftest" -Force }
}
```

If any client fails this, fix the write path before installing anything real.


## Phase 6 — Failure Modes and Their Real Causes

Check these in order before inventing a fix.

| Symptom | Real cause | Fix |
|---|---|---|
| `Sistem belirtilen yolu bulamıyor` / path not found | hardcoded path from another machine or version | resolve the exe with `Get-Command` and rewrite the entry |
| `mcp connect failed` but the exe runs by hand | client injected a different env or cwd | run the probe with the client's exact env; compare |
| `protocol … not accepted` | client probes a newer MCP revision than the server speaks | set `protocol` to `2026-07-28` or `legacy` per the error text |
| `enabled: true` ignored | the client uses `disabled` only (OpenCode V2) | use `disabled: false`, drop `enabled` |
| YAML config rejected | BOM or tab indentation | rewrite without BOM, spaces only |
| JSON config rejected | BOM, trailing comma, or `ConvertTo-Json` depth truncation | `-Depth 10`, write without BOM |
| Skill present but not listed | directory name ≠ `name:` in frontmatter | make them identical |
| Skill listed but never triggers | `description` has no trigger words | rewrite the description as "Use when …" |
| Symlink created but unreadable | target deleted later | delete the dead link, re-link to the canonical copy |
| Port already in use (`10048`) | an orphaned service from an earlier run | identify the owner with `Get-NetTCPConnection -LocalPort <p>`, stop it, retry once |
| Skill works in one client, stale in another | a real directory copy shadowing the symlink — the copy wins, so edits never arrive | detect copies whose name matches a canonical skill (Phase 5), merge the richer side into canonical, replace the copy with a symlink |
| Skill silently disappears from the list after editing frontmatter | the rewrite left an orphan line under `name:` or a BOM before `---`; YAML then parses the prose as part of `name` | re-parse with a real YAML library, not a regex; require `data["name"] == directory` |
| Skill listed with a Chinese/foreign description | upstream repo ships a localized `description`, which also breaks trigger matching for other languages | keep the body as shipped, rewrite the `description` as an English "Use when …" block scalar |
| Edits to a skill do not reach other clients | the client holds a copy, not a link (symlink creation failed silently earlier) | convert every same-content copy to a symlink; only keep a copy when symlink privilege is truly unavailable |
| Cross-file references inside a skill point nowhere (`~/x/core/...`) | the referenced runtime bundle lives in one client's directory only | move it to one shared location and symlink it into every client that expects it |
| Two skills claim the same job | a locally written skill predates the canonical one | make the older one a deprecation stub that names the replacement; never delete the user's own skill without asking |

**Never fix a symptom twice.** If two attempts fail, stop and report the evidence (command, exit code, stderr) instead of trying a third variation.

### Auditor scope rule

A skills directory holds more than skills: category folders (Hermes), a skill's own subdirectories (`scripts/`, `references/`), and hidden state (`.hub`, `.locks`). Only count an entry as a skill when its `SKILL.md` exists. Counting bare directories produces thousands of false failures and hides the real ones.

## Phase 7 — Cleanup

After any install or removal:

1. Delete installer downloads and temporary probes.
2. Remove `<file>.bak-*` older than the last successful install, keeping the most recent per file.
3. Remove orphan symlinks whose target no longer exists.
4. If a client is no longer installed, its config directory stays untouched — never delete user data to "tidy up".
5. Report disk usage of what was installed.

## Reporting Format

Always answer in this shape, in the user's language:

```
Kurulan      : <client list> — <what> v<version>
Zaten var    : <what was already correct>
Onarılan     : <what was broken and how>
Atlanan      : <client> — <reason>
Doğrulama    : <exact command> → <result>
Kalan risk   : <anything not verifiable headlessly>
```

## Hard Rules

- No absolute paths in this skill or in what it writes; resolve at runtime.
- No secret written into a project or repo — user-scope config only.
- No client invented: install only where the directory already exists.
- No silent failure: every step either verifies or reports why it cannot.
- No duplicated skill bodies: canonical copy plus links.
- Ask before: uninstalling anything, changing a system-wide PATH, enabling a Windows feature that needs a reboot, or installing to the system drive.

## Phase 8 — Windows Ağ ve Atomik Kurulum Dersleri

Doğrulanmış Windows ağ ve atomik kurulum notları (GitHub bağlantısı dalgalıyken):

1. **Hız ölç, sonra yöntem seç.** `raw.githubusercontent.com` küçük dosyalarda ~40 KB/s, büyük ikililerde 3–4 KB/s'ye düşebilir. `gh-proxy.com` ve `ghfast.top` aynaları arşiv ve ham dosyada daha kararlı; jsDelivr büyük repolarda 403/boş dönebilir.
2. **Arşivi doğrula, körlemesine açma.** İndirme sonrası `tar -tf <zip>` ile bütünlüğü kontrol et. codeload arşivleri Range desteklemediği için yarım zip'i `-C -` ile sürdürmek çoğu zaman çalışmaz; sıfırdan indir.
3. **Meta klon + dosya bazlı indirme en güvenilir yol.** `git clone --depth 1 --filter=blob:none --no-checkout` (ağaç ~30 sn) → `git ls-tree -r --name-only HEAD` ile tam liste → seçilen dizinleri 8–10 thread ve 3–4 retry ile indir. Tek büyük pack fetch (`--refetch --no-filter`) kopabilir.
4. **Atomik kur.** Beceriyi önce `.staging-<ad>` dizinine kopyala, doğrula, sonra `os.replace` ile hedefe taşı. Doğrudan hedefe kopyalama yarıda kalırsa kanonik beceri SKILL.md'siz kalır ve istemci linkleri sarkık olur.
5. **Boş dosya geçerlidir.** `__init__.py` gibi 0 baytlık dosyalar "empty" diye hata sayılmamalı.
6. **Temizlik sonrası doğrula.** `%TEMP%` artıkları, `.staging-*`, kırık sembolik link ve eski `.bak-*` dosyaları için son tarama yap; yalnızca en güncel yapılandırma yedeğini tut.

---

