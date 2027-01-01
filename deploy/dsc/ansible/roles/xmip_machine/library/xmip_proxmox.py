#!/usr/bin/python
"""Provision local Proxmox VE guests from explicitly selected cloud-init templates.

Each guest answers with the SSH host key the deployment made for it. Linux
takes it at its first boot, from cloud-init vendor data in a snippet on the
Proxmox host, which is removed with the copy on the guest's cloud-init drive
once the guest has answered. Windows, whose Cloudbase-Init takes none, is given
it through its QEMU guest agent, on standard input.
"""

import base64
import hashlib
import json
import os
import re
import socket
import tempfile
from pathlib import Path


def identity(cluster, machine, key):
    """Include the binding so a changed plan never silently adopts an old VM."""
    fields = [cluster, machine["name"], machine["proxmox"], machine["address"],
              machine["network"], machine["linuxAccount"], machine["cpu"],
              machine["memoryGB"], machine["diskGB"], key.strip()]
    if machine.get("dynamicMemory") or windows(machine):
        fields.extend([windows(machine), machine.get("dynamicMemory")])
    encoded = json.dumps(fields, sort_keys=True).encode()
    return "Xmip " + hashlib.sha256(encoded).hexdigest()


# The host key given on standard input made sshd's own, where it is not.
WINDOWS_KEY = """
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$key = [Console]::In.ReadToEnd().Trim() -replace "`r", ''
$path = Join-Path $env:ProgramData 'ssh/ssh_host_ed25519_key'
if ((Test-Path $path) -and ((Get-Content -Raw $path).Trim() -replace "`r", '') -ceq $key) {
    exit 0
}
$null = New-Item -ItemType Directory -Force (Split-Path $path)
Stop-Service sshd
if (Test-Path $path) { Remove-Item -Force $path }
$null = New-Item -ItemType File $path
$null = icacls $path /inheritance:r /grant '*S-1-5-18:F' '*S-1-5-32-544:F'
if ($LASTEXITCODE) { throw "icacls $LASTEXITCODE" }
[IO.File]::WriteAllText($path, "$key`n")
$public = & (Get-Command ssh-keygen).Source -y -f $path
if ($LASTEXITCODE) { throw "ssh-keygen $LASTEXITCODE" }
[IO.File]::WriteAllText("$path.pub", "$public`n")
Start-Service sshd
"""


def windows(machine):
    return machine.get("image", {}).get("family") == "Windows"


def memory(machine):
    startup = int(machine["memoryGB"]) * 1024
    bounds = machine.get("dynamicMemory")
    if not bounds:
        return startup, 0
    maximum, minimum = int(bounds["maximumMB"]), int(bounds["minimumMB"])
    if not 0 < minimum <= startup <= maximum:
        raise ValueError(f"{machine['name']}: invalid balloon memory range")
    return maximum, minimum


def check_template(machine, config):
    name = machine["name"]
    memory(machine)
    if windows(machine) != config.get("ostype", "").startswith("win"):
        raise ValueError(f"{name}: template OS does not match guest family")
    if any(re.fullmatch(r"net[1-9][0-9]*", key) for key in config):
        raise ValueError(f"{name}: template must have exactly one network adapter")
    bridge = machine["proxmox"].get("bridge")
    if bridge and "bridge=" + bridge not in config["net0"].split(","):
        raise ValueError(f"{name}: template is on the wrong bridge")
    uplink = machine["network"].get("uplink")
    if uplink and (not windows(machine) or not bridge or bridge == uplink
                   or not re.fullmatch(r"[a-zA-Z][a-zA-Z0-9_.-]{0,14}", uplink)):
        raise ValueError(f"{name}: invalid gateway uplink")


def disk_size(config):
    disk = config.get("scsi0", "")
    match = re.search(r"(?:^|,)size=(\d+)([MGT])(?:,|$)", disk)
    if not match:
        raise ValueError("The template needs a scsi0 boot disk of known size")
    return int(match[1]) * {"M": 1, "G": 1024, "T": 1048576}[match[2]]


