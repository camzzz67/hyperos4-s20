# Download HyperOS 4 for Galaxy S20 (`x1s`) — v1-hyperos4

Published 16 December 2026.

> **Warning: this ROM has never booted on a Galaxy S20.** It was built and
> verified offline only. No phone was used, nothing was flashed, and no
> physical boot, display, radio, audio, camera or fingerprint test has been
> done. Keep a backup and a way back to stock firmware before flashing.

## Download

- **GoFile (direct file):** <https://gofile.io/d/TjKWW67I>
- **GitHub release `v1-hyperos4`:**
  <https://github.com/camzzz67/hyperos4-s20/releases/tag/v1-hyperos4>
- **Release record and installation guide:**
  [`docs/RELEASE-HYPEROS4.md`](RELEASE-HYPEROS4.md),
  [`docs/INSTALL.md`](INSTALL.md)
- **First-boot diagnostic plan:**
  [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md)

GitHub release assets are limited to 2 GiB, so the 9.4 GB zip is hosted on
GoFile. The GitHub release also attaches `FLASH-INFO.txt` and carries the
same sizes, hashes and link.

## File identity

| Item | Value |
|---|---:|
| File | `HyperOS4-S20.zip` |
| Size | 9 437 111 920 bytes |
| SHA-256 | `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7` |
| MD5 | `bdd0963c15e17ffd1e2d6d8279bc72c3` |
| Audit | PASS, 36 checks, 0 blocking problems |
| `FLASH-INFO.txt` | 3 791 bytes, inside the zip and attached to the GitHub release |

Check the file on a computer before flashing:

```sh
sha256sum HyperOS4-S20.zip
md5sum HyperOS4-S20.zip
```

Downloaded-file verification (16 December 2026): the file served by the GoFile
download page was fetched from the storage server (HTTP 206/200 range support,
9 437 111 920 bytes) and re-hashed. Its SHA-256 is
`4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7` and its
MD5 is `bdd0963c15e17ffd1e2d6d8279bc72c3`; both match the local zip
byte-for-byte. The upload response was HTTP 200 with status `ok`, returned
size 9 437 111 920 bytes and returned MD5
`bdd0963c15e17ffd1e2d6d8279bc72c3`; the download page returned HTTP 200. The
link is recorded in `reports/release-url-hyperos4.txt`.

## What the zip contains

- One raw `super.img` (9 382 658 048 bytes) with six readonly logical
  partitions in group `main`: `system`, `system_ext`, `product`, `mi_ext`,
  `vendor`, `odm`.
- `boot.img` 46 051 328 bytes: Linux 4.19.325 `x1s` kernel, legacy-LZ4
  ramdisk whose first-stage `fstab.exynos990` mounts `odm` at `/odm` and
  `mi_ext` at `/mnt/vendor/mi_ext`.
- `dtbo.img` 8 388 608 bytes: LineageOS 24.0 `x1s` nightly 2026-12-11 image.
- `images.sha256`, `check-super.sh`, `install-logical.sh`, `FLASH-INFO.txt`,
  `META-INF/com/google/android/update-binary` and
  `META-INF/com/google/android/updater-script`.
- HyperOS 4 base `OS4.0.1.0.XPCMIXM` (`pudding_global`) images on the
  LineageOS 24.0 `x1s` vendor and kernel, with the BPF 4.19 APEX fixes, the
  QBT2000 fingerprint HAL/extension, the display-feature HAL, the HyperOS perf
  HAL, the Broadcom Wi-Fi SAE overlays, the 120 Hz / 0.85 animation overlays
  and the branding `for x1s by tt:@flobrg59`.
- Google Mobile Services and the Play Store remain in the images; no package
  was removed.

## What it does not contain

- No root patch (no Magisk, KernelSU or APatch). Root is a separate step; the
  boot image is a 4.19 non-GKI kernel and can be patched separately.
- No `vbmeta`, `metadata`, `userdata`, bootloader, recovery, modem or EFS
  image; the installer writes only `super`, `boot` and `dtbo`.
- No MIVI camera adapter, no AIDL graphics V2 / legacy gralloc path, no
  HIDL 6.0 audio module and no VNDK 30 layer.
- No fix for IMS VoLTE/VoWiFi, eSIM data, Play Integrity Device/Strong,
  Widevine L1, Wi-Fi Display, NFC payments, Android Auto or full Xiaomi
  camera processing.
- No phone validation: the ROM has never booted on a Galaxy S20.

## Flash in TWRP (short version)

1. Verify the size and SHA-256 above on a computer.
2. Copy `HyperOS4-S20.zip` to a microSD card when possible and keep a backup
   of the zip off the phone.
3. Boot the Galaxy S20 `x1s` (SM-G980F / SM-G981B) into TWRP. The installer
   needs `unzip`, `dd`, `sha256sum` and `blockdev` (or the block-size sysfs
   entry) in TWRP.
4. For a clean start, run **Wipe > Format Data** before flashing. Format Data
   erases `/sdcard`, including the installer backup folder; copy the zip
   again or keep it on the microSD card.
5. Choose **Install**, select `HyperOS4-S20.zip` and confirm. Do not interrupt
   the flash or disconnect the phone. Before writing, the installer validates
   `FLASH-INFO.txt`, the real `super` partition, the liblp table and the
   source SHA-256 of the images. It backs up `boot` and `dtbo` once to
   `/sdcard/HyperOS4-backup/` (fallback `/tmp/HyperOS4-backup` only when
   `/sdcard` is not mounted), writes `super.img` in one pass, then writes
   `boot.img` and `dtbo.img`, with SHA-256 readback for each. The pre-write
   source check adds time to the flash.
6. Success ends with `done: super, boot and dtbo are written and read back`
   and exit code 0. Reboot to **System**; the first start can take several
   minutes.
7. If it bootloops or fails, read `docs/RELEASE-HYPEROS4.md` sections 7-8
   and `docs/INSTALL.md` before restoring backups or Samsung stock firmware.

The complete procedure, error codes and recovery paths are in
[`docs/INSTALL.md`](INSTALL.md) and
[`docs/RELEASE-HYPEROS4.md`](RELEASE-HYPEROS4.md).
