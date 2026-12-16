# Fix record — HyperOS 4 for Galaxy S20 (`x1s`)

This page records the current release facts for `v1-hyperos4`. The full
build-time measurements for each change up to 15 December 2026 remain in git
history at commit `a5bf38246f4fadbf435773567548cd8acf1b6936`
(`docs/FIXES.md` at that commit); the rebuilt zip of 16 December 2026 uses the
same images.

## Current zip (rebuilt 16 December 2026)

- Size: **9 437 111 920 bytes**
- SHA-256: `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7`
- MD5: `bdd0963c15e17ffd1e2d6d8279bc72c3`
- GoFile: <https://gofile.io/d/TjKWW67I>
- GitHub release: <https://github.com/camzzz67/hyperos4-s20/releases/tag/v1-hyperos4>
- Audit: **PASS — 36 checks, 0 blocking problems** (29 structural + 7 semantic checks from the zip alone)
- Downloaded GoFile file re-verified byte-for-byte (size, SHA-256 `4340add8…`, MD5 `bdd0963c…`, `cmp` identical)

## Images (unchanged in the rebuild)

| Entry | Size (bytes) | SHA-256 |
|---|---:|---|
| `super.img` | 9 382 658 048 | `2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e` |
| `boot.img` | 46 051 328 | `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56` |
| `dtbo.img` | 8 388 608 | `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` |

`super.img` has six readonly logical partitions in group `main`:
`system`, `system_ext`, `product`, `mi_ext`, `vendor`, `odm` (6 793 723 904
bytes used; 52 MiB margin below the 9 437 184 000-byte `super` partition).

## Installer changes in the rebuilt zip

- `check-super.sh` (10 137 bytes) reads `FLASH-INFO.txt` from the zip and
  validates `FORMAT=1`, `VERSION`, `SUPER_PARTITION`, `SUPER_IMAGE`,
  `GROUP_NAME=main`, `GROUP_MAX`, `PARTITION_COUNT=6` and the six
  `PARTITION name size` lines against the real `/dev/block/by-name/super` and
  the real liblp table (device, group, partition names and sizes). Distinct
  exit codes: 10 too small, 11 no partition, 12 size unreadable, 13 invalid
  FLASH-INFO, 14 size mismatch, 15 table mismatch.
- `install-logical.sh` (15 809 bytes) repeats the FLASH-INFO/table validation
  (codes 47–49), checks the `super.img` source SHA-256 before any write (code
  46), backs up `boot` and `dtbo` once to `/sdcard/HyperOS4-backup` (fallback
  `/tmp/HyperOS4-backup` only when `/sdcard` is not mounted), writes `super.img`
  in one pass and reads it back. The per-image fallback prechecks sizes,
  fingerprints and source SHA-256.
- `update-binary` (6 860 bytes) prechecks `boot.img`/`dtbo.img` entries, bounds
  (code 44), fingerprints (41) and source SHA-256 (37) before any write;
  propagates check-super codes 10–15 directly instead of merging them into
  code 3; writes `boot`/`dtbo` and reads them back after `super` is verified.
- `FLASH-INFO.txt` (3 791 bytes) carries the machine-readable format/version/
  super/table fields plus the human summary, with no prepublication wording.

## Image fixes carried in this release (summary)

- HyperOS `system`, `system_ext`, `product`, `mi_ext` rebuilt in legacy EROFS
  layout (no compact indexes, no `LZ4_0PADDING`) for the Linux 4.19 kernel.
- LineageOS 24.0 `x1s` vendor rebuilt with HyperOS 202604 SELinux policy
  (version 30) and the HyOS990 display/property rules; verified with
  `fsck.erofs` and the semantic audit.
- BPF-on-4.19 fixes in the tethering APEX (`netbpfload`,
  `libnetd_updatable.so`, `netd.o`, `service-connectivity.jar`) re-signed and
  checked.
- QBT2000 fingerprint HAL and `IXiaomiFingerprint` extension, Xiaomi
  `IDisplayFeature` HAL, HyperOS perf HAL (`IPerf`/`IUniperf`), Broadcom Wi-Fi
  SAE overlays, 120 Hz and 0.85 animation defaults, window blur, branding
  `for x1s by tt:@flobrg59`, and first-stage `odm`/`mi_ext` mounts in
  `boot.img`.
- Root is not included; no `vbmeta`, `metadata`, `userdata`, bootloader,
  recovery, modem or EFS is written.

## Verification

- `bash tools/audit-zip.sh work/HyperOS4-S20.zip` → `AUDIT: PASS - 36 check(s)
  passed, 0 blocking problem(s)` (exit 0).
- Images in the rebuilt zip match the previous build byte-for-byte; text
  entries match the repository assets and the regenerated `FLASH-INFO.txt`.
- The published GoFile file was downloaded and verified byte-for-byte against
  the local zip (`cmp`, SHA-256 and MD5 equal).
- No phone was used and nothing was flashed. The ROM has never booted on a
  Galaxy S20; no phone boot, display, radio, audio, camera or fingerprint
  test has been done.
