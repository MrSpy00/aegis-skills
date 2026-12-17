# Security

## Threat model

The control plane can power, delete, snapshot, and execute commands in VMs. Treat
it as a privileged local service. The main risks are credential leakage,
accidental destructive actions, and exposing the REST API beyond loopback.

## vmrest

- Bind: `127.0.0.1` only. Never expose port 8697 to a LAN or the internet.
- Auth: HTTP Basic. `vmrest.cfg` stores a bcrypt hash, not the plaintext.
- No auth = no TCP listener. If the API returns `200` without credentials, the
  service is misconfigured; stop it and configure `-C`.
- A correct unauthenticated request returns `401`; that is healthy.
- TLS is optional for loopback. If you enable it, supply `-c` / `-k` and update
  the client scheme/port; do not disable certificate validation.
- Config is per-user. A service under `LocalSystem` cannot read the user's
  `vmrest.cfg` or VM inventory. Run as the owning user.
- Use a scheduled task at logon (recommended) or NSSM with the user's Windows
  credentials. Never grant “Log on as a service” to a broad group.

## Credentials

| Secret | Location | Rule |
|---|---|---|
| vmrest username/password | `vmrest.cfg` (hash) + `.env` (plaintext) | `.env` is user-only and gitignored; never print |
| Guest OS password | MCP tool parameter or `credentials.json` | Separate from vmrest; scope to the guest user |
| VM encryption password | tool parameter or `VMWARE_VM_ENCRYPTION_PASSWORD` | Do not store in a repo |
| API tokens for other MCPs | client config | Out of scope; follow that client's policy |

- Write `.env` with UTF-8 no BOM; ACL should grant only `SYSTEM`,
  `Administrators`, and the owning user.
- Do not pass secrets on a command line where another user can read the process
  list. Prefer SecureString prompts or the MCP tool's parameter channel.
- Do not paste `.env`, `vmrest.cfg`, or guest passwords into chat, logs, or
  commit messages.
- Rotate vmrest credentials by re-running `vmrest -C` in a real console, updating
  `.env`, and restarting the task. Rotate guest credentials in the guest and in
  the credential store.

## Provisioning boundary

- `vmware-provision` resolves every VM path through `realpath` and requires it
  to be under `VM_ROOT`.
- `EXTRA_VM_PATHS` allows read/write outside `VM_ROOT` but **never** delete.
- `delete_vm` refuses anything outside `VM_ROOT`; do not work around it by
  moving files or editing the registry.
- Do not put `VM_ROOT` or `ISO_LIBRARY` on a USB drive or at a drive root.
  VMware's I/O and Windows ACLs make installs fail in confusing ways.

## Least privilege

- Run VMware and vmrest as the normal desktop user. Do not run the MCP server
  elevated.
- Use a non-root guest account for `guest_*`; sudo only for the specific command
  that needs it.
- Give the guest user only the permissions the automation needs.
- Keep Workstation and vmrest updated; review upstream changes before updating
  the MCP servers.

## Supply chain

- The two servers are third-party open source. Review the diff before updating
  to a new commit/tag.
- Pin `mcp<2` for the primary server: `mcp` 2.x renamed `FastMCP`, which breaks
  the server.
- Record the installed versions (`vmware_health`, `pip show mcp`, `node
  --version`, `git -C <repo> rev-parse HEAD`).
- Do not run install scripts from unknown forks. Use the documented repositories
  or a pinned commit.

## Audit checklist

```powershell
# 1. REST is local and authenticated
Get-NetTCPConnection -LocalPort 8697 | Select LocalAddress,State
# unauthenticated -> 401, authenticated -> 200

# 2. No plaintext secret in client configs
#    (search for VMWARE_PASSWORD; expect none)

# 3. .env is ignored and user-scoped
git -C <primary-repo> check-ignore .env

# 4. Task runs as the user, not LocalSystem
(Get-ScheduledTask -TaskName '<task>').Principal | Select UserId,LogonType

# 5. Skill links resolve
#    scripts/health.ps1 checks every client
```

## Incident response

1. Stop the vmrest task/process.
2. Rotate the vmrest password (`vmrest -C`), update `.env`, restart.
3. Rotate guest credentials; remove stale `credentialRef` entries.
4. Review VM snapshots and recent tasks for unauthorized changes.
5. If the host was exposed, check firewall rules and port 8697 listeners.
6. Re-run `scripts/health.ps1` and inspect the output before resuming automation.
