# Offline deployment media

Air-gapped installation and updates are the primary workflow. Bring local
media to a controller with the Xmip estate tools and matching operator
module. Missing files stay missing until supplied. Only an explicit online
request on an authorized node can download software in this workflow.
[ADR-0045](../../doc/decision/ADR-0045-offline-is-the-default.md) separates
acquisition, review and activation.

## Drop software and distribute it inside the site

Put the files directly in a dedicated inbox. An ISO, a patch and a NuGet
package can arrive together. Keep keys, configuration and subfolders out.
Use a protected review directory and a separate distribution location.
In an installed cluster the administrator runs the following commands.

```powershell
Import-Module ./Xmip/Xmip.psd1
Receive-XmipSoftware -Path ./site.xmip -Drop ./inbox -Destination ./review
```

Screen the set using the site's normal procedure. Local versions start as
`Unverified`. Check the publisher, version and compatibility. Retain the
approved SHA-256 of `media.toml` independently. Obtain `$approved` from that
record. A hash printed by intake alone does not grant approval.

```powershell
$release = @{
    Path = './site.xmip'
    Source = './review'
    ApprovedSha256 = $approved
    Destination = './internal/release'
}
Publish-XmipSoftware @release
Test-XmipDeploymentMedia -Path ./internal/release -ManifestSha256 $approved -Design ./site.xmip
```

Use a new folder on an access-controlled internal share mounted at the site
or copy to a receiving node's local directory. Verify again after transfer.
Publication checks the saved design and each file before exposing the new
directory. It neither installs software nor restarts nodes. Use the reviewed
folder with `-ArchiveDirectory` for tools or `-ImageFolder` for images, or
pass its `media.toml` to `-Supplies` for additional software.

## Optional acquisition on an authorized online node

Only when a site permits downloads, run the following command on the
computer named in the administrator's protected TOML policy. The selected
node must declare the online capability. Replace the illustrative values
with the actual node, computer, saved design digest and approved source.

```toml
[acquisition]
node = "intake"
computer = "<local computer name>"
design_sha256 = "<SHA-256 of site.xmip>"

[[artifacts]]
file = "library.1.0.nupkg"
version = "1.0"
url = "https://packages.example.invalid/library.1.0.nupkg"
sha256 = "<independently obtained SHA-256 of the package>"
max_bytes = 10485760
```

```powershell
Receive-XmipSoftware -Path ./site.xmip -Online -Node intake -Policy ./sources.toml -Destination ./review
```

Repeat `[[artifacts]]` for each file. If required, set `redirect_host` on
that artifact to permit one HTTPS redirect to that exact host. Use the
same screening, approval and internal distribution steps as for local media.

## Plan the transfer

Use one saved cluster file and select the intended models. The controller OS
determines the local programs. Prepare separate sets for Windows and Linux
controllers. A receiving computer can check the integrity of either set.

```powershell
Import-Module ./Xmip/Xmip.psd1
$plan = @{
    Path = './site.xmip'
    Model = @('Processes', 'Containers', 'ExistingMachines')
}
New-XmipDeploymentMedia @plan -PlanOnly | Format-Table State, Kind, Relative -Wrap
```

| Model | Software collected | Check separately |
| --- | --- | --- |
| Processes | System Test programs, local service and configured native libraries | Controller OS, system libraries and test tools |
| Containers | Local controller programs, cached image exported to a tar file, Linux programs and libraries | WSL containers or Podman, storage and image trust |
| VirtualMachines | Node packages, endpoint programs, native libraries and controller slicer, plus provider inputs below | Hypervisor, networking, licenses and capacity |
| ExistingMachines | Node packages, endpoint programs, libraries and slicer for existing guests or physical servers | OS, remote access, target prerequisites and accounts |

