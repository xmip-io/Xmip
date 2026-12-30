#!/usr/bin/python
"""Provision local Proxmox VE guests from explicitly selected cloud-init templates."""

import hashlib
import json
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


def apply(actions, key, run, domain=""):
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
            guest = ["--citype", "configdrive2", "--ciuser", "Administrator"] if (
                windows(machine)) else ["--ciuser", machine["linuxAccount"]]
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
    }, supports_check_mode=True)

    def run(*args):
        return module.run_command(list(args), check_rc=True,
                                  expand_user_and_vars=False)[1]

    def read(path, *args):
        return json.loads(run("pvesh", "get", path, *args, "--output-format", "json"))

    try:
        key = module.params["public_key"]
        actions = plan(module.params["cluster"], module.params["machines"], key,
                       read, socket.gethostname().split(".")[0])
        if actions and not module.check_mode:
            apply(actions, key, run, module.params["domain"])
        module.exit_json(changed=bool(actions), guests=[a[0]["name"] for a in actions])
    except (ValueError, KeyError, OSError, TypeError) as error:
        module.fail_json(msg=str(error))


if __name__ == "__main__":
    main()
