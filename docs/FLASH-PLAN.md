# Flash plan for Galaxy S20 `x1s` — HyperOS 4 v2 (`v2-hyperos4-china` / `v2-hyperos4`)

One page to follow in order with the S20 in TWRP. Target: Galaxy S20
`SM-G981B`, device `x1s`. The package also accepts `SM-G980F`.

**Factual status:** this ROM has never booted on a physical Galaxy S20. This
page is a phone test plan, not a promise that the phone will start. The
installer writes only `super`, `boot` and `dtbo`; it does not replace TWRP.
On 16 December 2026 the test phone was in TWRP with stock boot restored and
OriginOS v9 in `super`; the previous test was interrupted before a HyperOS
boot attempt.

## 0. Which zip to use

The rebuilt zips are **published** as the v2 releases: China
`v2-hyperos4-china` (recommended base) and Global `v2-hyperos4`. They contain
the corrected 64-bit scripts from `main`; no zip was rebuilt again for these
tags. Their internal `FLASH-INFO.txt` still says `VERSION=v1-hyperos4-china`
(China) and `VERSION=v1-hyperos4` (Global); the verifier expects that. The
older v1 zips are archived unchanged and still have the old 32-bit shell test
on `product` (code 13 / code 47).

| Package | File name | Size (bytes) | SHA-256 | MD5 | GoFile |
|---|---|---:|---|---|---|
| Published China `v2-hyperos4-china` (fixed scripts, recommended) | `HyperOS4-S20-china.zip` | 9 424 530 667 | `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` | `73eeb22b03db52996ee0b9bce787fc86` | <https://gofile.io/d/NYGyvabR> |
| Published Global `v2-hyperos4` (fixed scripts) | `HyperOS4-S20-global.zip` | 9 437 113 435 | `1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3` | `069d9ae447e1261d4521f6b3c45263d0` | <https://gofile.io/d/mIOZANBm> |
| Archived China `v1-hyperos4-china` (old scripts) | `HyperOS4-S20.zip` | 9 424 529 990 | `7bedebef3552f70aee73e877f5996d21d8f9c048dab3a0947e16e12e47795a0e` | `5f24ad243b11db7a2d5fc28c78637241` | <https://gofile.io/d/JBdFtiqH> |
| Archived Global `v1-hyperos4` (old scripts) | `HyperOS4-S20.zip` | 9 437 111 920 | `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7` | `bdd0963c15e17ffd1e2d6d8279bc72c3` | <https://gofile.io/d/TjKWW67I> |

For the next phone test use one of the **published v2 zips**, never a mix of
old and new scripts and never an archived v1 zip. The v2 zips keep the
published images byte for byte:
China `super.img` SHA-256 `fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2`,
Global `super.img` SHA-256 `2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e`,
China `boot.img` SHA-256 `bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd`,
Global `boot.img` SHA-256 `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56`,
common `dtbo.img` SHA-256 `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf`.
Both v2 zips pass `tools/audit-zip.sh --deep` (36 checks, 0 blocking) and
`tools/release/verify-zip.sh` against the published docs.

v2 installer hashes:

| Entry | China v2 | Global v2 |
|---|---|---|
| `check-super.sh` | 14 723 bytes, SHA-256 `9724d0b51cc8a88efd71a76d48aae9ab623ac4651803c6cbeeb1b9c74cac598f` | 14 723 bytes, SHA-256 `a9784330acb0a4ebbd305b67acb89d8044ece9c58c3956f479e5ad6e89eb75f1` |
| `install-logical.sh` | 16 508 bytes, `ace0728210a558297460c4a17db326ef4aa71a7d73d05dfe2aef123c75027b84` | same |
| `update-binary` | 7 286 bytes, `4595cd285843885adbf4a2d518292a2736e77a49ff25e3184bf16d49651dc039` | same |
| `updater-script` | 276 bytes, `976460cf8cfa87e357b8ca55d69bda6735d1ec994ed5b5800b340fea106b0545` | same |
| `FLASH-INFO.txt` | 4 486 bytes, `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d`, `VERSION=v1-hyperos4-china` | 4 369 bytes, `745bbca8c141c48c234069f5f0cebd47ac7f1e10a1a7a3d14e9b1688f9d9873e`, `VERSION=v1-hyperos4` |

