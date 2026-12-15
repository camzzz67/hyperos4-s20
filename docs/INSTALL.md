# Install HyperOS 4 on Galaxy S20 (x1s)

This guide is in English. It describes the shell zip built for the Galaxy S20
`x1s` (SM-G980F / SM-G981B, Exynos 990) with TWRP.

Important: the zip is a local release candidate. It passed the static audit,
but it was not flashed and not booted on a phone in this workspace. No GitHub
release has been published. Read `docs/RELEASE-HYPEROS4.md` for the full
release record and the port status.

## 1. Package

| Item | Value |
|---|---:|
| File | `work/HyperOS4-S20.zip` |
| Size | 9 437 106 597 bytes |
| SHA-256 | `1f46330e07387d35a8e26d3934dd4586b39e7fd4b410bedd9bd7cc7c25e547d1` |
| SHA-256 (previous build) | `149438412bedcaffcf44f806cb0c10218e9a19a9c2bbddac55e33bef303cb8fb` |
| MD5 | `6312b09a57187a939945e5efd564cdf7` |
| Audit | PASS, 29 checks |

Supported phone: Samsung Galaxy S20 `x1s`, models SM-G980F and SM-G981B.
Another model or device is refused by the installer with code 3.

The installer needs a TWRP recovery that provides the shell commands `unzip`,
`dd`, `sha256sum` and `blockdev` (or the equivalent block size sysfs entry).
It never runs `lpmake` on the phone.

## 2. Before you start

1. Back up your data, photos and any files on internal storage. Formatting
   data in TWRP erases `/sdcard`, including the installer backups and the zip
   if the zip is stored there.
2. Keep a matching stock firmware package for the SM-G981B/SM-G980F and
   Odin ready, in case you need to restore `super`, `boot` or `dtbo`.
3. Charge the phone. Do not disconnect it during the flash.
4. Verify the zip on a computer before copying it to the phone:

```
sha256sum HyperOS4-S20.zip
md5sum HyperOS4-S20.zip
```

The SHA-256 must be
`1f46330e07387d35a8e26d3934dd4586b39e7fd4b410bedd9bd7cc7c25e547d1` and the
MD5 must be `6312b09a57187a939945e5efd564cdf7`.

5. Put the zip on a microSD card if you can. This keeps it available if you
   format data in TWRP. The installer searches the current `ZIPFILE`, then
   `/tmp/*.zip`, `/sdcard/*.zip` and `/external_sd/*.zip` for a zip that has
   `super.img`.

What the zip writes:

- `super.img` to `/dev/block/by-name/super` in one pass (6 logical
  partitions: `system`, `system_ext`, `product`, `mi_ext`, `vendor`, `odm`);
- `boot.img` to `/dev/block/by-name/boot`;
- `dtbo.img` to `/dev/block/by-name/dtbo`.

It also backs up the current `boot` and `dtbo` to `/sdcard/HyperOS4-backup/`
before the first write. It does not write `vbmeta`, `metadata`, `userdata`,
bootloader, recovery, modem or EFS, and it does not format data.

## 3. Install in TWRP

1. Boot into TWRP.
2. Check the model in TWRP if you are not sure: it must be SM-G980F,
   SM-G981B or device `x1s`. The installer stops with code 3 on another
   model.
3. Optional backup: make a TWRP backup of `boot` and `dtbo` now if you want a
   second copy. The installer makes its own backup before writing.
4. If you come from another ROM or need a clean start, run Wipe > Format Data
   in TWRP. This erases internal storage (`/sdcard`). Copy the zip to the
   phone again after formatting, or use the microSD card.
5. Go to Install, select `HyperOS4-S20.zip`, and confirm the flash. Do not
   interrupt it and do not unplug the phone. The super write and its read-back
   move several gigabytes and take time.
6. Read the output on the screen. Success ends with `done: super, boot and
   dtbo are written and read back` and exit code 0.
7. Reboot to System. The first boot may take several minutes. If it does not
   start, keep the phone in recovery and read the logs below; this build is
   not tested on a phone.

Logs written by the installer:

- `/tmp/hyperos4-update-binary.log`
- `/tmp/hyperos4-install-logical.log`

Backups written before the first partition write:

