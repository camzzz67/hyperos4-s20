# Boot log kit — Galaxy S20 (x1s)

Simple steps after a failed HyperOS 4 test. Use this **before** rebooting,
wiping or restoring. The zip does not replace TWRP. Nothing below writes a
partition until section 2. The ROM has never booted on a phone; this page
only collects evidence.

## 0. Before the test (phone conditions)

- Battery at least 70-80 % and charger connected for the flash and first start.
- TWRP ArtisanROM 3.7.1 working and PC ADB working.
- Read the vbmeta flags first, read-only, from **TWRP > Advanced > Terminal**:
  `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta`
  Expected `00 00 00 03`. If the output differs, stop and do not flash.
- Keep the zip on microSD (`/external_sd`), verify its SHA-256, and keep the
  restore path ready (`docs/FLASH-PLAN.md` sections 2 and 5).
- Keep this kit and `tools/device/capture-boot-logs.sh` on the PC before the
  first start.

## 1. Capture first (TWRP still open)

Capture first because `/sys/fs/pstore` holds the kernel record of the failed
boot and another boot can overwrite it. `/tmp` logs live in RAM and are lost
on reboot.

### Option A — from the PC (recommended)

With the S20 in TWRP and the USB cable connected:

```sh
adb devices
bash tools/device/capture-boot-logs.sh
```

The script creates `hyperos-s20-logs-<date>/` in the current folder. It
copies `/sys/fs/pstore/*` first, then `/proc/last_kmsg`, `/proc/cmdline`, the
TWRP and installer logs, properties, `twrp-dmesg.txt`, the backup list and
the vbmeta flags bytes. A missing file is marked with a `.absent` file.
Send the whole folder (or a zip of it) with the test report.

### Option B — without a PC (TWRP > Advanced > Terminal)

```sh
EX=/external_sd/hyperos-diag
mkdir -p "$EX/pstore" 2>/dev/null || { EX=/tmp/hyperos-diag; mkdir -p "$EX/pstore"; }
cp /sys/fs/pstore/* "$EX/pstore/" 2>/dev/null
if [ -e /proc/last_kmsg ]; then cat /proc/last_kmsg > "$EX/last_kmsg.txt"; else echo "no /proc/last_kmsg" > "$EX/last_kmsg.txt"; fi
cat /proc/cmdline > "$EX/proc-cmdline.txt" 2>&1
cp /tmp/hyperos4-update-binary.log /tmp/hyperos4-install-logical.log /tmp/recovery.log "$EX" 2>/dev/null
{
  date
  getprop | grep -E 'ro\.boot\.em\.model|ro\.product\.device|ro\.mi\.os\.version|ro\.boot\.veritymode|ro\.boot\.selinux'
  mount
  ls -l /dev/block/by-name/super /dev/block/by-name/boot /dev/block/by-name/dtbo /dev/block/by-name/vbmeta
  od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta 2>&1
  ls -l /sdcard/HyperOS4-backup /tmp/HyperOS4-backup 2>&1
  sha256sum /sdcard/HyperOS4-backup/*.img /tmp/HyperOS4-backup/*.img 2>&1
} > "$EX/state.txt" 2>&1
dmesg > "$EX/twrp-dmesg.txt" 2>&1
ls -lR "$EX"
```

If `EX=/tmp/hyperos-diag` (no microSD card), pull the folder from a PC while
still in TWRP: `adb pull /tmp/hyperos-diag .`

**Where to put the files:** one folder per test, named
`hyperos-s20-logs-<date>/` on the PC, or `/external_sd/hyperos-diag/` on the
microSD card. Do not use `/sdcard` if you will run Format Data.

**What is inside:**

- `pstore/` — kernel record of the failed boot; the main evidence if TWRP
  starts.
- `last_kmsg.txt` — older kernel log file; absent on some 4.19 kernels.
- `twrp-dmesg.txt`, `recovery.log` — TWRP log; not the HyperOS kernel log.
- `update-binary.log`, `install-logical.log` — installer logs (RAM; copy
  before reboot).
