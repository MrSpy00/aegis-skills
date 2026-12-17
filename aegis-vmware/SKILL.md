---
name: aegis-vmware
description: Use when working with VMware Workstation Pro on Windows — detecting, installing, repairing, or verifying the MCP control plane; vmrest/vmrun/vmcli failures; listing, powering, snapshotting, cloning, or provisioning VMs; running guest commands or transferring files; or managing a Linux/Windows VM fleet.
version: 1.1.0
author: aegisCode
---

# Aegis VMware

Portable control plane for **VMware Workstation Pro** on Windows. It owns detection,
installation, health, repair, guest operations, unattended provisioning, and fleet
workflows. Nothing here assumes a fixed drive, user profile, or install path.

## The Two Servers

| Server | Role | Tool families |
|---|---|---|
| `vmware` | Day-to-day control | REST `vm_*`, `vmrun_*`, snapshots, guest files/processes, screenshots, NICs, shared folders, port forwarding, `vm_hardware`, `vm_vmx_raw`, `vmware_health` |
| `vmware-provision` | VM lifecycle | `create_vm`, `provision_vm`, `configure_vm`, `guest_*`, `clone_vm`, `fleet_*`, ISO library, OVF |

`vmrest` is the REST bridge. `vmrun` handles guest operations and snapshots. `vmcli`
handles fine-grained hardware but is **not reliably headless on Workstation 26**;
prefer REST + vmrun. `vmware-provision` is the exception: its `vmcli VM Create`
path is verified on 26.

## First Move

1. Run `scripts/detect.ps1` (read-only) to resolve VMware, vmrest, the MCP installs,
   and every client.
2. If MCP tools are already exposed, call `vmware_health`.
3. Read the actual paths from that output. **Never assume** `%ProgramFiles%`,
   a drive letter, or a username.
4. Confirm `VM_ROOT` and `ISO_LIBRARY`. On a new machine, set them once with
   `scripts/set-paths.ps1 -VmRoot <path> -IsoLibrary <path>`; it validates the
   storage, writes user-scope env, and re-registers clients.

If VMware is not found, the resolution order is: `VMWARE_INSTALL_DIR` → registry
`InstallPath` (both 32/64-bit views) → `%ProgramFiles%` / `%ProgramFiles(x86)%` →
`Get-Command vmrun`. The script implements exactly that order.

## Routing

| Goal | Use |
|---|---|
| Health / paths / vmrest status | `vmware_health` |
| List VMs, IP, NICs, shared folders, port forwards | `vm_list`, `vm_get`, `vm_ip_get`, `vm_nic_*`, `vm_folder_*`, `network_*` |
| Power, suspend, reset | `vmrun_start`, `vmrun_stop`, `vmrun_suspend`, `vmrun_reset` |
| Snapshot / revert | `vmrun_snapshot_*`, `snapshot_*` |
| Guest command / file / process / screenshot | `vmrun_run`, `vmrun_copy_*`, `vmrun_ps`, `vmrun_kill`, `vmrun_screenshot`, `guest_*` |
| Create / configure / delete a VM | `vmware-provision`: `create_vm`, `configure_vm`, `delete_vm` |
| Unattended Linux/Windows install | `vmware-provision`: `list_isos`, `provision_vm`, `get_provision_status`, `finalize_provision` |
| Clone / template / fleet | `vmware-provision`: `mark_template`, `clone_vm`, `fleet_*` |
| Hardware/config inspection | `vm_hardware`, `vm_vmx_raw`, `chipset_query`, `disk_query`, `ethernet_query` |

## Safety Contract

1. **Read-only tools run freely.** Everything listed as `*_list`, `*_get`,
   `*_query`, `vmware_health`, `vm_hardware`, `vm_vmx_raw`, `fleet_status`,
   `list_isos` is read-only.
2. **Confirm destructive actions first.** Show the exact tool call and wait:
   hard stop/reset, snapshot delete/revert, VM delete, disk create/extend,
   `delete_vm`, `delete_clone_tree`, `fleet_revert`, Tools install.
