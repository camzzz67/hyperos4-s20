# First-boot diagnostic plan — HyperOS 4 for Galaxy S20 (`x1s`)

This page is the capture and interpretation plan for a bootloop, a long first
boot, a black screen, or a phone that returns to TWRP after flashing
`HyperOS4-S20.zip` (TWRP shell zip for SM-G980F / SM-G981B, device `x1s`).

> **Status: never booted on a physical Galaxy S20.** The ROM and the installer
> were checked offline only. No phone was used, nothing was flashed, and no
> first boot has been observed. This document lists what to collect and what
> common log patterns mean; it is not a record of a boot test. Some paths and
> tools depend on the TWRP build, the kernel and the build type (a user build
> normally has ADB debugging off before setup).

## 1. Before collecting anything

1. Do not format, wipe, reflash or restore while the current logs are still
   only on the phone. TWRP keeps the installer logs in `/tmp`, which is RAM
   and is lost on reboot. Boot and dtbo backups are in
   `/sdcard/HyperOS4-backup/`, or in `/tmp/HyperOS4-backup/` only when
   `/sdcard` was not mounted (that fallback is lost on reboot).
   **Format Data erases `/sdcard`**.
2. Keep a microSD card in the phone when possible. TWRP mounts it at
   `/external_sd` on the reference build. If it is not mounted, use
   `/tmp/hyperos-diag` and pull the files over ADB.
3. The installer writes only `super`, `boot` and `dtbo`. It does not write
   `recovery`, `vbmeta`, `metadata`, `userdata`, bootloader, modem or EFS, so
   the existing TWRP should stay available. If TWRP does not open, use
   Download mode and Odin with the exact SM-G980F or SM-G981B stock firmware
   (see [`docs/INSTALL.md`](INSTALL.md) section 6.4).
4. For a first boot, wait at least 10–15 minutes on the charger before calling
   it a bootloop. If it keeps restarting or stays on the boot animation, enter
   TWRP and capture the evidence below.

## 2. Capture from TWRP (works without Android booting)

Open **TWRP > Advanced > Terminal** and run these commands. They do not write
any partition. The block-device listing only reads names and links.

```sh
EX=/external_sd/hyperos-diag
mkdir -p "$EX" 2>/dev/null || { EX=/tmp/hyperos-diag; mkdir -p "$EX"; }

{
  echo "== date and recovery =="
  date
  getprop ro.boot.em.model
  getprop ro.product.device
  getprop ro.build.display.id
  cat /proc/cmdline

  echo "== block devices (listing only) =="
  ls -l /dev/block/by-name/super /dev/block/by-name/boot /dev/block/by-name/dtbo 2>&1
  ls -l /dev/block/mapper 2>&1
  command -v lpdump >/dev/null 2>&1 && lpdump /dev/block/by-name/super 2>&1 || echo "lpdump not present in this TWRP"

  echo "== last_kmsg =="
  if [ -e /proc/last_kmsg ]; then cat /proc/last_kmsg; else echo "no /proc/last_kmsg on this kernel"; fi

  echo "== pstore =="
  ls -lR /sys/fs/pstore /data/pstore 2>&1
  for f in /sys/fs/pstore/* /data/pstore/*; do
    [ -f "$f" ] || continue
    echo "=== $f ==="
    cat "$f"
  done

  echo "== TWRP dmesg (recovery kernel, not the failed Android kernel) =="
  dmesg

  echo "== TWRP recovery log =="
  cat /tmp/recovery.log 2>&1

  echo "== mounts =="
  mount 2>&1
} > "$EX/twrp-capture.txt" 2>&1

{
  echo "== installer logs =="
  cat /tmp/hyperos4-update-binary.log 2>&1
  echo "== install-logical log =="
  cat /tmp/hyperos4-install-logical.log 2>&1
  echo "== backups =="
  ls -l /sdcard/HyperOS4-backup /tmp/HyperOS4-backup 2>&1
  sha256sum /sdcard/HyperOS4-backup/boot.img /sdcard/HyperOS4-backup/dtbo.img 2>&1
  sha256sum /tmp/HyperOS4-backup/boot.img /tmp/HyperOS4-backup/dtbo.img 2>&1
} > "$EX/installer-and-backup.txt" 2>&1

cp /tmp/hyperos4-update-binary.log /tmp/hyperos4-install-logical.log "$EX" 2>/dev/null
ls -l "$EX"
```