- `/sdcard/HyperOS4-backup/boot.img`
- `/sdcard/HyperOS4-backup/dtbo.img`

## 4. What the installer checks, in order

1. Phone model is SM-G980F, SM-G981B or device `x1s`.
2. The zip is readable and has `super.img`; `unzip`, `dd` and `sha256sum`
   are present.
3. `boot` and `dtbo` are backed up to `/sdcard/HyperOS4-backup/`.
4. `check-super.sh` reads the real super partition size and checks that it is
   at least 9 382 658 048 bytes. The script is run without decompressing it
   into `/tmp`.
5. `install-logical.sh` checks that `/dev/block/by-name/super` is a block
   device, reads its size, checks `super.img` is not bigger than the
   partition, reads the expected SHA-256 from `images.sha256`, writes
   `super.img` once with `dd`, and reads the written bytes back by SHA-256.
6. `update-binary` writes `boot.img` and `dtbo.img`, then reads each back and
   compares it with `images.sha256`.

## 5. Error codes and what to do

`check-super.sh` uses codes 10, 11 and 12 internally; `update-binary` reports
a refusal from it as code 3.

Main installer codes:

| Code | Meaning | What to do |
|---:|---|---|
| 0 | Everything written and read back | Reboot to system |
| 3 | Wrong model, unreadable zip, missing entry/tool, or super size check refused | Check model and zip; copy the zip again; do not force another package |
| 30 | Logical partition missing from table | Use a full zip with `super.img`; report the log |
| 32 | Partition path is not a block device | Stop; check TWRP and the log |
| 33 | Partition size cannot be read | Stop; check TWRP and the log |
| 34 | Logical image missing from zip | Use the complete zip |
| 35 | Logical image bigger than its partition | Use the matching zip; do not write |
| 36 | `dd` failed while writing a partition | Check storage and retry; see recovery below |
| 37 | Read-back SHA-256 mismatch | Do not boot; see recovery below |
| 38 | Zeroing a tail failed | Per-image route only; stop and restore |
| 39 | Backup failed, nothing was written | Free space on `/sdcard`, check storage; no partition was changed |
| 40 | Zip path not readable | Use TWRP Install or set a readable zip path |
| 41 | No fingerprint for an image in `images.sha256` | Use the complete zip; nothing after the refusal should be trusted |
| 42 | No `super` partition or not a block device | Stop; the phone does not match this package |
| 43 | Super size cannot be read | Stop; check TWRP and the log |
| 44 | `super.img` is bigger than the super partition | Nothing was written; do not retry on this phone |
| 45 | Writing `super.img` failed | Do not boot; restore `super` |
| 46 | Read-back of `super` differs from `images.sha256` | Do not boot; restore `super` |

## 6. Recovery and restoration

The installer backs up `boot` and `dtbo` before any write. It does not back up
`super` or `userdata`.

Restore `boot` or `dtbo`:

1. Boot TWRP.
2. Use Install > Install Image.
3. Choose `/sdcard/HyperOS4-backup/boot.img` and select the Boot partition,
   or choose `/sdcard/HyperOS4-backup/dtbo.img` and select the Dtbo partition.
4. Confirm the target partition before swiping. Do not flash a boot image to
   dtbo or the reverse.

Restore `super`:

- Flash the matching stock Samsung firmware with Odin, or restore your own
  TWRP/raw backup of `super`. Do not use firmware for another model or
  bootloader revision.
- If the installer stopped at code 3, 39 or 44 before the super write, no
  partition was changed. Fix the cause and retry, or simply reboot the old
  system.
- If it stopped at code 36, 37 or 41 after the super write, restore `boot`
  and `dtbo` from the backup, then either flash the zip again or restore
  `super` from stock firmware or your own backup.
- If it stopped at code 45 or 46, the super write or its read-back failed. Do
  not boot the phone in that state. Restore `super` from stock firmware or
  your own backup.
- If you formatted data in TWRP, `/sdcard` was erased, including
  `/sdcard/HyperOS4-backup`. Use the copy of the zip and backups kept on a
  microSD card or computer.

No phone, flash or GitHub release was produced by this repository step. The
zip is ready for a separate, deliberate test with a matching TWRP recovery.