`update-binary` is the shell installer without `OUTFD`, `ui_print` or `>&35`;
`check-super.sh` uses 64-bit `awk` and checks the real `boot`/`dtbo` partitions
and image sizes before any write (codes 16–21); `install-logical.sh` uses
equivalent 64-bit checks and codes 40–49.

## 1. Before you start

On the phone (TWRP is already installed and boots):

- Model and device. In **TWRP > Advanced > Terminal** run:

  ```sh
  getprop ro.boot.em.model
  getprop ro.product.device
  ```

  Expected: `SM-G981B` (or `SM-G980F`) and `x1s`. Another model is refused by
  the installer with code 3.

- Bootloader unlocked and TWRP ArtisanROM present. The reference build is
  TWRP ArtisanROM 3.7.1_12. Confirm that TWRP opens and that its Terminal has
  `unzip`, `dd`, `sha256sum`, `od`, `awk`, `stat` and `blockdev` (or the
  block-size sysfs entry). The zip cannot unlock the bootloader, install
  recovery or repair a broken TWRP.

- Free space in `/sdcard`. In the TWRP Terminal run:

  ```sh
  df -h /sdcard
  ```

  The Global v2 zip is `9 437 113 435` bytes (about 8.8 GiB); the China
  v2 zip is `9 424 530 667` bytes. Keep at least that much free, plus room
  for the installer backup (about 67 MiB) and logs. If you keep the zip on a
  microSD card, check that mount too:

  ```sh
  df -h /external_sd
  ```

- Battery and cable. Charge the S20 before starting. Use a working USB data
  cable for ADB; keep the phone on the charger during the flash and the first
  start. Do not unplug during the flash.

- PC side. Connect the phone in TWRP and run:

  ```sh
  adb devices
  ```

  `adb devices` must show the phone with state `device`; an empty list means
  ADB is not connected.   Choose the China or Global v2 zip and check the
  local zip before pushing it:

  ```sh
  sha256sum HyperOS4-S20-china.zip
  # or:
  sha256sum HyperOS4-S20-global.zip
  ```

  Expected SHA-256:

  - China v2 zip: `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14`
  - Global v2 zip: `1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3`

  Do not use the archived v1 old-script hashes
  (`7bedebef3552f70aee73e877f5996d21d8f9c048dab3a0947e16e12e47795a0e` and
  `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7`) for
  the v2 zips. If a hash differs, stop.

Also keep the matching stock Samsung firmware for SM-G981B (or SM-G980F) and
Odin on the PC as the full return path.

## 2. Copy the zip and check it on the phone

Use a microSD card when possible: **Format Data** erases `/sdcard`, but not
`/external_sd`. TWRP mounts it at `/external_sd` on the reference build.

From the PC, push the chosen v2 zip to the microSD card:

```sh
adb push HyperOS4-S20-china.zip /external_sd/HyperOS4-S20-china.zip
# or:
adb push HyperOS4-S20-global.zip /external_sd/HyperOS4-S20-global.zip
```

Then, in **TWRP > Advanced > Terminal**, check the hash on the phone:

```sh
sha256sum /external_sd/HyperOS4-S20-china.zip
# or:
sha256sum /external_sd/HyperOS4-S20-global.zip
```

Expected China line:

```text
6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14  /external_sd/HyperOS4-S20-china.zip
```

Expected Global line:

```text
1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3  /external_sd/HyperOS4-S20-global.zip
```

If there is no microSD card, push to internal storage instead:

```sh
adb push HyperOS4-S20-china.zip /sdcard/HyperOS4-S20-china.zip
sha256sum /sdcard/HyperOS4-S20-china.zip
```

Use the same name for the Global v2 zip if you chose it. The expected hash
is the same for the same file. With internal storage, Format Data erases the
zip; push it again after Format Data, or keep a copy on the PC.

