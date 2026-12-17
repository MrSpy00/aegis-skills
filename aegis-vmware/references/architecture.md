# Architecture

## Component map

```
AI client
  │ stdio (JSON-RPC)
  ├── vmware MCP ──────────────┐
  │     ├─ REST (vm_*) ────────┤
  │     ├─ vmrun (vmrun_*) ────┤
  │     └─ vmcli (limited) ────┤
  │                            ▼
  │                     vmrest 127.0.0.1:8697
  │                            │
  └── vmware-provision MCP ────┤
        ├─ vmrun / vmcli ──────┤
        └─ REST ───────────────┘
                                 │
                                 ▼
                      VMware Workstation Pro
                                 │
                                 ▼
                         guest operating systems
```

## Two servers, one control plane

| Server | Source | Runtime | Strength |
|---|---|---|---|
| `vmware` | `omichelbraga/vmware-mcp` (modern rewrite of `ZacharyZcR/vmware-mcp`) | Python venv, stdio | Full REST + vmrun + vmcli surface, hardware/.vmx inspection, `vmware_health` |
| `vmware-provision` | `T-R-I-T-E-J/vmware-mcp` | Node, stdio | Create/provision/clone/fleet lifecycle, ISO library, guest bootstrap |

They overlap on power, snapshots, guest operations, and screenshots. That is
intentional: `vmware` is the general control surface; `vmware-provision` is the
lifecycle/provisioning surface with a strict `VM_ROOT` boundary. Route by task,
not by whichever tool appears first.

## vmrest

- Version 1.3.1+ ships with Workstation.
- Listens on `127.0.0.1:8697` by default; port is stored in `vmrest.cfg`.
- Basic auth is mandatory for TCP mode. Without `vmrest.cfg`, the process exits:
  `To listen on TCP port, Please use -C to update credential`.
- Config is per-user: `%USERPROFILE%\vmrest.cfg` (`port`, `username`, bcrypt
  `password`, `salt`). A service running as `LocalSystem` cannot see it.
- The REST inventory is per-user, not machine-wide.
- TLS is optional (`-c` / `-k`); the default loopback HTTP is acceptable only
  because it never leaves the host.

## Process model

- Every MCP client spawns its own stdio server process. Multiple clients can
  run concurrently; they share the single vmrest instance.
- vmrest is one process per logged-in user. Start it at logon with a scheduled
  task (recommended) or a user-scoped service wrapper such as NSSM.
- `vmware-provision` keeps a small registry under `VM_ROOT\.vmware-mcp` and
  guest credentials under `%APPDATA%\vmware-mcp\credentials.json`.

## Runtime resolution (no hardcoded paths)

VMware install directory, in order:

1. `VMWARE_INSTALL_DIR` (must contain `vmrun.exe`).
2. Registry `HKLM\SOFTWARE\VMware, Inc.\VMware Workstation\InstallPath`.
3. Registry `HKLM\SOFTWARE\WOW6432Node\VMware, Inc.\VMware Workstation\InstallPath`.
4. `%ProgramFiles%\VMware\VMware Workstation`.
5. `%ProgramFiles(x86)%\VMware\VMware Workstation`.
6. `Get-Command vmrun.exe` → parent directory.

MCP root:

1. `AEGIS_MCP_ROOT`.
2. `%USERPROFILE%\.mcp-servers`.

Skill root: `%USERPROFILE%\.agents\skills`.

vmrest config:

1. `VMWARE_VMREST_CFG`.
2. `%USERPROFILE%\vmrest.cfg`.

## Environment contract

| Variable | Used by | Meaning |
|---|---|---|
| `VMWARE_INSTALL_DIR` | both | Workstation install directory |
| `VMWARE_VMRUN_PATH` | `vmware` | Explicit `vmrun.exe` |
| `VMWARE_VMCLI_PATH` | `vmware` | Explicit `vmcli.exe` |
| `VMWARE_VMREST_PATH` | `vmware` | Explicit `vmrest.exe` |
| `VMWARE_HOST` / `VMWARE_PORT` / `VMWARE_SCHEME` | `vmware` | REST endpoint (default `127.0.0.1:8697`, `http`) |
| `VMWARE_USERNAME` / `VMWARE_PASSWORD` | `vmware` | vmrest Basic auth |
| `VMWARE_VM_ENCRYPTION_PASSWORD` | `vmware` | Default `-vp` for encrypted VMs |
| `VM_ROOT` | `vmware-provision` | VM allowlist boundary |
| `ISO_LIBRARY` | `vmware-provision` | Read-only install media |
| `EXTRA_VM_PATHS` | `vmware-provision` | `;`-separated paths outside `VM_ROOT` (read/write, never deletable) |
| `VMWARE_MCP_WORK_DIR` | `vmware-provision` | Scratch space |
| `VMWARE_MCP_CREDENTIALS` | `vmware-provision` | Guest credential registry file |

`VM_ROOT` and `ISO_LIBRARY` are per-machine decisions, not skill defaults. Set
them once with `scripts/set-paths.ps1`; it validates the storage, writes the
user-scope environment, and re-registers every JSON/TOML client. Client configs
carry explicit copies, so changing only the environment does not update them.

## Version compatibility

| Component | Requirement | Notes |
|---|---|---|
| Workstation | 17+ | Built/tested against 26.0.1; REST API 1.3.1 |
| Python | 3.10+ | 3.14 works; `mcp` must be `<2` for `FastMCP` |
| Node | 20+ | Provision server is ESM TypeScript |
| vmcli | bundled | Fine-grained hardware; not reliably headless on 26 |
| vmrest | bundled | TCP mode requires credentials |

## Failure domains

| Failure | Impact |
|---|---|
| VMware missing/moved | Both servers cannot resolve binaries |
| vmrest down | REST tools fail; vmrun/vmcli tools may still work |
| Wrong vmrest credentials | REST returns 401 |
| VMware Tools absent | Guest exec/file/IP tools fail |
| Guest credentials wrong | Guest operations fail |
| VM outside `VM_ROOT` | `vmware-provision` refuses write/delete |
| vmcli headless limitation | vmcli-backed tools return a clear error; use REST/vmrun |
