#!/usr/bin/env python3
"""Offline tests for triage-boot.py using synthetic boot-log folders only."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOL = Path(__file__).with_name("triage-boot.py")


def run_triage(files):
    with tempfile.TemporaryDirectory(prefix="triage-test-") as tmp:
        root = Path(tmp)
        for rel, content in files.items():
            p = root / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            if isinstance(content, bytes):
                p.write_bytes(content)
            else:
                p.write_text(content, encoding="utf-8")
        proc = subprocess.run(
            [sys.executable, str(TOOL), str(root), "--json"],
            capture_output=True, text=True, check=False,
        )
        if proc.returncode != 0:
            raise AssertionError(f"triage-boot.py exit {proc.returncode}: {proc.stderr}\n{proc.stdout}")
        return json.loads(proc.stdout)


class TriageTests(unittest.TestCase):
    def assertPrimary(self, res, cid, certainty="high"):
        self.assertEqual(res["status"], "probable_cause")
        self.assertIsNotNone(res["primary_cause"], res)
        self.assertEqual(res["primary_cause"]["id"], cid, res["primary_cause"])
        self.assertEqual(res["primary_cause"]["certainty"], certainty, res["primary_cause"])
        self.assertTrue(res["next_action"])

    def test_cause_1_avb_vbmeta_flags_not_3(self):
        res = run_triage({
            "pstore/EMPTY.txt": "no files in /sys/fs/pstore\n",
            "proc-cmdline.txt": "androidboot.hardware=exynos990 console=ttySAC0\n",
            "state.txt": "== vbmeta flags (bytes 120..123)\n 00 00 00 01\n",
            "getprop.txt": "[ro.twrp.boot]: [1]\n",
        })
        f = res["facts"]
        self.assertEqual(f["vbmeta_flags"], "00000001")
        self.assertFalse(f["vbmeta_flags_ok"])
        self.assertEqual(f["slot_suffix"]["status"], "ABSENT")
        self.assertPrimary(res, 1)
        self.assertIn("vbmeta", res["next_action"])

    def test_cause_2_first_stage_logical_mount(self):
        res = run_triage({
            "pstore/last_kmsg-ramoops-0": (
                "Kernel command line: androidboot.hardware=exynos990 console=ttySAC0\n"
                "init: Could not read logical partition metadata from /dev/block/by-name/super\n"
                "init: Failed to mount /system: Invalid argument\n"
                "init: Failed to mount required partitions early ...\n"
                "Kernel panic - not syncing: Attempted to kill init task group! exitcode=0x00007f00\n"
            ),
            "proc-cmdline.txt": "androidboot.hardware=exynos990\n",
        })
        f = res["facts"]
        self.assertIn("androidboot.hardware=exynos990", f["boot_cmdline"])
        self.assertEqual(f["partitions"]["system"]["status"], "failed")
        self.assertTrue(f["first_stage_failed"])
        self.assertTrue(f["init_exit_panic"])
        self.assertEqual(f["slot_suffix"]["status"], "ABSENT")
        self.assertPrimary(res, 2)
        self.assertIn("super", res["next_action"])

    def test_cause_3_init_selinux_and_avc(self):
        res = run_triage({
            "pstore/console-ramoops-0": (
                "init: Failed to initialize property area\n"
                "init: Unable to open SELinux policy\n"
                "InitFatalReboot: signal 6\n"
            ),
            "logcat.txt": (
                "E/SELinux: avc: denied { read } for pid=1 comm=\"init\" scontext=u:r:vendor_init:s0 tcontext=u:object_r:vendor_prop:s0 tclass=file\n"
            ),
        })
        f = res["facts"]
        self.assertGreaterEqual(len(f["avc_lines"]), 1)
        self.assertEqual(f["partitions"]["system"]["status"], "unknown")
        self.assertPrimary(res, 3)

    def test_cause_4_framework_vendor_abi_service(self):
        res = run_triage({
            "pstore/console-ramoops-0": (
                "init: Service 'zygote' exited with status 1\n"
            ),
            "logcat.txt": (
                "F/DEBUG: CHECK((fp = fopen(xml, \"r\"))) failed: media_profiles_vendor.xml\n"
                "F/linker: dlopen failed: cannot locate symbol \"_ZN7android5FenceD1Ev\" referenced by libfoo.so\n"
                "E/AudioFlinger: Could not register Audio Core API\n"
            ),
            "getprop.txt": "[sys.boot_completed]: [0]\n",
        })
        f = res["facts"]
        self.assertEqual(f["sys_boot_completed"], "0")
        self.assertPrimary(res, 4)
        ev = " ".join(res["primary_cause"]["evidence"])
        self.assertIn("zygote", ev)
        self.assertIn("media_profiles_vendor.xml", ev)

    def test_cause_5_data_metadata_encryption(self):
        res = run_triage({
            "pstore/console-ramoops-0": (
                "init: Failed to mount /metadata: Invalid argument\n"
                "vold: Failed to mount /data: No such file or directory\n"
                "E keymaster: failed to initialize keymaster HAL\n"
            ),
            "logcat.txt": (
                "E/TEEGRIS: tee_ioctl failed: error 5\n"
                "E/keystore2: keystore2 error: cannot open /data/misc/keystore\n"
            ),
        })
        f = res["facts"]
        self.assertEqual(f["partitions"]["metadata"]["status"], "failed")
        self.assertEqual(f["partitions"]["data"]["status"], "failed")
        self.assertGreaterEqual(len(f["crypto_errors"]), 1)
        self.assertPrimary(res, 5)

    def test_cause_6_epoll_pwait2_enosys(self):
        res = run_triage({
            "logcat.txt": (
                "F/libutils: epoll_pwait2 failed: Function not implemented (ENOSYS)\n"
                "F/libc: Fatal signal 6 (SIGABRT) in tid 123, pid 456 (zygote64)\n"
            ),
        })
        f = res["facts"]
        self.assertTrue(f["enosys_error"])
        self.assertGreaterEqual(len(f["enosys_epoll_lines"]), 1)
        self.assertPrimary(res, 6)
        self.assertIn("ENOSYS", " ".join(res["primary_cause"]["evidence"]))

    def test_cause_6_netbpfload_kernel_gate_blocker(self):
        res = run_triage({
            "pstore/console-ramoops-0": (
                "init: Service 'bpfloader' exited with status 6\n"
                "NetBpfLoad: Android 25Q2 requires kernel 5.4.\n"
                "bpfloader: failure opening /system/etc/init/netbpfload.rc\n"
                "init: reboot_on_failure reboot,bpfloader-failed\n"
            ),
            "logcat.txt": "E/NetBpfLoad: Android 25Q2 requires kernel 5.4.\n",
        })
        f = res["facts"]
        self.assertTrue(f["netbpfload_version_block"])
        self.assertGreaterEqual(len(f["netbpfload_lines"]), 1)
        self.assertPrimary(res, 6)
        self.assertIn("5.4", res["next_action"])
        self.assertIn("tethering", res["next_action"].lower())

    def test_cause_7_slot_suffix_activation(self):
        res = run_triage({
            "pstore/console-ramoops-0": (
                "Kernel command line: androidboot.hardware=exynos990 androidboot.slot_suffix=_a\n"
                "init: Could not create logical partition: device 'system_a' not found after polling timeout\n"
                "init: Failed to mount /system: No such file or directory\n"
                "Kernel panic - not syncing: Attempted to kill init task group! exitcode=0x00007f00\n"
            ),
        })
        f = res["facts"]
        self.assertEqual(f["slot_suffix"]["status"], "PRESENT")
        self.assertEqual(f["slot_suffix"]["value"], "_a")
        self.assertIn("system_a", f["slot_suffix"]["observed_suffixed_names"])
        self.assertPrimary(res, 7)
        self.assertIn("slotselect", res["next_action"])

    def test_cause_8_hardware_firmware_watchdog(self):
        res = run_triage({
            "pstore/console-ramoops-0": (
                "[    2.000000] exynos-ufs 13100000.ufs: ufs probe failed: -110\n"
                "[    2.100000] panel-samsung: panel probe failed, dsi timeout\n"
                "[    3.000000] s3c2410-wdt: watchdog bite, reset\n"
            ),
            "getprop.txt": "[sys.boot_completed]: [0]\n",
        })
        f = res["facts"]
        self.assertEqual(f["sys_boot_completed"], "0")
        self.assertPrimary(res, 8)
        self.assertIn("probe", " ".join(res["primary_cause"]["evidence"]).lower())

    def test_cause_9_install_mismatch(self):
        res = run_triage({
            "pstore/EMPTY.txt": "no files in /sys/fs/pstore\n",
            "update-binary.log": "ERROR: readback hash mismatch for super\ninstaller exit code 46 (REFUSED)\n",
            "install-logical.log": "REFUSED: readback digest differs from images.sha256 for super\n",
            "state.txt": "== vbmeta flags (bytes 120..123)\n 00 00 00 03\n",
        })
        f = res["facts"]
        self.assertTrue(f["installer_failed"])
        self.assertGreaterEqual(len(f["installer_errors"]), 1)
        self.assertEqual(f["vbmeta_flags"], "00000003")
        self.assertTrue(f["vbmeta_flags_ok"])
        self.assertPrimary(res, 9)

    def test_boot_completed_reports_no_failure_cause(self):
        res = run_triage({
            "pstore/EMPTY.txt": "no files in /sys/fs/pstore\n",
            "getprop.txt": "[sys.boot_completed]: [1]\n[ro.build.type]: [user]\n",
            "logcat.txt": "I/ActivityManager: Boot completed\n",
        })
        self.assertEqual(res["status"], "boot_completed")
        self.assertIsNone(res["primary_cause"])
        self.assertEqual(res["facts"]["sys_boot_completed"], "1")
        self.assertIn("boot_completed", res["next_action"])

    def test_ext4_fallback_then_erofs_success_is_mounted(self):
        res = run_triage({
            "pstore/console-ramoops-0": (
                "init: [libfs_mgr]__mount(source=/dev/block/dm-0,target=/system,type=ext4)=-1: Invalid argument\n"
                "init: [libfs_mgr]__mount(source=/dev/block/dm-0,target=/system,type=erofs)=0: Success\n"
            ),
            "getprop.txt": "[sys.boot_completed]: [1]\n",
        })
        f = res["facts"]
        self.assertEqual(f["partitions"]["system"]["status"], "mounted")
        self.assertEqual(f["partitions"]["system"]["type"], "erofs")
        self.assertIn("fallback", f["partitions"]["system"]["note"])
        self.assertEqual(res["status"], "boot_completed")

    def test_missing_logs_is_undetermined(self):
        res = run_triage({"pstore/EMPTY.txt": "no files in /sys/fs/pstore\n"})
        self.assertEqual(res["status"], "undetermined")
        self.assertIsNone(res["primary_cause"])
        self.assertIn("pstore", res["next_action"])
        self.assertEqual(res["facts"]["slot_suffix"]["status"], "ABSENT")

    def test_twrp_dmesg_is_not_boot_evidence(self):
        res = run_triage({
            "pstore/EMPTY.txt": "no files in /sys/fs/pstore\n",
            "twrp-dmesg.txt": (
                "Kernel panic - not syncing: Attempted to kill init task group!\n"
                "init: Failed to mount /system: Invalid argument\n"
                "init: Failed to mount required partitions early ...\n"
            ),
            "getprop.txt": "[ro.twrp.boot]: [1]\n[ro.boot.mode]: [recovery]\n",
            "proc-cmdline.txt": "androidboot.hardware=exynos990 androidboot.slot_suffix=_a\n",
        })
        f = res["facts"]
        self.assertIn("TWRP", f["capture_context"])
        self.assertIsNone(f["boot_cmdline"])
        self.assertIn("slot_suffix=_a", f["captured_cmdline"])
        self.assertEqual(f["partitions"]["system"]["status"], "unknown")
        self.assertEqual(res["status"], "undetermined")
        self.assertFalse(any(m["id"] == 2 and m["certainty"] in ("high", "medium") for m in res["matches"]))
        self.assertIsNone(res["primary_cause"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