Stop if `adb devices` is empty, the push fails, or the hash differs.

## 3. Install in TWRP

Follow this order:

1. **Optional but recommended for a clean start: format data manually.**
   In TWRP go to **Wipe > Format Data** and confirm.    This erases `/sdcard`,
   including any zip or `/sdcard/HyperOS4-backup` folder already there. Do
   this **before** flashing so the installer makes its fresh backup after the
   format. The zip does not format data by itself. If you want to keep
   existing data/settings from the same base, you may skip this step; the
   installer will still back up `boot` and `dtbo`.
2. If the zip was on `/sdcard`, push it again from the PC and re-check the
   SHA-256 with the commands in section 2. If it is on `/external_sd`, it
   stays there.
3. **Flash the v2 zip manually:** **Install**, select the v2 zip you chose,
   and confirm. Do not interrupt it.

   The zip then does these steps by itself, in order:

   - Checks model/device and the required tools.
   - Checks `boot.img`/`dtbo.img` entries, partition bounds, fingerprints and
     source SHA-256 before any write.
   - Runs `check-super.sh`: reads `FLASH-INFO.txt` from the zip and checks
     `FORMAT=1`, `VERSION`, `SUPER_PARTITION`, `SUPER_IMAGE`, `GROUP_NAME=main`,
     `GROUP_MAX`, `PARTITION_COUNT=6`, `BOOT_PARTITION`, `BOOT_IMAGE`,
     `DTBO_PARTITION`, `DTBO_IMAGE`, the six partition sizes, the real
     `/dev/block/by-name/super`, `boot` and `dtbo` sizes, and the real liblp
     table of `super.img`. It uses 64-bit `awk` comparisons.
   - Runs `install-logical.sh`: repeats the `FLASH-INFO`/table checks, verifies
     the source SHA-256 of `super.img`, backs up the current `boot` and `dtbo`
     **once** to `/sdcard/HyperOS4-backup/` (fallback `/tmp/HyperOS4-backup`
     only when `/sdcard` is not mounted), writes `super.img` in one pass and
     verifies the SHA-256 readback.
   - Writes `boot.img` and `dtbo.img`, then verifies each SHA-256 readback.
   - Does not write `vbmeta`, `metadata`, `userdata`, bootloader, recovery,
     modem or EFS. It does not reboot automatically.

   `update-binary` writes progress and errors to
   `/tmp/hyperos4-update-binary.log` with `echo`/`tee`; it does not use
   `OUTFD`, `ui_print` or a `>&35`-style updater descriptor, so the TWRP
   error from the sibling OriginOS boot-fix zip is not expected here.

4. **Wait for success.** The final line must be:

   ```text
   done: super, boot and dtbo are written and read back
   ```

   with exit code 0. The super write and readback move about 9 GiB and take
   time. If TWRP reports another code, stop, do not reboot, and read section
   6.

5. **When to unplug.** Keep the USB cable connected during the whole flash
   and readback. After the success line and exit code 0, the flash is done;
   you can unplug the cable, then keep the phone on the charger if needed.

6. **Reboot manually:** go to **Reboot > System**. The zip does not reboot the
   phone.

Installer logs (in TWRP RAM; copy them before rebooting if you need them):
`/tmp/hyperos4-update-binary.log` and `/tmp/hyperos4-install-logical.log`.
Backups: `/sdcard/HyperOS4-backup/boot.img` and
`/sdcard/HyperOS4-backup/dtbo.img`.

## 4. After the flash: first start

After **Reboot > System**, the first start can take several minutes. Leave
the phone on the charger for **at least 10–15 minutes** before treating it as
a bootloop. A long first start is not proof of failure by itself.

