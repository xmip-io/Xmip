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
        if path == "/nodes/host/network":
            return [dict(iface=nic, active=1, type="bridge") for nic in ("vmbr0", "vmbr1")]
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

    def test_search_domain(self):
        """A guest asks its DNS server for a name in the environment's domain."""
        provider.apply(self.plan(), "key", self.record, "example.test")
        given = self.calls[2]
        self.assertEqual(given[given.index("--searchdomain") + 1], "example.test")

    def test_windows_gateway(self):
        self.machine.update(image=dict(family="Windows"))
        self.machine["proxmox"]["bridge"] = "vmbr1"
        self.config.update(ostype="win11", net0="virtio,bridge=vmbr1")
        self.machine["network"]["uplink"] = "vmbr0"
        provider.apply(self.plan(), "key", self.record)
        settings = self.calls[2]
        self.assertIn("configdrive2", settings)
        self.assertIn("Administrator", settings)
        self.assertIn("virtio,bridge=vmbr0", settings)
        self.assertIn("ip=dhcp", settings)
        self.assertNotIn("--cipassword", settings)

    def test_balloon_limits(self):
        self.machine["dynamicMemory"] = dict(minimumMB=512, maximumMB=4096)
        provider.apply(self.plan(), "key", self.record)
        settings = self.calls[2]
        self.assertEqual(settings[settings.index("--memory") + 1], "4096")
        self.assertEqual(settings[settings.index("--balloon") + 1], "512")
        self.assertNotIn("--net1", settings)
        self.machine["dynamicMemory"]["maximumMB"] = 1024
        with self.assertRaisesRegex(ValueError, "balloon"):
            self.plan()

    def test_template_family_mismatch(self):
        self.machine["image"] = dict(family="Windows")
        with self.assertRaisesRegex(ValueError, "OS"):
            self.plan()

    def test_extra_interface_cannot_bypass_isolation(self):
        self.config["net1"] = "virtio,bridge=vmbr0"
        with self.assertRaisesRegex(ValueError, "adapter"):
            self.plan()

    def test_wrong_internal_bridge(self):
        self.machine["proxmox"]["bridge"] = "vmbr1"
        with self.assertRaisesRegex(ValueError, "wrong bridge"):
            self.plan()

    def test_missing_uplink(self):
        self.machine["network"]["uplink"] = "absent"
        with self.assertRaisesRegex(ValueError, "uplink"):
            self.plan()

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
