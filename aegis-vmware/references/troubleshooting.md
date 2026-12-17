# Troubleshooting

Use `scripts/detect.ps1` first. It resolves paths without assuming a drive or
username. Then `scripts/health.ps1` for handshakes and auth.

## VMware / binaries

| Symptom | Cause | Fix |
|---|---|---|
| “VMware Workstation not found” | Moved install, missing registry key | Set `VMWARE_INSTALL_DIR` to the directory containing `vmrun.exe`, or repair Workstation |
| `vmrun` works but `vmcli`/`vmrest` missing | Partial install/upgrade | Reinstall/repair Workstation; verify all three binaries exist |
| Wrong version reported | Stale `vmware.exe` metadata | Read the registry `ProductVersion`; run `vmware.exe -v` if supported |
| `vmrest` exits: “Please use -C” | No `vmrest.cfg` for this user | Run `vmrest.exe -C` in a real console |
| `vmrest` exits under a service | Service runs as `LocalSystem`, cannot see the user config | Run as the owning user (task/NSSM with that account) |
| Port 10048 / address in use | Orphaned vmrest from an earlier run | `Get-NetTCPConnection -LocalPort <port>`; stop the owner; retry once |
| `vmrest` “marked for deletion” | Services console/Event Viewer pins the service | Close those consoles; retry; reboot if needed |

## REST / auth

| Symptom | Cause | Fix |
|---|---|---|
| Connection refused | vmrest not running, wrong port | Start the task/process; read `port=` from `vmrest.cfg` |
| 401 with credentials | `.env` password ≠ `vmrest.cfg` hash | Re-run `vmrest -C`; update `.env`; restart |
| 401 without credentials | Correct behavior | Supply Basic auth; do not disable auth |
| 200 without credentials | Auth misconfigured | Stop vmrest; configure `-C`; never expose the port |
| `vm_list` works, `vm_ip_get` empty | Tools not running / no IP yet | Check `vmrun_tools_state`; wait for DHCP/Tools |
| REST cannot open encrypted VM | vmrest limitation | Use `vm_hardware`/`vm_vmx_raw`; use vmrun with `encryption_password` |

## MCP servers

| Symptom | Cause | Fix |
|---|---|---|
| Server exits on import: `No module named mcp.server.fastmcp` | `mcp` 2.x installed | `pip install "mcp<2"` in the server venv; keep the pin |
| `ModuleNotFoundError: vmware_mcp` | Editable install missing/wrong venv | Reinstall `pip install -e <repo>` with the venv Python |
| `node: ... dist/index.js` missing | Provision server not built | `npm install && npm run build` in the provision repo |
| Client says “failed to start” but command runs by hand | Different cwd/env in the client | Probe with the client's exact env; avoid relative paths |
| JSON config rejected | BOM, trailing comma, depth truncation | Rewrite UTF-8 no BOM; `ConvertTo-Json -Depth 100`; parse again |
| TOML config rejected | Unescaped Windows path | Use single-quoted literal strings in TOML |
| `enabled: true` ignored (OpenCode V2) | Version uses `disabled` only | Use the schema the installed version accepts; verify with `opencode mcp list` |
| Protocol version rejected | Client/server revision mismatch | Update the SDK/server; set the protocol the error names |
| Tool missing | Older server | Update the server; do not invent tool names |

## Guest operations

| Symptom | Cause | Fix |
|---|---|---|
| “Anonymous guest operations are not allowed” | VM not logged in / Tools not ready | Log in; install/start `open-vm-tools`; retry |
| Tools state `unknown`/`notRunning` | Tools absent or booting | Install Tools; wait for boot; `vmrun_tools_state` |
| Guest command fails with auth | Wrong guest user/password | Use the guest OS account, not vmrest credentials |
| File copy fails | Path/permissions in guest | Verify the guest path; use a writable directory |
| Screenshot fails before login | vmrun capture requires a logged-in guest | Use `capture_screen` (provision) or the VM console |
| `vmcli` command does nothing | Workstation 26 interactive-console limitation | Use REST/vmrun; `vmcli VM Create` is the verified exception |

## Provisioning