If the phone bootloops, stays on the boot animation, or shows a black screen,
read [`docs/BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md) for the one-page capture and
restore kit (script `tools/device/capture-boot-logs.sh` or TWRP terminal).
Capture `/sys/fs/pstore` first: another boot can overwrite it. Existing full
commands remain in [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md). The three
most useful commands to run first, from the PC while the phone is in TWRP,
are:

```sh
adb pull /tmp/hyperos4-update-binary.log .
adb pull /tmp/hyperos4-install-logical.log .
adb shell 'getprop | grep -E "ro\.mi\.os\.version|ro\.boot\.em\.model|ro\.product\.device|sys\.boot_completed"'
```

The third command needs Android ADB to come up; if the phone does not reach
Android, use [`docs/BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md) (or the TWRP capture
block in `docs/BOOT-DIAGNOSTIC.md`) instead.
Enter TWRP again with **Volume Up + Power** (hold until TWRP opens); TWRP is
not overwritten by this zip. If TWRP does not open, use Download mode and
Odin with the exact SM-G981B (or SM-G980F) stock firmware.

## 5. Rollback if it does not start

Do not wipe or reflash before saving the logs. Capture them first with
[`docs/BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md) (or
`bash tools/device/capture-boot-logs.sh` from a PC while the phone is in
TWRP); `/sys/fs/pstore` can be overwritten by another boot. The installer
backs up `boot` and `dtbo` once, before any write, in
`/sdcard/HyperOS4-backup/` (fallback `/tmp/HyperOS4-backup/` only if
`/sdcard` was not mounted; `/tmp` is RAM and is lost on reboot).

Check that the backups are present and readable from **TWRP > Advanced >
Terminal**:

```sh
ls -l /sdcard/HyperOS4-backup/boot.img /sdcard/HyperOS4-backup/dtbo.img
sha256sum /sdcard/HyperOS4-backup/boot.img /sdcard/HyperOS4-backup/dtbo.img
```

If the backups are in `/tmp/HyperOS4-backup`, use that path instead.

Restore them in TWRP with **Install > Install Image**:

1. Select `/sdcard/HyperOS4-backup/boot.img` and choose the **Boot**
   partition. Confirm.
2. Select `/sdcard/HyperOS4-backup/dtbo.img` and choose the **Dtbo**
   partition. Confirm. Never flash `boot.img` to `dtbo` or the reverse.

The equivalent exact Terminal commands are:

```sh
dd if=/sdcard/HyperOS4-backup/boot.img of=/dev/block/by-name/boot bs=4194304 conv=fsync,notrunc
dd if=/sdcard/HyperOS4-backup/dtbo.img of=/dev/block/by-name/dtbo bs=4194304 conv=fsync,notrunc
```

Restoring `boot` and `dtbo` does not replace the HyperOS `super` partition.
For a full return to the previous system:

- Flash a previous ROM zip that replaces `super`; or
- In TWRP **Install**, flash `OriginOS7-restore-super-x1s.zip` from the
  `restore-v1.0.0` release of `camzzz67/originos7-s20` (69 614 bytes, SHA-256
  `a4bcd685942f4d1155508906adf1b1aa39d8ede9f18e3b4c0a2a9098fdff60c1`), then
  flash a ROM zip. The restore pack alone leaves no bootable Android system;
  or
- Flash the exact Samsung stock firmware for SM-G981B (or SM-G980F) with Odin
  (AP, BL, CP and CSC or HOME_CSC; never Nand Erase or Re-Partition).

If `/sdcard` is formatted after the backup was made, the backup folder is
erased; keep a copy on microSD or PC.

## 6. Zip error codes

Except for codes 36, 37, 45 and 46 (write or readback failures), every
refusal happens before the first partition write. The code is written to
`/tmp/hyperos4-update-binary.log`. Messages from `install-logical.sh` are in
`/tmp/hyperos4-install-logical.log`; `check-super.sh` output is appended to
`/tmp/hyperos4-update-binary.log`.

| Code | Cause | What to do |
|---:|---|---|
| 0 | Success: images written and read back | Reboot to System |
| 3 | Wrong model/device, unreadable zip, missing entry or tool | Check model, re-push the zip, verify its SHA-256; nothing written |
| 10 | `super` partition smaller than `super.img` (`check-super.sh`) | Nothing written; do not retry on this phone |
| 11 | No `/dev/block/by-name/super` (`check-super.sh`) | Nothing written; phone/recovery mismatch |
| 12 | `super` size unreadable (`check-super.sh`) | Nothing written; check TWRP and retry |
| 13 | `FLASH-INFO.txt` absent, invalid, unsupported `FORMAT`/`VERSION`, or missing boot/dtbo fields (`check-super.sh`). On the archived **v1** zips, code `13` can also be the old 32-bit shell comparison on `product`: China `product=5522849792`, Global `product=3873439744`; the script prints `super size check: FLASH-INFO PARTITION product is zero`. See section 6.1. | Nothing written; use the published v2 zip and verify its SHA-256. For the archived-v1 overflow refusal, see section 6.1. |
| 14 | `FLASH-INFO.txt` sizes differ from partition/zip/expected size, or exceed `GROUP_MAX` (`check-super.sh`) | Nothing written; verify the zip SHA-256 |
| 15 | liblp table missing or differs from `FLASH-INFO.txt` (`check-super.sh`) | Nothing written; verify the zip SHA-256 |
| 16 | No `/dev/block/by-name/boot` (`check-super.sh`) | Nothing written; phone/recovery mismatch |
| 17 | `boot` partition size unreadable (`check-super.sh`) | Nothing written; check TWRP and retry |
| 18 | `boot` size differs from `FLASH-INFO.txt` or the real partition, or `boot.img` is bigger than the boot partition (`check-super.sh`) | Nothing written; do not retry on this phone |
| 19 | No `/dev/block/by-name/dtbo` (`check-super.sh`) | Nothing written; phone/recovery mismatch |
| 20 | `dtbo` partition size unreadable (`check-super.sh`) | Nothing written; check TWRP and retry |
| 21 | `dtbo` size differs from `FLASH-INFO.txt` or the real partition, or `dtbo.img` is bigger than the dtbo partition (`check-super.sh`) | Nothing written; do not retry on this phone |
| 30–35, 38 | Per-image route only (not used by this single-`super.img` zip) | Use the complete zip with `super.img`; read the log |
| 36 | `dd` failed while writing a partition | Check storage; if `super` or after `super` was written, do not boot; restore |
| 37 | Source or readback SHA-256 differs (`boot`/`dtbo` or per-image) | Before write: nothing written. Readback mismatch: do not boot; restore `boot`/`dtbo` and `super` or stock |
| 39 | `boot`/`dtbo` backup failed | Nothing written; free space on `/sdcard` or the backup storage and retry |
| 40 | Zip path not set or not readable | Use TWRP Install or a readable zip path |
| 41 | `images.sha256` has no line for an image | Nothing written; use the complete zip and verify its SHA-256 |
| 42 | No `super` partition or not a block device | Nothing written; phone or recovery does not match this package |
| 43 | `super` size unreadable | Nothing written; check TWRP and the log |
| 44 | `super`, `boot` or `dtbo` image bigger than its partition | Nothing written; do not retry on this phone |
| 45 | Writing `super.img` failed | Do not boot; restore `super` (section 5) |
| 46 | `super.img` source SHA-256 mismatch (nothing written) or readback mismatch (do not boot) | Source: verify zip. Readback: restore `super` (section 5) |
| 47–49 | `FLASH-INFO.txt`/liblp table invalid or differs in `install-logical.sh`. On the archived **v1** zips, code `47` can also be the same 32-bit overflow: `FLASH-INFO PARTITION product is zero (code 47)`; see section 6.1. | Nothing written; use the published v2 zip and verify its SHA-256. For the archived-v1 overflow refusal, see section 6.1. |

Logs to read for any refusal: `/tmp/hyperos4-update-binary.log` and
`/tmp/hyperos4-install-logical.log`. Full details and recovery paths:
[`docs/INSTALL.md`](INSTALL.md) and
[`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md).

