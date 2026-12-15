# Third-party components, provenance and licences

No proprietary Xiaomi, Samsung or Google binary is stored in this repository.
The entries below are either reused code (with its licence) or external inputs
that a build downloads and checks.

## Code reused from `camzzz67/originos7-s20`

Reference read on 15 December 2026 at commit
`70d0f0550b611b9d7389474c8889d0d423f4c6e6`. Licence: GPL-3.0-or-later,
copyright camzzz (Matt).

| File in this repository | Origin in `originos7-s20` | Change |
|---|---|---|
| `tools/ota/extract-ota.py` | `hw/vivo/extract-ota.py` | English messages; source extent field set to 4 (`src_extents`); returns and checks unchanged |
| `tools/super/make-super.sh` | `ci/make-super.sh` | HyperOS part list (5 parts), vivo-only `system_ext`/`vendor_dlkm` steps removed |
| `tools/super/lp-read.py` | `tools/super/lp-read.py` | Unchanged, provenance line added |
| `tools/audit/audit-zip.sh` | `tools/audit/audit-zip.sh` | Usage names; provenance note; rules unchanged |
| `tools/audit/devices.conf` | `tools/audit/devices.conf` | Comments adapted; S20 and TEST values unchanged |
| `tools/audit/deep-scan.py` | `tools/audit/deep-scan.py` | Unchanged |
| `tools/audit/selftest.sh` | `tools/audit/selftest.sh` | Simulator step removed (edify simulator not carried) |
| `assets/update-binary` | `assets/update-binary` | HyperOS naming, model check `SM-G981B` + `x1s`, backup folder, log names |
| `assets/install-logical.sh` | `assets/install-logical.sh` | HyperOS naming, backup folder, log names; logic unchanged |
| `assets/check-super.sh` | `assets/check-super.sh` | Comments adapted; logic unchanged |
| `assets/updater-script` | `assets/updater-script.shell` | Stub comment adapted |

## External tools (not stored)

| Tool | Version | Licence | Source | Use |
|---|---|---|---|---|
| `payload-dumper-go` | 2.1.0 | Apache-2.0 | <https://github.com/ssut/payload-dumper-go> | list and extract partitions from `payload.bin` |
| `lpmake`, `lpunpack` | AOSP android-15.0.0_r25 (Rprop build) | Apache-2.0 | <https://github.com/Rprop/aosp15_partition_tools> | build and inspect `super.img` |
| `erofs-utils` (`mkfs.erofs`, `fsck.erofs`, `dump.erofs`) | 1.7.1 | GPL-2.0 with liblz4 exception for LZ4 | <https://git.kernel.org/pub/scm/linux/kernel/git/xiang/erofs-utils.git> | read, extract and rebuild EROFS images |
| `zstd` | distribution package | BSD-3-Clause / GPL-2.0 | <https://github.com/facebook/zstd> | `REPLACE_ZSTD` payload operations in `extract-ota.py` |

## External inputs (not stored)

| Input | Origin | Size | SHA256 |
|---|---|---:|---|
| Xiaomi 17 Global HyperOS 4 OTA `OS4.0.1.0.XPCMIXM` | <https://cdnorg.d.miui.com/OS4.0.1.0.XPCMIXM/pudding_global-ota_full-OS4.0.1.0.XPCMIXM-user-17.0-e181e77a99.zip> | 8 525 148 629 | `4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866` |
| `payload.bin` of that OTA | entry of the zip above | 8 525 139 704 | `68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f` |
| `OriginOS7-base-x1s.zip` (factory S20 `vendor`, `odm`, `dtbo`) | release `base-v1.0.0` of `camzzz67/originos7-s20` | 938 658 370 | `6e8dd54c7eb9ad2e8906f0b5829e42f892f9a88b6303f0485e917f305b249f22` |
| ArtisanKRNL kernel source reference for the S20 | <https://github.com/Android-Artisan/android_kernel_samsung_exynos990>, branch `bpf111` | — | — |
| ExtremeXT Exynos 990 kernel and device tree (upstream work) | <https://github.com/ExtremeXT/android_kernel_samsung_exynos990>, <https://github.com/ExtremeXT/android_device_samsung_exynos990> | — | — |
| MysticGSI stock-firmware / GSI build tooling (Apache-2.0) | <https://github.com/MysticGSI/mysticgsi> | — | — |

The Xiaomi firmware and the Samsung factory files are proprietary and remain
under their owners' terms; they are not covered by the licence of this
repository.
