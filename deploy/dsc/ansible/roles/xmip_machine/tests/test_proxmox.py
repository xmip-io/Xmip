"""Offline contract tests for the Proxmox role. No host or credentials required."""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "library"))
import xmip_proxmox as provider


class Provision(unittest.TestCase):
    def setUp(self):
        self.machine = dict(name="Xmip-node", proxmox=dict(template=900, vmid=401),
                            address="192.0.2.2", memoryGB=3, diskGB=64, cpu=2,
                            network=dict(prefixLength=24, gateway="", dnsServer="192.0.2.1"),
                            linuxAccount="xmip-admin")
        self.config = dict(scsi0="pool:disk,size=32G", ide2="pool:cloudinit", net0="virtio")
        self.inventory = [dict(vmid=900, type="qemu", node="host", template=1)]
        self.calls = []
        self.description = ""

    def read(self, path, *args):
        if path == "/cluster/resources":
            return self.inventory
        if path == "/nodes/host/qemu/900/config":
            return self.config
        self.assertEqual(path, "/nodes/host/qemu/401/config")
        return dict(self.config, description=self.description)

    def plan(self, *machines):
        return provider.plan("cluster", machines or [self.machine], "key", self.read, "host")

    def record(self, *args):
        self.calls.append(args)
        if args[1] == "set":
            self.assertEqual(Path(args[args.index("--sshkeys") + 1]).read_text(), "key\n")

    def existing(self, status="running"):
        self.inventory.append(dict(vmid=401, name="Xmip-node", type="qemu",
                                   node="host", status=status))

    def test_isolated_guest(self):
        actions = self.plan()
        self.assertFalse(self.calls)
        provider.apply(actions, "key", self.record)
        self.assertEqual([cmd[1] for cmd in self.calls], ["clone", "resize", "set", "start"])
        self.assertIn("ip=192.0.2.2/24", self.calls[2])
        self.assertIn("3072", self.calls[2])

    def test_online_guest(self):
        self.machine["network"]["gateway"] = "192.0.2.1"
        provider.apply(self.plan(), "key", self.record)
        self.assertIn("ip=192.0.2.2/24,gw=192.0.2.1", self.calls[2])

    def test_another_owner(self):
        self.existing()
        with self.assertRaises(ValueError):
            self.plan()

    def test_no_repeat(self):
        self.description = self.plan()[0][1]
        self.existing()
        self.assertEqual(self.plan(), [])
        self.machine["cpu"] = 4
        with self.assertRaises(ValueError):
            self.plan()

    def test_resume_before_start(self):
        self.description = self.plan()[0][1] + " pending"
        self.existing("stopped")
        provider.apply(self.plan(), "key", self.record)
        self.assertEqual([cmd[1] for cmd in self.calls], ["resize", "set", "start"])

    def test_all_ids_checked_first(self):
        with self.assertRaises(ValueError):
            self.plan(self.machine, dict(self.machine, name="other"))

    def test_not_a_template(self):
        self.inventory[0]["template"] = 0
        with self.assertRaises(ValueError):
            self.plan()

    def test_no_disk_shrink(self):
        self.machine["diskGB"] = 4
        with self.assertRaises(ValueError):
            self.plan()

    def test_no_custom_user_data(self):
        self.config["cicustom"] = "user=local:snippets/custom.yaml"
        with self.assertRaises(ValueError):
            self.plan()


if __name__ == "__main__":
    unittest.main()
