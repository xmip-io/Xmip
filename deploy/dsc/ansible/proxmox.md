# Proxmox VE guests from approved templates

Use the same cluster file as Hyper-V. Run PowerShell on a Linux or WSL
controller with Ansible. Keep the provider bindings in a separate site TOML
file. Supply that file on each invocation. Existing inline
`[environment.proxmox]` bindings remain supported when no site file is
supplied. An explicit site file replaces the whole inline binding.

```powershell
Deploy-XmipEnvironment -Path ./cluster.xmip -Technology ansible -Hypervisor proxmox -ProxmoxSite ./site.toml -WhatIf
```

This checks the plan against the selected host. The guests' own
configuration is said not checked, as testing it would first copy it there,
and a guest not reachable is said so. Remove `-WhatIf` to apply the plan. Use a separate
controller state for each deployment of a cluster. One deployment owns one
set of guest identities and addresses.

## Site file

The following example illustrates two machines. Supply an approved template
ID for each OS actually used and a unique stable VM ID for every machine,
including infrastructure and external test endpoints. Use local values.

```toml
[proxmox]
host = "pve-site"
network = "192.0.2.0/24"
bridge = "vmbr1"
uplink = "vmbr0"
snippets = "local"

[proxmox.templates]
AlmaLinux10 = 9000
WindowsServer2025 = 9001

[proxmox.vmids]
DC01 = 401
RX1 = 402
```

The site provides the routed subnet and active bridges. The controller
must reach the guests. The first usable address is reserved for the site
router and DNS when the cluster delegates those functions. Guests take
subsequent addresses in cluster order. A configured Windows gateway alone
gets the second adapter, on a distinct uplink with DHCP. Its internal
address is the default route for online machines. Other guests stay on
the internal bridge. A configured domain controller supplies DNS.
`snippets` names a storage of the host whose content includes snippets, and
is `local` where it is left out. Proxmox does not enable snippets there by
itself: add them under Datacenter, Storage, or with `pvesm set`, which takes
the whole list. A host without them is refused before any clone.
Omit the uplink for a cluster without a gateway. Keep the internal network
isolated at the site, including during first boot.

## Approved templates

- Use local QEMU templates on one host. Provide a growable scsi0 boot
  disk, a standard cloud-init drive on ide2 and only net0 on the internal
  bridge. Do not embed passwords or custom cloud-init overrides.
- Install PowerShell and DSC at the project's prerequisite versions on the
  templates. Linux needs cloud-init, Python, firewalld on and the deployment
  account with sudo; AlmaLinux's cloud image has no firewalld. Use minimal
  AlmaLinux for the reference environments.
- Use generalized Windows Server Core templates with Windows OS type,
  VirtIO networking and balloon drivers, Cloudbase-Init with ConfigDrive2,
  and Windows OpenSSH with PowerShell as its default shell. The template
  must apply the supplied SSH key to Administrator and set the requested
  hostname and IP configuration. It needs the QEMU guest agent, started with
  Windows and enabled on the template, and PowerShell on the machine's path.
- Trust the Proxmox SSH alias through a pinned key or the site's SSH CA.
  Limit the host login to the required pvesh, qm and pvesm access and the
  storage's snippets.
  Protect all guest management keys. Never clone a host's private SSH keys.
- For a domain, supply `xmip_recovery_password` and, for member joins,
  `xmip_join_user` and `xmip_join_password` through encrypted Ansible
  group variables for `xmip_hypervisor_host`. Configure Vault access on
  the controller. The join account must exist with permission to join
  machines when the controller comes online. Keep these values outside
  the cluster, site file, inventory and command line.

Fixed memory disables ballooning. For dynamic memory the shared planner
checks the startup value against the minimum and maximum. Proxmox receives
the maximum as memory and the minimum as its balloon target. The Hyper-V
startup allocation has no independent equivalent in this mapping. Size
the host for boot demand.

## Host keys

The deployment makes each guest's SSH host key before the guest and keeps it in
its state, whose `known_hosts` holds exactly those. Every login is checked
against it, and none trusts on first use.

- **Linux** is given its key at its first boot, by cloud-init. It lies in a
  snippet on the Proxmox host, readable by root alone, and on the guest's
  cloud-init drive. Once the guest has answered with it, both are removed.
- **Windows** is given its key through its QEMU guest agent, on standard input,
  as soon as the agent answers. It is never on a command line or on the host's
  storage.

A guest made before 2027-01-02 has a key of its own and is refused: remove it
and make it again.

## Execution and verification

Xmip checks the templates and VM IDs before cloning. It makes full clones,
grows smaller disks, configures the guests and waits for authenticated SSH.
An unchanged running guest retains its binding. A stopped clone with the
same ownership marker can resume. A conflicting ID, name, changed binding
or lock requires review. No VM is deleted or replaced. The marker records
ownership and does not attest to every later manual edit.

Ansible orchestrates domain setup, the gateway, DNS and proxies. It stages
the shared guest DSC documents for external test endpoints and nodes.
Only the controller signs slices. Each guest receives its own files and
the public authority certificate. Staging is removed after each attempt.

Run `python3 -B roles/xmip_machine/tests/test_proxmox.py` from this folder
and the PowerShell Proxmox tests for isolated coverage. A live site must
still verify cloning, boot, guest credentials, domain joins, ballooning,
network isolation and end-to-end traffic.