3. **Guest operations need VMware Tools.** Check `vmrun_tools_state` or
   `tools_query` before `vmrun_run` / `guest_*`. Guest credentials are separate
   from vmrest credentials.
4. **Never echo secrets.** Do not print `.env`, `vmrest.cfg`, guest passwords,
   or Basic-auth headers. Pass credentials only as tool parameters.
5. **Respect the provisioning boundary.** `vmware-provision` only touches
   `VM_ROOT` (plus `EXTRA_VM_PATHS` for read/write); `delete_vm` refuses anything
   outside `VM_ROOT`.
6. **Keep vmrest local.** Bind `127.0.0.1`, require Basic auth, never expose the
   port. A 401 without credentials is correct; a 200 is a security warning.

## Scripts

| Script | Use |
|---|---|
| `scripts/detect.ps1` | Read-only inventory: VMware, binaries, version, vmrest, MCP installs, clients, skill links. `-Json` for machines. |
| `scripts/health.ps1` | Read-only health gate: VMware, vmrest auth, both MCP handshakes, skill links. `-Clients` for CLI checks. Exit 1 on failure. |
| `scripts/register-clients.ps1` | Idempotent, backup-first MCP registration across detected clients. `-WhatIf` to preview; `-IncludeCli` for Hermes/agy; `-VmRoot`/`-IsoLibrary` override the environment. |
| `scripts/set-paths.ps1` | Validate and set `VM_ROOT`/`ISO_LIBRARY` (internal storage, not drive root/USB), write user-scope env, then re-register clients. |
| `scripts/link-skill.ps1` | Link this skill into every detected client. `-ReplaceCopies` only when a real client copy should be archived and replaced. |
| `scripts/vmrest-task.ps1` | Status/install/start/stop/remove the logon task for vmrest. `-Force` stops a stale vmrest process. No fixed paths. |

Run them through PowerShell, never by bare path. Prefer `pwsh` (PowerShell 7) for
symlink support; `powershell` (5.1) is fine for read-only checks and falls back to
copying when symlinks are unavailable:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/detect.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/health.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/register-clients.ps1 -WhatIf
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/link-skill.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/vmrest-task.ps1 -Action Status
```

## References

- `references/architecture.md` — components, data flow, runtime resolution, versions.
- `references/tools.md` — complete tool routing, read-only/destructive classes, caveats.
- `references/workflows.md` — power, snapshot, guest, create, unattended install, clone/fleet.
- `references/clients.md` — per-client config shapes, backups, verification, GUI caveats.
- `references/security.md` — vmrest auth, credential storage, ACL, supply chain, incident response.
- `references/troubleshooting.md` — symptom → cause → fix, diagnostic commands, exit codes.
- `references/install.md` — manual install/repair/update/uninstall without hardcoded paths.

## Relationship To Other Skills

- `vmware-workstation` is the short day-to-day safety contract. This skill owns the
  lifecycle: detection, install, repair, provisioning, diagnostics, and fleet work.
- `aegis-installer` owns generic fleet mechanics (clients, symlinks, backups). Reuse
  its verification rules; this skill supplies the VMware-specific payload.

## Common Mistakes

- Hardcoding `%ProgramFiles%` or a drive letter. Resolve from the registry or
  `VMWARE_INSTALL_DIR`.
- Assuming `vmcli` works headlessly on Workstation 26. Use REST/vmrun; use
  `vmware-provision` for VM creation.
- Forgetting VMware Tools before guest exec, then blaming the MCP server.
- Writing a plaintext password into a client config. Keep it in `.env` or the
  OS credential store; configs carry only non-secret env.
- Running vmrest as `LocalSystem`. It must run as the user who owns `vmrest.cfg`
  and the VM inventory.
- Using `delete_vm` outside `VM_ROOT`. The server refuses by design; do not
  circumvent it.
