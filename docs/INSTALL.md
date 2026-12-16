# Install HyperOS 4 on Galaxy S20 (`x1s`)

This guide describes the TWRP shell zip for the Galaxy S20 `x1s`
(SM-G980F / SM-G981B, Exynos 990). Target branding:
**`for x1s by tt:@flobrg59`**. Full release records:
[`docs/RELEASE-HYPEROS4-CHINA.md`](RELEASE-HYPEROS4-CHINA.md) (China) and
[`docs/RELEASE-HYPEROS4.md`](RELEASE-HYPEROS4.md) (Global).

> **Publication status.** Published on 16 December 2026 as the corrected
> **v2** releases, China first: **China** `v2-hyperos4-china`
> ([GitHub](https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4-china),
> [GoFile](https://gofile.io/d/NYGyvabR), base `OS4.0.8.0.XPCCNXM`) and
> **Global** `v2-hyperos4`
> ([GitHub](https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4),
> [GoFile](https://gofile.io/d/mIOZANBm), base `OS4.0.1.0.XPCMIXM`). Both
> zips contain the corrected 64-bit installer chain: `check-super.sh` and
> `install-logical.sh` validate `FLASH-INFO.txt`, the real `super`, `boot`
> and `dtbo` partitions, the image sizes and the liblp table before any
> write, and `update-binary` is the shell installer without `OUTFD`, `ui_print`
> or `>&35`. Their internal `FLASH-INFO.txt` keeps `VERSION=v1-hyperos4-china` /
> `VERSION=v1-hyperos4` because no zip was rebuilt; the older v1 zips remain
> archived unchanged with the old 32-bit scripts (codes 13 and 47).
> **Neither ROM has booted on a Galaxy S20**: no phone was used and
> nothing was flashed. TWRP installation, mounting of the six logical
> partitions, first boot, display, touch, radio, audio, cameras, fingerprint,
> Wi-Fi, Bluetooth and calls remain unproven; the phone steps below are the
> confirmation plan for both v2 zips.

## 1. Package

**China v2 release `v2-hyperos4-china`** (base `OS4.0.8.0.XPCCNXM`, recommended):

| Item | Value |
|---|---:|
| File | `HyperOS4-S20-china.zip` |
| Size | 9 424 530 667 bytes |
| SHA-256 | `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` |
| MD5 | `73eeb22b03db52996ee0b9bce787fc86` |
| FLASH-INFO.txt | 4 486 bytes, SHA-256 `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d`, internal `VERSION=v1-hyperos4-china` |
| Audit | PASS, 36 checks, 0 blocking problems |

**Global v2 release `v2-hyperos4`** (base `OS4.0.1.0.XPCMIXM`):

| Item | Value |
|---|---:|
| File | `HyperOS4-S20-global.zip` |
| Size | 9 437 113 435 bytes |
| SHA-256 | `1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3` |
| MD5 | `069d9ae447e1261d4521f6b3c45263d0` |
| FLASH-INFO.txt | 4 369 bytes, SHA-256 `745bbca8c141c48c234069f5f0cebd47ac7f1e10a1a7a3d14e9b1688f9d9873e`, internal `VERSION=v1-hyperos4` |
| Audit | PASS, 36 checks, 0 blocking problems |

Use the values for your v2 release, or compute them yourself:

```sh
sha256sum HyperOS4-S20-china.zip   # or HyperOS4-S20-global.zip
md5sum HyperOS4-S20-china.zip     # or HyperOS4-S20-global.zip
```

Supported phone: Samsung Galaxy S20 `x1s` — SM-G980F and SM-G981B.
Another model or device is refused by the installer with code 3.

The installer needs a TWRP recovery that provides `unzip`, `dd`, `sha256sum`,
`od`, `awk`, `stat` and `blockdev` (or the equivalent block-size sysfs entry). The reference S20
uses TWRP ArtisanROM 3.7.1_12. The installer never runs `lpmake` on the
phone.

## 2. Before you start

1. Back up your data, photos and files on internal storage. **Format Data**
   in TWRP erases `/sdcard`, including the installer backup folder and any
   zip stored there.
2. Keep a matching stock Samsung firmware package for SM-G980F or SM-G981B
   and Odin ready. It is the complete return path for `super`, `boot`,
   `dtbo` and the rest of the stock system.
3. Charge the phone. Do not disconnect it during the flash.
4. Verify the zip on a computer before copying it to the phone (section 1).
   If useful, verify it again in TWRP Terminal:

   ```sh
   sha256sum /external_sd/HyperOS4-S20.zip
   ```

5. Copy the zip to a microSD card if possible. This keeps it available when
   Format Data erases internal storage. The installer searches the current
   `ZIPFILE`, then `/tmp/*.zip`, `/sdcard/*.zip` and `/external_sd/*.zip`
   for a zip containing `super.img`.

What the zip writes:

- `super.img` to `/dev/block/by-name/super` in one pass: six logical
  partitions (`system`, `system_ext`, `product`, `mi_ext`, `vendor`, `odm`);
- `boot.img` to `/dev/block/by-name/boot`;
- `dtbo.img` to `/dev/block/by-name/dtbo`.

Before the first write, it checks `FLASH-INFO.txt`, the real `super`, `boot`
and `dtbo` partitions and their image sizes, the liblp table of `super.img`,
the `boot`/`dtbo` entry bounds and the source SHA-256 of `super.img`, `boot.img`
and `dtbo.img`. It then backs up
the current `boot` and `dtbo` once to `/sdcard/HyperOS4-backup/` (fallback
`/tmp/HyperOS4-backup` only when `/sdcard` is not mounted). It does **not**
write `vbmeta`, `metadata`, `userdata`, bootloader, recovery, modem or EFS,
and it does not format data. The backup of `boot` and `dtbo` belongs to the
previous ROM; keep a copy on a microSD card or computer (a `/tmp` fallback is
lost on reboot).

## 3. Install in TWRP

1. Boot into TWRP. Recovery is not overwritten by this zip.
2. Check the model: it must be SM-G980F, SM-G981B or device `x1s`. The
   installer stops with code 3 on another model.
3. Optional extra backup: in TWRP, back up `boot` and `dtbo` now if you want
   a second copy. The installer also makes its own backup before writing.
4. **Format Data (recommended for a clean install).** If you come from
   another ROM, another data encryption or want a clean start, run
   **Wipe > Format Data** and confirm. This erases internal storage
   (`/sdcard`), including any zip and any `/sdcard/HyperOS4-backup` folder
   already there. Do this **before** flashing so the installer's fresh backup
   is written after the format and stays readable.
5. **Copy the zip again if needed.** After Format Data, copy
   `HyperOS4-S20.zip` back to the phone (or use the microSD card copy).
6. **Flash the zip.** Go to **Install**, select `HyperOS4-S20.zip`, and
   confirm the flash. Do not interrupt it and do not unplug the phone. The
   super write and its SHA-256 readback move several gigabytes and take
   time.
7. **Read the result.** Success ends with:

   ```
   done: super, boot and dtbo are written and read back
   ```

   and exit code 0. If TWRP reports another code, stop and read section 5
   before rebooting.
8. **Reboot to System.** The first boot can take several minutes. Keep the
   phone on the charger and wait before treating a long first start as a
   failure. On a clean data partition, the first-boot service applies the
   default animation scales 0.85, window blurs and 120 Hz preferences after
   `sys.boot_completed=1`. If you did not format data, existing settings are
   preserved by design (the first-boot script exits when
   `animator_duration_scale` already exists).

Logs written by the installer:

- `/tmp/hyperos4-update-binary.log`
- `/tmp/hyperos4-install-logical.log`

Backups written before the first partition write:

- `/sdcard/HyperOS4-backup/boot.img`
- `/sdcard/HyperOS4-backup/dtbo.img`

## 4. If the phone bootloops on first start

For exact capture commands and log interpretation, see
[`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md).

The first boot can be long, and Format Data plus the first HyperOS start take
time. Leave the phone on the charger for at least 10–15 minutes before
treating it as a bootloop. If it keeps restarting or stays on the boot
animation:

1. **Enter TWRP.** Hold **Volume Up + Power** until the phone restarts, then
   keep holding the recovery combination until TWRP opens. The zip does not
   write the recovery partition, so the existing TWRP remains available. If
   TWRP does not open, go to Download mode and restore the exact stock
   firmware for SM-G980F / SM-G981B with Odin (section 6.4).
2. **Check whether the installer finished.** In TWRP, read the flash result
   or the logs. A successful install ends with `done: super, boot and dtbo
   are written and read back` and exit code 0. If the install failed, note
   the error code and use section 5. The logs are in `/tmp/`; copy them to a
   microSD card through TWRP File Manager or pull them over ADB:

   ```sh
   adb pull /tmp/hyperos4-update-binary.log .
   adb pull /tmp/hyperos4-install-logical.log .
   ```

   For a kernel log, open the TWRP terminal and run:

   ```sh
   dmesg > /external_sd/dmesg.txt
   ```

3. **Format Data and retry.** If you did not format data before flashing,
   run **Wipe > Format Data** now and confirm. This erases `/sdcard`,
   including `/sdcard/HyperOS4-backup` and any zip stored on internal
   storage. Keep the zip and backups on a microSD card or computer; use the
   microSD zip (or copy the zip back), flash it again in TWRP, and reboot to
   System. If you already formatted before flashing, you can repeat this
   step; make sure the zip is on the microSD card first.
4. **Restore `boot` and `dtbo` if rolling back.** Use TWRP **Install >
   Install Image**: select `/sdcard/HyperOS4-backup/boot.img` for the
   **Boot** partition, and `/sdcard/HyperOS4-backup/dtbo.img` for the
   **Dtbo** partition. Never flash `boot.img` to `dtbo` or the reverse. If
   `/sdcard` was formatted after the backup was made, that backup folder is
   gone; use a copy kept on a microSD card or computer if you have one.
5. **Restore a bootable system.** Restoring `boot` and `dtbo` alone does not
   replace the HyperOS `super` partition. To roll back fully, restore
   `super` by flashing a previous ROM zip that replaces `super`,
   by flashing the `restore-v1.0.0` pack followed by a ROM zip (section 6.3),
   or by flashing matching Samsung stock firmware with Odin (section 6.4).
   `restore-v1.0.0` alone leaves an empty `super` table and no bootable
   Android system: the phone stays in TWRP.
6. **Keep the evidence.** Save the two installer logs, the TWRP `dmesg`
   output, the installer exit code and the `/sdcard/HyperOS4-backup/`
   contents before wiping or flashing again. They show whether the cause is
   a write/readback failure, a first-stage mount, SELinux, a vendor HAL or
   the data partition.

## 5. What the installer checks, in order

1. Phone model is SM-G980F, SM-G981B or device `x1s`.
2. The zip is readable and has `super.img`; `unzip`, `dd`, `sha256sum`, `od`,
   `awk`, `stat` and the other shell tools are present.
3. `update-binary` checks before any write that `boot.img` and `dtbo.img` are
   in the zip, fit the 61,865,984-byte `boot` and 8,388,608-byte `dtbo`
   partitions, have a line in `images.sha256`, and that their source SHA-256
   matches that line. A failure stops with code 37/41/44 before any write.
4. `check-super.sh` reads `FLASH-INFO.txt` from the zip and checks `FORMAT=1`,
   `VERSION`, `SUPER_PARTITION`, `SUPER_IMAGE`, `GROUP_NAME=main`,
   `GROUP_MAX`, `PARTITION_COUNT=6`, the six `PARTITION name size` lines and
   the `BOOT_PARTITION`, `BOOT_IMAGE`, `DTBO_PARTITION` and `DTBO_IMAGE`
   sizes. It reads the real `/dev/block/by-name/super`, `boot` and `dtbo`
   partition sizes, the `super.img`, `boot.img` and `dtbo.img` entry sizes
   and the liblp table of `super.img` (device `super`, group `main`, six
   partition names and sizes). It returns 0 or a distinct refusal code
   10 to 15 for `super` and 16 to 21 for `boot`/`dtbo`; `update-binary`
   propagates that code directly. Nothing is written on refusal.
5. `install-logical.sh` repeats the `FLASH-INFO.txt`, partition and liblp
   table checks (codes 47, 48, 49), checks the `super.img` fingerprint in
   `images.sha256` (code 41), verifies the source SHA-256 of `super.img`
   before writing (code 46), then backs up `boot` and `dtbo` once to
   `/sdcard/HyperOS4-backup/` (fallback `/tmp/HyperOS4-backup` only when
   `/sdcard` is not mounted; code 39), writes `super.img` once with `dd` and
   reads the written bytes back by SHA-256 (codes 45 and 46).
6. `update-binary` writes the already-checked `boot.img` and `dtbo.img`, then
   reads each back and compares it with `images.sha256` (codes 36 and 37).
   The scripts run with `sh -c`; no zip entry is decompressed into `/tmp`.

### Error codes

Each cause has its own code. `check-super.sh` exits 10 to 15 for `super` and
16 to 21 for `boot`/`dtbo` directly, and `update-binary` propagates those codes;
they are no longer merged into code 3.

| Code | Meaning | What to do |
|---:|---|---|
| 0 | Everything written and read back | Reboot to system |
| 3 | Wrong model, unreadable zip, missing entry/tool, or missing installer script | Check model and zip; copy the zip again; do not force another package; no partition was written |
| 10 | `super` partition smaller than `super.img` (`check-super.sh`) | Nothing written; do not retry on this phone |
| 11 | No `/dev/block/by-name/super` (`check-super.sh`) | Nothing written; the phone or recovery does not match this package |
| 12 | Size of `super` cannot be read (`check-super.sh`) | Nothing written; check TWRP and retry |
| 13 | `FLASH-INFO.txt` absent, invalid, unsupported `FORMAT`/`VERSION`, or missing/duplicate fields (`check-super.sh`). On the archived v1 zips, code `13` can also be the old 32-bit comparison: China `product=5522849792` or Global `product=3873439744` becomes negative and prints `super size check: FLASH-INFO PARTITION product is zero`. | Nothing written; use the complete v2 zip and verify its SHA-256. For the archived-v1 overflow refusal, see section 6.1 of [`docs/FLASH-PLAN.md`](FLASH-PLAN.md). |
| 14 | `FLASH-INFO.txt` size differs from the real partition, the zip entry or the built size, or partitions exceed `GROUP_MAX` (`check-super.sh`) | Nothing written; the zip or phone does not match; verify the published SHA-256 |
| 15 | liblp table missing or differs from `FLASH-INFO.txt` (device, group, count, names or sizes) (`check-super.sh`) | Nothing written; the super image is not the expected table; verify the published SHA-256 |
| 16 | No `/dev/block/by-name/boot` (`check-super.sh`) | Nothing written; the phone or recovery does not match this package |
| 17 | Size of `boot` cannot be read (`check-super.sh`) | Nothing written; check TWRP and retry |
| 18 | Boot size differs from `FLASH-INFO.txt` or the real `boot` partition, or `boot.img` is bigger than the partition (`check-super.sh`) | Nothing written; verify the published SHA-256 and that the phone matches the package |
| 19 | No `/dev/block/by-name/dtbo` (`check-super.sh`) | Nothing written; the phone or recovery does not match this package |
| 20 | Size of `dtbo` cannot be read (`check-super.sh`) | Nothing written; check TWRP and retry |
| 21 | Dtbo size differs from `FLASH-INFO.txt` or the real `dtbo` partition, or `dtbo.img` is bigger than the partition (`check-super.sh`) | Nothing written; verify the published SHA-256 and that the phone matches the package |
| 30 | Logical partition missing from the super table (per-image route) | Use the full zip with `super.img`; report the log |
| 31 | `dm` device exists but its name is not the expected one (reserved) | Stop; check TWRP and the log |
| 32 | Partition path is not a block device | Stop; check TWRP and the log |
| 33 | Partition size cannot be read | Stop; check TWRP and the log |
| 34 | Logical image missing from the zip or empty (per-image route) | Use the complete zip |
| 35 | Logical image bigger than its partition (per-image route) | Use the matching zip; do not write |
| 36 | `dd` failed while writing a partition (`super`, `boot` or `dtbo`) | Check storage; for `super` do not boot and restore; for `boot`/`dtbo` restore from backup |
| 37 | Source or readback SHA-256 differs (`boot`/`dtbo` before write; per-image; or readback after write) | Before write nothing was written; after a readback mismatch do not boot and restore from backup or stock firmware |
| 38 | Zeroing a partition tail failed (per-image route) | Stop and restore |
| 39 | `boot`/`dtbo` backup failed; nothing was written | Free space on `/sdcard`, check storage; no partition was changed |
| 40 | Zip path not set or not readable | Use TWRP Install or set a readable zip path |
| 41 | `images.sha256` has no fingerprint for an image | Nothing written; use the complete zip and verify its SHA-256 |
| 42 | No `super` partition or not a block device | Nothing written; the phone does not match this package |
| 43 | `super` size cannot be read | Nothing written; check TWRP and the log |
| 44 | `super`, `boot` or `dtbo` image bigger than its partition | Nothing written; do not retry on this phone |
| 45 | Writing `super.img` failed | Do not boot; restore `super` |
| 46 | `super.img` source SHA-256 differs before write, or readback differs after write | Source mismatch: nothing written. Readback mismatch: do not boot; restore `super` |
| 47 | `FLASH-INFO.txt` absent, invalid or inconsistent in `install-logical.sh`. In the archived v1 zips, code `47` can also be the same 32-bit overflow (`FLASH-INFO PARTITION product is zero (code 47)`). | Nothing written; use the complete v2 zip and verify its SHA-256. For the archived-v1 overflow refusal, see section 6.1 of [`docs/FLASH-PLAN.md`](FLASH-PLAN.md). |
| 48 | `FLASH-INFO.txt` super sizes differ from the real partition or zip in `install-logical.sh` | Nothing written; verify the published SHA-256 |
| 49 | liblp table missing or differs from `FLASH-INFO.txt` in `install-logical.sh` | Nothing written; verify the published SHA-256 |

## 6. Recovery and restoration

### 6.1 What the installer backs up

The installer backs up `boot` and `dtbo` once, before any partition write.
The folder is `/sdcard/HyperOS4-backup/`; it falls back to
`/tmp/HyperOS4-backup/` only when `/sdcard` is not mounted (a `/tmp` backup is
lost on reboot). It does not back up `super` or `userdata`. Formatting data in
TWRP erases `/sdcard`, including `/sdcard/HyperOS4-backup`. Keep a copy of
the backups and the zip on a microSD card or computer.

### 6.2 Restore `boot` or `dtbo`

1. Boot TWRP.
2. Choose **Install > Install Image**.
3. Choose `/sdcard/HyperOS4-backup/boot.img` and select the **Boot**
   partition, or choose `/sdcard/HyperOS4-backup/dtbo.img` and select the
   **Dtbo** partition.
4. Confirm the target partition before swiping. Do not flash a boot image to
   dtbo or the reverse.

### 6.3 Restore `super` with the `restore-v1.0.0` pack

The `restore-v1.0.0` release of
[`camzzz67/originos7-s20`](https://github.com/camzzz67/originos7-s20/releases/tag/restore-v1.0.0)
provides a small TWRP zip for `x1s`:

| Item | Value |
|---|---|
| Asset | `OriginOS7-restore-super-x1s.zip` |
| Size | 69 614 bytes |
| SHA-256 | `a4bcd685942f4d1155508906adf1b1aa39d8ede9f18e3b4c0a2a9098fdff60c1` |
| Writes | Only `/dev/block/by-name/super` |

Verify the asset SHA-256 before flashing. Some older notes at that tag quote
an earlier 69 622-byte build; the attached release asset above (69 614
bytes, SHA-256 `a4bcd685…`) is the reference.

The pack writes a valid **empty** dynamic partition table for the `x1s`
(zero extents for `system`, `system_ext`, `product`, `vendor` and `odm`). It
does not write `boot`, `dtbo`, `vbmeta`, `recovery`, bootloader, modem or
EFS and does not repair the GPT. It cannot boot Android by itself: the phone
stays in TWRP with no system. Flash a ROM zip after it, or continue to stock
firmware with Odin.

Use in TWRP: **Install > `OriginOS7-restore-super-x1s.zip` > confirm**, wait
for the success message, then flash a ROM zip (or go to section 6.4).

### 6.4 Full return to Samsung stock (Odin)

For a complete return to stock, use Samsung Odin with the exact stock
firmware for **SM-G980F** or **SM-G981B**:

1. Download the firmware matching your exact model and CSC (same or newer
   bootloader revision; never firmware for another model).
2. Boot the phone into Download mode.
3. Select **AP**, **BL**, **CP** and **CSC** in Odin. Use `HOME_CSC` to keep
   user data, or `CSC` to wipe data, matching the firmware package.
4. Do **not** enable **Nand Erase** or **Re-Partition**. Never use firmware
   for another model or a lower bootloader revision.
5. Let Odin finish and let the phone reboot. The first stock boot can take
   several minutes.

Stock Odin firmware restores `super`, `boot`, `dtbo` and the other stock
partitions. If the GPT or partitions are missing, Odin with the stock
firmware is the recovery path; `restore-v1.0.0` does not repair the GPT.

### 6.5 Failure cases

- **Code 3, 10–15, 39, 41, 42, 43, 44, 47–49 before any write:** no partition
  was replaced; only the backup folder may exist (if the backup step ran).
  Fix the cause and retry, or reboot the previous system.
- **Code 37 before write (source SHA-256 of `boot`/`dtbo`):** nothing was
  written; verify the published zip SHA-256 and use a complete copy.
- **Code 45:** the `super` write failed and `super` may be partial. Do not
  boot; restore `super` from `restore-v1.0.0` plus a ROM zip, your own raw
  `super` backup, or stock firmware with Odin.
- **Code 46:** source SHA-256 mismatch occurs before any write (nothing
  written). Readback mismatch occurs after writing `super`; do not boot and
  restore `super` as above.
- **Code 36 or 37 after `super` was written:** `install-logical.sh` writes
  and verifies `super` before `update-binary` writes `boot` and `dtbo`.
  `super` may already hold HyperOS. Restore `boot`/`dtbo` from
  `/sdcard/HyperOS4-backup/` and either reflash the zip or restore `super`
  from a ROM zip / `restore-v1.0.0` / stock firmware.
- **Per-image route codes 30–38:** these apply only when the zip carries the
  six separate images and no `super.img`. This release uses the `super.img`
  route.

## 7. First-boot checks on the phone

After the phone starts, these checks confirm the settings and branding
packaged in the zip:

```sh
adb shell mount | grep -E 'mi_ext|/odm '
adb shell getprop ro.mi.os.version.incremental
adb shell getprop ro.mi.xms.version.incremental
adb shell settings get global window_animation_scale
adb shell settings get global transition_animation_scale
adb shell settings get global animator_duration_scale
adb shell settings get global disable_window_blurs
adb shell settings get system peak_refresh_rate
adb shell settings get system min_refresh_rate
adb shell cmd overlay list | grep com.hyperos4
```

Expected results:

- `mi_ext` is mounted at `/mnt/vendor/mi_ext` and `odm` at `/odm`.
- `ro.mi.os.version.incremental` is `for x1s by tt:@flobrg59`.
- `ro.mi.xms.version.incremental` is empty.
- `window_animation_scale`, `transition_animation_scale` and
  `animator_duration_scale` are `0.85` after a clean data start.
- `disable_window_blurs` is `0`.
- `peak_refresh_rate` and `min_refresh_rate` are `120.0`.
- The overlay list marks `com.hyperos4.framework.overlay` and
  `com.hyperos4.settings.overlay` as enabled.

Also open **Settings > About phone** and check that the OS version row shows
`for x1s by tt:@flobrg59` with no suffix. Check the display refresh-rate
options, window blur and animation scale in Settings. If you changed an
animation scale in Developer options, reboot and confirm the user value
stays; the first-boot script only applies defaults once on a fresh settings
database.
