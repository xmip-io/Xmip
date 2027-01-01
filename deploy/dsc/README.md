# Xmip environments, from one file and one command

Processes, containers and virtual machines are first-class ways to run
the same cluster. Processes let you follow a flow on a single computer.
Containers isolate the nodes. Virtual machines let you test guest operating
systems, network boundaries and service accounts. Choose the model that
matches the conditions you want to exercise.

The primary path is air-gapped. [Drop software locally and verify deployment media](offline.md)
before moving software into the site. No deployment command needs to run during preparation.

## Deployment readiness

Run the report from the estate PowerShell module on the intended controller.
It reads one saved cluster file and works before any node is running.

```powershell
Import-Module ./Xmip/Xmip.psd1
$report = Get-XmipDeploymentReadiness -Path ./site.xmip
$report | Format-Table Model, Check, State, Detail -Wrap
$report | Where-Object State -NE Passed | Export-Csv ./readiness.csv
```

Read **Shared** alongside the model you intend to use. **Blocked** names
a gap to correct. **Unverified** needs evidence, such as a check on a
remote host. **Passed** covers only the named check. A missing VM switch
does not prevent a process run. An empty list of blockers alone cannot
certify a deployment. Keep exported reports private because they name
local paths, machines and network ranges.

| Model | Evidence available before deployment |
| --- | --- |
| Processes | Local System Test programs, service and configured native libraries |
| Containers | Local engine, configured image, Linux service, endpoints and native libraries |
| VirtualMachines | Controller tools, guest OS support, memory demand, packages, media and subnet |
| ExistingMachines | Package and access checks for existing physical or virtual hosts, including VMware |

Use the model name with `-Model` to narrow the report. On a Linux controller,
check Proxmox site bindings against the same cluster file with

```powershell
Get-XmipDeploymentReadiness -Path ./site.xmip -Model VirtualMachines `
    -Hypervisor proxmox -Technology ansible -ProxmoxSite ./bindings.toml
