# Install, Repair, Update, Uninstall

All paths are resolved at runtime. Examples use `$McpRoot`, `$Vmware`, and
`$Node` placeholders; see `scripts/lib/common.ps1` for the exact resolvers.

## Preconditions

- VMware Workstation Pro 17+ installed (26.x tested).
- Python 3.10+ (`python` or `py -3`).
- Node 20+ and npm for the provisioning server.
- Git.
- Optional: `uv` for fast venv/install.
- A normal user account; no elevation required except where noted.

## Resolve paths

```powershell
. scripts/lib/common.ps1
$Vmware = Get-VmwareInstallDir
$McpRoot = Get-AegisMcpRoot
$Node = (Get-Command node).Source
$Python = (Get-Command python).Source
```

`Get-VmwareInstallDir` tries `VMWARE_INSTALL_DIR`, both registry views,
`%ProgramFiles%`, `%ProgramFiles(x86)%`, then `Get-Command vmrun`. It never assumes a
drive letter.

## Primary server (`vmware`)

```powershell
$Primary = Join-Path $McpRoot 'vmware-mcp'
if (-not (Test-Path $Primary)) {
  git clone --depth 1 https://github.com/omichelbraga/vmware-mcp.git $Primary
}
$Venv = Join-Path $Primary '.venv'
if (-not (Test-Path $Venv)) { & $Python -m venv $Venv }
$Py = Join-Path $Venv 'Scripts\python.exe'
& $Py -m pip install --upgrade pip
& $Py -m pip install -e $Primary
& $Py -m pip install "mcp<2"
```

Patch the dependency pin so a future editable install cannot pull mcp 2.x:

```powershell
$pp = Join-Path $Primary 'pyproject.toml'
$raw = [IO.File]::ReadAllText($pp)
$raw = $raw.Replace('"mcp>=1.2.0"', '"mcp>=1.2.0,<2"')
[IO.File]::WriteAllText($pp, $raw, (New-Object Text.UTF8Encoding($false)))
```

## Provisioning server (`vmware-provision`)

```powershell
$Prov = Join-Path $McpRoot 'vmware-provision'
if (-not (Test-Path $Prov)) {
  git clone --depth 1 https://github.com/T-R-I-T-E-J/vmware-mcp.git $Prov
}
Push-Location $Prov
npm install --no-audit --no-fund
npm run build
Pop-Location
if (-not (Test-Path (Join-Path $Prov 'dist\index.js'))) { throw 'Provision build failed' }
```

## vmrest credentials

Run in a real interactive console (not piped; the password prompt uses the
console):

```powershell
& (Join-Path $Vmware 'vmrest.exe') -C
```

- Username: letters, digits, `.`, `_`, `-`.
- Password: 8–12 chars, at least one lowercase, one digit, one special from
  the allowed set. Avoid `: @ / \` (Basic auth parsing).
- The config lands in `%USERPROFILE%\vmrest.cfg`; the password is bcrypt.
- Piping input or redirecting stdin fails by design. Use Windows Terminal,
  PowerShell, or a ConPTY helper.

## `.env` for the primary server

Create `$Primary\.env` (UTF-8 no BOM):

```
VMWARE_USERNAME=<vmrest-user>
VMWARE_PASSWORD=<vmrest-password>
VMWARE_INSTALL_DIR=<resolved-vmware-dir>
VMWARE_HOST=127.0.0.1
VMWARE_PORT=<port-from-vmrest.cfg>
VMWARE_SCHEME=http
```

- `.env` must be gitignored and user-scoped.
- Do not put guest passwords here; guest credentials are separate.
- If you change the vmrest password, update this file and restart the task.

## Register clients

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/register-clients.ps1 -WhatIf
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/register-clients.ps1
```

The script detects clients, backs up configs, writes the correct shape, skips
identical entries, and reports added/updated/present/skipped. Use `-PrimaryOnly`
to skip the provisioning server, `-IncludeCli` to let Hermes/agy CLIs register,
and `-KiloProvision` only if Kilo's env schema is verified.

## vmrest logon task

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/vmrest-task.ps1 -Action Install
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/vmrest-task.ps1 -Action Status
```

The task runs a hidden PowerShell launcher at logon as the current user, sets
the working directory to the user profile, and resolves the vmrest path at
runtime. It backs up an existing task XML before replacing it. If a task already
runs, `Install` updates the action; `Start` starts it. `Stop` asks before killing a\nstale process; add `-Force` to stop a leftover vmrest that still owns the port.

## Skill install

The canonical copy lives at `%USERPROFILE%\.agents\skills\aegis-vmware` (this
directory when the skill runs from its canonical home). Link it into every
detected client with the packaged script:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/link-skill.ps1
```

The script validates the frontmatter name, creates symlinks, falls back to a
copy when symlinks are unavailable, never overwrites a real client directory
unless `-ReplaceCopies` is explicit, and verifies that `SKILL.md` resolves in
every present client. `aegis-installer` owns the generic fleet mechanics; this
script supplies the VMware-specific payload.

## Verify

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/detect.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/health.ps1
opencode mcp list
commandcode mcp list
hermes mcp test vmware
agy mcp list
```

Expected: `vmware_health` reports `vmrest: ok` and `auth_configured: true`;
both handshakes return tool counts (primary ~136, provision ~77); every present
client resolves the skill.

## Update

```powershell
# primary
git -C $Primary pull
& $Py -m pip install -e $Primary
& $Py -m pip install "mcp<2"

# provision
git -C $Prov pull
Push-Location $Prov; npm install --no-audit --no-fund; npm run build; Pop-Location

# health
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/health.ps1
```

Read upstream diffs before updating. Keep `mcp<2`. Restart clients after an
update so they respawn the stdio servers.

## Rollback

- Client configs: restore `<file>.bak-<topic>-<timestamp>`.
- Primary: reinstall the previous commit and re-run `pip install -e .`.
- Provision: `git checkout <previous>` and rebuild.
- Task: `scripts/vmrest-task.ps1` backs up the previous XML; import it with
  `Register-ScheduledTask -Xml` if needed.
- Skill: restore the previous skill directory backup, then re-link.

## Uninstall

Ask the user first; never delete VM data.

1. Stop the vmrest task.
2. Remove the MCP entries from each client (or restore backups).
3. Remove the two server directories under `$McpRoot` if the user wants them
   gone. Keep `.env`/`vmrest.cfg` only if re-installing.
4. Remove the `aegis-vmware` symlinks/canonical copy.
5. Do **not** delete `VM_ROOT`, `ISO_LIBRARY`, or `%APPDATA%\vmware-mcp`
   unless the user explicitly asks; they contain VMs and credentials.
