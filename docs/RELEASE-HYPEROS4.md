# Release record: HyperOS 4 TWRP zip for Galaxy S20 (x1s)

Date: 15 December 2026. Target: Galaxy S20 `x1s` (SM-G980F / SM-G981B,
Exynos 990).

Status: local release candidate at `work/HyperOS4-S20.zip`. The zip passed its
audit on this machine. No GitHub release was published, nothing was flashed,
and no phone was used. The build has not been tested on a phone; see
`docs/STATE.md` for the port status.

This build includes the settings and branding changes: the OS version string
in Settings > About phone, default animation scales of 0.85, 120 Hz, and native
blur. See `docs/SETTINGS.md` for the property, the overlays, the first-boot
script and the verification commands. The images `product.img` and
`mi_ext.img` contain these changes; the final step also rebuilt
`boot-hyos990-x1s.img` to mount `odm` and `mi_ext` in the first-stage fstab,
then rebuilt `super.img` (byte-identical) and the zip.

## 1. Identity of the zip

| Item | Value |
|---|---:|
| Path | `work/HyperOS4-S20.zip` |
| Size | 9 437 106 597 bytes |
| SHA-256 | `1f46330e07387d35a8e26d3934dd4586b39e7fd4b410bedd9bd7cc7c25e547d1` |
| MD5 | `6312b09a57187a939945e5efd564cdf7` |
| Audit | PASS, 29 checks, 0 blocking problem |
| Audit command | `bash tools/audit-zip.sh work/HyperOS4-S20.zip` |

The audit also refuses a test zip whose `update-binary` decompresses an entry
into `/tmp`: that fixture returned REFUS (exit 1) with the `/tmp` message.

## 2. Contents of the zip

The zip has nine entries. The three image files are stored uncompressed; the
small text files are deflated.

| Entry | Size (bytes) | Role |
|---|---:|---|
| `super.img` | 9 382 658 048 | One raw super image with six logical partitions |
| `boot.img` | 46 051 328 | Copy of `work/out/boot-hyos990-x1s.img` (first-stage `odm` and `mi_ext` fstab entries) |
| `dtbo.img` | 8 388 608 | Copy of the LineageOS 24.0 `x1s` `dtbo.img` |
| `images.sha256` | 257 | Digests and sizes of `super.img`, `boot.img`, `dtbo.img` |
| `check-super.sh` | 1 363 | Pre-write super partition size check (`EXPECTED=9382658048`) |
| `install-logical.sh` | 8 300 | Writes `super.img` in one pass, then reads it back |
| `FLASH-INFO.txt` | 1 933 | Human-readable summary of the flash |
| `META-INF/com/google/android/update-binary` | 6 799 | Shell installer, exact copy of `assets/update-binary` |
| `META-INF/com/google/android/updater-script` | 276 | Stub with no `package_extract_file` for `super.img` |

Image inputs and hashes:

| Entry | Source | Size (bytes) | SHA-256 |
|---|---|---:|---|
| `super.img` | `work/out/super.img` | 9 382 658 048 | `e882c1cc7c629ed1d40595c9ed46f333e88d6557f73a90070d45b84cf85ad4a2` |
| `boot.img` | `work/out/boot-hyos990-x1s.img` | 46 051 328 | `2f549088d391af0d954aef63cd1fc82a99fd6694bcbbbfadb0dd950dda298daa` |
| `dtbo.img` | `work/los/dtbo.img` (LineageOS 24.0 `x1s`, 2026-12-11) | 8 388 608 | `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` |
| `product.img` (inside `super.img`) | `work/out/product.img` | 3 873 406 976 | `f0fab67bca7fcfe27a9487dff027ace35392ae247842eb28bffe0ba64a2f407c` |
| `mi_ext.img` (inside `super.img`) | `work/out/mi_ext.img` | 1 202 462 720 | `f40d7e0e344ee671eaccddb427abe79d6f38285af3cfeb9c7fd6a4ec8891775b` |

`images.sha256` uses the format `sha256  size  name` and has one line for
each of the three images. `check-super.sh` is generated from
`assets/check-super.sh` with `EXPECTED_BYTES` replaced by 9 382 658 048.