| Symptom | Cause | Fix |
|---|---|---|
| `list_isos` empty | ISO library empty/missing | Put ISOs in `ISO_LIBRARY`; create the directory |
| “Create VM failed” | `VM_ROOT` at a drive root or on USB | Use a directory under the user profile/internal disk |
| Install dies with `I/O error, dev sr0` | USB/external storage stalls | Move `VM_ROOT`/`ISO_LIBRARY` to internal storage |
| Linux installer: “architecture not supported by selected mirror” | DNS/NAT failure, not architecture | Check host DNS; the preseed appends public resolvers; verify NAT |
| `provision_vm` never reaches `ready` | Install still running / Tools missing | Poll status; inspect console; `finalize_provision` |
| Delete refused outside `VM_ROOT` | Safety boundary | Do not bypass; move the VM under `VM_ROOT` or use the GUI |
| Guest credentials rejected | Wrong account or Tools not ready | Use `credentialRef`; verify the guest user; check Tools |
| MCP still uses the old `VM_ROOT`/`ISO_LIBRARY` | Client config carries an explicit copy; a running server keeps its old env | Re-run `scripts/set-paths.ps1` (or `register-clients.ps1`), restart the client; `list_isos` must show the new library |
| `set-paths.ps1` refuses the directory | Drive root, USB/SD/MMC, or UNC share | Pick an internal NVMe/SATA directory; `-Force` only for a deliberate exception |
| CachyOS live ISO login loop | Live `liveuser` X11 session bug | Switch the session to Wayland, or boot with `systemd.unit=multi-user.target` for the CLI installer |
| `cachyos-installer: command not found` | Older ISO without the TUI installer | Use Calamares on that ISO, or download the current desktop ISO |
| `pacman` loops on 404 `/%u` | `XferCommand` leaves `%u` unexpanded | Remove `XferCommand` from live, target, and `/tmp` installer `pacman.conf` |
| Fresh package 404s on one mirror | CDN stale / mirror not synced yet | Try another mirror (`us.cachyos.org`, `mirror6.krfoss.org`, `archive.archlinux.org`); refresh DBs if the version vanished |
| `signature ... is invalid` while installing | Cached package is an HTML 404 body | Delete the cached package + `.sig`, verify zstd magic, refetch |
| `.db.sig` 404 on Arch repos | Arch no longer publishes DB signatures | Keep `Required DatabaseOptional`; the 404 is tolerated |
| Installed guest `pacman` breaks after cleanup | Mirrorlists still point at the stopped host proxy | Restore upstream mirrors, remove `[local-btrfs]` + `local-btrfs.db`, test `pacman -Sy` |
| `plasmalogin` ignores autologin | `/etc/plasmalogin.conf` has `User=` but no `Session=` | Add `Session=plasma` |
| `vmtoolsd` missing after CachyOS install | `chwd` skipped the VMware profile | Install `open-vm-tools xf86-input-vmmouse vulkan-swrast lib32-vulkan-swrast`; enable `vmtoolsd` + `vmware-vmblock-fuse` |

## Skills / clients

| Symptom | Cause | Fix |
|---|---|---|
| Skill not listed | Directory name ≠ frontmatter `name`, or no `SKILL.md` | Make them identical; validate YAML |
| Skill listed but never triggers | Description lacks trigger words | Rewrite description as “Use when …” with symptoms/tools |
| Edits don't reach a client | Client has a copy, not a symlink | Replace the copy with a symlink to the canonical skill |
| Broken symlink | Target deleted/moved | Remove the dead link; re-link to the canonical skill |
| GUI client doesn't see MCP | Loaded at startup | Restart the client; verify its config parses |

## Diagnostic commands

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/detect.ps1 -Json
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/health.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/health.ps1 -Clients

# vmrest
Get-Process vmrest
Get-NetTCPConnection -LocalPort <port>
# 401 = auth required; 200 without creds = misconfigured

# MCP handshake without a client
node scripts/lib/mcp-probe.cjs <command> <args...>
```

## Exit codes

- `detect.ps1`: `0` VMware found; `1` not found.
- `health.ps1`: `0` no failed checks; `1` at least one critical failure.
- `register-clients.ps1`: `0` success/no-op; `1` registration error.
- `vmrest-task.ps1`: `0` success; `1` failure.

Warnings (vmrest down, tool missing in an unused client) are reported but do
not necessarily fail the gate; follow the severity in the output.
