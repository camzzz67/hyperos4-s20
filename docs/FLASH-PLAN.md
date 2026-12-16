# Flash plan for Galaxy S20 `x1s` — HyperOS 4 `v1-hyperos4`

One page to follow in order with the S20 in TWRP. Target: Galaxy S20
`SM-G981B`, device `x1s`. The package also accepts `SM-G980F`.

**Factual status:** this ROM has never booted on a physical Galaxy S20. This
page is a phone test plan, not a promise that the phone will start. The
installer writes only `super`, `boot` and `dtbo`; it does not replace TWRP.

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

  The zip is `9 437 111 920` bytes (about 8.8 GiB). Keep at least that much
  free, plus room for the installer backup (about 67 MiB) and logs. If you
  keep the zip on a microSD card, check that mount too:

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
  ADB is not connected. On the PC, check the local zip before pushing it:

  ```sh
  sha256sum HyperOS4-S20.zip
  ```

  Expected SHA-256:
  `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7`.

  Run the PC commands from the folder that holds `HyperOS4-S20.zip` (in the
  build tree: `work/HyperOS4-S20.zip`).

Also keep the matching stock Samsung firmware for SM-G981B (or SM-G980F) and
Odin on the PC as the full return path.

## 2. Copy the zip and check it on the phone

Use a microSD card when possible: **Format Data** erases `/sdcard`, but not
`/external_sd`. TWRP mounts it at `/external_sd` on the reference build.

From the PC, push the zip to the microSD card:

```sh
adb push HyperOS4-S20.zip /external_sd/HyperOS4-S20.zip
```

Then, in **TWRP > Advanced > Terminal**, check the hash on the phone:

```sh
sha256sum /external_sd/HyperOS4-S20.zip
```

Expected line (hash followed by the path):

```text
4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7  /external_sd/HyperOS4-S20.zip
```

Expected SHA-256, written out:

**`4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7`**

If there is no microSD card, push to internal storage instead:

```sh
adb push HyperOS4-S20.zip /sdcard/HyperOS4-S20.zip
sha256sum /sdcard/HyperOS4-S20.zip
```

The expected hash is the same. With internal storage, Format Data erases the
zip; push it again after Format Data, or keep a copy on the PC.

Stop if `adb devices` is empty, the push fails, or the hash differs.

## 3. Install in TWRP

Follow this order:

1. **Optional but recommended for a clean start: format data manually.**
   In TWRP go to **Wipe > Format Data** and confirm. This erases `/sdcard`,
   including any zip or `/sdcard/HyperOS4-backup` folder already there. Do
   this **before** flashing so the installer makes its fresh backup after the
   format. The zip does not format data by itself. If you want to keep
   existing data/settings from the same base, you may skip this step; the
   installer will still back up `boot` and `dtbo`.
2. If the zip was on `/sdcard`, push it again from the PC and re-check the
   SHA-256 with the commands in section 2. If it is on `/external_sd`, it
   stays there.
3. **Flash the zip manually:** **Install**, select
   `HyperOS4-S20.zip` (from `/external_sd/HyperOS4-S20.zip` when on
   microSD), and confirm. Do not interrupt it.

   The zip then does these steps by itself, in order:

   - Checks model/device and the required tools.
   - Checks `boot.img`/`dtbo.img` entries, partition bounds, fingerprints and
     source SHA-256 before any write.
   - Runs `check-super.sh`: reads `FLASH-INFO.txt` from the zip and checks
     `FORMAT=1`, `VERSION`, `SUPER_PARTITION`, `SUPER_IMAGE`, `GROUP_NAME=main`,
     `GROUP_MAX`, `PARTITION_COUNT=6` and the six partition sizes against the
     real `/dev/block/by-name/super` and the real liblp table of `super.img`.
   - Runs `install-logical.sh`: repeats the `FLASH-INFO`/table checks, verifies
     the source SHA-256 of `super.img`, backs up the current `boot` and `dtbo`
     **once** to `/sdcard/HyperOS4-backup/` (fallback `/tmp/HyperOS4-backup`
     only when `/sdcard` is not mounted), writes `super.img` in one pass and
     verifies the SHA-256 readback.
   - Writes `boot.img` and `dtbo.img`, then verifies each SHA-256 readback.
   - Does not write `vbmeta`, `metadata`, `userdata`, bootloader, recovery,
     modem or EFS. It does not reboot automatically.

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
read [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md) for the full TWRP capture
block (pstore, `dmesg`, recovery log). The three most useful commands to run
first, from the PC while the phone is in TWRP, are:

```sh
adb pull /tmp/hyperos4-update-binary.log .
adb pull /tmp/hyperos4-install-logical.log .
adb shell 'getprop | grep -E "ro\.mi\.os\.version|ro\.boot\.em\.model|ro\.product\.device|sys\.boot_completed"'
```

The third command needs Android ADB to come up; if the phone does not reach
Android, use the TWRP capture block in `docs/BOOT-DIAGNOSTIC.md` instead.
Enter TWRP again with **Volume Up + Power** (hold until TWRP opens); TWRP is
not overwritten by this zip. If TWRP does not open, use Download mode and
Odin with the exact SM-G981B (or SM-G980F) stock firmware.

## 5. Rollback if it does not start