What these files contain:

- `/tmp/hyperos4-update-binary.log`: model check, zip path, backup messages,
  `check-super.sh` output, installer exit code and the final success line.
- `/tmp/hyperos4-install-logical.log`: `super` path, partition size, expected
  SHA-256, write result and readback result.
- `/proc/last_kmsg`: the previous kernel log on kernels that provide it. On a
  4.19 kernel it may be absent; `/sys/fs/pstore` is then the primary source.
- `/sys/fs/pstore/*` (for example `console-ramoops*`, `dmesg-ramoops*`,
  `pmsg-ramoops*`): the panic and console record from the failed boot.
  **Capture this as soon as TWRP starts**: another failed boot can overwrite
  the record. `/data/pstore` is listed only if present; `/data` may be
  encrypted or unmounted in TWRP.
- TWRP `dmesg` and `/tmp/recovery.log`: messages from the recovery boot, useful
  for storage/UFS errors and TWRP failures. They are **not** the HyperOS
  kernel log.
- The two `/sdcard/HyperOS4-backup/*.img` files: the pre-flash `boot` and
  `dtbo` backups. Their SHA-256 values let you confirm them before a restore.

If `/external_sd` was not writable and the files are in `/tmp/hyperos-diag`,
pull them from a computer while still in TWRP:

```sh
adb devices
adb pull /tmp/hyperos-diag .
```

## 3. Capture from Android or ADB, only if `adbd` comes up

A user build usually has USB debugging off until setup is complete; no
`adb devices` entry is not by itself a fault. If the phone stays alive long
enough for an authorized `adb shell`, capture these before rebooting:

```sh
adb shell 'mkdir -p /data/local/tmp/hyperos-diag'

adb shell 'dmesg > /data/local/tmp/hyperos-diag/dmesg.txt 2>&1'
adb shell 'logcat -b all -d -v threadtime > /data/local/tmp/hyperos-diag/logcat-all.txt 2>&1'
adb shell 'getprop > /data/local/tmp/hyperos-diag/getprop.txt 2>&1'
adb shell 'ps -A > /data/local/tmp/hyperos-diag/ps.txt 2>&1'
adb shell 'getprop | grep -E "^\[init\.svc\." > /data/local/tmp/hyperos-diag/init-svc.txt 2>&1'
adb shell 'cat /proc/last_kmsg > /data/local/tmp/hyperos-diag/last_kmsg.txt 2>&1'
adb shell 'ls -lR /sys/fs/pstore > /data/local/tmp/hyperos-diag/pstore-list.txt 2>&1'

adb shell 'logcat -b all -d -v threadtime | grep -iE "avc: denied|selinux|vintf|checkvintf|erofs|Failed to mount|fs_mgr|device-mapper|dm-|Fatal signal|SIGSEGV|SIGABRT|Service.*died|restarting|init:.*(failed|exited)|vold" > /data/local/tmp/hyperos-diag/errors.txt 2>&1'

adb shell 'dmesg | grep -iE "avc: denied|selinux|erofs|device-mapper|dm-|mount|vintf|pstore" > /data/local/tmp/hyperos-diag/kernel-filter.txt 2>&1'

adb shell 'checkvintf > /data/local/tmp/hyperos-diag/checkvintf.txt 2>&1'

adb pull /data/local/tmp/hyperos-diag .
```

Useful quick checks while the phone is in this state:

```sh
adb shell 'getprop | grep -E "ro\.mi\.os\.version|ro\.boot\.em\.model|ro\.product\.device|sys\.boot_completed"'
adb shell 'mount | grep -E " /odm | /mnt/vendor/mi_ext | /vendor | /system | /product "'
adb shell 'getprop init.svc.zygote; getprop init.svc.surfaceflinger; getprop init.svc.bootanim'
adb shell 'ls -l /dev/block/mapper'
```