For Hyper-V or libvirt add `VirtualMachines` and supply `-ImageFolder` with
the installation images. Microsoft DSC also needs the PowerShell and DSC
archives from `prerequisite.toml`. To keep these separate from the ISOs,
pass `-ArchiveDirectory` to preparation or readiness. Each image and tool must
match its declared SHA-256. With Ansible the controller and guest tooling must be provisioned
separately. For Proxmox use a Linux controller, `-Technology ansible`,
`-Hypervisor proxmox` and the [site bindings](ansible/proxmox.md). The plan
checks template and guest IDs. Approved templates remain on the hypervisor.
The media do not contain a VM backup.

Review every blocked item. Place prebuilt programs, packages or native libraries
under `-Stock` using the relative paths in the plan. An exact stock match wins
over a local build. Missing or empty inputs block preparation. A directory with
one library cannot stand in for all the modules named in the design. When the
container image is absent, load a screened copy into the local engine first.

## Include site software

Use `-Supplies ./intake/software.toml` to include additional local archives
for database drivers, cache software, controller tooling or OS dependencies.
Place each regular file beside the inventory. Use one entry per file, with
the digest from your trusted source. Replace the example values before use.

```toml
[[artifacts]]
file = "database-driver.rpm"
version = "1.2.3"
origin = "Internal software catalogue, release 418"
sha256 = "<64 hexadecimal digits from the trusted catalogue>"
```

The site chooses these packages and their transitive dependencies. Include
only software cleared for this transfer. Never put passwords, tokens or
private addresses in origin labels. Keep identities, Party Secrets,
the design, site bindings and signed configuration slices separate.

## Prepare and screen

```powershell
$media = New-XmipDeploymentMedia @plan -Destination ./transfer
$media | Format-List
```

Choose a new folder. The command stages one file at a time, writes
`media.toml`, verifies the set and then publishes the folder. It refuses to
replace existing media. Shared artifacts are carried once. The inventory
records UTC preparation time, Xmip version, controller, selected models,
provider, design digest and each payload's length, source and digest.
The version describes the preparing estate. Review supplied builds for
compatibility and provenance separately.

Retain `ManifestSha256` through a trusted channel independent of the media.
Submit the folder to the organization's screening and approval process.
Record who approved which digest. If anything changes, repeat preparation
and review. Transfer the entire directory, including hidden directories
such as `.local-work`. Use a filesystem that supports the largest ISO.

## Verify at the receiving site

```powershell
Import-Module ./Xmip/Xmip.psd1
$trusted = Read-Host 'Manifest SHA-256 from the independent approval record'
Test-XmipDeploymentMedia -Path ./transfer -ManifestSha256 $trusted -Design ./site.xmip
```

A mismatch throws. The optional design check compares exact file bytes,
including line endings. Verification detects changed, missing, unexpected
and linked payloads. Byte integrity alone says nothing about authorization,
malware, file permissions or compatibility.