### 6.1 Archived v1 zips and sizes above 2 GiB (codes 13 and 47)

The archived v1 zips were built before the 32-bit overflow fix. Their old
`check-super.sh` and `install-logical.sh` compare byte sizes with shell tests
such as `[ "$v" -gt 0 ]`. TWRP's `/sbin/sh` uses 32-bit signed arithmetic, so
`product` becomes negative:

- China v1: `product=5522849792` (5.14 GiB);
- Global v1: `product=3873439744` (3.61 GiB).

Both are above 2^31. The test fails before any write with:

```text
super size check: FLASH-INFO PARTITION product is zero
```

followed by `E1002: check-super.sh refused the install (code 13)` and exit
code 13. The old `install-logical.sh` in both v1 zips has the same bug and
would refuse with code 47 and the message:

```text
FLASH-INFO PARTITION product is zero (code 47)
```

The published v2 zips (`v2-hyperos4-china` and `v2-hyperos4`) contain the
corrected scripts with 64-bit `awk` comparisons and the complete
`FLASH-INFO.txt`. The archived v1 zips are unchanged: China `9424529990`
bytes, SHA-256 `7bedebef…`, MD5 `5f24ad24…`; Global `9437111920` bytes,
SHA-256 `4340add8…`, MD5 `bdd0963c…`. Do not edit an archived zip or its
`images.sha256`; use the v2 releases instead.