`checkvintf` and some `lpdump`/service tools may be missing in a user build or
in TWRP. Record that the command is absent instead of treating the error as
a boot failure.

## 4. What to capture for a service that blocks

When the phone restart-loop or stays at the boot animation, the witness is
usually a service that exits or restarts:

1. Read `/tmp/hyperos4-update-binary.log` and the TWRP/pstore kernel log
   first. Confirm the installer ended with exit code 0 and
   `done: super, boot and dtbo are written and read back`.
2. In Android ADB (if available), compare `init.svc.<name>` states:
   `running` is good; `restarting`, `stopped` or `crashed` identifies a
   failing service. Look in `errors.txt` and `logcat-all.txt` for
   `Service <name> died`, `restarting in`, `F DEBUG`, `Fatal signal`,
   `SIGSEGV`, `SIGABRT`, `init: Service ... exited`.
3. Save the full `logcat-all.txt`, not only a filtered excerpt. The crash
   buffer (`logcat -b crash -d`) and the event buffer (`-b events`) are also
   useful:
   ```sh
   adb shell 'logcat -b crash -d -v threadtime > /data/local/tmp/hyperos-diag/crash.txt 2>&1'
   adb pull /data/local/tmp/hyperos-diag/crash.txt .
   ```
4. On this port, the custom pieces most likely to restart are the fingerprint
   HAL and its Xiaomi extension, the display-feature HAL, the HyperOS perf
   HAL, and the LineageOS Samsung camera/audio/graphics HALs. The service
   names in the policy/manifests include `hal_fingerprint_default`,
   `hyos_fingerprint_ext_service`, `hyos_displayfeature_service` and
   `hyos_perf_service`; use the actual `init.svc.*` and `logcat` output from
   the phone as the authority. The binaries involved include
   `vendor.xiaomi.hardware.displayfeature-service.hyos990` and
   `vendor.hyos990.perf-service`, plus the fingerprint service listed in
   `/vendor/etc/init` and `/vendor/etc/vintf/manifest`.

## 5. Typical failures and what they mean

Use the log lines, not the phone symptom alone, to choose the recovery path.
The installer logs come before any of these interpretations.

