# HyperOS 4 for Galaxy S20 (`x1s`)

**for x1s by tt:@flobrg59**

Author: Matt (camzzz), TikTok `@flobrg59`. Date: 15 December 2026.

Target: Samsung Galaxy S20 `x1s` — SM-G980F / SM-G981B (Exynos 990), TWRP
shell zip.

> **Publication status.** The corrected rebuilt zip is published on 16 December
> 2026 as GitHub release
> [`v2-hyperos4`](https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4)
> and on GoFile: <https://gofile.io/d/mIOZANBm>. China is the recommended base
> and is published as `v2-hyperos4-china`
> (<https://gofile.io/d/NYGyvabR>); see
> [`docs/RELEASE-HYPEROS4-CHINA.md`](RELEASE-HYPEROS4-CHINA.md). The images are
> unchanged from the 15 December build (`fixes/refusals` merged into `main`);
> the v2 zip contains the corrected 64-bit installer scripts and complete
> `FLASH-INFO.txt`: 64-bit `awk` sizes, real `boot`/`dtbo` checks (codes
> 16–21), `update-binary` without `OUTFD`/`ui_print`/`>&35`, and `FLASH-INFO.txt`
> with `BOOT_*`/`DTBO_*` fields. The internal `VERSION=v1-hyperos4` remains
> because no zip was rebuilt again; the older `v1-hyperos4` release and tag are
> archived unchanged with the old 32-bit scripts (codes 13 and 47). Every size
> and fingerprint in this page is the current v2 value; the independent
> verification is recorded in [`docs/FIXES.md`](FIXES.md). The complete audit
> passes **36 checks, 0 blocking problems** (29 structural checks and 7
> semantic checks read from the zip alone).
>
> **This ROM has never booted on a Galaxy S20.** It was built and checked
> offline only: no phone was used, nothing was flashed and no physical boot,
> display, touch, radio, audio, camera, fingerprint, Wi-Fi, Bluetooth or call
> test has been done.

## 1. What this ROM is

HyperOS 4 for the Galaxy S20 (`x1s`, Exynos 990), built from the Xiaomi 17
Global HyperOS 4 OTA (`pudding_global`, `OS4.0.1.0.XPCMIXM`, Android 17,
SDK 37) on the LineageOS 24.0 `x1s` vendor and Linux 4.19.325 kernel base
with the `At30c/HyOS990` patches and adaptations.

The zip carries one raw `super.img` with six logical partitions (`system`,
`system_ext`, `product`, `mi_ext`, `vendor`, `odm`), a `boot.img` rebuilt for
the first-stage `odm` and `mi_ext` mounts, and the LineageOS 24.0 `x1s`
`dtbo.img`. The HyperOS images are stored in the legacy EROFS layout that
the 4.19 kernel reads (no compact indexes, no `LZ4_0PADDING`). Google Mobile
Services and the Play Store remain in the images; no package was removed and
no root patch is included.

Settings and branding in this build:

- OS version row in Settings > About phone: **`for x1s by tt:@flobrg59`**
  (`ro.mi.os.version.incremental` in `mi_ext` `/etc/build.prop`).
- Default window and transition animation scales: **0.85**.
- Default animator duration scale: **0.85** (first-boot service).
- Window blurs enabled (`disable_window_blurs=0`), peak and minimum refresh
  rate defaults **120 Hz**.
- First-stage fstab mounts `odm` at `/odm` and `mi_ext` at
  `/mnt/vendor/mi_ext`.
- Root is separate: the boot image is a 4.19 non-GKI kernel and is not
  patched for root in this zip. Magisk can patch it separately; KernelSU
  needs a kernel or LKM rebuild.

Technical records for each change are in [`docs/FIXES.md`](FIXES.md),
[`docs/SETTINGS.md`](SETTINGS.md),
[`docs/IMAGES-REBUILD.md`](IMAGES-REBUILD.md),
[`docs/VENDOR-BUILD.md`](VENDOR-BUILD.md),
[`docs/VENDOR-CHOICE.md`](VENDOR-CHOICE.md),
[`docs/SUPER-ASSEMBLY.md`](SUPER-ASSEMBLY.md) and
[`docs/DEVICE.md`](DEVICE.md).

## 2. Base and credits

### 2.1 Base sources

| Source | Role in this release | Terms / note |
|---|---|---|
| Xiaomi 17 Global HyperOS 4 OTA, codename `pudding`, `pudding_global`, version `OS4.0.1.0.XPCMIXM`, Android 17 (SDK 37), build `CP2A.260605.016`, security patch 2026-10-01 | `system`, `system_ext`, `product`, `mi_ext` source images, HyperOS framework, apps and Settings; OTA SHA-256 `4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866` | Proprietary Xiaomi firmware, not redistributed here. OTA URL and measurements: [`docs/SOURCES.md`](SOURCES.md). |
| LineageOS 24.0 `x1s`, nightly 2026-12-11 (`lineage-24.0-20261211-nightly-x1s-signed.zip`) | `vendor.img` base (rebuilt for 4.19 with the HyperOS 202604 SELinux policy), `dtbo.img`, Linux 4.19 kernel source and `x1s` device configuration; Samsung Exynos 990 vendor HAL stack | LineageOS project and contributors; proprietary blobs remain under their own terms. |
| `At30c/HyOS990` and `At30c/HyOS990-kernel`, commit `ff2d7bb687b948f8404b62bcdb786b9bf3176b21` / `f3dcfeec57aa66ad35cd3c661cd87fa2c8f1cef2` | 25 Linux 4.19 kernel patches applied and built (A/B slot selection, Hypsys netlink, Xiaomi thermal, KernelSU-Next legacy, millet frozen framework, HyperOS perf, kexec, diagnostics, touch and camera fixes), HyperOS-on-Exynos 990 SELinux/display rules and porting reference | GPL-3.0-or-later; kernel patches GPL-2.0; KernelSU-Next GPL-2.0. Credit: `At30c`. |
| **ArtisanKRNL** — [`Android-Artisan/android_kernel_samsung_exynos990`](https://github.com/Android-Artisan/android_kernel_samsung_exynos990), branch `bpf111` | Linux 4.19.325 non-GKI kernel tree reference for Exynos 990 (`CONFIG_EROFS_FS`, xattr, security, LZ4 decode, BPF base) | Kernel source GPL-2.0; credit Android-Artisan. |
| **ExtremeXT** — [`ExtremeXT/android_kernel_samsung_exynos990`](https://github.com/ExtremeXT/android_kernel_samsung_exynos990) and [`ExtremeXT/android_device_samsung_exynos990`](https://github.com/ExtremeXT/android_device_samsung_exynos990) | Exynos 990 kernel and TWRP device-tree upstream work for the S20 family | Upstream work; see the repositories for licence and credits. |
| **MysticGSI** — [`MysticGSI/mysticgsi`](https://github.com/MysticGSI/mysticgsi) | Stock-firmware / GSI build tooling reference for image extraction and repacking | Apache-2.0; credit MysticGSI. |
| [`camzzz67/originos7-s20`](https://github.com/camzzz67/originos7-s20), reference commit `70d0f0550b611b9d7389474c8889d0d423f4c6e6` | S20 `x1s` device facts, adapted TWRP installer, super builder, liblp reader and zip audit; factory base pack `base-v1.0.0` (ArtisanROM Aether 4.0.2 `vendor`/`odm`/`dtbo` pack); restore pack `restore-v1.0.0` | GPL-3.0-or-later for reused code, copyright camzzz (Matt). |
| ArtisanROM Aether 4.0.2 | Factory Samsung `vendor`, `odm` and `dtbo` pack used in the `base-v1.0.0` reference release | Proprietary Samsung files, not redistributed in this repository. |
| Tools | `payload-dumper-go` 2.1.0 (Apache-2.0); `lpmake`/`lpunpack` from `Rprop/aosp15_partition_tools` (AOSP android-15.0.0_r25, Apache-2.0); `erofs-utils` 1.7.1 / 1.8.1 (GPL-2.0); `secilc` / `libsepol` 3.12; `zstd`; Android Clang `r450784d` (AOSP) | Not stored in this repository. Full list: [`CREDITS.md`](../CREDITS.md), [`THIRD-PARTY.md`](../THIRD-PARTY.md). |

### 2.2 What comes from which base

- **Xiaomi OTA:** all HyperOS 4 system-side images (`system`, `system_ext`,
  `product`, `mi_ext`), the HyperOS apps, framework, overlays and the Global
  Google apps. Xiaomi's Qualcomm `odm` and `vendor` are not used on the
  Exynos 990 S20.
- **LineageOS 24.0 `x1s`:** the vendor hardware layer (rebuilt with the
  HyperOS 202604 SELinux policy and HyOS990 display/property rules), `dtbo`,
  the 4.19 kernel source with `x1s` configuration, and the Samsung camera,
  audio, radio, fingerprint, graphics and sensors HALs already present in the
  `x1s` vendor.
- **`At30c/HyOS990`:** the 25 kernel patches, SELinux/display feature
  property rules and HyperOS-on-Exynos 990 integration references. Its boot
  statements are observations on `y2slte` (S20+); they are not `x1s`
  measurements.
- **ArtisanKRNL / ExtremeXT / MysticGSI:** upstream Exynos 990 kernel,
  TWRP device-tree and stock-firmware/GSI tooling credits and references.
  The boot image in this release is the LineageOS 24.0 `x1s` kernel source
  with the 25 HyOS990 patches, repacked from the LineageOS 20261211 `x1s`
  boot image.

Licence and provenance details are in [`THIRD-PARTY.md`](../THIRD-PARTY.md)
and [`docs/BASE-DECISION.md`](BASE-DECISION.md).

## 3. What works according to the measurements

The measurements below were made on the build machine against the built
images, the OTA source and the installer scripts. They establish that the
images are well-formed for the 4.19 kernel, that the settings/branding chain
is present in the images, and that the zip is internally consistent. The
physical phone checks are listed separately in section 3.2; they remain to
be confirmed on the `x1s`.

### 3.1 Established by static measurements

| Area | Result | Evidence |
|---|---|---|
| EROFS images for the 4.19 kernel | `system`, `system_ext`, `product`, `mi_ext` rebuilt in legacy EROFS layout (compression layout 1 `lz4hc`, `-E legacy-compress`, `feature_incompat = 0x0`). Original rebuild checks: `fsck.erofs -d2` return code 0, extraction return code 0, 0 metadata/content/xattr differences against the OTA images; final settings changes are recorded in `docs/SETTINGS.md`. | `docs/IMAGES-REBUILD.md`, `docs/SETTINGS.md` |
| Vendor image | `vendor.img` rebuilt in legacy EROFS layout from the LineageOS 24.0 `x1s` vendor and then extended by the fixes in `docs/FIXES.md`: 1 368 inodes, `fsck.erofs` return code 0. The three HAL binaries, their rc/VINTF files and `/vendor/etc/hyos-fingerprint/` are present; `vendor_sepolicy.cil`, property/service/file contexts and `precompiled_sepolicy` (1 227 789 bytes, SHA-256 `11d5fe53ce1f35f5c0a00487d1d9015faecee9aa676c36d1e2e184e93d5b2963`, version 30) carry the `hyos_displayfeature`, `hyos_perf` and fingerprint extension declarations. | `docs/VENDOR-BUILD.md`, `docs/FIXES.md` |
| Kernel and boot image | Linux `4.19.325-cip126-st10` built with Android Clang 14.0.6 from the LineageOS source with the 25 HyOS990 patches; `__arm64_sys_epoll_pwait2` present; `Image` 43 507 728 bytes, SHA-256 `126f1526cdd48e8f6ccf54cfabc9f1cf12ec78ac3f62ea55dfd1f727f4355d08`; boot image 46 051 328 bytes, SHA-256 `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56`, header ID `6cc5d706665724633c51d212f3f83dd916d471bc000000000000000000000000`, below the 61 865 984-byte boot partition. LZ4-legacy ramdisk; DTB preserved; first-stage fstab has `odm` at `/odm` and `mi_ext` at `/mnt/vendor/mi_ext`. | `docs/VENDOR-CHOICE.md`, `docs/SETTINGS.md`, `docs/FIXES.md` |
| Settings and branding chain | About phone reads `ro.mi.os.version.incremental`; the key is `ro.mi.os.version.incremental=for x1s by tt:@flobrg59` in `mi_ext` `/etc/build.prop`; init loads `/mnt/vendor/mi_ext/etc/build.prop`; suffix keys are absent so the row shows the value without a suffix. Static RROs `HyperOS4FrameworkOverlay.apk` and `HyperOS4SettingsProviderOverlay.apk` are in `/product/overlay/`, priority 10000, signed, target `android` and `com.android.providers.settings`; the framework resource `0x010e0084` is the key read by `DisplayModeDirector`; the first-boot service and script are present in `product.img`; SELinux allow rules for the shell service were reviewed. | `docs/SETTINGS.md` |
| Super image and zip | One raw `super.img` (9 382 658 048 bytes, SHA-256 `2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e`) with six readonly logical partitions in group `main` (6 793 723 904 bytes used, 2 641 362 944 bytes free); table verified with `lpdump`/`lp-read.py`; 54 525 952-byte margin below the 9 437 184 000-byte `super` partition; final zip audit PASS with 36 checks. | `docs/SUPER-ASSEMBLY.md`, `docs/FIXES.md` |
| Installer safety checks | Model check (SM-G980F / SM-G981B / `x1s`); pre-write check of `boot`/`dtbo` entries, partition bounds, fingerprints and source SHA-256; 64-bit `awk` checks in `check-super.sh` and `install-logical.sh` (32-bit `product` overflow fixed); `check-super.sh` validates `FLASH-INFO.txt`, the real `super`, `boot` and `dtbo` partitions and the liblp table before any write, with codes 10–21; `install-logical.sh` uses codes 40–49; `update-binary` uses `echo | tee -a` logs without `OUTFD`, `ui_print` or `>&35`; source SHA-256 of `super.img` checked before write; one backup of `boot`/`dtbo` to `/sdcard/HyperOS4-backup` (fallback `/tmp/HyperOS4-backup` only when `/sdcard` is not mounted); one-pass `super` write and SHA-256 readback; no write to `vbmeta`, `metadata`, `userdata`, bootloader, recovery, modem or EFS. | `assets/update-binary`, `assets/install-logical.sh`, `assets/check-super.sh` |
| Google apps | `Phonesky.apk`, `GmsCore` and GoogleServicesFramework are in the images with their permission files; `product/etc/build.prop` carries `ro.com.google.gmsversion=17_202608`. No package was removed. | `docs/SETTINGS.md` |

### 3.2 Remaining to confirm on the phone

The following items are the confirmation plan for the physical `x1s`:

- First boot completion, first-stage mount of `/odm` and
  `/mnt/vendor/mi_ext`, SELinux policy load, setup wizard and launcher.
- Settings > About phone shows `for x1s by tt:@flobrg59` with no suffix;
  overlay acceptance (`cmd overlay list`), 120 Hz display modes, window blur,
  animation scale 0.85 and the first-boot service behaviour.
- Hardware and radio behaviour on `x1s`: display and touch, Wi-Fi, Bluetooth,
  calls/SMS/mobile data, VoLTE/VoWiFi, audio (speaker, earpiece,
  microphone), front and rear cameras, fingerprint, GPS, NFC, sensors,
  vibration, USB/charging, hotspot, `/data` encryption and reboot stability.
- Google services: Play Store, account sign-in, Play Protect/certification,
  Play Integrity and Widevine/DRM.
- Reference context from `At30c/HyOS990` on `y2slte` (S20+): the author
  reports boot, setup, launcher, encryption, 120 Hz, fingerprint, Wi-Fi,
  calls, audio, camera, GPS, data and hotspot, with reported limitations
  around Play Integrity (Widevine L3), VoLTE/VoWiFi/video calls, parts of the
  Xiaomi camera app, eSIM data and Android Auto. These are observations on a
  different model and remain to be confirmed on `x1s`.

The installer-visible items (zip content, sizes, hashes, audit) are checked
by `bash tools/audit-zip.sh work/HyperOS4-S20.zip`. The full audit must return
PASS with 36 checks before any upload.

### 3.3 Integration choices

The LineageOS 24.0 `x1s` vendor HALs are kept for camera (Samsung camera
provider), audio (HIDL 7.1 / effect 7.0), graphics (gralloc4 + HWC3 /
Composer3) and fingerprint, radio and sensors. The HyOS990 MIVI camera
adapter, AIDL graphics V2/legacy gralloc path and HIDL 6.0 audio module were
not applied because their required `x1s` blobs/configurations are absent;
details and reasons are in [`docs/VENDOR-BUILD.md`](VENDOR-BUILD.md).

## 4. Contents of the zip

The zip has nine entries. `super.img`, `boot.img` and `dtbo.img` are stored
uncompressed; the text and shell files are deflated.

| Entry | Size (bytes) | Role |
|---|---:|---|
| `super.img` | 9 382 658 048 | One raw super image with six logical partitions |
| `boot.img` | 46 051 328 | Copy of `work/out/boot-hyos990-x1s.img` (fstab with `odm` and `mi_ext`) |
| `dtbo.img` | 8 388 608 | Copy of the LineageOS 24.0 `x1s` `dtbo.img` (2026-12-11) |
| `images.sha256` | 257 | SHA-256, size and name of `super.img`, `boot.img`, `dtbo.img` |
| `check-super.sh` | 14 723 | Pre-write check of `FLASH-INFO.txt` format/version/sizes, real `super`, `boot` and `dtbo` partitions, image sizes and liblp table (`EXPECTED=9382658048`) with 64-bit `awk`; codes 10–21; SHA-256 `a9784330acb0a4ebbd305b67acb89d8044ece9c58c3956f479e5ad6e89eb75f1` |
| `install-logical.sh` | 16 508 | Pre-write 64-bit FLASH-INFO/table/source SHA-256 check (codes 40–49), one `boot`/`dtbo` backup (with `/tmp` fallback), one-pass `super.img` write and read-back; per-image fallback also supported; SHA-256 `ace0728210a558297460c4a17db326ef4aa71a7d73d05dfe2aef123c75027b84` |
| `FLASH-INFO.txt` | 4 369 | Machine-readable `FORMAT`/`VERSION=v1-hyperos4`/super/boot/dtbo/table fields for the installer plus human summary; no prepublication wording; SHA-256 `745bbca8c141c48c234069f5f0cebd47ac7f1e10a1a7a3d14e9b1688f9d9873e` |
| `META-INF/com/google/android/update-binary` | 7 286 | Shell installer, exact copy of `assets/update-binary`: preflight `boot`/`dtbo`, runs checks, propagates codes 10–21, writes `boot`/`dtbo`; no `OUTFD`, `ui_print` or `>&35`; SHA-256 `4595cd285843885adbf4a2d518292a2736e77a49ff25e3184bf16d49651dc039` |
| `META-INF/com/google/android/updater-script` | 276 | Stub with no `package_extract_file` for `super.img` |

`images.sha256` uses `sha256  size  name`. `check-super.sh` is generated
from `assets/check-super.sh` with the expected size substituted.
`update-binary` and `install-logical.sh` come from `assets/`; the audit
compares their hashes with the repository assets and refuses a mismatch.
The `updater-script` is a comment-only stub; TWRP runs the shell
`update-binary`.

### 4.1 Table inside `super.img`

One group `main`, alignment 1 MiB, six readonly logical partitions:

| Partition | Table size (bytes) | Start sector |
|---|---:|---:|
| `system` | 745 537 536 | 2 048 |
| `system_ext` | 720 371 712 | 1 458 176 |
| `product` | 3 873 439 744 | 2 865 152 |
| `mi_ext` | 1 202 716 672 | 10 430 464 |
| `vendor` | 250 609 664 | 12 779 520 |
| `odm` | 1 048 576 | 13 268 992 |

The partitions use 6 793 723 904 bytes (6 479 MiB) of the 9 435 086 848-byte
group, leaving 2 641 362 944 bytes (2 519 MiB) free. `super.img` keeps a
54 525 952-byte (52 MiB) margin below the 9 437 184 000-byte device
partition. These values are taken from the final `super.img` in the final zip.

## 5. Sizes and fingerprints — final build

> **Final build (15 December 2026).** These values match the final zip and
> the final images in [`docs/FIXES.md`](FIXES.md) section 8. The release was
> published on 16 December 2026. Phone confirmation has not been done: the ROM
> has never booted on a Galaxy S20.

Published v2 zip (16 December 2026, same images, corrected 64-bit installer scripts and complete `FLASH-INFO.txt`):

| Item | Value |
|---|---:|
| Path | `work/rebuilt/HyperOS4-S20-global.zip` (published file `HyperOS4-S20-global.zip`) |
| Size | 9 437 113 435 bytes |
| SHA-256 | `1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3` |
| MD5 | `069d9ae447e1261d4521f6b3c45263d0` |
| Download link (GoFile) | <https://gofile.io/d/mIOZANBm> |
| GitHub release | <https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4> |
| Audit | PASS, 36 checks, 0 blocking problems (29 structural + 7 semantic) |
| Audit command | `bash tools/audit-zip.sh work/rebuilt/HyperOS4-S20-global.zip --deep` |
| `FLASH-INFO.txt` | 4 369 bytes, SHA-256 `745bbca8c141c48c234069f5f0cebd47ac7f1e10a1a7a3d14e9b1688f9d9873e`; internal `VERSION=v1-hyperos4`; adds `BOOT_*`/`DTBO_*`; no prepublication wording |
| Installer checks | 64-bit `awk` checks (32-bit `product` overflow fixed); `check-super.sh` checks real `super`/`boot`/`dtbo` partitions and image sizes before write (codes 10–21); `install-logical.sh` codes 40–49; `update-binary` uses `echo | tee -a` without `OUTFD`, `ui_print` or `>&35`; single `boot`/`dtbo` backup to `/sdcard/HyperOS4-backup` with `/tmp/HyperOS4-backup` fallback only when `/sdcard` is not mounted |

The older `v1-hyperos4` zip is archived unchanged: 9 437 111 920 bytes,
SHA-256 `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7`,
MD5 `bdd0963c15e17ffd1e2d6d8279bc72c3`; do not use its old installer scripts
(codes 13 and 47 on the `product` size).

Final images:

| Entry | Source | Size (bytes) | SHA-256 |
|---|---|---:|---|
| `super.img` | `work/out/super.img` | 9 382 658 048 | `2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e` |
| `boot.img` | `work/out/boot-hyos990-x1s.img` | 46 051 328 | `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56` |
| `dtbo.img` | `work/out/dtbo.img` (LineageOS 24.0 `x1s`, 2026-12-11) | 8 388 608 | `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` |
| `product.img` (inside `super.img`) | `work/out/product.img` | 3 873 394 688 | `3a04ea4b77e2e5ce3d85a53988340d6e1a5661e3b955774a6c58b701a2d1a418` |
| `mi_ext.img` (inside `super.img`) | `work/out/mi_ext.img` | 1 202 286 592 | `8f5247c48e084a9dbc72c8197a60ca09fb0ac6cd104df13dd876c9a8e768c656` |
| `system.img` (inside `super.img`) | `work/out/system.img` | 744 517 632 | `b4e339346e8aa65d51fe268532207180e298ef2cabb9a5b6374a95de1d3b1698` |
| `system_ext.img` (inside `super.img`) | `work/out/system_ext.img` | 719 745 024 | `b5c6a7c5a82207402740f194d23f85f80b2c9b67ecae0ecc5c091e86dbf7d8f0` |
| `vendor.img` (inside `super.img`) | `work/out/vendor.img` | 249 774 080 | `1a2a9a8e9056394da5053208689ef4fc7a5af1094934f74d269a962d44f1aee5` |
| `odm.img` (inside `super.img`) | `work/out/odm.img` | 8 192 | `6b97896e6a9f6906317f05ec6a4ea0bc5ffd495da1006f9291a68db623bc3a9b` |

The logical sizes in the `super` table are 1 MiB-aligned and can be larger
than the source image files. Verify the table and every hash with the commands in
[`reports/RELEASE-CHECKLIST.md`](../reports/RELEASE-CHECKLIST.md).

## 6. Install in TWRP

For the full step-by-step guide, including the bootloop path and error
codes, see [`docs/INSTALL.md`](INSTALL.md). Summary:

1. Verify the zip on a computer against the final size and SHA-256 in section 5.
2. Boot the S20 (`x1s`) into TWRP. The installer needs `unzip`, `dd`,
   `sha256sum` and `blockdev` (or the equivalent block-size sysfs entry)
   available in TWRP.
3. Put the zip on a microSD card when possible. Keep a copy of the zip and
   of the backups off the phone.
4. If you come from another ROM or need a clean start, run **Wipe > Format
   Data** in TWRP before flashing. Format Data erases `/sdcard`, including
   the installer backup folder; copy the zip again after formatting or keep
   it on the microSD card.
5. Go to **Install**, select `HyperOS4-S20.zip` and confirm. Do not interrupt
   the flash or disconnect the phone; the super write and readback take time.
6. Success ends with `done: super, boot and dtbo are written and read back`
   and exit code 0. The installer has already backed up `boot` and `dtbo` to
   `/sdcard/HyperOS4-backup/` before the first write.
7. Reboot to **System**. The first boot can take several minutes; keep the
   phone on the charger and wait before treating a long first start as a
   failure.

Written by the installer:

| Target | Image | Bytes written |
|---|---|---:|
| `/dev/block/by-name/super` | `super.img` | 9 382 658 048 |
| `/dev/block/by-name/boot` | `boot.img` | 46 051 328 |
| `/dev/block/by-name/dtbo` | `dtbo.img` | 8 388 608 |

The installer does **not** write `vbmeta`, `metadata`, `userdata`,
bootloader, recovery, modem, EFS or any other partition. It does not format
or wipe data and does not run `lpmake` on the phone. Logs are written to
`/tmp/hyperos4-update-binary.log` and
`/tmp/hyperos4-install-logical.log`.

## 7. If the phone bootloops at first start

A first boot can be long; format data and the first HyperOS start take time.
Before declaring a bootloop, leave the phone on the charger for at least
15 minutes. If it still restarts or stays on the boot animation:

1. **Enter TWRP.** Hold **Volume Up + Power** until the phone restarts, then
   keep holding the recovery combination until TWRP opens. The zip does not
   write the recovery partition, so the existing TWRP remains available. If
   TWRP is not reachable, use Download mode and Odin with the exact stock
   firmware for this model (section 8.4).
2. **Read the installer logs.** In TWRP, check that the install ended with
   exit code 0 and `done: super, boot and dtbo are written and read back`.
   Copy `/tmp/hyperos4-update-binary.log` and
   `/tmp/hyperos4-install-logical.log` to a microSD card or pull them over
   ADB before rebooting. In the TWRP terminal, `dmesg > /external_sd/dmesg.txt`
   saves the kernel log. If the installer stopped with a non-zero code, use
   the error-code table in section 8.
3. **Format Data and retry.** If the clean flash was not already formatted,
   run **Wipe > Format Data** and confirm. This erases `/sdcard`, including
   `/sdcard/HyperOS4-backup` and any zip stored on internal storage. Keep
   copies of the zip and backups on a microSD card or computer; copy the zip
   back (or use the microSD copy) and flash it again in TWRP, then reboot to
   System.
4. **Roll back if it still loops.** Restore the original `boot.img` and
   `dtbo.img` from `/sdcard/HyperOS4-backup/` with TWRP **Install > Install
   Image** (select Boot for `boot.img`, Dtbo for `dtbo.img`; never swap
   them). Those backups belong to the previous ROM, while `super` now holds
   HyperOS; to boot another ROM again, restore `super` by flashing a full
   previous ROM zip that replaces `super`, by using the `restore-v1.0.0`
   pack followed by a ROM zip, or by flashing the matching Samsung stock
   firmware with Odin (section 8).
5. **Collect logs for diagnosis.** Keep `/sdcard/HyperOS4-backup/`, the two
   installer logs, the TWRP `dmesg` file and the exact installer exit code.
   For exact capture commands and log interpretation, see
   [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md). They show whether the loop
   comes from the write/readback, the first-stage mount, SELinux, the vendor
   HALs or the data partition.

## 8. Recovery and restoration

### 8.1 What the installer backs up

Before the first partition write, the installer saves `boot.img` and
`dtbo.img` once:

- `/sdcard/HyperOS4-backup/boot.img`
- `/sdcard/HyperOS4-backup/dtbo.img`

It falls back to `/tmp/HyperOS4-backup/` only when `/sdcard` is not mounted;
that fallback is lost on reboot. It does **not** back up `super` or `userdata`.
Formatting data in TWRP erases `/sdcard`, including that backup folder and any
zip kept there. Keep the zip and backups on a microSD card or computer.

### 8.2 Restore `boot` or `dtbo`

1. Boot TWRP.
2. Choose **Install > Install Image**.
3. Select `/sdcard/HyperOS4-backup/boot.img` and the **Boot** partition, or
   `/sdcard/HyperOS4-backup/dtbo.img` and the **Dtbo** partition.
4. Confirm the partition before swiping. Never flash `boot.img` to `dtbo` or
   `dtbo.img` to `boot`.

### 8.3 Restore `super` with the `restore-v1.0.0` pack

The `restore-v1.0.0` release of
[`camzzz67/originos7-s20`](https://github.com/camzzz67/originos7-s20/releases/tag/restore-v1.0.0)
provides a small TWRP zip for the `x1s`:

| Item | Value |
|---|---|
| Asset | `OriginOS7-restore-super-x1s.zip` |
| Size | 69 614 bytes |
| SHA-256 | `a4bcd685942f4d1155508906adf1b1aa39d8ede9f18e3b4c0a2a9098fdff60c1` |
| SHA-256 of `super.img` inside | 67 108 864 bytes; verify the asset SHA-256 before flashing |
| What it writes | Only `/dev/block/by-name/super` |

Verify the asset SHA-256 before flashing. Some older notes at that tag quote
an earlier 69 622-byte build; the attached release asset above (69 614
bytes, SHA-256 `a4bcd685…`) is the one to verify and use.

What the pack does:

- Writes one `super.img` with a valid **empty** dynamic partition table for
  the `x1s` (`system`, `system_ext`, `product`, `vendor`, `odm`; each logical
  partition is a zero extent). It replaces the HyperOS table with a valid
  empty table so a ROM zip can be installed again.
- Does **not** write `boot`, `dtbo`, `vbmeta`, `recovery`, bootloader, modem
  or EFS.
- Does **not** restore the Samsung system and does **not** repair the GPT
  partition table. After flashing the pack, the phone stays in TWRP with no
  bootable Android system: flash another ROM zip or restore Samsung stock
  firmware next.

Steps:

1. Boot TWRP.
2. Choose **Install**, select `OriginOS7-restore-super-x1s.zip`, and confirm.
3. Wait for the success message and verify the readback check in the
   installer output.
4. Flash a ROM zip that installs `super` (and `boot`/`dtbo`), or continue to
   section 8.4 for a full return to Samsung stock via Odin.

### 8.4 Full return to Samsung stock (Odin)

`restore-v1.0.0` only resets the dynamic partition table; it is not a stock
firmware pack. For a complete return to Samsung stock:

1. Download the exact Samsung stock firmware for **SM-G980F** or
   **SM-G981B** matching your model and CSC. Use the same or a newer
   bootloader revision; never use firmware for another model or a lower
   bootloader revision.
2. Boot the phone into Download mode.
3. In Odin, select **AP**, **BL**, **CP** and **CSC** (use `HOME_CSC` to keep
   user data, or `CSC` to wipe data). Use the matching stock firmware and
   flash only with the standard Odin options.
4. Never enable **Nand Erase** or **Re-Partition**. Do not use firmware for
   another model. Let Odin finish and the phone reboot; the first stock boot
   can take several minutes.

The stock Odin firmware restores the Samsung system, `super`, `boot`,
`dtbo` and the other stock partitions. If partitions or the GPT are missing
or damaged, Odin with the stock firmware is the recovery path; the
`restore-v1.0.0` pack does not repair the GPT.

### 8.5 Failure cases

- **Stopped at code 3, 10–15, 39, 41, 42, 43, 44, 47–49 before any write:** no
  partition was replaced. The backup folder may exist if the backup step ran;
  fix the cause and retry, or reboot the previous system.
- **Stopped at code 37 before write (source SHA-256 of `boot`/`dtbo`):**
  nothing was written; verify the published zip SHA-256 and use a complete
  copy.
- **Stopped at code 45:** the `super` write failed and `super` may be partial.
  Do not boot; restore `super` from the `restore-v1.0.0` pack plus a ROM zip,
  your own raw `super` backup, or Samsung stock firmware with Odin.
- **Code 46:** source SHA-256 mismatch occurs before any write (nothing
  written); readback mismatch occurs after writing `super`. On a readback
  mismatch do not boot; restore `super` as above.
- **Stopped at code 36 or 37 after `super` was written:** check the logs.
  `install-logical.sh` writes and verifies `super` before `update-binary`
  writes `boot` and `dtbo`; `super` may already be replaced. Restore
  `boot`/`dtbo` from the backup and either flash the zip again or restore
  `super` as above.
- **Per-image route failures (codes 30–38):** those codes apply only if the
  zip carries the six separate images instead of `super.img`. This release
  uses the `super.img` route.

## 9. Rebuild and publication

The v2 zip includes `fixes/refusals`; the images are unchanged and the
installer chain and `FLASH-INFO.txt` were rebuilt on 16 December 2026. It was
audited offline, uploaded to GoFile, and published as GitHub release
`v2-hyperos4` (tag `v2-hyperos4`, target `main`) on 16 December 2026. China is
recommended and published as `v2-hyperos4-china` on GoFile
<https://gofile.io/d/NYGyvabR>. The old `v1-hyperos4` release and tag are
untouched. The short download note is [`docs/DOWNLOAD.md`](DOWNLOAD.md); the
complete gate is in [`reports/RELEASE-CHECKLIST.md`](../reports/RELEASE-CHECKLIST.md)
and the publication report is [`reports/PUBLISH-v2.md`](../reports/PUBLISH-v2.md).

The verification and publication commands used:

```sh
# 1. Verify the rebuilt zip.
sha256sum work/rebuilt/HyperOS4-S20-global.zip
md5sum work/rebuilt/HyperOS4-S20-global.zip
bash tools/audit-zip.sh work/rebuilt/HyperOS4-S20-global.zip --deep
bash tools/release/verify-zip.sh work/rebuilt/HyperOS4-S20-global.zip

# 2. Upload to GoFile and write reports/release-url-hyperos4-v2.txt.
bash tools/publish/upload-gofile.sh --out reports/release-url-hyperos4-v2.txt \
  work/rebuilt/HyperOS4-S20-global.zip

# 3. Check the written link (must be one HTTPS line).
cat reports/release-url-hyperos4-v2.txt
```

Upload result (16 December 2026): endpoint `https://upload.gofile.io/uploadfile`,
HTTP 200, returned size 9,437,113,435 bytes (matches), MD5
`069d9ae447e1261d4521f6b3c45263d0` (matches), download page HTTP 200, link
<https://gofile.io/d/mIOZANBm>, written to
`reports/release-url-hyperos4-v2.txt`. The 9.4 GB zip exceeds the GitHub
release asset limit and is served by GoFile. The internal `FLASH-INFO.txt`
version stays `v1-hyperos4` because no zip was rebuilt again; `v2-hyperos4` is
the publication tag of the corrected zip. The ROM has never booted on a
Galaxy S20; TWRP installation, mounting of the six logical partitions, first
boot, display, touch, radio, audio, cameras, fingerprint, Wi-Fi, Bluetooth and
calls remain unproven. Publication does not claim a phone test.

Do not commit the zip to git. The verified link is recorded in this page and
in [`docs/DOWNLOAD.md`](DOWNLOAD.md).

## 10. Documentation map

- Download link and checksums: [`docs/DOWNLOAD.md`](DOWNLOAD.md)
- Installation, bootloop recovery and error codes:
  [`docs/INSTALL.md`](INSTALL.md)
- First-boot capture, bootloop logs and failure meanings:
  [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md)
- Pre-publication gate: [`reports/RELEASE-CHECKLIST.md`](../reports/RELEASE-CHECKLIST.md)
- Settings, branding, overlays and boot fstab proofs:
  [`docs/SETTINGS.md`](SETTINGS.md)
- EROFS image rebuilds: [`docs/IMAGES-REBUILD.md`](IMAGES-REBUILD.md)
- Vendor build and SELinux policy: [`docs/VENDOR-BUILD.md`](VENDOR-BUILD.md)
- Kernel and vendor choice: [`docs/VENDOR-CHOICE.md`](VENDOR-CHOICE.md)
- Base decision: [`docs/BASE-DECISION.md`](BASE-DECISION.md)
- Device facts: [`docs/DEVICE.md`](DEVICE.md)
- Super image assembly: [`docs/SUPER-ASSEMBLY.md`](SUPER-ASSEMBLY.md)
- Sources and OTA measurements: [`docs/SOURCES.md`](SOURCES.md)
- Credits and licences: [`CREDITS.md`](../CREDITS.md),
  [`THIRD-PARTY.md`](../THIRD-PARTY.md)

---

HyperOS 4 for Galaxy S20 (`x1s`, SM-G980F / SM-G981B) — **for x1s by tt:@flobrg59**.