- **Use the published v2 zips:** China `HyperOS4-S20-china.zip` (9 424 530 667
  bytes, SHA-256 `6b6e457a…`, <https://gofile.io/d/NYGyvabR>) or Global
  `HyperOS4-S20-global.zip` (9 437 113 435 bytes, SHA-256 `1e4cbf3c…`,
  <https://gofile.io/d/mIOZANBm>), with the correct `FLASH-INFO.txt` inside
  each zip. Both pass the repository audit and verifier. Their internal
  `VERSION=` remains `v1-hyperos4-china` / `v1-hyperos4` because no zip was
  rebuilt again.
- **Historical workaround for the archived v1 China zip only:** the earlier
  manual TWRP workaround is not a release and is not needed with v2. Do not
  use it on the archived Global v1 zip: its `FLASH-INFO.txt` lacks the
  boot/dtbo fields. Prefer the published v2 zip.

## 7. Static boot check before the first start (16 December 2026)

Detailed measurements are in [`docs/STATE.md`](STATE.md), sections 9 and 10.

- **Boot image:** header v2, Linux `4.19.325-cip126-st10` kernel from
  LineageOS 24 with HyOS patches, 46 051 328 bytes, identical boot config in
  Global and China; ramdisk 2 195 608 bytes (LZ4 legacy) with Android 17
  `init` and `system/etc/fstab.exynos990`; DTB 342 016 bytes.
- **Logical mounts:** the ramdisk fstab has `first_stage_mount` rows for
  `system`, `system_ext`, `vendor`, `product`, `odm` (`/odm`) and `mi_ext`
  (`/mnt/vendor/mi_ext`, `nofail`). The `super` table has exactly these six
  read-only partitions in group `main`; no `_a`/`_b` suffix. All six EROFS
  images have `feature_incompat=0x0`, so they do not have the incompatible
  feature that blocked OriginOS v9 on 4.19.
- **Fstab path (static proof, 16 December 2026):** Android 17
  `FirstStageMount::Create()` calls `ReadDefaultFstab()` -> `GetFstabPath()`,
  which checks `/odm/etc/fstab.`, `/vendor/etc/fstab.`, then
  `/system/etc/fstab.`. The boot ramdisk has only
  `/system/etc/fstab.exynos990`, and DTB bootargs set
  `androidboot.hardware=exynos990`, so first stage reads that six-row ramdisk
  fstab (not the vendor one). Vendor init later runs `mount_all
  /vendor/etc/fstab.exynos990`, but `fs_mgr_mount_all()` skips every
  `first_stage_mount` row; the absent `odm` and `mi_ext` rows in the vendor
  fstab are never visited and nothing unmounts them. No vendor fstab change
  or image rebuild was made.
- **Drivers (static proof, 16 December 2026):** IKCONFIG extracted from the
  boot kernel has 2 109 `=y` options and 0 `=m`; the ramdisk and vendor tree
  contain no `.ko` files and no init script calls `insmod`/`modprobe`. Key
  display, touch, UFS, USB, audio, camera, Wi-Fi/Bluetooth, NFC, sensor,
  charger and modem drivers are built in. The build does not expect `.ko`
  modules from vendor; hardware probe and runtime behaviour remain unproven.
- **Unlike OriginOS v9:** the ramdisk `init` is Android 17 with the
  `first_stage_mount`/`switch_root` code path, not an Android 11 `init` that
  switches to a flat `system` image.
- **Unlike HyOS990:** HyperOS 4 does not use `snapuserd`,
  `toolbox_ramdisk`, `slotselect` or `_a`/`_b` suffixes. Its kernel contains
  `hyos_ab.c`, but cmdline is empty and the ramdisk has no `/hyos990.ab`
  marker, so A/B selection is not activated. Vendor props say
  `ro.build.ab_update=false` and `ro.boot.dynamic_partitions=true`.
- **SELinux (static proof, 16 December 2026):** vendor precompiled policy is
  version 30 (SHA-256 `77ff4cd4…`); the three hashes for system, system_ext
  and product match (`f12c5223…`, `7317f8cb…`, `26b1f582…`), the kernel
  accepts v30 (max 31), plat `file_contexts` maps `/system/bin/init` to
  `init_exec`, and the policy has
  `(typetransition kernel init_exec process init)`. All context files
  reference existing types (0 missing), and `vendor_init` plus its vendor
  rules are in the policy. Labels for the six partitions come from preserved
  EROFS `security.selinux` xattrs; first-stage init creates `/mnt/vendor` and
  `fs_mgr_create_canonical_mount_point()` creates `/mnt/vendor/mi_ext`.
  Runtime policy load, AVC denials and `vendor_init` service rules remain
  untested.
- **AVB/dm-verity:** `boot.img` has no AVB footer, fstabs no avb/verity
  flags, installer never writes `vbmeta` (`STATE.md` 11.2). No raw S20
  vbmeta dump/flags exists in repo, `originos7-s20` or HyperOS docs
  (OriginOS pack: 9 936 bytes, "verification disabled", SHA unknown); `flags=3` is HyOS990 S20+ only, **not proven**. Read-only TWRP
  `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta`; PC
  `adb exec-out 'dd if=/dev/block/by-name/vbmeta bs=1 skip=120 count=4 2>/dev/null' > vbmeta-flags.bin`
  (4 bytes at offset 120, expected `00 00 00 03`; read-only). AVB risk excluded only if flags=3.
- **`/data` metadata encryption:** fstabs use `metadata_encryption=aes-256-xts`
  + inlinecrypt; kernel has `DM_DEFAULT_KEY`, `BLK_INLINE_ENCRYPTION`, FBE,
  Exynos FMP; `mke2fs`, `e2fsdroid`, `make_f2fs`, `fsck.f2fs`, `vold`,
  `keystore2`, keymaster 4.0, TEEGRIS, libs resolve; vendor prop forces
  options version 2. First-boot path complete for empty/wiped `/data` + valid/wiped `/metadata`. HyOS990 confirms S20+
  first encrypted boot. S20 runtime and `/metadata`/`/data` state unproven;
  no zip rebuilt (`STATE.md` 12).
- **Still to prove on a real phone:** first-stage mount of six logical
  partitions from real `super`; Android 17 `init` from this `boot.img`
  without `vendor_boot`/`init_boot`; actual vbmeta flags (read-only above),
  `/data` metadata-encryption first boot and `/metadata`/`userdata` state,
  runtime SELinux/AVC and `vendor_init` rules; display, touch, storage,
  radio, audio, camera, fingerprint, Wi-Fi/Bluetooth, calls/data, reboot
  stability. Static questions are settled (`STATE.md` 10-12); runtime untested.
- **Logs on a failed test:** follow [`docs/BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md)
  and `tools/device/capture-boot-logs.sh`: capture `/sys/fs/pstore` before
  rebooting, then restore stock `boot`/`dtbo` and `super`.
