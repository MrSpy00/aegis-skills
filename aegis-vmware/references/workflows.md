# Workflows

All paths below are resolved at runtime. `<vm>` is a VM name or `.vmx` path;
`<vm_id>` is a REST id or `.vmx` path. Never paste a fixed drive or user path.

## 1. Bootstrap and health

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/detect.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/health.ps1
```

Then call `vmware_health`. It returns the resolved install dir, binary
presence, vmrest reachability/auth, and VM count.

If `vmrest` is down:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/vmrest-task.ps1 -Action Start
```

## 1.1 Configure VM_ROOT and ISO_LIBRARY

Both are per-machine values. Set them once; never bake them into the skill:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/set-paths.ps1 `
  -VmRoot "<internal-ssd>\VirtualMachines" -IsoLibrary "<internal-ssd>\isos"
```

The script rejects drive roots, network shares, and removable media; creates the
directories; proves they are writable; writes user-scope `VM_ROOT` and
`ISO_LIBRARY`; then re-runs `register-clients.ps1`. Use `-Force` only for a
deliberate exception, and `-Scope Process` for a one-session test.

Client configs hold explicit copies of these values. After changing them, re-run
the registration and restart the client. CLI-managed clients (Hermes, agy) keep
their own entries; re-add `vmware-provision` there with the new env.

## 2. Inventory and power

```
vmrun_list                     # running VMs, no REST needed
vm_list                        # all VMs in the REST inventory
vm_get {vm_id}                 # CPU/memory
vm_power_get {vm_id}
vmrun_start {vm_id}
vmrun_suspend {vm_id}
vmrun_pause {vm_id} / vmrun_unpause {vm_id}
vmrun_stop {vm_id}             # graceful
vmrun_stop {vm_id} hard:true   # destructive: confirm
vmrun_reset {vm_id}            # destructive: confirm
```

## 3. Snapshots

```
vmrun_snapshot_take {vm_id} "before-change"
vmrun_snapshot_list {vm_id}
vmrun_snapshot_revert {vm_id} "before-change"   # confirm
vmrun_snapshot_delete {vm_id} "before-change"   # confirm
```

Snapshot policy: take a named snapshot before driver/tool upgrades, network
changes, disk changes, or a risky guest operation. Revert and delete are
destructive; show the exact call and wait for approval.

## 4. Guest operations

Prerequisite: VMware Tools is running and the guest account is valid.

```
vmrun_tools_state {vm_id}
vmrun_guest_ip {vm_id}
vmrun_run {vm_id} program:"/bin/bash" args:"-c 'systemctl status nginx'"
vmrun_run {vm_id} program:"cmd.exe" args:"/c dir"
vmrun_copy_to {vm_id} <host-path> <guest-path>
vmrun_copy_from {vm_id} <guest-path> <host-path>
vmrun_ps {vm_id}
vmrun_kill {vm_id} <pid>
vmrun_screenshot {vm_id}
```

Linux guests: install `open-vm-tools` (and `open-vm-tools-desktop` for a GUI),
then reboot or start the service. Without Tools, guest exec/file/IP tools fail
even though the VM is running.

`vmware-provision` equivalent: `guest_run`, `guest_run_script`,
`guest_exec_capture`, `guest_copy_to`, `guest_copy_from`, `guest_read_file`,
`guest_write_file`, `guest_list_dir`, `guest_list_processes`, `guest_kill_process`.

## 5. Create and configure a VM

```
create_vm {
  name: "<name>",
  guestOsId: "ubuntu-64",       # use a vmcli-accepted id
  memoryMb: 4096,
  cpus: 2,
  diskGb: 40,
  diskAdapter: "nvme",
  firmware: "bios",
  network: "nat"
}
configure_vm { vm: "<name>", attachIso: "<iso-file>" }
start_vm { vm: "<name>" }
```

The VM is created under `VM_ROOT`, powered off. `create_vm` refuses unsafe
storage (drive root, USB) with a clear error. Put VMs under a normal user
profile directory or a supported internal path.