The installer in `META-INF` is copied from this repository's
`assets/update-binary`, never from another pack. The audit compares its
SHA-256 with `assets/update-binary` and refuses a mismatch. The
`updater-script` is a comment-only stub; it has no `package_extract_file` for
`super.img`.

### Table inside `super.img`

The super image has one group `main`, alignment 1 MiB, and six readonly
logical partitions:

| Partition | Table size (bytes) | Start sector |
|---|---:|---:|
| `system` | 740 294 656 | 2 048 |
| `system_ext` | 720 371 712 | 1 447 936 |
| `product` | 3 873 439 744 | 2 854 912 |
| `mi_ext` | 1 202 716 672 | 10 420 224 |
| `vendor` | 249 561 088 | 12 769 280 |
| `odm` | 1 048 576 | 13 256 704 |

The partitions use 6 787 432 448 bytes (6 473 MiB) of the 9 432 989 696-byte
group. The group keeps 2 645 557 248 bytes (2 523 MiB) free, and `super.img`
keeps a 54 525 952-byte (52 MiB) margin below the 9 437 184 000-byte device
partition. See `docs/SUPER-ASSEMBLY.md` for the full `lpdump` and verification
record.

## 3. What the installer does and writes

`update-binary` runs in this order:

1. Checks the phone model: SM-G980F or SM-G981B, or device `x1s`; another
   model stops with code 3.
2. Finds the zip (`ZIPFILE` or one of `/tmp/*.zip`, `/sdcard/*.zip`,
   `/external_sd/*.zip` with `super.img`) and checks that `unzip`, `dd` and
   `sha256sum` exist.
3. Backs up `boot` and `dtbo` to `/sdcard/HyperOS4-backup/boot.img` and
   `/sdcard/HyperOS4-backup/dtbo.img`. Failure stops with code 39 before any
   partition write.
4. Runs `check-super.sh`: it reads the real size of `/dev/block/by-name/super`
   and refuses when the partition is smaller than 9 382 658 048 bytes or its
   size cannot be read. The shell script is read into a variable and run with
   `sh -c`; no entry is decompressed into `/tmp`.
5. Runs `install-logical.sh` with the zip path exported. In this zip the super
   route is used: check that `/dev/block/by-name/super` exists and is a block
   device, read its size, check `super.img` is not bigger than the partition,
   read the expected SHA-256 from `images.sha256`, write `super.img` once with
   `dd bs=4194304 conv=fsync,notrunc`, then read the first 9 382 658 048 bytes
   back and compare SHA-256.
6. Writes `boot.img` to `/dev/block/by-name/boot` and `dtbo.img` to
   `/dev/block/by-name/dtbo`, then reads each back by SHA-256 against
   `images.sha256`.

It writes only these three targets:

| Target | Image | Bytes written |
|---|---|---:|
| `/dev/block/by-name/super` | `super.img` | 9 382 658 048 |
| `/dev/block/by-name/boot` | `boot.img` | 46 051 328 |
| `/dev/block/by-name/dtbo` | `dtbo.img` | 8 388 608 |

It does **not** write `vbmeta`, `metadata`, `userdata`, `bootloader`,
`recovery`, `modem`, `EFS` or any other partition. It does not format or wipe
data, does not run `lpmake`, and does not create or change a partition table
outside the one embedded in `super.img`. The logs are
`/tmp/hyperos4-update-binary.log` and `/tmp/hyperos4-install-logical.log`.

## 4. Error codes

`check-super.sh` (run before `install-logical.sh`):

| Code | Meaning |
|---:|---|
| 0 | The real super partition is at least as large as `super.img` |
| 10 | The super partition is smaller than the image |
| 11 | No `/dev/block/by-name/super` on the phone |
| 12 | The size of the super partition cannot be read |

`update-binary` turns any refusal from `check-super.sh` into its own code 3.

`update-binary` main codes:

| Code | Meaning |
|---:|---|
| 0 | All checks passed; `super`, `boot` and `dtbo` written and read back |
| 3 | Wrong model, unreadable zip, missing tool or entry, or `check-super.sh` refusal |
| 36 | `dd` failed while writing `boot.img` or `dtbo.img` |
| 37 | `boot.img` or `dtbo.img` read-back SHA-256 differs from `images.sha256` |
| 39 | Backup folder, `boot` backup or `dtbo` backup failed; nothing written |
| 41 | `images.sha256` has no line for `boot.img` or `dtbo.img` |

Codes 30 to 46 from `install-logical.sh` are passed through unchanged:

| Code | Meaning |
|---:|---|
| 30 | A logical partition is missing from the super table (per-image route) |
| 31 | A dm device exists but its `dm/name` is not the expected one (reserved) |
| 32 | The resolved partition path is not a block device |
| 33 | The size of a logical partition cannot be read |
| 34 | A logical image is missing from the zip or empty (per-image route) |
| 35 | A logical image is bigger than its partition |
| 36 | `dd` failed while writing a logical partition |
| 37 | Read-back SHA-256 differs from the build fingerprint |
| 38 | Zeroing the tail of `vendor` or `odm` failed (per-image route) |
| 39 | The `boot`/`dtbo` backup inside `install-logical.sh` failed |
| 40 | `ZIPFILE` is not set or not readable |
| 41 | `images.sha256` has no fingerprint for the image |
| 42 | No `super` partition, or it is not a block device |
| 43 | The size of `super` cannot be read |
| 44 | `super.img` is bigger than the super partition |
| 45 | The write of `super.img` failed |
| 46 | The read-back SHA-256 of `super` differs from `images.sha256` |

## 5. Recovery and restoration

Before the first write, the installer saves the original `boot` and `dtbo` to
`/sdcard/HyperOS4-backup/boot.img` and
`/sdcard/HyperOS4-backup/dtbo.img`. It does **not** save a copy of the old
`super`. Keep the stock firmware and, if wanted, your own TWRP backup of
`super` before flashing.

- To restore `boot` or `dtbo`: in TWRP use Install > Install Image and choose
  `/sdcard/HyperOS4-backup/boot.img` or `dtbo.img` for the matching
  partition. Do not choose the wrong partition.
- To restore `super`: flash the matching stock Samsung firmware with Odin, or
  restore your own `super` backup. Do not use firmware for another model or
  bootloader revision.
- If the install stops with code 3, 39 or 44 before the super write, no
  partition was changed; only the backups exist. Fix the cause and retry.
- If the install stops at code 36, 37 or 41 after the super write, `super` has
  already been replaced. Restore `boot` and `dtbo` from the backup, then either
  reflash the zip or restore `super` from your own backup or stock firmware.
- If the install stops at code 45 or 46, the super write or its read-back
  failed. Do not boot this state; restore `super` from stock firmware or your
  own backup.
- `userdata` is not touched by the installer. If you format data in TWRP, do
  it knowingly: it erases `/sdcard`, including the backup folder and any zip
  stored there. Keep a copy of the zip and the backups on a microSD card or a
  computer.

After a successful install, the first boot may take several minutes. This
build was not booted on a phone in this workspace, so no boot claim is made.

## 6. Rebuilding the zip

The zip was staged from the verified images and the repository assets, with
fixed timestamps, stored images and deflated text files:

```
cp assets/check-super.sh pkg/check-super.sh
sed -i 's/EXPECTED_BYTES/9382658048/' pkg/check-super.sh
cp assets/install-logical.sh pkg/install-logical.sh
cp assets/update-binary pkg/META-INF/com/google/android/update-binary
cp assets/updater-script pkg/META-INF/com/google/android/updater-script
cp work/out/super.img pkg/super.img
cp work/out/boot-hyos990-x1s.img pkg/boot.img
cp work/los/dtbo.img pkg/dtbo.img
```

`images.sha256` is then written with `sha256  size  name` for the three
images, `FLASH-INFO.txt` is copied into the package, all files get a fixed
timestamp, and the archive is made with `zip -X` (images with `-0`, text files
with `-9`). Finally run `bash tools/audit-zip.sh work/HyperOS4-S20.zip` and
publish nothing unless the audit returns PASS.
