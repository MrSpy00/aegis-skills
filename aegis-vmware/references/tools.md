# Tool Routing

The server's `tools/list` is authoritative. Names below are the stable families;
use `vmware_health` and the tool schema for exact parameters.

## `vmware` (136 tools)

| Family | Examples | Use |
|---|---|---|
| REST | `vm_list`, `vm_get`, `vm_create`, `vm_delete`, `vm_update`, `vm_power_get`, `vm_power_set`, `vm_nic_*`, `vm_ip_get`, `vm_folder_*`, `network_*` | Inventory, power, NICs, shared folders, port forwarding |
| vmrun | `vmrun_list`, `vmrun_start`, `vmrun_stop`, `vmrun_reset`, `vmrun_suspend`, `vmrun_pause`, `vmrun_unpause`, `vmrun_snapshot_*`, `vmrun_run`, `vmrun_script`, `vmrun_copy_to`, `vmrun_copy_from`, `vmrun_ls`, `vmrun_ps`, `vmrun_kill`, `vmrun_screenshot`, `vmrun_keystrokes`, `vmrun_tools_*`, `vmrun_shared_*`, `vmrun_portforward_*`, `vmrun_guest_ip` | Guest operations, snapshots, devices, Tools |
| vmcli | `snapshot_*`, `guest_*`, `chipset_*`, `disk_*`, `ethernet_*`, `hgfs_*`, `serial_*`, `sata_*`, `nvme_*`, `power_*`, `config_*`, `mks_*`, `tools_*`, `template_*`, `vprobes_*` | Fine-grained hardware/config; see the Workstation 26 caveat |
| Local | `vm_hardware`, `vm_vmx_raw` | Read specs/config directly from `.vmx`, including encrypted VMs |
| Diagnostics | `vmware_health` | Install dir, binary presence, vmrest/auth, VM count |

## `vmware-provision` (77 tools)

| Family | Examples | Use |
|---|---|---|
| Discovery | `list_isos`, `list_vms`, `get_vm_info`, `fleet_status` | Inventory and ISO library |
| Lifecycle | `create_vm`, `configure_vm`, `delete_vm`, `register_vm` | Build/change/remove VMs |
| Provisioning | `provision_vm`, `get_provision_status`, `finalize_provision`, `preview_answer_file`, `get_boot_command` | Unattended OS installs |
| Guest | `guest_run`, `guest_run_script`, `guest_exec_capture`, `guest_copy_*`, `guest_read_file`, `guest_write_file`, `guest_list_dir`, `guest_list_processes`, `guest_kill_process`, `set_credential` | Guest control after Tools |
| Screen/input | `capture_screen`, `send_keys`, `send_key_sequence`, `type_in_guest`, `enable_console_input`, `set_guest_resolution` | Installer UI and headless console |
| Network | `get_guest_ip`, `set_network`, `list_host_networks`, `set_port_forward`, `list_port_forwards`, `add_shared_folder`, `remove_shared_folder`, `list_shared_folders` | Connectivity |
| Snapshots | `snapshot_create`, `snapshot_list`, `snapshot_revert`, `snapshot_delete` | Lifecycle snapshots |
| Cloning | `clone_vm`, `fleet_clone`, `mark_template`, `delete_clone_tree` | Golden images and labs |
| Fleet | `fleet_status`, `fleet_start`, `fleet_stop`, `fleet_run`, `fleet_snapshot`, `fleet_revert` | Bulk operations |

## Task routing

| Task | Preferred call |
|---|---|
| Is the control plane healthy? | `vmware_health` |
| List all VMs | `vm_list` (REST) or `list_vms` (provision registry + VM_ROOT) |
| List running VMs | `vmrun_list` |
| Get IP | `vm_ip_get` (REST, Tools) or `vmrun_guest_ip` |
| Power on/off | `vmrun_start` / `vmrun_stop`; REST alternative `vm_power_set` |
| Snapshot | `vmrun_snapshot_take` / `vmrun_snapshot_revert` |
| Guest command | `vmrun_run` or `guest_run` (check Tools first) |
| Copy file | `vmrun_copy_to` / `vmrun_copy_from` or `guest_copy_*` |
| Screenshot | `vmrun_screenshot` / `capture_screen` |
| Create a VM | `create_vm` (provision) |
| Install an OS unattended | `provision_vm` (provision) |
| Clone a lab | `clone_vm` / `fleet_clone` |
| Change CPU/RAM/NIC | `vm_update`, `vm_nic_*`, `configure_vm` |
| Encrypted VM specs | `vm_hardware`, `vm_vmx_raw` |

## Read-only vs destructive

**Read-only:** `vmware_health`, `vm_list`, `vm_get`, `vm_power_get`, `power_query`,
`vmrun_list`, `vmrun_snapshot_list`, `snapshot_list`, `vmrun_tools_state`,
`tools_query`, `vmrun_guest_ip`, `vm_ip_get`, `chipset_query`, `disk_query`,
`ethernet_query`, `mks_query`, `vmrun_screenshot`, `vm_nic_list`,
`vm_folder_list`, `network_list`, `vmrun_var_read`, `vm_hardware`, `vm_vmx_raw`,
`get_vm_info`, `list_vms`, `list_isos`, `fleet_status`.

**Destructive — confirm first:** `vmrun_stop` with `hard:true`, `vmrun_reset`,
`vmrun_snapshot_delete`, `vmrun_snapshot_revert`, `snapshot_delete`,
`snapshot_revert`, `vm_delete`, `vmrun_delete`, `vmrun_tools_install`,
`disk_create`, `disk_extend`, `delete_vm`, `delete_clone_tree`, `fleet_revert`.

## Parameter conventions

- `vmware` REST tools accept a REST VM id **or** an absolute `.vmx` path as
  `vm_id`/`id`. Encrypted VMs often require the path.
- `vmware-provision` tools accept a VM **name** (folder under `VM_ROOT`) or an
  absolute `.vmx` path.
- Guest credentials (`user`/`password`) are **guest OS** credentials. vmrest
  credentials are separate and come from `.env`.
- `encryption_password` maps to vmrun `-vp`; set
  `VMWARE_VM_ENCRYPTION_PASSWORD` to apply it by default.
- Destructive provision tools require `confirm: true`.

## Workstation 26 caveat

`vmcli.exe` in Workstation 26 expects an interactive console for some commands.
Most `vmcli`-backed `vmware` tools fail headlessly. Use REST (`vm_*`) and
`vmrun_*`. `vmcli VM Create` **does** work headlessly and is used by
`vmware-provision`; that path is verified on 26.0.1.

## Tool discovery

Do not invent tool names. Call `tools/list` (the MCP client does this
automatically) or use `vmware_health` to confirm the server is alive. If a tool
is missing, the installed server version is older than the skill expects; update
the server rather than guessing a name.
