# HyperOS 4 — camzzz

**HyperOS 4 for the Galaxy S20 (x1s, SM-G981B)**

Unofficial port of Xiaomi HyperOS 4 (Android 17) to the Samsung Galaxy S20
Exynos 990, device code `x1s`, model `SM-G981B` (CSC `BOG`, bootloader
`G981BXXSNHYB1`, revision 23, TWRP ArtisanROM 3.7.1_12). Author: Matt, branding
camzzz, TikTok: `@flobrg59`.

This is a separate project from the parallel OriginOS 7 port
[`camzzz67/originos7-s20`](https://github.com/camzzz67/originos7-s20). That
repository is read as a reference for the phone facts and the proven tooling;
every piece reused here is listed in [`docs/PORT.md`](docs/PORT.md) and
[`THIRD-PARTY.md`](THIRD-PARTY.md).

## State

The base decision is now LineageOS 24.0 vendor and kernel for `x1s`, with the
HyperOS 4 adaptations proven by `At30c/HyOS990` on the Exynos 990 S20+ LTE
(`y2slte`). The factory Samsung Android 11 vendor is kept as an unproven
secondary path. See [`docs/BASE-DECISION.md`](docs/BASE-DECISION.md).

The repository also holds the measurements and adapted tooling for payload
reading, `super` building, the TWRP zip and the zip audit. No boot on a phone
has been observed in this repository, and nothing here states that the port
boots.

Details and controls: [`docs/STATE.md`](docs/STATE.md).

## Source: Xiaomi 17 Global, HyperOS 4

HyperOS 4 is public for the Xiaomi 17. The retained source is the official full
OTA zip of the Global Xiaomi 17 (`pudding`):

| Item | Value |
|---|---|
| Device | Xiaomi 17, codename `pudding`, Global (`pudding_global`, model `25113PN0EG`) |
| ROM version | `OS4.0.1.0.XPCMIXM` — HyperOS 4, Android 17 (SDK 37) |
| Build id | `CP2A.260605.016`, system incremental `17OS4.0.261019.214551971.QCPEGL.S` |
| Build date | 2026-10-19; security patch 2026-10-01 |
| OTA URL | <https://cdnorg.d.miui.com/OS4.0.1.0.XPCMIXM/pudding_global-ota_full-OS4.0.1.0.XPCMIXM-user-17.0-e181e77a99.zip> |
| OTA size | 8 525 148 629 bytes |
| OTA SHA256 | `4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866` |
| `payload.bin` | 8 525 139 704 bytes, stored in the zip |
| `payload.bin` SHA256 | `68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f` |
| Payload header | `CrAU` v2, manifest 323 080 bytes, signature 267 bytes, data at 323 371 |

Download returned HTTP 200 from `cdnorg.d.miui.com` (`bigota` and `hugeota`
answered HTTP 403 to this client). `payload-dumper-go` 2.1.0 and
`tools/ota/extract-ota.py` both read the payload: 59 partitions, Android 17
base, EROFS images. Full table, partition contents and measurements:
[`docs/SOURCES.md`](docs/SOURCES.md).

## What the source contains, and what fits in `super`

| Image | Bytes | Note |
|---|---:|---|
| `system` | 751 710 208 | AOSP platform, Android 17; EROFS 5.4 layout (layout 3) |
| `system_ext` | 731 672 576 | Settings, SystemUI, HyperPhone/HyperComm, QTI services; has `vndk.v34.apex`, no `vndk.v30.apex` |
| `product` | 3 939 082 240 | HyperOS and Google apps; Qualcomm telephony jars |
| `mi_ext` | 1 219 289 088 | Overlay apps (`Dialer`, `Contacts`, `InCallUI`, …) |
| `odm` (Xiaomi) | 3 541 372 928 | Qualcomm `pudding` blobs — not usable on Exynos 990 |
| `vendor` (Xiaomi) | 538 628 096 | Qualcomm `pudding` HAL/firmware — not used on the S20 |

The S20 keeps its factory Samsung Android 11 `vendor` (1 072 431 104 bytes) and
`odm` (540 672 bytes). Budget against the 9 382 658 048-byte `super.img` limit
(rounded to 1 MiB, as `tools/super/make-super.sh` does):

| Set | Sum | Free |
|---|---:|---:|
| `system` + `system_ext` + `product` + Samsung `vendor` + `odm` | 6 196 MiB | 2 752 MiB |
| same + `mi_ext` | 7 359 MiB | 1 589 MiB |
| same + `mi_ext` + Xiaomi `odm` | 10 737 MiB | does not fit (−1 750 MiB) |

## First obstacles

Full detail in [`docs/OBSTACLES.md`](docs/OBSTACLES.md):

1. **EROFS 5.4 vs kernel 4.19.** Stock HyperOS images have
   `feature_incompat 0x1` (`LZ4_0PADDING`) and data layout 3; the S20 4.19
   kernel refuses layout 3 (`unknown data mapping mode`). Images must be
   rebuilt with `mkfs.erofs -E legacy-compress` and the feature bit cleared.
2. **SELinux.** The S20 vendor is policy 30.0; HyperOS ships mappings 31.0–34.0
   and 2024xx/2025xx/2026xx only. `30.0.cil` is absent. The `30.0.cil` mapping
   used by `originos7-s20` must be compiled against the HyperOS policy and
   verified; the Samsung `odm` `precompiled_sepolicy` must not be loaded.
3. **VNDK 30.** The S20 vendor needs `com.android.vndk.v30.apex`; HyperOS has
   only `vndk.v34.apex` (in `system_ext`).
4. **Xiaomi services.** HyperOS splits its framework and apps across
   `system_ext`, `product` and `mi_ext`, with Qualcomm telephony/QTI
   components. Boot services, overlays and packages that depend on Xiaomi or
   Qualcomm parts must be measured, then neutralised or trimmed.
5. **Vendor gap.** Samsung Android 11 vendor/odm (level 30, HIDL) against an
   Android 17 HyperOS framework; Xiaomi `odm` is Qualcomm-only and too big for
   `super`. Camera, telephony/IMS, fingerprint/TEE and audio config gaps follow.
6. **Kernel 4.19 and Android 17.** HyperOS uses `init_boot`/`vendor_boot` and
   16 KiB page-size metadata (`ro.product.cpu.pagesize.max=16384`); the S20
   uses a single `boot` v2 image with 4 KiB pages.

## Method and reused tooling

`docs/PORT.md` gives the full table. In short:

| Piece | Origin (`originos7-s20`) | File here | Adaptation |
|---|---|---|---|
| Device sizes | `hw/partitions/device-layout.tsv` | `docs/DEVICE.md`, `tools/audit/devices.conf` | Same phone; comments and test device only |
| Payload reader | `hw/vivo/extract-ota.py` | `tools/ota/extract-ota.py` | English messages, source extent field set to 4; verified on the HyperOS payload |
| OTA fetch | `hw/vivo/fetch-vivo.sh` | `tools/ota/fetch-ota.sh` | Xiaomi URL, full-zip download with size + SHA256 checks, payload extraction + SHA256 check |
| `super` builder | `ci/make-super.sh` | `tools/super/make-super.sh` | Five HyperOS/Samsung parts instead of the vivo six; vivo-only rebuild steps removed |
| liblp reader | `tools/super/lp-read.py` | `tools/super/lp-read.py` | Unchanged |
| TWRP installer | `assets/` | `assets/` | Shell route only; SM-G980F / SM-G981B / x1s model check; HyperOS names, single backup folder `/sdcard/HyperOS4-backup` with `/tmp` fallback, logs; installer chain aligned on `originos7-s20` (`FLASH-INFO.txt`, pre-write FLASH-INFO/partition/liblp checks, source SHA-256 checks, codes 0/3/10–15/30–49) |
| Zip audit | `tools/audit/` | `tools/audit/` | Same rules and device sizes; usage names; selftest without the edify simulator |

## Checks run on 15 December 2026

| Check | Result |
|---|---|
| OTA download, size, SHA256 | 8 525 148 629 bytes, `4c4564…f866` |
| `payload.bin` extraction, size, SHA256 | 8 525 139 704 bytes, `68e5fe…fa0f` |
| `payload-dumper-go -l` vs `tools/ota/extract-ota.py --list` | Same 59 partitions, sizes and operation counts |
| `extract-ota.py` rebuild of `mi_product` | SHA256 `cded19…2b0a`, equals manifest hash and `payload-dumper-go` output |
| EROFS 4.19 guard on stock `system.img` | REFUSED: `feature_incompat 0x1`, 2 009 inodes in layout 3 |
| `tools/super/make-super.sh` on a synthetic 128 MiB round trip | PASS: 5 partitions built, table read back with `lp-read.py` |
| `tools/audit/selftest.sh` | PASS: safe fake zip accepted, unsafe and oversized fake zips refused |
| Syntax (`bash -n`, `py_compile`) | No error |

The rebuilt ROM zips are published as releases `v2-hyperos4-china` (China, recommended; GoFile <https://gofile.io/d/NYGyvabR>) and `v2-hyperos4` (Global; GoFile <https://gofile.io/d/mIOZANBm>) with fixed 64-bit installer scripts. No boot on a phone has been observed.

## Repository layout

| Path | Content |
|---|---|
| [`docs/SOURCES.md`](docs/SOURCES.md) | OTA details, payload table, contents, format measurements, budget |
| [`docs/DEVICE.md`](docs/DEVICE.md) | S20 `x1s` partition sizes, factory vendor/odm, vendor interface, kernel facts |
| [`docs/PORT.md`](docs/PORT.md) | What is reused from `originos7-s20`, what changes for HyperOS, target pipeline |
| [`docs/OBSTACLES.md`](docs/OBSTACLES.md) | First real obstacles for the next phases |
| [`docs/BOOT-DIAGNOSTIC.md`](docs/BOOT-DIAGNOSTIC.md) | First-boot capture commands, bootloop logs and failure meanings |
| [`docs/STATE.md`](docs/STATE.md) | State of the repository, controls and their result |
| [`docs/BASE-DECISION.md`](docs/BASE-DECISION.md) | Base decision: LineageOS 24.0 vendor and kernel with HyOS990 adaptations |
| [`tools/ota/`](tools/ota/) | Xiaomi OTA fetch and payload reader |
| [`tools/super/`](tools/super/) | `super.img` builder and liblp reader |
| [`tools/audit/`](tools/audit/) | TWRP zip audit, device sizes, selftest |
| [`assets/`](assets/) | TWRP shell installer files (`update-binary`, `install-logical.sh`, `check-super.sh`, `updater-script`) |
| [`CREDITS.md`](CREDITS.md), [`THIRD-PARTY.md`](THIRD-PARTY.md) | Sources, provenance and licences |

## Published ROM and remaining phone checks

The published v2 zips bring the TWRP ROM with the maximum of working features, flagship experience
(blur, 120 Hz, fast animations), Play Store and Google services, root options
(KernelSU, Magisk, APatch, ReSukiSU), minimal debloat, Settings > About phone
showing `for x1s by tt:@flobrg59`, FR/EN/ES install guides, and every source
with provenance and licence. The corrected zips keep the v1 images byte for
byte and fix the 64-bit installer checks, the boot/dtbo check, the installer
without `OUTFD` and the complete `FLASH-INFO.txt`. The old `v1-hyperos4-china`
and `v1-hyperos4` releases are archived unchanged. Nothing has been flashed or
booted on a phone; TWRP installation, mounting of the six partitions, first
boot, display, touch, radio, audio, cameras, fingerprint, Wi-Fi, Bluetooth and
calls remain to prove.

## Licence and disclaimer

Scripts, tools and documentation written for this project are under
GPL-3.0-or-later (see [`LICENSE`](LICENSE)). Proprietary Xiaomi, Samsung or
Google files are not redistributed and are not covered by that licence.
Unofficial project, not linked to Xiaomi, Samsung or ArtisanROM. Flashing voids
the warranty and trips Knox. A bad flash can make the phone unusable. You flash
at your own risk.