Do not wipe or reflash before saving the logs. The installer backs up
`boot` and `dtbo` once, before any write, in `/sdcard/HyperOS4-backup/`
(fallback `/tmp/HyperOS4-backup/` only if `/sdcard` was not mounted; `/tmp`
is RAM and is lost on reboot).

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
| 13 | `FLASH-INFO.txt` absent, invalid, unsupported `FORMAT`/`VERSION` or bad fields (`check-super.sh`). On published `v1-hyperos4-china`, code `13` can also be the old 32-bit shell comparison: `product=5522849792` becomes negative and the script prints `super size check: FLASH-INFO PARTITION product is zero`; see section 6.1. | Nothing written; use the complete zip and verify its SHA-256. For the `v1-hyperos4-china` overflow refusal, wait for the next build or use the workaround in section 6.1. |
| 14 | `FLASH-INFO.txt` sizes differ from partition/zip/expected size, or exceed `GROUP_MAX` (`check-super.sh`) | Nothing written; verify the published SHA-256 |
| 15 | liblp table missing or differs from `FLASH-INFO.txt` (`check-super.sh`) | Nothing written; verify the published SHA-256 |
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
| 47–49 | `FLASH-INFO.txt`/liblp table invalid or differs in `install-logical.sh`. In published `v1-hyperos4-china`, code `47` can also be the same 32-bit overflow (`FLASH-INFO PARTITION product is zero (code 47)`); see section 6.1. | Nothing written; use the complete zip and verify its SHA-256. For the `v1-hyperos4-china` overflow refusal, wait for the next build or use the workaround in section 6.1. |

Logs to read for any refusal: `/tmp/hyperos4-update-binary.log` and
`/tmp/hyperos4-install-logical.log`. Full details and recovery paths:
[`docs/INSTALL.md`](INSTALL.md) and
[`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md).

### 6.1 Published `v1-hyperos4-china` and sizes above 2 GiB (code 13)

Published release **`v1-hyperos4-china`** was built before the 32-bit overflow
fix. Its `check-super.sh` and `install-logical.sh` compare byte sizes with a
shell test such as `[ "$v" -gt 0 ]`. TWRP's `/sbin/sh` uses 32-bit signed
arithmetic, so `product=5522849792` (5.14 GiB in the China `FLASH-INFO.txt`)
becomes negative. The test fails and the release stops before writing anything
with:

```text
super size check: FLASH-INFO PARTITION product is zero
```

followed by `E1002: check-super.sh refused the install (code 13)` and exit code
13. This is a false refusal: a 5 GiB `product` partition is normal. The old
`install-logical.sh` inside the release has the same bug and would refuse with
code 47 and the same message. The corrected scripts in this repository compare
byte sizes with 64-bit `awk`.

The published `HyperOS4-S20.zip` was not rebuilt and is unchanged: size
`9424529990`, SHA-256
`7bedebef3552f70aee73e877f5996d21d8f9c048dab3a0947e16e12e47795a0e`, MD5
`5f24ad243b11db7a2d5fc28c78637241`, and its `images.sha256` are unchanged. Do
not edit the zip or `images.sha256`. The release page still describes
`v1-hyperos4-china` as published; the fix is in the repository for the next
build.

- **Wait for the next build:** the safest option. Do not retry
  `v1-hyperos4-china` on a phone where it stops with this message.
- **TWRP workaround with the corrected scripts from this repository:** this is
  a manual workaround, not a new release. The `v1-hyperos4-china`
  `update-binary` reads `check-super.sh` and `install-logical.sh` from the zip
  into shell variables and runs them with `sh -c`; it never leaves a `/tmp`
  copy that could be replaced. Pressing **Install** always runs the old
  scripts from the zip again, so do not press **Install** after replacing the
  `/tmp` copies: launch the corrected scripts by hand from the TWRP Terminal.
  This does not change the zip or `images.sha256`.

  1. On the PC, render the corrected `assets/check-super.sh` with the China
     release's `SUPER_IMAGE=9370075136` (the repository file carries the
     `EXPECTED_BYTES` build placeholder), then push both corrected scripts to
     `/tmp`:

     ```sh
     sed 's/^EXPECTED=EXPECTED_BYTES$/EXPECTED=9370075136/' \
       assets/check-super.sh > check-super.china.sh
     adb push check-super.china.sh /tmp/check-super.sh
     adb push assets/install-logical.sh /tmp/install-logical.sh
     adb shell chmod 0755 /tmp/check-super.sh /tmp/install-logical.sh
     ```

  2. In TWRP > Advanced > Terminal, run the corrected pre-write check, then
     the corrected installer. `install-logical.sh` verifies the source
     SHA-256, backs up `boot` and `dtbo` once to `/sdcard/HyperOS4-backup/`,
     writes `super` in one pass and reads it back; it does not write `boot` or
     `dtbo`:

     ```sh
     export ZIPFILE=/sdcard/HyperOS4-S20.zip
     sh /tmp/check-super.sh
     sh /tmp/install-logical.sh
     ```

     Wait for `super size check: ok, FLASH-INFO matches the table; 64 MiB
     stay free; boot and dtbo sizes match` and `done: super written in one
     pass, the six partitions are in its table`. Stop on any refusal; nothing
     was written before the check.

  3. Write and read back `boot` and `dtbo` from the verified China zip, then
     compare both hashes with the `boot.img` and `dtbo.img` lines of
     `images.sha256` in the zip:

     ```sh
     unzip -p "$ZIPFILE" boot.img | dd of=/dev/block/by-name/boot bs=4194304 conv=fsync,notrunc
     unzip -p "$ZIPFILE" dtbo.img | dd of=/dev/block/by-name/dtbo bs=4194304 conv=fsync,notrunc
     head -c 46051328 /dev/block/by-name/boot | sha256sum
     head -c 8388608 /dev/block/by-name/dtbo | sha256sum
     unzip -p "$ZIPFILE" images.sha256
     ```

     If a read-back hash differs, stop and restore the `boot`/`dtbo` backup
     (section 5). After both hashes match, reboot to System as in section 4.