After approval, use the site's controlled staging procedure. Keep the
relative paths under the matching estate checkout, map `target` to its
configured build folder, use `images` as the image folder and load
`container/image.tar` into the intended engine. Check executable permissions
after crossing filesystems. Supply approved site archives through the site's
offline installers. Run the [readiness report](README.md#deployment-readiness)
again before deployment. Ensure the site blocks external downloads during
installation. Configuration publication remains a separate operation.

## Activate Xmip packages on running nodes

The **Deployment Node** is the computer an Administrator uses to start the
rollout. It can be an existing computer. No additional cluster role is
required. Plan a maintenance window. The cluster file decides the order,
whichever order the nodes are named in: witnesses first, then Storage nodes,
then the rest, one at a time.
A node restart interrupts its service. A single store or a synchronous
replica requirement can pause writes. Do not run DSC concurrently.

Use the same approved software folder on each target, available through
a protected internal mount or a previously verified local copy. Keep the
release immutable. Assign the Xmip Windows x64 ZIP, AlmaLinux x64 RPM
or Debian amd64 DEB that matches the installed service. The Debian path
uses local dpkg checks and compares all three installed program files
even when the version is unchanged. Leave ISOs, third-party packages and
database changes to their respective owners.

Each target needs the installed estate PowerShell module on its module
path, the matching operator module and guest DSC scripts, PowerShell on
the SSH path, the installed directory snapshot and an SSH identity with
both cluster Administrator and local installation rights. Configure host
aliases, credentials and trusted host keys on the Deployment Node. The
SSH command refuses unknown keys and interactive authentication.

Provision a private local directory writable only by trusted administrators
at `%ProgramData%\Xmip\rollout` or `/var/lib/xmip/rollout`. A rollout is
refused where anyone but administrators, the operating system and the
account that runs it can write to the folder or to `approval.toml`. On
Windows a new folder under ProgramData inherits rights other accounts have,
so set its own:

```powershell
icacls "$env:ProgramData\Xmip\rollout" /inheritance:r /grant:r `
    '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F'
```

Keep it outside the software share.
Put `approval.toml` there on each target. Supply the
real service account already in use and a site readiness budget in seconds.
The design digest is the SHA-256 of the saved cluster file used for the
running signed slice. The manifest digest comes from independent approval.

```toml
cluster = "<cluster name>"
node = "<configured node>"
computer = "<target computer name>"
account = "<existing service account>"
design = "<cluster file SHA-256>"
manifest = "<approved media.toml SHA-256>"
release = "<absolute path to the internal release folder on this target>"
package = "<approved Xmip node package filename>"
ready_seconds = 180
```

Provision the signed node slice and its public authority certificate with
the guest DSC steps. Keep the signing key on the Deployment Node. On
Windows, the service account and SYSTEM retain control of the start
number. Local Administrators also need read access to that number to
distinguish a new process from a stale readiness report. This permission
does not apply to private keys, the pin or the active configuration.

On the Deployment Node, map the selected node names to OpenSSH aliases,
and with them every Storage node and witness of the cluster file. Before one
of either is stopped, every other one must answer that it is ready. The
rollout is refused where one is not, or has no host in the map, and names it.
Use `-SshConfig` to select a dedicated trusted client configuration.
The target command is fixed. It receives the request through SSH input.
Use one existing protected lock directory per cluster, shared across
Deployment Nodes, on a filesystem that enforces exclusive locks.

```powershell
$rollout = @{
    Path = './site.xmip'
    ApprovedSha256 = $approved
    Node = @($firstNode, $secondNode)
    HostMap = @{ $firstNode = $firstAlias; $secondNode = $secondAlias }
    ControlDirectory = './control'
}
Invoke-XmipSoftwareRollout @rollout -WhatIf
Invoke-XmipSoftwareRollout @rollout
```

Where the administrator has enabled the PowerShell SSH subsystem, a
HostMap value can also be an existing PowerShell session over SSH. Use
a verified host key and the intended administrative identity. Each
session runs the same target checks with the installed Xmip module.
The alias option `-SshConfig` has no effect on existing sessions.
Close sessions you create when the maintenance window ends.

```powershell
$session = New-PSSession -HostName $firstAlias -Options @{ StrictHostKeyChecking = 'yes' }
try {
    $rollout.HostMap[$firstNode] = $session
    Invoke-XmipSoftwareRollout @rollout
}
finally { Remove-PSSession $session }
```

WhatIf checks the local selection without contacting targets. After
confirmation all targets check authorization, the package, running slice
and readiness. Each pulls a private copy and repeats the checks before
activation. An unchanged build stays running. After a change, the new
process must report ready before the next target may proceed.

On failure the Deployment Node raises a terminating error and records
an Audit error. Monitor that output or route Audit to the site's alerting
system. A failed installation may leave the affected service stopped.
No automatic rollback occurs. Investigate and repair that node, verify
readiness, then repeat the command. If the SSH connection was lost, check
the remote outcome before retrying.
