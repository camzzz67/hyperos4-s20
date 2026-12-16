# State of the repository

Written on 15 December 2026 against the first commits of
`camzzz67/hyperos4-s20`. This page says what is measured and checked, and what
does not exist yet. Nothing here says that the port boots on a phone.

## 0. Current direction (15 December 2026)

The primary base is now LineageOS 24.0 vendor and kernel for `x1s`, with the
HyperOS 4 adaptations of `At30c/HyOS990` (`epoll_pwait2` syscall 441 for
Linux 4.19, SELinux 30.0 generator, VNDK 30, AIDL graphics V2/V5, MIVI camera
adapter, HIDL 6.0 audio, 64-bit-only ABI, virtual A/B). The factory Samsung
Android 11 vendor is a secondary, unproven path. See
[`BASE-DECISION.md`](BASE-DECISION.md) and `EXISTING-PORTS.md` on branch
`research/existing-ports`.

## 1. What exists

- Repository scaffold: README, licence, provenance, device facts, source
  report, port method, obstacle list, state.
- Measured Xiaomi HyperOS 4 source (`OS4.0.1.0.XPCMIXM`, Xiaomi 17 Global):
  OTA size and SHA256, payload size and SHA256, 59-partition payload table,
  partition inspection, EROFS format, SELinux/VNDK gaps, `super` budget.
- Adapted tooling: payload fetch and reader, `super` builder and liblp reader,
  TWRP shell installer scripts, zip audit and its selftest.
- Reproducible build inputs and raw images were removed on 15 December 2026
to keep disk space free for the LineageOS-based build.
- Release `v1-hyperos4` is published (16 December 2026, rebuilt installer); the proprietary source files are not stored in the repository.

## 2. Fixed sizes of the phone

From `docs/DEVICE.md` (`originos7-s20`, same phone):

| Item | Value |
|---|---:|
| `boot` partition | 61 865 984 bytes (59 MiB) |
| `dtbo` partition | 8 388 608 bytes (8 MiB) |
| `super` partition | 9 437 184 000 bytes (9 000 MiB) |
| logical group maximum | 9 432 989 696 bytes (8 996 MiB) |
| `super.img` cut limit | 9 382 658 048 bytes (8 948 MiB) |
| factory Samsung `vendor` / `odm` | 1 072 431 104 / 540 672 bytes |
| pinned boot image of `originos7-s20` | 44 994 560 bytes, SHA256 `3521f615624f182a12c5104c6711f33352ea6ee9857286aca359e75dd9013652` |

## 3. Source measured

| Item | Value |
|---|---|
| OTA | 8 525 148 629 bytes, SHA256 `4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866` |
| `payload.bin` | 8 525 139 704 bytes, SHA256 `68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f` |
| Partitions in payload | 59 |
| Base | Android 17 (SDK 37), HyperOS 4 `OS4.0.1.0.XPCMIXM` |
| `system` / `system_ext` / `product` / `mi_ext` | 751 710 208 / 731 672 576 / 3 939 082 240 / 1 219 289 088 bytes |
| EROFS feature_incompat | `0x1` (`LZ4_0PADDING`), layout 3 inodes: guard refuses on 4.19 |
| SELinux mapping `30.0.cil` | absent from `system` and `product` |
| VNDK 30 APEX | absent (`system_ext` has `vndk.v34.apex` only) |

## 4. Controls and results (15 December 2026)

| Control | Result |
|---|---|
| `tools/ota/extract-ota.py --list` vs `payload-dumper-go -l` | 59 partitions, identical sizes and operation counts |
| `tools/ota/extract-ota.py` rebuild of `mi_product` | SHA256 `cded19641cd2be30c55f4a060ce5c2bd5f394fb0a1c427c8b8112861b2802b0a`, equals manifest and dumper output |
| EROFS guard (`originos7-s20` checker) on stock `system.img` | FAIL: `feature_incompat 0x1`, 2 009 inodes layout 3 → 4.19 cannot mount |
| `tools/super/make-super.sh` synthetic round trip (128 MiB test device) | PASS: 5 partitions, table read back by `lp-read.py` |
| `tools/audit/selftest.sh` | PASS: safe fake zip accepted, unsafe zip and oversized `super.img` refused |
| `bash -n` on tracked shell scripts | no error |
| `python3 -m py_compile` on tracked Python files | no error |

## 5. What is not established

- Built images, a TWRP zip and release `v1-hyperos4` exist; the zip uses the
  harmonized installer chain documented in `docs/INSTALL.md`.
- No boot on a phone has been observed; no claim is made in either direction.
- Hardware and radio behaviour on `x1s` (display, touch, Wi-Fi, Bluetooth,
  calls/SMS/data, VoLTE/VoWiFi, audio, cameras, fingerprint, GPS, NFC,
  sensors, encryption and reboot stability) remains to be confirmed on a
  physical phone.
- Google services (Play Store sign-in, Play Integrity, Widevine) and the
  Settings > About phone display remain to be confirmed on a physical phone;
  the static checks for branding and settings are in `docs/SETTINGS.md` and
  `docs/FIXES.md`.

## 6. Installer refusal codes (16 December 2026)

| Zip | `check-super.sh` refusal codes |
|---|---|
| Global `v1-hyperos4` (published) | 10 to 15 (super checks only) |
| China `v1-hyperos4-china` (published) | 10 to 21 (super, boot and dtbo checks) |

The next Global build will use the China installer chain and carry codes 16 to
21. No build date is promised.

The semantic audit selects its constants from the zip's `FLASH-INFO.txt`
`VERSION`; Global and China data sets live in `tools/audit/versions/`.