def plan(cluster, machines, key, read, node):
    """Check all targets before changing any. Never adopt another cluster's VM."""
    inventory = read("/cluster/resources", "--type", "vm")
    by_id = {int(row["vmid"]): row for row in inventory}
    targets = set()
    names = set()
    actions = []
    bridges = {m["network"].get("uplink") for m in machines} - {None, ""}
    if bridges:
        ports = read(f"/nodes/{node}/network")
        active = {p["iface"] for p in ports if p.get("active") == 1
                  and p.get("type") in ("bridge", "OVSBridge")}
        if not bridges <= active:
            raise ValueError("The configured uplink bridge must exist and be active")
    for machine in machines:
        name = machine["name"]
        source = int(machine["proxmox"]["template"])
        vmid = int(machine["proxmox"]["vmid"])
        if vmid in targets or name in names or vmid == source:
            raise ValueError(f"{name}: duplicate or reserved VM ID")
        targets.add(vmid)
        names.add(name)
        template = by_id.get(source, {})
        if (template.get("node") != node or template.get("type") != "qemu"
                or template.get("template") != 1):
            raise ValueError(f"{name}: {source} is not a local QEMU template")
        if any(row.get("name") == name and int(row["vmid"]) != vmid for row in inventory):
            raise ValueError(f"{name}: name already belongs to another VM")
        path = f"/nodes/{node}/qemu"
        config = read(f"{path}/{source}/config")
        if ("cloudinit" not in config.get("ide2", "") or "net0" not in config
                or config.get("cicustom") or config.get("cipassword")):
            raise ValueError(f"{name}: require net0 and standard password-free cloud-init on ide2")
        check_template(machine, config)
        size = disk_size(config)
        if size > int(machine["diskGB"]) * 1024:
            raise ValueError(f"{name}: cannot shrink the template disk")
        marker = identity(cluster, machine, key)
        existing = by_id.get(vmid)
        if existing:
            if (existing.get("node") != node or existing.get("type") != "qemu"
                    or existing.get("name") != name or existing.get("template")):
                raise ValueError(f"{name}: VM ID {vmid} belongs to another resource")
            current = read(f"{path}/{vmid}/config")
            tag = current.get("description", "").strip()
            if tag not in (marker, marker + " pending") or current.get("lock"):
                raise ValueError(f"{name}: VM is locked, unmanaged or its binding changed")
            if existing["status"] == "running" and tag == marker:
                continue
            if existing["status"] != "stopped":
                raise ValueError(f"{name}: inspect the VM before continuing")
            size = disk_size(current)
            if size > int(machine["diskGB"]) * 1024:
                raise ValueError(f"{name}: cannot shrink the guest disk")
        actions.append((machine, marker, existing is None, size))
    return actions


def snippet(storage, machine):
    """The volume holding a Linux guest's host key until it has taken it."""
    return f"{storage}:snippets/xmip-{machine['proxmox']['vmid']}-host-key.yaml"


def check_snippets(storage, machines, read, node):
    """Say before any clone that a Linux guest's host key has nowhere to lie."""
    if all(windows(machine) for machine in machines):
        return
    held = read(f"/nodes/{node}/storage", "--content", "snippets")
    if not any(s["storage"] == storage and s.get("active") == 1 for s in held):
        raise ValueError(f"The storage {storage} holds no snippets: add snippets to its content, "
                         "or name one that does as proxmox.snippets")


def keep(path, host_key):
    """Write the host key as cloud-init vendor data, readable by root alone."""
    path.parent.mkdir(parents=True, exist_ok=True)
    path.unlink(missing_ok=True)
    data = {"ssh_keys": {"ed25519_private": host_key.strip() + "\n"}}
    descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(descriptor, "w", encoding="utf-8") as file:
        file.write("#cloud-config\n" + json.dumps(data) + "\n")


def give(machine, host_key, run):
    """Give a Windows guest its host key through its guest agent."""
    script = base64.b64encode(WINDOWS_KEY.encode("utf-16-le")).decode()
    answer = json.loads(run("qm", "guest", "exec", str(machine["proxmox"]["vmid"]),
                            "--pass-stdin", "1", "--timeout", "60", "--", "pwsh", "-NoProfile",
                            "-NonInteractive", "-EncodedCommand", script,
                            data=host_key.strip() + "\n"))
    if answer.get("exitcode") != 0:
        said = answer.get("err-data", "no answer in time").strip()
        raise ValueError(f"{machine['name']}: its host key was not taken: {said}")


