# Offline deployment media

Prepare software on a controller that already has the Xmip estate tools, the
matching operator module and local builds. An authorized acquisition machine
may supply those inputs. The preparation and verification commands make no
public requests, start no guests, load no images and grant no approval.
[ADR-0045](../../doc/decision/ADR-0045-offline-is-the-default.md) separates
acquisition, review and activation.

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
installation. These commands do not install dependencies, distribute updates,
publish configuration or certify a complete air-gapped installation.