```

The local VM defaults are Hyper-V on Windows and libvirt on Linux. Use
`-ImageFolder` to check screened ISOs and archives against their SHA-256
values. Supply a matching operator module before validating the cluster
identity. The report never builds it, pulls images, issues certificates,
creates guests or contacts the remote hypervisor. Installed access is the
default. Use `-Mode Test` or `-Mode Development` only on isolated systems.

Memory is a snapshot. Dynamic startup demand can exceed available memory
even when the minimum fits. Logical disk sizes do not predict physical
allocation. Verify host capacity and template availability on remote
providers. Existing identity checks cover certificate dates and companion
file presence. Verify trust, service permissions and actual reachability
on the targets. Run Permission, Firewall & Proxy once those hosts exist.

## Deployment plan

`deploy/dsc` holds the templates that create Xmip environments, never a
lab: the machines an environment runs on and the Xmip node each machine
runs, Windows and AlmaLinux alike. One deployment orchestrator owns the run.
Hyper-V and Proxmox share the guest DSC documents for nodes and test
endpoints. Containers use the same workload order, bindings and signing
logic, with a headless process in each container. See ADR-0015, amendment
of 2026-12-25, for how the two technologies share guest configuration.

| Folder | Is |
| --- | --- |
| `msdsc/` | Microsoft Desired State Configuration (DSC) v3, the standalone `dsc`: `libvirt` and `hyperv` make the machines, `environment` what runs inside them, PowerShell 7 resources behind manifests |
| `ansible/` | ansible-core: the role `xmip_machine` makes the machines, `xmip_name` the names, `xmip_node` each node |
| `machine/` | what a machine is, for both: the network, pool and domain definitions, the kickstart, the Windows answer file and the answer medium, what the hypervisor gives its guest (its memory and chrony's clock), each step of a libvirt machine's installation and how the Windows machines' secret is read, plain PowerShell 7 that DSC's resources dot-source and Ansible's role asks through `machine.ps1`; and what runs on a Windows host or machine under Windows PowerShell, which both hand over whole: the key a Windows installation image's prompt is answered with, the uplink found (`HyperVUplink.ps1`) and the gateway machine made (`WindowsGateway.ps1`) |

Ansible can also provision [Proxmox VE guests](ansible/proxmox.md) from
approved cloud-init templates on a site-managed network. Use a Linux
controller and select `-Technology ansible -Hypervisor proxmox -ProxmoxSite ./site.toml`.

**A machine that exists is the first kind of target** (ADR-0078 clauses 3
and 6; ADR-0015, amendment 2026-12-09), [decided, not built](../../doc/architecture/estate-map.md#node-adding):
the VS Code extension names a physical machine, or one any hypervisor made,
VMware's among them, by its address and a login over the Secure Shell or
Windows Remote Management, and these templates install a node there, its
slice, the authority's certificate and its node certificate issued where
the cluster's authority is held, the operator's account, as every writer
does (open problem 455): today `Deploy-XmipEnvironment` keeps an authority
in the environment's private state. They remove a node the same way. Today
they reach only the machines they make (open problems 456 and 457).

## The environment table

Where a cluster runs on virtual machines is its cluster file's
`[environment]` table, and no other file says it (ADR-0015, amendment
2026-11-25; the owner, 2026-11-25: *I still don't get why there is a need
for two files?*). The Reference Environment, Xmip's one definition of an
environment, is the cluster file the System Tests and the Systems Tests
use, `test/core/system-test/configuration/Common Recommended Environment.xmip` (ADR-0028,
amendment 2026-11-26). It holds the owner's node plan of 2026-11-22: every
node of the file and every far end on a virtual machine of its own, OP1 on
the operator's machine, and the domain controller, the file storage and the
developers' machines beside them. A smaller plan is a smaller cluster file.
The plan is drawn, with its machines and the ways to run it — local
processes and the environments DSC creates (ADR-0015, amendment 2026-12-05) — in
[the Reference Environment deck](../../asset/brand/presentation/Xmip-reference-environment.pptx);
every node in it is optional, and Xmip runs on one node with all roles.

Slicing gives no node the table (ADR-0031, the second amendment of
2026-11-25), and the table names no cluster, no machine's address and no
absolute path: the environment is named for the cluster the file declares,
and the host's facts are the command's defaults (*The command*, below).

| Key | Is |
| --- | --- |
| `network` | optional, `"<prefix>/<length>"`: the machines' network. Left out, the command picks a free private /24 on the host and keeps it in the environment's state. The host takes the range's first address, then the machines in order: the `[environment.machines]` entries that run no node, no far end and no proxy, in the file's order, then the far ends, senders then receivers, then the proxies, in the order `proxies` lists them, then the nodes, in the file's order |
| `domain` | the machines' Domain Name System (DNS) domain, `xmip.test` where left out |
| `domain_controller` | optional: a Windows machine of the environment made the first domain controller of a new Active Directory forest of `domain` and the network's DNS server; every other Windows machine is joined to it, each restarted. AlmaLinux machines are not joined. Without one, the host answers the machines' names |
| `gateway` | optional: a Windows machine of the environment that is the network's way out in the host's place, network address translation (NAT) on it out of a second adapter on the host's uplink — on Hyper-V an external switch onto one of the host's adapters, on libvirt a bridge of the host's — behind the owner's firewall (*The way out*, below); it is given no gateway on the network. Refused: a name that is no Windows machine of the environment. Left out, the host's own NAT is the way out where any node is online or any proxy is listed, and the network is isolated otherwise: a network has one way out |
| `proxy` | optional: the file of proxy settings beside the cluster file, the stand-in for the settings the infrastructure gives each machine (ADR-0079; *Proxies*, below). No node is given it. Refused: `proxies` listed with no file named, and a file not there |
| `[environment.machine]` | every virtual machine's defaults, the keys below: `os`, `cpu`, `memory_gb`, `dynamic_memory` and `disk_gb`. Built in: `cpu` 2, `memory_gb` 2 and `disk_gb` 64; no `os` |
| `[environment.machines.<name>]` | the same keys. For a node, a far end or a proxy of that name: its machine, where it differs from the defaults. Any other name is a machine of its own that runs no node, no far end and no proxy, such as the domain controller, the file storage or a person's machine, and needs an `os`; it may say a `purpose`, which its description gives where it is neither the domain controller nor the gateway |
| `[environment.far_ends]` | `senders = [...]` and `receivers = [...]`: the far ends of the System Tests and the Systems Tests, each run on a virtual machine of its own as the service `xmip-<name>` (msdsc's `far-end.dsc.yaml`). Each Receive Location listens over the Hypertext Transfer Protocol (HTTP) on its own node, where the senders push to it, and each Send Port puts over the Secure Shell (SSH) File Transfer Protocol (SFTP) on the receiver of its turn, in the order `receivers` lists them (ADR-0028, amendment 2026-11-22), or, behind the firewall `[environment] firewall` names, on the one its node's opening names, the machines' firewalls holding each to its openings (ADR-0028, amendment 2026-12-08). `proxies = [...]`: the proxies the `proxy` file describes, each run on an AlmaLinux machine of its own (*Proxies*, below). A name is listed once, in one list, and never as a node |
| `[environment.images.<os>]` | an installation image an `os` names: `name`, the system in plain words, which each machine's description gives; `sha256`, by which the command finds the image in the image folder, never by a path; `family`, `Windows` or `Linux`; `edition`, a Windows image's `NAME` in its `sources\install.wim`; `secureBootTemplate`, `tpm` and `environment`, below |
| `os` | on a machine: the name of the image it is installed from |
| `cpu`, `disk_gb` | on a machine: its virtual processors, and its disk in GiB |
| `memory_gb`, `dynamic_memory` | on a machine: the memory it starts with and installs with, in GiB, static; and `{ minimum_gb, maximum_gb }`, in steps of 2 MiB, `minimum_gb <= memory_gb <= maximum_gb`: on Hyper-V the least and the most it is given as it uses it; on libvirt `maximum_gb` is the domain's memory, of which its virtio balloon starts with `memory_gb` and gives back up to the most as the machine runs short, the host given back every page it frees; libvirt has no least. Windows has no balloon driver of its own, so on libvirt a Windows machine's `dynamic_memory` is refused and its memory is static |
| `environment` | on a Linux image: the kickstart's environment group, `minimal-environment` where it names none; one with a desktop starts to its graphical target |
| `tpm` | on an image: `true` gives its machines a virtual Trusted Platform Module (TPM) 2.0, as Windows 11's Setup asks; on libvirt swtpm's, refused where the host has no `swtpm`. Left out, none. `secureBootTemplate` is Hyper-V's: libvirt's firmware enrolls both of Microsoft's certificate authorities |

**Derived, never written.** A machine is named `XMIP-<name>`: XMIP-RX1 for
the node RX1, XMIP-DC01 for the entry DC01. The network, the switch and the
pool are `Xmip-<cluster>`. A node's machine reaches past the network where
the node declares the Node capability `online` (ADR-0056, amendment
2026-11-24), and is installed with the way out as its gateway; so is a
proxy's machine, which installs its software from AlmaLinux's
repositories and is the way its nodes reach past it. A far end's
machine and a machine of its own do not, and are installed with no
gateway, reaching the network alone, the host on it included. Each
machine's description field, Hyper-V's Notes and libvirt's
`<description>`, states its role and its operating system in one line:
the role from what the cluster file declares — a node's roles, a far end's
side, a proxy's direction, the domain controller or the gateway, and for
any other machine of its own its `purpose` — and the system from its
image's `name`: *Receiving node RX1 · AlmaLinux 10*, *Sender far end
EXTTX1 · AlmaLinux 10*, *Forward proxy far end PRX1 · AlmaLinux 10*,
*Reverse proxy far end RPX1 · AlmaLinux 10*, *Domain controller and
gateway DC01 ·* and its image's name (the owner, 2026-11-25:
*When you set up virtual machines, there is a description field. I want it
to state Role and OS type*).

The YAML each tool reads is written from the table into the run folder,
`.local-work/deploy/<cluster>/`: DSC's `<step>.parameters.yaml` and
Ansible's `inventory.yml`. It is generated, never configuration
(CONTRIBUTING).

## The way out

Where the table names a `gateway`, that machine is the network's way out,
in the owner's plan the domain controller, XMIP-DC01 (ADR-0015, amendments
2026-11-24 and 2026-11-25; the owner, 2026-11-24: *the VM DSC can be a gateway
to internet for those machines that needs it*, *A good choice would be the
DC*). A domain controller on two networks is a known cause of DNS and
Active Directory trouble; the owner, told so: *The DC would be behind my
firewall*. So its second adapter, the uplink, is on his network behind his
firewall, addressed by its Dynamic Host Configuration Protocol (DHCP)
server, and the templates keep it out of the
domain, each by Microsoft's own setting, every one in
`machine/WindowsGateway.ps1`, which both technologies run on the machine:

- It registers no address in DNS, and both adapters ask the machine's own
  DNS server at the network's address, the one it listens on, where
  promoting it left them asking the loopback; a gateway machine that runs
  no DNS server has its uplink ask what its network's adapter asks:
  `Set-DnsClient -RegisterThisConnectionsAddress $false`
  ([Set-DnsClient](https://learn.microsoft.com/powershell/module/dnsclient/set-dnsclient))
  and `Set-DnsClientServerAddress`
  ([Set-DnsClientServerAddress](https://learn.microsoft.com/powershell/module/dnsclient/set-dnsclientserveraddress)).
- The DNS server listens on the network's address alone, and every record
  of the machine's name, of its zone's own name and of `gc` that holds an
  outside address is removed: `Set-DnsServerSetting` with
  `ListeningIPAddress`
  ([Set-DnsServerSetting](https://learn.microsoft.com/powershell/module/dnsserver/set-dnsserversetting)),
  the three steps of [Avoid registering unwanted NICs in DNS on a
  multihomed domain
  controller](https://learn.microsoft.com/troubleshoot/windows-server/networking/unwanted-nic-registered-dns-mulithomed-dc)
  (2026-02-12), and its *delete the existing unwanted Host A record*.
- No NetBIOS over TCP/IP on it:
  [SetTcpipNetbios](https://learn.microsoft.com/windows/win32/cimwin32prov/settcpipnetbios-method-in-class-win32-networkadapterconfiguration),
  2, of `Win32_NetworkAdapterConfiguration`.
- Nothing in through it: the uplink is a Public network
  ([Set-NetConnectionProfile](https://learn.microsoft.com/powershell/module/netconnection/set-netconnectionprofile)),
  and one inbound rule on its interface, whatever profile it is given,
  blocks everything arriving on it
  ([New-NetFirewallRule](https://learn.microsoft.com/powershell/module/netsecurity/new-netfirewallrule)
  `-InterfaceAlias`); *explicit block rules take precedence over any
  conflicting allow rules*
  ([Windows Firewall rules](https://learn.microsoft.com/windows/security/operating-system-security/network-security/windows-firewall/rules)).
  A rule on the interface, never the Public profile's: Windows Server 2025
  domain controllers have been reported to give their own network the
  Public profile after a restart, and a profile that let nothing in would
  then shut the domain out.
- NAT for the network's prefix: Routing and Remote Access, whose Routing
  role service Microsoft documents as a NAT router a Hyper-V virtual
  machine may run, installed by `Install-RemoteAccess -VpnType
  RoutingOnly` ([Remote
  Access](https://learn.microsoft.com/windows-server/remote/remote-access/remote-access),
  [Install-RemoteAccess](https://learn.microsoft.com/powershell/module/remoteaccess/install-remoteaccess),
  Windows Server 2025), its NAT the uplink in full and the network's
  adapter private, by `netsh routing ip nat`
  ([its reference](https://learn.microsoft.com/previous-versions/windows/it-pro/windows-server-2008-r2-and-2008/cc754535(v=ws.10)),
  no PowerShell command covering it), read back from its dump. WinNAT,
  `New-NetNat`, the host's own NAT, is not used there: Microsoft documents
  it for a host's internal switch, its virtual machines and containers, one
  per host ([Set up a NAT
  network](https://learn.microsoft.com/windows-server/virtualization/hyper-v/setup-nat-network)).

The machine of each node that declares the Node capability `online`, and
each proxy's, is given the gateway's address as its gateway, every other
none. The step runs after
the domain's controller, whose DNS server it settles, and before the names.
Not yet run on a machine (open problem 182): whether Netlogon registers the
uplink's address again in its hourly registration, which each later run
then finds and removes, and whether Routing and Remote Access's NAT passes
the replies the inbound rule lets through; the first Hyper-V run shows.

## Proxies

The owner, 2026-12-09: *Xmip may reach, but firewall and proxy settings
make the rules for reach of Xmip.* On machines a node reads its proxy
settings as it starts, from the environment of its service and from
WinHTTP's machine setting on Windows, as every other service on the machine
does (ADR-0079, clause 1). Where the cluster file's `[environment]` names a
`proxy` file, the environment runs the proxies that file describes, each
on an AlmaLinux machine of its own, and gives each node's machine the
settings the file writes for it (ADR-0079, clauses 5 and 7). The file
stands in for what the infrastructure sets, so it is not Xmip's
configuration: no node is given it, and the Firewall & Proxy Report reads the same
file (`xmip-core-proxy`). The Reference Environment's is
`test/core/system-test/configuration/Common Recommended Environment.proxy`;
its form:

```toml
[nodes.TX3]                       # each node's settings, the environment's names
https_proxy = "http://PRX1:3128"  # http_proxy, https_proxy, all_proxy, no_proxy