- `state.txt`, `getprop.txt`, `proc-cmdline.txt`, `pstore-list.txt` — phone
  state, current kernel cmdline, block devices, backups and the first 4
  bytes of the vbmeta flags field (`00000003` = verification and verity
  disabled).

## 2. Restore stock boot and super (after logs are copied)

The installer backs up `boot` and `dtbo` once before writing, in
`/sdcard/HyperOS4-backup/` (fallback `/tmp/HyperOS4-backup/`, lost on
reboot). Check them first: `ls -l` and `sha256sum` on those files.

In **TWRP > Advanced > Terminal**:

```sh
dd if=/sdcard/HyperOS4-backup/boot.img of=/dev/block/by-name/boot bs=4194304 conv=fsync,notrunc
dd if=/sdcard/HyperOS4-backup/dtbo.img of=/dev/block/by-name/dtbo bs=4194304 conv=fsync,notrunc
```

Use `/tmp/HyperOS4-backup` if that is where the backup is. Never flash
`boot.img` to `dtbo` or the reverse. **Install > Install Image** does the
same job.

To restore `super`:

- flash the previous ROM zip, or the `restore-v1.0.0` restore pack from
  `camzzz67/originos7-s20` and then the ROM zip; or
- flash the exact Samsung SM-G981B / SM-G980F stock firmware with Odin (AP,
  BL, CP and CSC or HOME_CSC; never Nand Erase or Re-Partition). This also
  restores `boot`, `dtbo` and `vbmeta`.

If TWRP does not open: use Download mode and Odin with the stock firmware.
Logs are lost unless they were copied first. The installer never writes
`vbmeta`, `metadata`, `userdata`, bootloader, recovery, modem or EFS.
More detail: [INSTALL.md](INSTALL.md), [BOOT-DIAGNOSTIC.md](BOOT-DIAGNOSTIC.md).

## 3. Triage the captured folder

Run the read-only triage tool on the whole capture folder:

```sh
python3 tools/device/triage-boot.py hyperos-s20-logs-<date>
python3 tools/device/triage-boot.py hyperos-s20-logs-<date> --json
```

It reads `pstore/` (`console-ramoops*`, `pmsg*`, `dmesg*`), `last_kmsg*`,
`dmesg*`, `logcat*`, installer logs, captured cmdline/getprop/state/props keys
and decompresses `.enc.z` (raw deflate) and `.gz`. It excludes TWRP/recovery
logs (`twrp-dmesg.txt`, `recovery.log`, `proc-mounts.txt`) from failed-boot
diagnosis, and labels the current `/proc/cmdline` and `getprop` as context
only (TWRP kernel, not the failed HyperOS boot).

Output:

- **(a) Facts:** real boot cmdline and whether `androidboot.slot_suffix` is
  present; mount result per partition (`ext4`/`erofs`); AVC lines; keymaster/
  TEEGRIS/keystore2 errors; `ENOSYS`/`epoll_pwait2`; oops/panic; whether
  `sys.boot_completed=1` was seen.
- **(b) Probable cause(s):** ranked candidates from the ordered list in
  `reports/VERDICT-FIRST-BOOT.md` (1-9), each with high/medium/low certainty
  and evidence lines. `boot_completed=1` reports no failure; missing logs
  report `undetermined` instead of guessing.
- **(c) Next action:** one concrete step for the leading cause.

Exit status is 0 when a triage was produced, 2 for an unreadable folder.
The current zip also matches the NetBpfLoad signature (cause 6, high
certainty, with a specific patch/re-sign action). Tests:
`python3 tools/device/test-triage-boot.py` (14 synthetic fixtures: each cause
1-9, NetBpfLoad gate, boot_completed, ext4->erofs fallback, missing logs, TWRP
exclusion). Passing the real `originos7-s20` OriginOS v9 panic excerpt
(not HyperOS, no invented lines) gives cause #2 first-stage mount/root switch,
high certainty. Use the tool output as evidence with the capture folder, not
as proof of a boot.