| Log or symptom | Meaning | First action |
|---|---|---|
| Installer ends in `REFUSED code 3`, 10–15, 39, 41, 42, 43, 44 or 47–49 before any write | Wrong model/zip/entry/tool, FLASH-INFO/table/partition refusal, missing fingerprint, backup failure or image bigger than its partition. Pre-write checks run before the first write; no partition was written. | Read the log; verify model, published zip SHA-256 and free space on `/sdcard`; do not force another package. |
| Codes 37 or 44 before any write | Source SHA-256 mismatch of `boot`/`dtbo`, or `boot`/`dtbo` entry over its partition bound. Nothing was written. | Verify the published zip SHA-256 on a computer and use a complete copy. |
| Code 45, or code 46 with a readback mismatch | The `super` write failed or its readback SHA-256 differs from `images.sha256`. `super` may be partial or wrong; pre-write source check catches source mismatch with code 46 before any write. | Do not boot. Restore `boot`/`dtbo` from `/sdcard/HyperOS4-backup/`; restore `super` from a ROM zip, `restore-v1.0.0` + ROM, or stock Odin firmware. |
| Codes 36 or 37 after `super` was written | `super` was written and verified, then `boot`/`dtbo` write failed or readback differed. | Do not boot; restore `boot`/`dtbo` backups and restore `super` or reflash the zip. |
| Black screen or no Samsung logo after the reboot | The kernel or boot image did not start before userspace. SELinux and HAL logs will not exist. | Restore `boot`/`dtbo` from backup; if it still fails, restore stock firmware with Odin. |
| Stuck on boot animation, no `sys.boot_completed=1` | Kernel started; init, first-stage mount, SELinux, data encryption or a service is blocking. | Capture pstore, TWRP logs and ADB logcat if possible; see the rows below. |
| `fs_mgr: Failed to mount` for `/system`, `/vendor`, `/product` or `/odm`, or `erofs:` read errors | The logical partition table or a mounted logical partition is unreadable/corrupt, or the first-stage fstab cannot mount it. `/odm` is required at `/odm`; `/mnt/vendor/mi_ext` has `nofail`, so missing `mi_ext` alone should not stop first-stage mount but breaks HyperOS features and branding. | Recheck the installer readback result; restore/reflash `super`; do not edit the fstab blindly. |
| Kernel log shows `SELinux: ...` load failure or `avc: denied { ... } ... scontext=... tcontext=... tclass=...` | The policy failed to load or a domain lacks an allow rule. In first stage this can stop mounting; in Android it can crash/restart a HAL or block a service. | Keep the complete `avc: denied` line(s) and the pstore/logcat files; compare with the SELinux rules in the audit. Do not leave the phone permissive as a fix. |
| `vintf`/`checkvintf` errors: manifest/interface mismatch, missing HAL declaration | The system/vendor/odm VINTF manifests or implementations do not match. It can make a HAL unavailable or stop a service. | Save `checkvintf.txt` and `logcat-all.txt`; identify the named interface; this is a ROM/vendor integration issue, not a restore-only fault. |
| `init: Service ... exited`, `restarting in 5s`, `Fatal signal`, repeated service restarts for fingerprint, displayfeature, perf, camera, audio or graphics | A HAL is crashing. Common causes are a missing library, missing config/device node, permission/SELinux denial, or a vendor/system interface gap. | Capture `logcat -b crash -d`, `ps -A`, `init.svc.*`, `dmesg`; identify the first crash before the restart loop; keep the files for analysis. |
| `vold`/`fs_mgr` errors on `/data`, encryption or `Failed to mount /data` | Data from the previous ROM/encryption is incompatible, especially if Format Data was not done. | Save logs first, then **Wipe > Format Data** (erases `/sdcard`), flash the zip again from microSD or a copy, and reboot. |
| Phone restarts into TWRP / stays in TWRP | The installer stopped, `boot` cannot start, or the `super` table is empty after a restore pack. TWRP is untouched. | Check installer log and boot/dtbo backups; restore `boot`/`dtbo`; if `super` is empty/corrupt, reflash a ROM zip or restore stock firmware. |
| Installer reports code 3 for model/device | The phone is not SM-G980F/SM-G981B/`x1s`, or `getprop` returned nothing in this recovery. | Stop; do not install on another model. |

## 6. Keep evidence, then restore

Order of operations after a failed first boot:

1. Copy `/external_sd/hyperos-diag/` (or `/tmp/hyperos-diag/`) to a computer.
2. Keep `/sdcard/HyperOS4-backup/boot.img` and `dtbo.img` safe (or
   `/tmp/HyperOS4-backup/` if `/sdcard` was not mounted; copy it before
   rebooting); copy them to the microSD/computer before any Format Data.
3. Only then follow the recovery paths:
   - Restore `boot` and `dtbo` in TWRP **Install > Install Image** (select
     Boot for `boot.img`, Dtbo for `dtbo.img`; never swap them).
   - Restore `super` with the `restore-v1.0.0` pack followed by a full ROM
     zip, or with a complete ROM zip that replaces `super`.
   - Full return to Samsung stock: Odin with the exact SM-G980F / SM-G981B
     firmware (AP, BL, CP and CSC/HOME_CSC; never Nand Erase or Re-Partition
     and never firmware for another model).
4. Store these items with any report: both installer logs, `twrp-capture.txt`,
   `installer-and-backup.txt`, `last_kmsg`/pstore output, TWRP `dmesg`, and
   ADB `dmesg.txt`, `logcat-all.txt`, `errors.txt`, `crash.txt`,
   `getprop.txt`, `ps.txt` and `init-svc.txt` when available.

For the complete flash procedure, error-code table and recovery commands, see
[`docs/INSTALL.md`](INSTALL.md) and [`docs/RELEASE-HYPEROS4.md`](RELEASE-HYPEROS4.md).