def settle(machines, storage, read, run, node, change=True):
    """Remove each Linux guest's host key from the host and its cloud-init drive.

    Vendor data is no part of Proxmox's instance ID, so the guest does not
    configure itself anew for its going.
    """
    settled = []
    for machine in machines:
        volume = snippet(storage, machine)
        vmid = str(machine["proxmox"]["vmid"])
        if windows(machine):
            continue
        config = read(f"/nodes/{node}/qemu/{vmid}/config")
        if config.get("cicustom") != "vendor=" + volume:
            continue
        settled.append(machine["name"])
        if change:
            run("qm", "set", vmid, "--delete", "cicustom")
            run("qm", "cloudinit", "update", vmid)
            Path(run("pvesm", "path", volume).strip()).unlink(missing_ok=True)
    return settled


def apply(actions, key, run, domain="", host_keys=None, storage="local"):
    with tempfile.TemporaryDirectory() as folder:
        public = Path(folder) / "authorized.pub"
        public.write_text(key.strip() + "\n", encoding="utf-8")
        for machine, marker, create, size in actions:
            vmid = str(machine["proxmox"]["vmid"])
            if create:
                run("qm", "clone", str(machine["proxmox"]["template"]), vmid,
                    "--full", "1", "--name", machine["name"],
                    "--description", marker + " pending")
            network = machine["network"]
            address = f"ip={machine['address']}/{network['prefixLength']}"
            if network["gateway"]:
                address += ",gw=" + network["gateway"]
            if size < int(machine["diskGB"]) * 1024:
                run("qm", "resize", vmid, "scsi0", str(machine["diskGB"]) + "G")
            maximum, minimum = memory(machine)
            if windows(machine):
                guest = ["--citype", "configdrive2", "--ciuser", "Administrator"]
            else:
                volume = snippet(storage, machine)
                keep(Path(run("pvesm", "path", volume).strip()), host_keys[machine["name"]])
                guest = ["--citype", "nocloud", "--ciuser", machine["linuxAccount"],
                         "--cicustom", "vendor=" + volume]
            if network.get("uplink"):
                guest.extend(["--net1", "virtio,bridge=" + network["uplink"],
                              "--ipconfig1", "ip=dhcp"])
            run("qm", "set", vmid, "--cores", str(machine["cpu"]), "--sockets", "1",
                "--memory", str(maximum), "--balloon", str(minimum),
                *guest, "--sshkeys", str(public),
                "--ipconfig0", address, "--nameserver", network["dnsServer"],
                *(["--searchdomain", domain] if domain else []),
                "--description", marker)
            run("qm", "start", vmid)


def main():
    from ansible.module_utils.basic import AnsibleModule

    module = AnsibleModule(argument_spec={
        "cluster": {"type": "str", "required": True},
        "machines": {"type": "list", "elements": "dict", "required": True},
        "public_key": {"type": "str", "required": True},
        "domain": {"type": "str", "default": ""},
        # present makes the guests, given gives Windows its host key, and
        # settled removes what gave Linux its own.
        "state": {"type": "str", "default": "present",
                  "choices": ["present", "given", "settled"]},
        "host_keys": {"type": "dict", "default": {}, "no_log": True},
        "snippets": {"type": "str", "default": "local"},
    }, supports_check_mode=True)

    def run(*args, data=None):
        return module.run_command(list(args), check_rc=True, data=data,
                                  expand_user_and_vars=False)[1]

    def read(path, *args):
        return json.loads(run("pvesh", "get", path, *args, "--output-format", "json"))

    try:
        key, host_keys = module.params["public_key"], module.params["host_keys"]
        machines, storage = module.params["machines"], module.params["snippets"]
        node = socket.gethostname().split(".")[0]
        if module.params["state"] == "given":
            for machine in machines:
                if windows(machine) and not module.check_mode:
                    give(machine, host_keys[machine["name"]], run)
            module.exit_json(changed=False)
        if module.params["state"] == "settled":
            settled = settle(machines, storage, read, run, node, not module.check_mode)
            module.exit_json(changed=bool(settled), guests=settled)
        actions = plan(module.params["cluster"], machines, key, read, node)
        check_snippets(storage, [action[0] for action in actions], read, node)
        if actions and not module.check_mode:
            apply(actions, key, run, module.params["domain"], host_keys, storage)
        module.exit_json(changed=bool(actions), guests=[a[0]["name"] for a in actions])
    except (ValueError, KeyError, OSError, TypeError) as error:
        module.fail_json(msg=str(error))


if __name__ == "__main__":
    main()