[[forward]]
name = "PRX1"                     # the host the settings name it by
refuses = ["EXTRX3"]              # the far ends it bars, none where left out

[[reverse]]
name = "RPX1"
in_front_of = ["RX1"]             # the nodes it stands in front of
tells = "proxy-protocol"          # or forwarded, or x-forwarded-for
```

`[environment.far_ends] proxies` lists the proxies the environment runs,
and each is described once, a forward proxy by the URLs naming it: an
`http://` URL, or one with no scheme, an HTTP CONNECT proxy, and a
`socks5://` one a SOCKS5 proxy, each on the URL's port. What each runs,
from AlmaLinux 10's own repositories and, for Dante, Extra Packages for
Enterprise Linux (EPEL) 10, whose repository the package `epel-release`
from AlmaLinux's `extras` brings (as of 2026-12-09:
[AppStream](https://repo.almalinux.org/almalinux/10/AppStream/x86_64/os/Packages/)
has Squid 6.10 and HAProxy 3.0.5, and
[EPEL 10](https://packages.fedoraproject.org/pkgs/dante/dante-server/) has
dante-server 1.4.4; neither HAProxy nor Dante builds for Windows, and
Squid's Windows build is a third party's, so a proxy's machine on Windows is
refused):

| Proxy | Runs | Listens on | Lets through |
| --- | --- | --- | --- |
| HTTP CONNECT | Squid, `squid`, `/etc/squid/squid.conf` | the URL's port | a CONNECT alone, from the environment's network to a far end's port, 22, 80, 443 or 7422; nothing cached; a name with no dot looked up in the environment's domain |
| SOCKS5 | Dante, `dante-server`'s `sockd`, `/etc/sockd.conf` | the URL's port | a CONNECT alone, from the environment's network to the same ports, out from its machine's address, no login |
| reverse | HAProxy, `haproxy`, `/etc/haproxy/haproxy.cfg` | 7480 to 7579 | each connection to the same port of a node it stands in front of |

A forward proxy denies each far end its `refuses` names by the far end's
name, by that name in the environment's domain and by its machine's
address, before it allows anything. A Receive Location listens on a port
of its own from 7480 (`xmip-service --slice --listen`), and which ports
are a node's is known only on the node's machine (`xmip-service
--listening`), so a reverse proxy listens on the hundred ports from 7480
and hands each connection to the same port of the node, its server lines
naming no port; where that node refuses it, the next one it stands in front
of takes it (`option redispatch`). It tells as `tells` says: the PROXY
protocol v2 over TCP (`send-proxy-v2`), or a `Forwarded` (`option
forwarded`) or `X-Forwarded-For` (`option forwardfor`) header over HTTP.
HAProxy ends no TLS here, so a header is written only to a Receive
Location over plain HTTP; the PROXY protocol is written before Xmip's own
handshake, and the node trusts it only from a proxy its `[[proxy.trusted]]`
names (ADR-0079, clause 4).

Each proxy's machine is given the way out, since it installs from the
repositories, its firewalld service `xmip-<proxy>` opening what it listens
on and nothing else (the one rule a node's opening is held by), and the
SELinux boolean its software needs to reach ports that are not its own:
`squid_connect_any` and `haproxy_connect_any`. Its service is enabled and
started, and restarted where its configuration changed.

A node's settings go to its machine by its family: on AlmaLinux a systemd
drop-in of its service, `/etc/systemd/system/xmip-<node>.service.d/proxy.conf`,
each setting in lower and upper case, removed where it is given none; on
Windows WinHTTP's machine setting, by `netsh winhttp set proxy`, each
setting as it says it: `all_proxy` as `host:port`, `https_proxy` as
`https=host:port`, `http_proxy` as `http=host:port`, a SOCKS5 proxy as
`socks=host:port`, and `no_proxy`'s entries as the bypass list, reset where
it is given none. Either is given before the node's package, so the node's
first start reads it, and a change restarts the node.

Refused in words before anything is made: `proxies` listed with no `proxy`
file, or a file not there; a proxy listed that the file does not describe,
or describes twice; a forward proxy no node's setting names, or names as
two kinds or ports; a setting naming a proxy `proxies` does not list, a
node the cluster file does not declare, a setting the environment has no
name for, a scheme other than `http://` and `socks5://`, text that is no
proxy's URL, and a URL with a login, the refusal never repeating it; a reverse proxy in front of
no node of the cluster, or telling in a way it does not know; and a proxy
named twice, as a far end or as a node, or on a machine that is not
AlmaLinux. A run in containers (`Start-XmipTest -Container`) runs no proxy:
each container runs one of Xmip's programs from the one image, and
ADR-0079, clause 7, proves the proxies in processes and on an
environment's machines.

## The command

```powershell
Deploy-XmipEnvironment -Path './test/core/system-test/configuration/Common Recommended Environment.xmip'
```

Supply a file or a folder with `-Path`. Omit it to search the current folder.
One environment loads automatically. With several, choose a number or enter
a file path. With none, enter a file path. Enter alone cancels. For unattended
deployment, give the exact file to avoid ambiguity. Preview with
`Deploy-XmipEnvironment -Path . -WhatIf`.

The environment is named for
the cluster that file declares: its `[service] cluster_name`, or, where it
declares none, its `[service] short_name`. On Windows the command
runs in an elevated Xmip PowerShell Console, and an unelevated run is
refused, naming one; it never starts one. Everything else is a default,
and what the command cannot choose is given once, as a parameter, and kept
in the environment's state, so a later run needs none of it (ADR-0015,
amendment 2026-11-25):

| Parameter | Is | Where left out |
| --- | --- | --- |
| `-Technology` | `msdsc` or `ansible`: the template set that makes all of it, never a mix | `msdsc`, or the technology the state holds |
| `-Hypervisor` | `hyperv` or `libvirt`, whose machines the technology makes | the host's kind: Hyper-V on Windows, KVM through libvirt on Linux; refused in words on macOS |
| `-ImageFolder` | the installation images, each found there by the SHA-256 its `[environment.images]` gives, and the archives Microsoft DSC brings to each machine, each found there by the name `prerequisite.toml` gives | the one the state keeps, else the account's Xmip folder's `images`: `%LOCALAPPDATA%\Xmip\images` on Windows, `xmip/images` under `$XDG_STATE_HOME` or `~/.local/state` elsewhere |
| `-DiskFolder` | where the machines' disks are, `Xmip-<cluster>` in it | the one the state keeps, else Hyper-V's virtual hard disk path, or `/var/lib/libvirt/images` |
| `-Uplink` | where `gateway` is named: the switch or bridge its second adapter is on | the one the state keeps, else the host's one external switch on Hyper-V, or its one bridge on Linux; refused where there is none or several, naming the switches found |
| `-WindowsHost` | for Ansible on Hyper-V: the Windows host as the controller reaches it over Windows Remote Management | the one the state keeps |
| `-Operator` | with `-Mode Development` or `Test` alone: each account given is an Operator of the cluster on every node, and `'*'` has the command make a certificate for this account's person, an Administrator of it (below). A certificate's subject, `CN=<person>`, is refused | the accounts the state keeps, which `'*'` clears. A host with a provisioned directory gives the nodes its own snapshot, and `-Operator` is refused there (ADR-0009, amendment 2026-12-26) |

What it takes with no parameter:

- the packages a node is installed from — the `.rpm` for Linux, the
  portable archive for Windows (the Windows Installer package once it is
  built) — the module
  libraries the cluster file names, built for each system and carried
  beside every node's configuration, the far ends' program,
  `xmip-system-test-external`, for each system, and the slicer, this
  machine's `xmip-service`, which slices and signs each node's
  configuration: all from the build under `.local-work/package/<version>/`,
  refused naming `Build-XmipService` where absent;
- the environment's authority, which signs every slice and issues every
  certificate, kept in the private state's `authority` folder and made
  there where none is, and `operator.xmip` beside it: the slice of the node
  the cluster file declares `[provision.operator]` for, signed by that
  authority, which signs the operator's request (`Write-XmipOperatorSlice`,
  the one the System Tests' authority is written with too);
- every certificate, made in the private state where none is
  (`Initialize-XmipDeployIdentity`): each node's and far end's in
  `identity/<name>`, issued by `New-XmipCertificate -Node`; and the
  operator's in `operator/`, `operator.pem`, `operator.key` and
  `anchors.pem`, for this account's person, `CN=<account name>`, with which
  `Start-XmipTest -VirtualMachine` asks the nodes;
- who holds which role on the nodes, in `membership/`
  (`Write-XmipDeployMembership`): `approved.toml`, the snapshot every node is
  given, and each family's `directory.toml`, where a node keeps it. It is valid
  365 days and renewed by a deployment in its last 60;
- the Windows machines' Administrator secret, generated once into the
  state, `Export-Clixml`, which encrypts it with Windows' Data Protection
  API for the account that deploys. Off Windows `Export-Clixml` keeps a
  password as plain text ([Microsoft's
  documentation](https://learn.microsoft.com/powershell/module/microsoft.powershell.utility/export-clixml)),
  so a file whose password is not encrypted is refused wherever it is read,
  and an encrypted one is read on Windows alone;
- the AlmaLinux machines' account, `xmip-admin`, which is given the
  environment's own SSH key;
- what Microsoft DSC brings to each machine, `pwsh` and `dsc` for each
  system — tarballs for Linux, zips for Windows — their archives' names and
  SHA-256 in `prerequisite.toml`, `[prerequisite.powershell.archive]` and
  `[prerequisite.dsc.archive]`, found by name under `-ImageFolder`.

Refused in words before anything is made: on a Linux host, every Windows
machine, naming ADR-0015's third amendment of 2026-11-22, by which Windows
machines are not made from a Linux host yet — a smaller plan is a smaller
cluster file; and `-Technology ansible` on Windows, naming the command to
run in the Windows Subsystem for Linux (WSL) guest, which carries
`-Hypervisor hyperv` and `-WindowsHost`.

It keeps the environment's private state: on Linux under
`xmip/deploy/<cluster>` of `$XDG_STATE_HOME` or `~/.local/state`, on
Windows in the run folder, `.local-work/deploy/<cluster>`, its access this
account's alone, since a file on a Windows drive mounted in WSL shows as
`0777` and OpenSSH refuses a private key others may read. The run takes the
folder's `run.lock` before it writes anything there, so a second run of the
environment, `-WhatIf` too, is refused while one runs: two never install
its machines or start its nodes at once, and a run's keys and
`known_hosts` never change under it. Then the state is made where it is
not:

- `technology`, which the first run that applies writes: an environment is
  made by one technology, never a mix, so a run of the other one is refused
  until the environment is removed (below). A libvirt machine's record in
  its domain names the technology too, and the other is refused there.
- The network the command picked, and every parameter given once.
- The environment's own SSH key, `ssh/id_ed25519`, which each AlmaLinux
  machine's account is given. It has no passphrase, so a run needs nobody
  at the keyboard; with sudo without a password on every AlmaLinux machine,
  whoever reads it is root on every node, so how the key is held waits on
  the owner (ADR-0015, amendment 2026-11-11).
- A host key for each AlmaLinux machine, which its kickstart gives it, on
  Proxmox VE for every machine, given it as it first starts
  (`ansible/proxmox.md`), and `known_hosts` holding exactly those, so every login is checked strictly
  and none trusts on first use.
- The authority, `operator.xmip`, the certificates and the Windows
  machines' secret, above.
- `deployed.toml`, which a run that applies writes: the cluster file's path
  and SHA-256, the technology, the hypervisor, and each node's, far end's
  and proxy's machine address, under `nodes`, `far_ends` and `proxies`; a
  run is told the nodes and the far ends, and a person reaches a proxy at
  its address. `Start-XmipTest -VirtualMachine` reads it, for
  the System Tests and the Systems Tests alike, the run's node list from it
  and its operator certificate from `operator/`, resolving no name, and
  refuses a cluster file that changed since (ADR-0028, amendment
  2026-11-25). Its third switch, `-Container`, deploys nothing here: the
  run makes a Linux container for each node and far end itself, from the
  file's `[environment.container]` image and the same build under
  `.local-work/package/<version>/`, and slices each node with
  `Set-EnvironmentSlice` (`msdsc/environment/EnvironmentSlice.ps1`) as a
  machine's slice is made (ADR-0028, the second amendment of 2026-11-25).
  It runs no proxy: each container runs one of Xmip's programs from the
  one image, where a proxy is the infrastructure's own software on a
  machine of its own, and ADR-0079, clause 7, proves the proxies in
  processes and on an environment's machines.

The keys are kept as long as the folder is: a person reaches a machine with
`ssh -i <state>/ssh/id_ed25519 -o UserKnownHostsFile=<state>/known_hosts
xmip-admin@<address>`, the address `deployed.toml` gives it, and a Windows
machine on Proxmox VE the same way as `Administrator`.

**msdsc** applies each document on its own, with the parameters it
declares: the network and the pool; each machine, one installation at a
time, applied again every thirty seconds until it answers from its disk;
the network's way out through its gateway machine, where the table names
one, `msdsc/environment/gateway.dsc.yaml`, after the domain's controller;
the names, where one of the machines is the network's DNS server; each far
end on its machine, senders then receivers,
`msdsc/environment/far-end.dsc.yaml`, its program placed and registered as
its service by its own `--install`; each proxy on its machine, in the
order `proxies` lists them, `msdsc/environment/proxy.dsc.yaml`, which
brings DSC to the machine and applies `proxy-software.dsc.yaml` there;
then each node on its machine in the order the file declares them —
`msdsc/environment/machine.dsc.yaml`, which slices and signs the node's
configuration here, brings DSC to the machine and applies `node.dsc.yaml`
there, the node's proxy settings given before its package — and last
every node started together, `started.dsc.yaml`: a node
takes no work until its cluster's Xmip Storage answers, and a Storage node
started alone holds its work until there is a primary (ADR-0056, amendment
2026-12-28), and each is started again every five seconds until all run or
three minutes are spent. On an AlmaLinux machine nothing needs to be there
but sshd: the `pwsh` and `dsc` tarballs are checked against their SHA-256,
copied over SSH and unpacked in `/var/tmp/xmip-environment/tools`, and
`dsc` runs from there with sudo; a Windows machine is brought the two zips
the same way, under `C:\ProgramData\Xmip\environment\tools`. That staging folder is the login's alone,
`0700`, one another account owns refused; what a node is given, its key
among it, is sent to its `files` for each run of the document and removed
once `dsc` has run.

**ansible** writes `inventory.yml` and runs `ansible/environment.yml`: the
machines, one installation at a time, the way out through the gateway
machine (the role `xmip_gateway`), the names, the proxies (the role
`xmip_proxy`), the nodes, one machine at a time, each given its proxy
settings, and last every node started together, as msdsc does; its role
for a far end's machine is not written. Each step of
a libvirt machine's installation is `machine/LibvirtInstallation.ps1`'s,
the code msdsc's machine resource runs, asked through `machine.ps1`. A node
machine's package is staged in Ansible's own folder,
`/var/tmp/xmip-ansible`, never msdsc's. Its controller is a Linux machine —
Ansible's control node does not run on Windows, and there the command is
refused, naming the WSL command to run instead, which carries the Windows
host's kind, `-Hypervisor hyperv`, and `-WindowsHost`. WSL is not what
Ansible supports for production; it is a test level 2 controller here.

One line is written per step, or per play: its estimated and actual times
of departure and its estimated time of arrival (ETD, ATD and ETA), then the
time elapsed, left and in all. Everything DSC or Ansible says goes to the run
folder's `run.log`. `-WhatIf` tests and changes nothing, on a host where
nothing is made yet too: msdsc's resources answer what is not there as
absent; Ansible runs `--check`, where every read runs, every step that
would change says so, a machine not made yet is answered unreached, and a
host that would change or is not reached is not in its desired state.

## Before the first run

On a Windows host, Hyper-V, DSC and your account in the Hyper-V
Administrators group, as `msdsc/hyperv/README.md` says; on a Linux host,
the WSL AlmaLinux guest included, KVM and libvirt as
`msdsc/libvirt/README.md` says. Then, neither elevated nor with sudo:

- PowerShell 7.7 and the Xmip module's prerequisites;
- for msdsc, Microsoft DSC on `PATH`, at least the release
  `prerequisite.toml`'s `[prerequisite.dsc]` names;
- for ansible, `prerequisite.toml`'s `[prerequisite.ansible]`, with its bin
  on `PATH`;
- the build the command takes what it ships from, under
  `.local-work/package/<version>/`: on Windows `Build-XmipService -Site
  personal-computer -CargoArgument '--release' -Package archive`, and on a
  Linux machine, with `nfpm`, the same with `-Package rpm`
  (`deploy/package/README.md`);
- in the image folder, every installation image the table's
  `[environment.images]` names, found by its SHA-256 whatever its file is
  called, and the `pwsh` and `dsc` archives `prerequisite.toml`'s
  `[prerequisite.powershell.archive]` and `[prerequisite.dsc.archive]`
  name, from their publishers, found by that name.

Nothing else is made by hand. No certificate: the command keeps the
environment's authority in its private state and issues every node's and
far end's certificate and your operator certificate where none is. No name is set up for the host — no rule or suffix that makes its
resolver ask the environment's DNS server: a run reads every node's and far
end's address from `deployed.toml`, and resolves no name. On Hyper-V the
Windows machines are reached through PowerShell Direct, which the Hyper-V
Administrators group allows.

The uplink stays yours to make, once, where the table names a `gateway`:
on Hyper-V an external switch onto the host's adapter on your network,
elevated, `New-VMSwitch -Name <uplink> -NetAdapterName <the host's
adapter> -AllowManagementOS $true`, the host keeping its own way out
through it; on libvirt a bridge of the host's holding that adapter, made
with the system's own network tools. Where the host has one, the command
finds it; where it has several, `-Uplink` names it once, never this folder.
A template refuses one that is not there or not external, and never makes,
changes or removes it: it takes a host adapter.

## The whole way, in order

At test level 1 a run's nodes are processes on one computer; at test level
2 the same cluster file runs on the machines this folder makes, every node
`xmip-service` and every far end its program, each on a virtual machine of
its own: `Start-XmipTest -VirtualMachine` (`-VM`), for the System Tests and
the Systems Tests alike (ADR-0028, amendments 2026-11-25). Each node's
slice places every Receive Location and Send Port of the file over the
environment's nodes by their roles: each Receive Location listens on its
node, where the far ends that send push to it, and each Send Port puts on
the far end that receives of its turn (ADR-0028, amendment 2026-11-22).
Where the cluster file names a firewall in `[environment] firewall`, a
file of its own beside it, each Location goes to the far end its node's
opening names instead, and each node machine's firewall holds every port
an opening names to its far ends' addresses, with an outbound rule for
each outbound opening on Windows: the openings `xmip-service --openings`
prints beside each node's slice (ADR-0028, amendment 2026-12-08: the
firewall's file is the one source for the enforcement on processes, the
machines' own rules and the Firewall & Proxy Report). On
its machine each node presents the certificate its environment gave it,
`tls/node.pem`, on its operate listener and to the Storage nodes, which
serve on port 7443 — the port a Storage node's `xmip-service --listening`
says, so the environment opens it.

Prefer remote administration through SSH, PowerShell or the Operations GUI.
For headless management, allow the **Xmip Operations Port** between nodes
and from the Operations hosts. Use the TCP port in the cluster's
`[operate] listen` on Windows and Linux alike (7401 in the supplied
environments). Keep it separate from application and Storage listeners.
Run the GUI remotely. SSH and PowerShell remoting use their own endpoints.
See [the operate listener](../../doc/architecture/deployment-model.md#the-operate-listener)
for local CLI access, caller authentication and remote connections.

With Microsoft DSC, in order. **E** marks a step that needs an elevated
Xmip PowerShell Console; every other step runs in an ordinary one.

1. **E** Hyper-V, DSC and your account in the Hyper-V Administrators group,
   then restart the computer (`msdsc/hyperv/README.md`, *Before the first
   run*).
2. The build the environment takes its packages, module libraries, far
   ends' programs and slicer from, under `.local-work/package/<version>/`
   (*Before the first run*, above).
3. The installation images and the archives Microsoft DSC brings to each
   machine, in the image folder (the same section).
4. **E** Once, where the cluster file names a `gateway`: the uplink (the
   same section).
5. **E** The machines, the far ends, the proxies and the nodes, in one
   command, one machine installed at a time, then each far end, each proxy
   and each node on its machine (*The command* and *Proxies*, above). The environment's authority, every
   node's and far end's certificate, your operator certificate, the Windows
   machines' Administrator secret and the AlmaLinux machines' keys are the
   command's own: it makes each in the environment's private state where
   none is. Each machine's description in Hyper-V Manager says its role and
   its operating system in one line, such as *Receiving node RX1 ·
   AlmaLinux 10*. On a Linux host the libvirt template does the same under
   KVM, with no step elevated, and refuses the Windows machines, naming
   ADR-0015's third amendment of 2026-11-22: a smaller plan is a smaller
   cluster file.
6. The run against the machines:

```powershell
Deploy-XmipEnvironment -Path './test/core/system-test/configuration/Common Recommended Environment.xmip'
Start-XmipTest -Suite Xmip.Test.System -VirtualMachine
Get-XmipTestStatus
Get-XmipTestResult -Test Carried
Get-XmipTestStatus | Start-XmipOperationWeb
```

`Xmip.Test.System` runs the Reference Environment in full on the
machines: the cluster file's every node, OP1 on the operator's machine
among them. Each round the far ends that send push a document to every
Receive Location listening on its node, a real receiving node takes it,
DS1 keeps it, a real sending node puts it on the far end that receives of
its turn, and each Receive Location's `delivery` says what arrived and how
long it took. The Web Browser tab at <https://127.0.0.1:5087> follows them
on the Monitor. The checks over the roll run with it: Coverage fails where
a node, Receive Location or Send Port of the file is left unexercised,
and the web operations tool, the Desktop operations app and the VS Code
extension are tried over it; `-Tester <person>` names the person the web
host lets act.

With Ansible, step 5 is the same command with `-Technology ansible`, run
from a Linux controller, the WSL guest, whose playbook makes the machines
and the nodes alike, its role for a far end's machine not yet written; on
Windows the command refuses it and names the command to run there
(`ansible/README.md`). The rest are the same.

**What has run.** The one-file way above has not yet run whole on a
machine. With Ansible it waits on how the Linux controller is given the
Windows machines' Administrator password, which a secret file cannot carry
off Windows. The Windows machines take the portable archive until the
Windows Installer package is built, which WiX 7 does only once its license
is accepted (`../package/README.md`). The AlmaLinux machines take the
`.rpm`, built on a Linux machine. A machine without its package runs no
node. The libvirt way on a Linux host ran from nothing in both
technologies from the environment file of that day (ADR-0015, amendment
2026-11-11).

## Starting again from nothing

An environment's machines, network and pool are removed with the
hypervisor's own commands, after listing them to see they are the
environment's: the machines are `XMIP-<name>`, the network, the switch and
the pool `Xmip-<cluster>`. A machine made by hand and kept, a pet, is never
among them, whatever its name: its Hyper-V notes or libvirt description
begin with `Pet:` and say what it is, and it is listed and left; a pet is
torn down only over a major issue and by mutual agreement. Only the
machines a template made are cattle, removed and made again at will (the
owner, 2026-11-27).

- **libvirt**, with `virsh`: `virsh vol-list Xmip-<cluster>`, then `virsh
  destroy` and `virsh undefine --nvram --remove-all-storage` for each
  machine, `virsh vol-delete --pool Xmip-<cluster>` for each volume left,
  the images' among them, `virsh pool-destroy`, `pool-delete` and
  `pool-undefine`, and `virsh net-destroy` and `net-undefine`.
- **Hyper-V**, in an elevated Xmip PowerShell Console: `Get-VM`, then
  `Stop-VM -TurnOff` and `Remove-VM` for each machine, its folder under the
  disk folder's `Xmip-<cluster>` removed, and the switch `Xmip-<cluster>`
  with `Remove-VMSwitch`, the host's address on it with it, and its NAT, if
  the host's NAT was the way out, with `Remove-NetNat`. The uplink is yours
  and is kept.

Then the run and state folders, the state's `technology`, `deployed.toml`,
the authority and every certificate with them, so either technology may
make the environment again, under an authority made anew, and
`Start-XmipTest -VirtualMachine` is refused until one has. The images are
kept.
