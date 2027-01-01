"""Offline contract tests for the Proxmox role. No host or credentials required."""

import json
import sys
import tempfile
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
        self.custom = ""
        self.storage = [dict(storage="local", active=1)]
        self.agent = dict(exited=1, exitcode=0)
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name) / "snippets"
        self.keys = {"Xmip-node": "HOST KEY\n"}

    def read(self, path, *args):
        if path == "/nodes/host/network":
            return [dict(iface=nic, active=1, type="bridge") for nic in ("vmbr0", "vmbr1")]
        if path == "/nodes/host/storage":
            self.assertEqual(args, ("--content", "snippets"))
            return self.storage
        if path == "/cluster/resources":
            return self.inventory
        if path == "/nodes/host/qemu/900/config":
            return self.config
        self.assertEqual(path, "/nodes/host/qemu/401/config")
        return dict(self.config, description=self.description, cicustom=self.custom)

    def plan(self, *machines):
        return provider.plan("cluster", machines or [self.machine], "key", self.read, "host")

    def record(self, *args, data=None):
        if args[0] == "pvesm":
            return str(self.folder / args[2].split("/")[1]) + "\n"
        self.calls.append(args)
        if args[1] == "guest":
            self.given = data
            return json.dumps(self.agent)
        if "--sshkeys" in args:
            self.assertEqual(Path(args[args.index("--sshkeys") + 1]).read_text(), "key\n")

    def apply(self, domain=""):
        provider.apply(self.plan(), "key", self.record, domain, self.keys)

    def settle(self, **change):
        return provider.settle([self.machine], "local", self.read, self.record, "host", **change)

    def existing(self, status="running"):
        self.inventory.append(dict(vmid=401, name="Xmip-node", type="qemu",
                                   node="host", status=status))

    def test_isolated_guest(self):
        self.plan()
        self.assertFalse(self.calls)
        self.apply()
        self.assertEqual([cmd[1] for cmd in self.calls], ["clone", "resize", "set", "start"])
        self.assertIn("ip=192.0.2.2/24", self.calls[2])
        self.assertIn("3072", self.calls[2])

    def test_online_guest(self):
        self.machine["network"]["gateway"] = "192.0.2.1"
        self.apply()
        self.assertIn("ip=192.0.2.2/24,gw=192.0.2.1", self.calls[2])

    def test_search_domain(self):
        """A guest asks its DNS server for a name in the environment's domain."""
        self.apply("example.test")
        given = self.calls[2]
        self.assertEqual(given[given.index("--searchdomain") + 1], "example.test")

    def test_windows_gateway(self):
        self.machine.update(image=dict(family="Windows"))
        self.machine["proxmox"]["bridge"] = "vmbr1"
        self.config.update(ostype="win11", net0="virtio,bridge=vmbr1")
        self.machine["network"]["uplink"] = "vmbr0"
        self.apply()
        settings = self.calls[2]
        self.assertIn("configdrive2", settings)
        self.assertIn("Administrator", settings)
        self.assertIn("virtio,bridge=vmbr0", settings)
        self.assertIn("ip=dhcp", settings)
        self.assertNotIn("--cipassword", settings)

    def test_balloon_limits(self):
        self.machine["dynamicMemory"] = dict(minimumMB=512, maximumMB=4096)
        self.apply()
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
        self.apply()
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

    def test_linux_is_given_its_host_key_and_it_is_removed(self):
        self.apply()
        settings = self.calls[2]
        volume = "vendor=local:snippets/xmip-401-host-key.yaml"
        self.assertEqual(settings[settings.index("--cicustom") + 1], volume)
        self.assertEqual(settings[settings.index("--citype") + 1], "nocloud")
        kept = self.folder / "xmip-401-host-key.yaml"
        head, data = kept.read_text().split("\n", 1)
        self.assertEqual(head, "#cloud-config")
        self.assertEqual(json.loads(data), {"ssh_keys": {"ed25519_private": "HOST KEY\n"}})
        if sys.platform != "win32":
            self.assertEqual(kept.stat().st_mode & 0o777, 0o600)
        self.assertNotIn("HOST KEY", repr(self.calls))

        self.calls.clear()
        self.assertEqual(self.settle(), [], "another's settings are left alone")
        self.custom = volume
        self.assertEqual(self.settle(change=False), ["Xmip-node"])
        self.assertTrue(kept.exists())
        self.assertEqual(self.settle(), ["Xmip-node"])
        self.assertEqual(self.calls, [("qm", "set", "401", "--delete", "cicustom"),
                                      ("qm", "cloudinit", "update", "401")])
        self.assertFalse(kept.exists())

    def test_windows_is_given_its_host_key_by_its_agent(self):
        self.machine["image"] = dict(family="Windows")
        provider.give(self.machine, "HOST KEY", self.record)
        self.assertEqual(self.calls[0][:4], ("qm", "guest", "exec", "401"))
        self.assertEqual(self.given, "HOST KEY\n")
        self.assertNotIn("HOST KEY", repr(self.calls))
        self.agent = {"exited": 1, "exitcode": 1, "err-data": "icacls 5"}
        with self.assertRaisesRegex(ValueError, "icacls 5"):
            provider.give(self.machine, "HOST KEY", self.record)

    def test_storage_without_snippets(self):
        provider.check_snippets("local", [self.machine], self.read, "host")
        for held in ([], [dict(storage="local", active=0)], [dict(storage="other", active=1)]):
            self.storage = held
            with self.assertRaisesRegex(ValueError, "holds no snippets"):
                provider.check_snippets("local", [self.machine], self.read, "host")
        self.machine["image"] = dict(family="Windows")
        provider.check_snippets("local", [self.machine], self.read, "host")


if __name__ == "__main__":
    unittest.main()