## 6. Unattended Linux install

1. Place the ISO in `ISO_LIBRARY`.
2. `list_isos` to confirm the exact filename.
3. Call `provision_vm`:

```
provision_vm {
  name: "<name>",
  installIso: "<iso-file>",
  guestOsId: "ubuntu-64",       # Debian/Kali use their accepted Linux id
  username: "<guest-user>",
  password: "<guest-password>",
  credentialRef: "<name>",
  diskGb: 40,
  memoryMb: 4096
}
```

4. Poll `get_provision_status { vm: "<name>" }` until `lifecycle` is `ready`.
5. If the server restarted mid-install, `finalize_provision { vm: "<name>" }`
   completes Tools verification, media ejection, snapshot, and ready state.
6. Then use `guest_*` tools.

Supported answer-file paths: Ubuntu cloud-init, Debian/Kali preseed, Windows
autounattend. The server builds a seed ISO or serves the preseed over HTTP.
If a Linux install stops at “Configure the package manager”, suspect DNS/NAT;
the generated preseed appends public resolvers, but the host must resolve names.

## 6.1 CachyOS 2026.11+ TUI install

`provision_vm` does not speak CachyOS. The desktop ISO ships its own net
installer (`cachyos-installer`, New-Cli-Installer) that accepts a JSON config
with `headless_mode: true`. Drive it through the VM keyboard; do not invent a
preseed path.

1. `create_vm` with EFI, NVMe, NAT and the target size. Attach the ISO, put CD
   first in `bios.bootorder`, and keep Secure Boot off for the test VM.
2. Boot the live ISO to a TTY: at GRUB press `e`, append
   `systemd.unit=multi-user.target` to the kernel line, Ctrl+X. This avoids the
   live image's X11/Wayland login loop.
3. Log in as `liveuser` (empty password; `sudo` is passwordless on the live
   image) and confirm the target device with `lsblk`.
4. Deliver `settings.json` without leaving secrets on shared storage: serve it
   from the host on the VMnet8 gateway and `curl` it inside the guest, or build
   a seed ISO. Never paste passwords into a shell history or chat.
5. Run `sudo cachyos-installer --config /root/settings.json`. With
   `headless_mode: true` it installs unattended. `hostcache: true` (the default)
   reuses the live ISO package cache, which matters on a slow link.
6. After it exits, reboot, detach the ISO, restore `bios.bootorder` to
   `hdd,cdrom`, install `open-vm-tools`, and snapshot the verified system.

Minimal headless config (device names must match `lsblk`):

```json
{
  "install_type": "simple",
  "headless_mode": true,
  "device": "/dev/nvme0n1",
  "fs_name": "btrfs",
  "subvolumes": "default",
  "partitions": [
    { "name": "/dev/nvme0n1p1", "mountpoint": "/boot", "size": "4G", "fs_name": "vfat", "type": "boot" },
    { "name": "/dev/nvme0n1p2", "mountpoint": "/", "size": "100%", "type": "root" }
  ],
  "hostname": "cachyos-vm",
  "locale": "en_US.UTF-8",
  "xkbmap": "us",
  "timezone": "Europe/Istanbul",
  "user_name": "<user>",
  "user_pass": "<password>",
  "user_shell": "/bin/bash",
  "root_pass": "<password>",
  "kernel": "linux-cachyos",
  "desktop": "kde",
  "bootloader": "systemd-boot",
  "autologin": false,
  "chwd": true,
  "hostcache": true
}
```

Caveats:

- It is a **net installer**. Without the host cache it downloads the desktop.
- `luks_passphrase` enables LUKS2; unattended boot then needs a console
  passphrase or TPM enrollment. Do not enable it silently.
- Version-specific: verified against the 2026-11 ISO documentation. On an older
  ISO, fall back to the Calamares GUI.
- A zero exit is not proof. Verify `lsblk -f`, `efibootmgr`, the installer log,
  and an actual reboot into the installed system before calling it ready.
