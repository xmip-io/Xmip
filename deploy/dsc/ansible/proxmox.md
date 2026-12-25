# Proxmox VE guests from approved templates

Use a Linux or WSL Ansible controller. The first implementation covers Linux
guests with fixed memory on one Proxmox VE host. Hyper-V and libvirt keep
their existing defaults. Microsoft DSC cannot create these Proxmox guests.
VMware provisioning is tracked separately in open problem 326.

## Site preparation

- Approve a local QEMU template for each image. Use the template ID from the
  site's trusted inventory. This mapping is an administrator's approval,
  not a cryptographic attestation. Restrict cloning permissions at the site.
- Prepare the boot disk on scsi0, a standard cloud-init drive on ide2 and
  net0 on the site's existing bridge. The image must accept a cloud-init SSH
  public key for the deployment account, grow the root filesystem and
  provision a unique SSH host key. Omit custom cloud-init overrides and
  passwords. Use the guest prerequisites of the existing Xmip Ansible roles.
- Configure a trusted SSH alias for the Proxmox host with permission to
  execute the required pvesh and qm commands. Pin its host key on the
  controller. Trust the guests' host certificates through the site's SSH CA
  or provision verified host keys before the first Ansible guest connection.
  Never copy a template's SSH host key into its clones.
- Reserve a routed subnet reachable by the controller. Xmip assigns guest
  addresses from the second usable address in configuration order. The
  first usable address supplies DNS unless a domain controller is declared.
  Only guests marked online receive the default route via that first
  address. The site supplies the router and enforces the network boundary.
  Do not declare a separate Xmip gateway machine.

## Cluster file

Merge the following example into the existing environment. Replace the
example SSH alias, subnet, image key, machine names and IDs with site values.
Keep the ordinary image and machine definitions. Every machine, including
external test endpoints, needs a unique VM ID in the target Proxmox cluster.

```toml
[environment]
network = "192.0.2.0/24"

[environment.proxmox]
host = "pve-site"

[environment.proxmox.templates]
AlmaLinux10 = 9000

[environment.proxmox.vmids]
RX1 = 401
TX1 = 402
```

Run `Deploy-XmipEnvironment -Path ./site.xmip -Technology ansible -Hypervisor proxmox -WhatIf`
to check the plan. Ansible checks against guests can only finish once those
guests exist. Remove `-WhatIf` to apply the plan. The role checks every
template and target before making full clones. It grows disks only, sets
resources and connection details, boots each guest and waits for verified
SSH. The existing guest roles then configure the environment.

Xmip records a binding fingerprint in the VM description. Repeating an
unchanged deployment leaves running machines alone. A stopped clone with
the same fingerprint can resume setup after interruption. A conflicting
name, ID, changed binding or locked VM requires operator review. No VM is
deleted, replaced or moved. The fingerprint is an ownership check, not an
inspection of every subsequent manual edit in Proxmox.

Run `python3 -B roles/xmip_machine/tests/test_proxmox.py` from this folder
for the isolated provider tests. A live site still needs to verify template
boot, network reachability, SSH trust and the guest roles.