- `chwd` may not apply the VMware profile automatically. After first boot
  install `open-vm-tools xf86-input-vmmouse vulkan-swrast lib32-vulkan-swrast`
  if missing, then enable `vmtoolsd` and `vmware-vmblock-fuse`.
- `plasma-login-manager` (`plasmalogin`) autologin needs both lines:
  `[Autologin]`, `User=<user>`, `Session=plasma` in `/etc/plasmalogin.conf`.
  The installer may write only `User=`, leaving autologin silently inactive.
- `cachyos-snapper-support` creates the snapper `root` config; clear
  `/var/cache/pacman/pkg` before the `clean` snapshot.

### 6.1.1 Slow or flaky WAN: host-side cache proxy

When the guest link is slow or drops TLS streams, keep package traffic on the
VMnet8 link and let the host fetch once:

1. Run a small HTTP server bound to the VMnet8 gateway (firewall only the VM
   subnet). Serve seed files, accept `PUT` uploads, and stream-proxy
   `/https://<upstream>/...` with a per-basename cache. Persist `.part` files,
   resume on disconnect, and fall back to alternate mirrors on 404.
2. Rewrite live and target mirrorlists to
   `Server = http://<gateway>:<port>/https://<real-mirror>/...` and remove every
   `XferCommand` from the live, target, and temporary installer `pacman.conf`.
   Pacman does not expand `%u` there and loops on 404.
3. Re-apply mirror rewrites after every installer step that calls
   `cachyos-rate-mirrors`; the live session resets mirrorlists on each start.
4. Use an idempotent `pacstrap` wrapper: rewrite mirrors, clear target sync DBs
   and locks, filter deferred desktop extras (e.g. `firefox`, `noto-fonts-cjk`)
   so base/desktop install does not block, and add a local repo only for
   live-only helper packages.
5. Validate every cached file before trusting it: zstd magic `28 B5 2F FD` and
   recorded size for packages (an HTML 404 body later fails with
   `signature is invalid`; purge the package and its `.sig`, then refetch).
6. After refreshing repo DBs, drop stale cached `*.db.sig` files. Arch ships no
   `core/extra/multilib.db.sig`; `SigLevel = Required DatabaseOptional`
   tolerates that. If a mirror lags (404), try another mirror or
   `archive.archlinux.org`; if only `.sig` is missing for a package that still
   exists in the repo DB, rebuild it from the `%PGPSIG%` entry in the DB
   tarball's `desc` file.
7. Before stopping the proxy, restore real HTTPS upstream mirrors in
   `/etc/pacman.d/{mirrorlist,cachyos*-mirrorlist}`, remove any live-only
   `[local-btrfs]` repo section and `/var/lib/pacman/sync/local-btrfs.db`, and
   prove `pacman -Sy` succeeds with the proxy stopped. Then delete the seed,
   cache, logs, and passwords together with the proxy.

## 7. Unattended Windows install

Same flow with a Windows ISO and `guestOsId` such as `windows9-64` or
`windows11-64`. The server creates an `autounattend.xml` seed ISO and answers
the installer. Use `credentialRef` rather than repeating the password.

## 8. Post-install Linux checklist

```
guest_run { vm, program: "/bin/bash", args: "-c 'id && uname -a'" }
```

- Install `open-vm-tools` from the distro repository.
- Create a non-root automation user; avoid root for guest operations.
- Enable SSH only if you need an interactive channel; the VMware MCP already
  provides command/file operations.
- Take a `clean` snapshot after Tools and the user are verified.
- Update the fresh system before hand-over: `sudo pacman -Syu`; reboot when
  pacman recommends it (core packages), then confirm `pacman -Qu` is empty.
- Verify graphics/drivers: `mesa`, `mesa-utils`, `vulkan-swrast`
  (+ `lib32-vulkan-swrast`), `xf86-input-vmmouse`, `open-vm-tools`. `glxinfo -B`
  should report `SVGA3D`/Mesa; `xf86-video-vmware` is unnecessary for Wayland.
- Record the guest credentials under `credentialRef`.

## 9. Clone and fleet

```
mark_template { vm: "<golden>" }
clone_vm { vm: "<golden>", count: 5, namePrefix: "lab", linked: true }
fleet_status { prefix: "lab" }
fleet_start { prefix: "lab" }
fleet_snapshot { prefix: "lab", name: "before-test" }
fleet_revert { prefix: "lab", name: "before-test" }   # confirm
delete_clone_tree { vm: "<golden>", confirm: true }   # confirm
```

Linked clones are fast and small; they depend on the parent. Do not boot a
marked template. `delete_clone_tree` and `fleet_revert` are destructive.

## 10. Hardware and network changes

```
vm_update { vm_id, cpus: 4, memory_mb: 8192 }   # powered off
vm_nic_list { vm_id }
vm_nic_create { vm_id, type: "nat" }
vm_nic_update { vm_id, index: 0, type: "bridged" }
vm_nic_delete { vm_id, index: 1 }               # confirm
vm_folder_create / vm_folder_delete             # confirm
network_portforward_set / delete                # confirm
```

Power off before CPU/memory/disk changes unless hot-add is explicitly enabled.
Take a snapshot first.

## 11. Encrypted VMs

`vmrest` cannot open encrypted VMs. Use `vm_hardware` / `vm_vmx_raw` to read the
plaintext `.vmx`. For power operations, pass `encryption_password` to the
`vmrun_*` tool (maps to `-vp`) or set `VMWARE_VM_ENCRYPTION_PASSWORD`.

## 12. Delete and cleanup

```
delete_vm { vm: "<name>", confirm: true }        # only inside VM_ROOT
vm_delete { vm_id }                              # REST inventory; confirm
vmrun_delete { vm_id }                           # vmrun delete; confirm
```

Before deleting: take a final snapshot if the data matters, list the exact
files, and confirm. `vmware-provision` refuses anything outside `VM_ROOT` even
if `EXTRA_VM_PATHS` allowed read/write.

## 13. Credential rotation

1. Change the password inside the guest first (`passwd <user>` as root, or
   `chpasswd` with a root-only temporary file).
2. Update the matching `credentialRef` in `credentials.json`. The server reads
   the file on every call, so no restart is needed; keep valid JSON, write
   without BOM, and restrict the ACL to the current Windows user.
3. Verify with `guest_exec_capture` for **each** ref (`id -un`). A file write is
   not proof; a failed auth is usually a guest/JSON mismatch.
4. Old snapshots keep the old password. Keep a DPAPI-encrypted backup of the
   old JSON if reverting matters, and take a fresh snapshot after rotation.
5. Prefer `credentialRef` over inline passwords. Never echo the secret into
   chat or logs; for bulk changes copy a mode-600 file as root, run `chpasswd`,
   then shred it.

## 14. High refresh rate in a Linux guest (KDE Wayland)

VMware SVGA normally exposes only ~60 Hz modes, even when the host panel runs at
120/144/300 Hz. The guest refresh rate is virtual; the host panel's rate is not
passed through. On KDE Plasma 6.6+ Wayland, add a custom mode and select it:

```bash
kscreen-doctor -o                                  # output name + mode IDs
kscreen-doctor output.Virtual-1.addCustomMode.2560.1600.300000.full
kscreen-doctor -o                                  # find the new mode ID
kscreen-doctor output.Virtual-1.mode.37
```

Custom modes may be session-scoped, so persist them with a user autostart
script that waits for KScreen, adds the mode if missing, and selects it by ID.
Verify after a reboot with `kscreen-doctor -o` and check `journalctl` for
`vmwgfx` warnings; if the session is unstable, fall back to 120 Hz or 60 Hz.
The mode is virtual: animations can be paced at 300 Hz inside the guest, but
real visible smoothness still depends on VMware's host rendering. In autostart
scripts, auto-detect the output name (`kscreen-doctor -o | awk '/Output:/ && /connected/ {print $3; exit}'`)
instead of hardcoding `Virtual-1`, so cloned VMs keep working.
