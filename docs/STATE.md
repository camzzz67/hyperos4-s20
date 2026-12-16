# State of the repository

Written on 15 December 2026 against the first commits of
`camzzz67/hyperos4-s20`. Updated on 16 December 2026 after checking the two
published zips, rebuilding the installer entries, comparing the HyperOS 4
boot path with `At30c/HyOS990`, and publishing the rebuilt zips as
`v2-hyperos4-china` (first) and `v2-hyperos4`. Updated again on 16 December
2026 with the static fstab-path proof and the built-in driver check (section
10). This page says what is measured and checked, and what does not exist yet.
Nothing here says that the port boots on a phone.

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
- Releases `v1-hyperos4` (Global) and `v1-hyperos4-china` (China,
  `OS4.0.8.0.XPCCNXM`) were published on 16 December 2026 and are kept
  unchanged as archives. The proprietary source files are not stored in the
  repository.
- The rebuilt zips with the installer fixes in `assets/` and the 64-bit `awk`
  size checks are published on 16 December 2026 as `v2-hyperos4-china`
  (China, first) and `v2-hyperos4` (Global). Their internal `FLASH-INFO.txt`
  still says `VERSION=v1-hyperos4-china` / `VERSION=v1-hyperos4` because no
  zip was rebuilt again; `v2-*` is the publication tag of the corrected zip.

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

## 4. Controls and results (15–16 December 2026)

| Control | Result |
|---|---|
| `tools/ota/extract-ota.py --list` vs `payload-dumper-go -l` | 59 partitions, identical sizes and operation counts |
| `tools/ota/extract-ota.py` rebuild of `mi_product` | SHA256 `cded19641cd2be30c55f4a060ce5c2bd5f394fb0a1c427c8b8112861b2802b0a`, equals manifest and dumper output |
| EROFS guard (`originos7-s20` checker) on stock `system.img` | FAIL: `feature_incompat 0x1`, 2 009 inodes layout 3 → 4.19 cannot mount |
| `tools/super/make-super.sh` synthetic round trip (128 MiB test device) | PASS: 5 partitions, table read back by `lp-read.py` |
| `bash tools/audit/selftest.sh` | PASS: safe fake zip accepted; >2^31 `product` test accepted; unsafe zips refused |
| `bash tools/audit/selftest-versions.sh` | PASS: Global and China super tables are different |
| `bash -n` on `assets/check-super.sh`, `assets/install-logical.sh`, `assets/update-binary` | no error |
| `bash tools/audit-zip.sh <v2 zip> --deep` (both) | PASS: 36 checks, 0 blocking problem |
| `bash tools/release/verify-zip.sh <v2 zip>` (both) | PASS: entries, images, `FLASH-INFO.txt`, assets by size and SHA-256, announcement agree |
| Android 17 `ReadDefaultFstab`/`GetFstabPath` proof against the ramdisk and vendor fstabs (section 10) | PASS statically: first stage reads ramdisk `/system/etc/fstab.exynos990` (six logical rows); second stage reads `/vendor/etc/fstab.exynos990` and skips `first_stage_mount` rows; missing `odm`/`mi_ext` vendor rows are not a gap; no rebuild |
| Kernel IKCONFIG extracted from the China `boot.img` kernel (`scripts/extract-ikconfig`) | 2 109 `=y`, 0 `=m`, 3 360 not set; no `.ko` in ramdisk or vendor; module support compiled in but unused (section 10) |
| GoFile China link recheck (16 December 2026) | TCP 443 connect timeout to `gofile.io`, `api.gofile.io` and `upload.gofile.io`; no HTTP response, so no stream download or second SHA-256; release body still carries the link and hashes |

The `verify-zip.sh` pass for the v2 zips uses the published `DOWNLOAD.md`,
`ZIP-CHINA.txt` and release pages carrying the v2 zip numbers. The verifier
expects the internal `FLASH-INFO.txt` version to remain `v1-hyperos4-china`
for China and `v1-hyperos4` for Global.

## 5. What is not established

- No boot on a phone has been observed; no claim is made in either direction.
  On 16 December 2026 the test phone was in TWRP with stock boot restored and
  OriginOS v9 in `super`; the previous HyperOS 4 test was interrupted before a
  HyperOS boot attempt was made.
- The published v2 zips (and the earlier v1 zips) were not flashed on a
  phone. The installer path on a real TWRP 3.7.1, the backup/restore round
  trip and the first start are unproven.
- Hardware and radio behaviour on `x1s` (display, touch, Wi-Fi, Bluetooth,
  calls/SMS/data, VoLTE/VoWiFi, audio, cameras, fingerprint, GPS, NFC,
  sensors, encryption and reboot stability) remains to be confirmed on a
  physical phone.
- Google services (Play Store sign-in, Play Integrity, Widevine) and the
  Settings > About phone display remain to be confirmed on a physical phone;
  the static checks for branding and settings are in `docs/SETTINGS.md` and
  `docs/FIXES.md`.
- Static checks of `boot.img`, ramdisk, fstab, `super` table, EROFS and
  SELinux do not replace a real boot. See section 9 for the remaining boot
  risks.

## 6. Installer refusal codes (16 December 2026)

| Zip | `check-super.sh` refusal codes | Size bug on `product` |
|---|---|---|
| Global archived `v1-hyperos4` | 10 to 15 (super checks only) | yes: 32-bit test on `3 873 439 744` |
| China archived `v1-hyperos4-china` | 10 to 21 (super, boot and dtbo checks) | yes: 32-bit test on `5 522 849 792` |
| Published v2 (both) | 10 to 21, plus 40 to 49 in `install-logical.sh` | fixed: 64-bit `awk` checks |

Both archived v1 zips contain the old `check-super.sh` and `install-logical.sh`
with shell tests such as `[ "$v" -gt 0 ]`. In TWRP's 32-bit `/sbin/sh`, a
`product` size above 2^31 becomes negative and fails:

- archived China v1: `super size check: FLASH-INFO PARTITION product is zero`
  with code 13, or `FLASH-INFO PARTITION product is zero (code 47)` in
  `install-logical.sh`;
- archived Global v1: same check on `product=3873439744`; the same two failure
  messages and codes apply.

The published v2 zips contain `assets/check-super.sh` with the 64-bit `awk`
helpers and rendered `EXPECTED` (`9370075136` China, `9382658048` Global).
Codes 16 to 21 in `check-super.sh` are: 16 no boot partition, 17 boot size
unreadable, 18 boot size mismatch or image too big, 19 no dtbo partition,
20 dtbo size unreadable, 21 dtbo size mismatch or image too big.

## 7. Published v2 zips and archived v1 zips (16 December 2026)

Published v2 zips (corrected 64-bit installer scripts from `main`; images
byte-for-byte identical to v1):

| Version | File | Size (bytes) | SHA-256 | MD5 | GoFile |
|---|---|---:|---|---|---|
| China `v2-hyperos4-china` | `HyperOS4-S20-china.zip` | 9 424 530 667 | `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` | `73eeb22b03db52996ee0b9bce787fc86` | <https://gofile.io/d/NYGyvabR> |
| Global `v2-hyperos4` | `HyperOS4-S20-global.zip` | 9 437 113 435 | `1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3` | `069d9ae447e1261d4521f6b3c45263d0` | <https://gofile.io/d/mIOZANBm> |

> **Internal `FLASH-INFO.txt` version.** No zip was rebuilt during this
> publication. The `VERSION=` line stays `v1-hyperos4-china` (China) and
> `v1-hyperos4` (Global), which the verifier expects; the `v2-*` tags label
> the publication of the corrected zips.

Archived v1 zips (unchanged, old 32-bit installer entries):

| Version | Size (bytes) | SHA-256 | MD5 |
|---|---:|---|---|
| Global `v1-hyperos4` | 9 437 111 920 | `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7` | `bdd0963c15e17ffd1e2d6d8279bc72c3` |
| China `v1-hyperos4-china` | 9 424 529 990 | `7bedebef3552f70aee73e877f5996d21d8f9c048dab3a0947e16e12e47795a0e` | `5f24ad243b11db7a2d5fc28c78637241` |

Old entries in the archived v1 zips versus `main`:

| Entry | Global v1 | China v1 | `main` asset |
|---|---|---|---|
| `check-super.sh` | 10 137 bytes, SHA `f7f0f369b6265e98a2ed0b8c7829247b19bf9e716d0882dabf6d37ac55f2d62b` (no boot/dtbo) | 14 092 bytes, SHA `9df310e21b4336b0062b87af0b18be6db1b0bacc14d2f70c8bd1901a83fd6049` | 14 727 bytes, SHA `b53e4e5112ac6ef0b851c8645380ad9bda4806f4c18134d77e95463798759eaf` (template `EXPECTED_BYTES`) |
| `install-logical.sh` | 15 809 bytes, SHA `c76ce1c2a75890abddf05e00d03a4d02447f48b31c754634b05ad85c1c8bfc77` | same as Global | 16 508 bytes, SHA `ace0728210a558297460c4a17db326ef4aa71a7d73d05dfe2aef123c75027b84` |
| `update-binary` | 6 860 bytes, SHA `f1ce491a883c0e7e75a19e0b43d1433aceb94e3a5819b64a02c11e5bcd9e2243` | same as Global | 7 286 bytes, SHA `4595cd285843885adbf4a2d518292a2736e77a49ff25e3184bf16d49651dc039` |
| `updater-script` | 276 bytes, SHA `976460cf8cfa87e357b8ca55d69bda6735d1ec994ed5b5800b340fea106b0545` | same | same 276 bytes |
| `FLASH-INFO.txt` | 3 791 bytes, SHA `3221e97f1effbbce73e487ce70b3126e26ce8e2791a850b29e5c8a27fe92934e`, no `BOOT_*`/`DTBO_*` fields | 4 486 bytes, SHA `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d` | root `FLASH-INFO.txt` = China 4 486 bytes |

The two versions differ in their `super.img` and `boot.img`: Global
`super.img` is 9 382 658 048 bytes (`2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e`)
and boot `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56`;
China `super.img` is 9 370 075 136 bytes
(`fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2`)
and boot `bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd`.
`dtbo.img` is the same in both (`a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf`).

Published v2 installer entries:

| Entry | China v2 | Global v2 |
|---|---|---|
| `check-super.sh` | 14 723 bytes, SHA `9724d0b51cc8a88efd71a76d48aae9ab623ac4651803c6cbeeb1b9c74cac598f`, `EXPECTED=9370075136` | 14 723 bytes, SHA `a9784330acb0a4ebbd305b67acb89d8044ece9c58c3956f479e5ad6e89eb75f1`, `EXPECTED=9382658048` |
| `install-logical.sh` | 16 508 bytes, SHA `ace0728210a558297460c4a17db326ef4aa71a7d73d05dfe2aef123c75027b84` | 16 508 bytes, SHA `ace0728210a558297460c4a17db326ef4aa71a7d73d05dfe2aef123c75027b84` |
| `update-binary` | 7 286 bytes, SHA `4595cd285843885adbf4a2d518292a2736e77a49ff25e3184bf16d49651dc039` | 7 286 bytes, SHA `4595cd285843885adbf4a2d518292a2736e77a49ff25e3184bf16d49651dc039` |
| `updater-script` | 276 bytes, SHA `976460cf8cfa87e357b8ca55d69bda6735d1ec994ed5b5800b340fea106b0545` | 276 bytes, SHA `976460cf8cfa87e357b8ca55d69bda6735d1ec994ed5b5800b340fea106b0545` |
| `FLASH-INFO.txt` | 4 486 bytes, SHA `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d` (`VERSION=v1-hyperos4-china`) | 4 369 bytes, SHA `745bbca8c141c48c234069f5f0cebd47ac7f1e10a1a7a3d14e9b1688f9d9873e` (`VERSION=v1-hyperos4`; adds boot/dtbo fields, codes 16–21 text, `super partition capacity` wording) |

The repository has no tracked script that assembles a full zip from the
images and `assets/`; the zips were assembled manually. For the v2 zips, only
the text entries were replaced: `super.img`, `boot.img`, `dtbo.img` and
`images.sha256` were copied byte for byte from the v1 zips, and the images'
SHA-256 were rechecked after copying. `verify-zip.sh` confirms that
`install-logical.sh`, `update-binary`, `updater-script` and the rendered
`check-super.sh` equal the repository assets. `update-binary` has no `OUTFD`,
`ui_print` or `>&35`; `check-super.sh` validates the real `boot`/`dtbo` and
64-bit sizes before writing (codes 16–21). Any future build must use `assets/`
and render `EXPECTED` in `check-super.sh`, then pass `audit-zip.sh --deep` and
`verify-zip.sh`.

## 8. `update-binary` and TWRP `OUTFD` (16 December 2026)

The TWRP error `/tmp/updater: >&35 : illegal file descriptor name` comes from
an updater that writes to a numeric file descriptor inherited from TWRP.
HyperOS 4 `assets/update-binary` (7 286 bytes, SHA `4595cd28…`) does not do
this:

- no `OUTFD`, no `ui_print`, no `/proc/self/fd` write and no `/tmp/updater`
  path in `update-binary` or `updater-script` (checked in `main` and in both
  published zips);
- `say()` prints with `echo "$*" | tee -a "$LOG"`; the only shell redirects
  are normal `>>"$LOG" 2>&1` log redirections, not an updater descriptor;
- `updater-script` is a 276-byte comment stub; there is no edify
  `package_extract_file`.

The same check finds no `>&35`-style updater descriptor in the HyperOS 4
scripts, so there is no matching trap to fix. The sibling OriginOS boot-fix
zip is a separate package and its failure does not come from this installer.

## 9. HyperOS 4 boot path compared with `At30c/HyOS990` (16 December 2026)

Static readings only; no phone was booted during this check.

| Item | HyperOS 4 Global / China zips | `At30c/HyOS990` reference |
|---|---|---|
| `boot.img` | 46 051 328 bytes, header v2, page 2048, kernel 43 507 728, ramdisk 2 195 608, DTB 342 016, empty cmdline, no recovery_dtbo. Global SHA `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56`; China SHA `bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd` | LineageOS 24 boot header and ramdisk, kernel `universal9830` 4.19.325, HyperOS Android 17 init added to ramdisk |
| Kernel | Linux `4.19.325-cip126-st10`; same 6 775-line config in both builds; Global SHA `126f1526cdd48e8f6ccf54cfabc9f1cf12ec78ac3f62ea55dfd1f727f4355d08`, China SHA `2581a35f72b5499a6d99624344d95b5d1004d48cee47078b43f16cba84ff93f4` | LineageOS 24 `universal9830` 4.19.325 + 25 patches; booted on S20+ `y2slte` |
| Ramdisk | identical in Global and China: compressed 2 195 608 bytes SHA `dde867430df8d3dbe4e8f0e4260a9863cd8f2c385d0bf4d31f605c86f13db7a8`, raw 3 573 688 bytes SHA `05bb233b…`, LZ4 legacy; contains `init` (3 568 448 bytes, SHA `3e5e8ed6f766b0c857eb9e65bc86e55de480d3bda5bb6b3bd1ee06b37c52ccdc`) and `system/etc/fstab.exynos990` (3 168 bytes); DTB 342 016 bytes SHA `92bb96f1ee7f03d82e7db3210a7f751dfb02e48d5edd0e591ffe721b51423653`; no `snapuserd`, no `toolbox_ramdisk`, no `/hyos990.ab` | `scripts/hyperos_ramdisk.sh` injects HyperOS 17 `init` (SHA `909fde50…`) plus `snapuserd_ramdisk`, `toolbox_ramdisk`, `snapuserd.rc` for virtual A/B and patches a `mi_product` AVB instruction |
| `init` | Android 17 AOSP/LineageOS init: strings `system/core/init/first_stage_mount_android.cpp`, `system/core/init/switch_root.cpp`, `Created logical partition`, `Could not read logical partition metadata`, 202604 SELinux paths | HyperOS Android 17 init from `init_boot.img`, plus virtual A/B tools; boot documented in `docs/virtual-ab.md` |
| fstab | ramdisk `fstab.exynos990`: `system`, `system_ext`, `vendor`, `product`, `odm /odm` (`erofs wait,logical,first_stage_mount`), `mi_ext /mnt/vendor/mi_ext` (`erofs wait,logical,first_stage_mount,nofail`); no `slotselect`; no `system_dlkm`/`vendor_dlkm`. Vendor fstab has only `system`, `system_ext`, `vendor`, `product` | fstab with `slotselect`, eight `_a`/`_b` partitions (`system_dlkm`/`vendor_dlkm` included), `overlays` on `mi_ext` |
| `super` table | liblp metadata 10.0, 2 slots, logical block 4096, group `main`, six read-only partitions, 1 MiB aligned: Global system 745 537 536, system_ext 720 371 712, product 3 873 439 744, mi_ext 1 202 716 672, vendor 250 609 664, odm 1 048 576; China system 970 981 376, system_ext 804 257 792, product 5 522 849 792, mi_ext 458 227 712, vendor 250 609 664, odm 1 048 576. No `_a`/`_b` suffix | super with `_a`/`_b` suffixes and bootctl HAL; virtual A/B |
| EROFS | all six logical partitions in both versions: magic `0xe0f5e1e2`, `feature_compat=0x7`, `feature_incompat=0x0`, block bits 12. No incompatible feature | LineageOS 4.19 kernel with EROFS support |
| Kernel options | `CONFIG_EROFS_FS=y` with XATTR/ACL/SECURITY/ZIP/PCPU kthread, `LZ4_DECOMPRESS=y`, `ZSTD_DECOMPRESS=y`, `DM_VERITY`, `DM_USER`, `DM_SNAPSHOT`, `DM_CRYPT`, `OVERLAY_FS`, `SECURITY_SELINUX=y`, `KSU`, `MILLET`, `VSOCKETS`; vendor tree has no `.ko` modules | Same LineageOS base with HyOS adaptations |
| SELinux | vendor `precompiled_sepolicy` version 30 MLS; Global SHA `11d5fe53ce1f35f5c0a00487d1d9015faecee9aa676c36d1e2e184e93d5b2963`, China SHA `77ff4cd4f61bac35f806cc1c81986a199f8d98456632945a93eb814059f50e74`; `plat_sepolicy_vers.txt` = `202604`; system `plat_sepolicy_and_mapping.sha256` = `f12c5223…` matches vendor; `hyos_displayfeature`, `hyos_perf`, `hyos_fingerprint_ext_service` symbols are present in both precompiled policies | HyperOS 17 SELinux 202604 policy with HyOS symbols |
| A/B selection | kernel has `hyos_ab.c` with `early_param("hyos.ab")` and marker `/hyos990.ab`; cmdline is empty and the ramdisk has no marker, so `hyos_ab_select()` is not activated; no `androidboot.slot_suffix`; vendor `build.prop` has `ro.boot.dynamic_partitions=true` and `ro.build.ab_update=false`; no bootctl HAL visible | `slotselect` and virtual A/B active |

Comparison with the OriginOS v9 blockage: on OriginOS v9 the ramdisk had an
Android 11 `init` that did `SwitchRoot` to a flat `system` image, so the
HyperOS logical-partition layout could not start. The HyperOS 4 ramdisk has
an Android 17 `init` with the `first_stage_mount` code path, and its ramdisk
fstab names the same six logical partitions, in EROFS with no incompatible
feature, that the `super` table declares. This specific flat-image risk is
not present statically. In addition, vendor build properties say Android 17 /
SDK 37 / API level 202604, matching the system build properties and the
precompiled SELinux policy version.

Remaining boot risks to prove on a real phone:

1. `first_stage_mount` must create the six `dm` logical devices from the real
   `super` partition and mount all six EROFS images. This has not run on a
   phone.
2. The ramdisk contains no `snapuserd` or `toolbox_ramdisk`, and `super` is
   not A/B-suffixed. If the bootloader or a runtime path adds a slot suffix,
   the partition names would not match the table.
3. **Resolved statically on 16 December 2026 (section 10).** The boot
   ramdisk fstab is read in first stage (`/system/etc/fstab.exynos990`), so
   all six logical partitions are mounted there. The vendor fstab is read
   only in second stage by the vendor `mount_all` calls, which skip every
   `first_stage_mount` row; the absent `odm` and `mi_ext` rows in
   `/vendor/etc/fstab.exynos990` therefore do not remove those mounts. The
   runtime mount of the six partitions is still unproven on a phone.
4. **Checked statically on 16 December 2026 (section 10).** The extracted
   kernel config has 2 109 built-in `=y` options, 0 `=m`, and the ramdisk and
   vendor tree contain no `.ko` files; no init script calls `insmod` or
   `modprobe`. Module support is compiled in (`CONFIG_MODULES=y`), but the
   build does not depend on external modules. Probe and hardware behaviour
   of each driver (display, touch, storage, radio, audio, cameras, Wi-Fi,
   Bluetooth, NFC, sensors) remain unproven on `x1s`.
5. SELinux policy files and their `plat_sepolicy` hash agree statically, but
   runtime policy loading, `dm-verity`/AVB and first-boot service rules are
   unproven.
6. The boot image has an empty cmdline and no `vendor_boot`/`init_boot`; the
   Android 17 `init` must start from this `boot.img` ramdisk alone. This has
   not been observed.
7. `hyos_ab` is compiled into the kernel but not activated by cmdline or
   ramdisk marker. Real boot must confirm that the kernel does not expect an
   `_a`/`_b` suffix.

## 10. Static proof: fstab path and built-in drivers (16 December 2026)

No phone was used and no image or zip was changed for this check. The
question was whether the vendor fstab (four logical rows) creates a boot gap
next to the ramdisk fstab (six logical rows), and whether the kernel expects
`.ko` modules from vendor.

### 10.1 Which fstab Android 17 init reads

Sources read: AOSP `android17-release` (`platform/system/core` commit
`545d2487e38192a2ce25040897ced877cf6b4f53`,
`init/first_stage_mount_android.cpp`, `init/first_stage_mount.cpp`; and
`platform/system/fs/fs_mgr` commit
`157112fcbaa00b6e84c63146cfde249c56cd652c`, `libfstab/fstab.cpp`,
`fs_mgr.cpp`). Line references are to those files.

1. **First stage calls the default fstab reader.** In
   `first_stage_mount_android.cpp` lines 48-60,
   `FirstStageMount::Create()` calls `ReadDefaultFstab(&fstab)` (`failed to
   read default fstab for first stage mount`) and then selects the
   `first_stage_mount` entries. `ReadDefaultFstab()` (`libfstab/fstab.cpp`
   lines 765-780) calls `GetFstabPath()`.
2. **Path search order.** `GetFstabPath()` (`libfstab/fstab.cpp` lines
   468-490) tries `fstab_suffix`, then `hardware`, then
   `hardware.platform`; for each suffix it checks:
   `/odm/etc/fstab.`, `/vendor/etc/fstab.`, `/system/etc/fstab.`,
   `/first_stage_ramdisk/system/etc/fstab.`, `/fstab.`,
   `/first_stage_ramdisk/fstab.` and returns the first existing file.
   The ramdisk `init` binary contains all six prefix strings (offsets
   0x140e9, 0x188ac, 0x222f, 0x19907, 0x88b1, 0x13dd), plus
   `failed to read default fstab for first stage mount` (0x69fd) and
   `ReadDefaultFstab` (0x1c435); `init` SHA-256 is
   `3e5e8ed6f766b0c857eb9e65bc86e55de480d3bda5bb6b3bd1ee06b37c52ccdc`
   (3 568 448 bytes) in both `boot.img` files.
3. **The only fstab in the boot ramdisk is `/system/etc/fstab.exynos990`.**
   The ramdisk tree has 16 cpio records and no `/vendor/etc`,
   `/odm/etc`, `/first_stage_ramdisk`, `/fstab.exynos990` or
   `/first_stage_ramdisk/fstab.exynos990`; its only fstab is
   `system/etc/fstab.exynos990` (3 168 bytes, SHA-256
   `d0a034c30ff85b59226885a4fa8c362eb1c4f602bffac28b38c25c85bd4c1ee6`).
   The DTB `chosen` `bootargs` contains `androidboot.hardware=exynos990`
   (DTB offset 0x39ac4; the China DTB SHA-256 is
   `92bb96f1ee7f03d82e7db3210a7f751dfb02e48d5edd0e591ffe721b51423653`),
   so the suffix is `exynos990`. Before `/vendor` is mounted,
   `/odm/etc/fstab.exynos990` and `/vendor/etc/fstab.exynos990` do not
   exist; `GetFstabPath()` therefore returns the ramdisk
   `/system/etc/fstab.exynos990`. The vendor fstab is **not** read in first
   stage.
4. **The ramdisk fstab mounts all six logical partitions in first stage.**
   Its six `first_stage_mount` rows cover `system`, `system_ext`, `vendor`,
   `product`, `odm /odm` and `mi_ext /mnt/vendor/mi_ext` (`mi_ext` has
   `nofail`). In `first_stage_mount.cpp`, `TrySwitchSystemAsRoot()` mounts
   `/system` and switches root to it (lines 283-300), then
   `MountPartitions()` mounts the other rows (lines 349-384); a failed
   mount is fatal except for `nofail` or `formattable` rows. `odm` has no
   `nofail`, so it must mount; `mi_ext` is allowed to fail without stopping
   first stage.
5. **Second stage reads the vendor fstab but skips first-stage rows.**
   Vendor `etc/init/init.exynos990.rc` lines 1523 and 1526 run
   `mount_all /vendor/etc/fstab.${ro.hardware} --late` and `--early`
   (`ro.hardware=exynos990`), so the vendor fstab is read there. Both
   vendor images contain `etc/fstab.exynos990` (3 046 bytes, SHA-256
   `369d8a6bff4463644836bb5202248aa97ffa28ed278ae2a09ae7fd999464398c`,
   identical in `vendor-c.img` and `vendor-g.img`); its four logical rows
   (`system`, `system_ext`, `vendor`, `product`) all carry
   `first_stage_mount`. In `fs_mgr.cpp` `fs_mgr_mount_all()` (lines
   1541-1570), any entry with `first_stage_mount` is skipped unless it is
   formattable and not yet mounted. The missing `odm` and `mi_ext` rows in
   the vendor fstab are therefore never visited; `fs_mgr_mount_all()` does
   not unmount partitions, and no vendor init script calls `umount_all`.
   `/odm` and `/mnt/vendor/mi_ext` stay mounted from first stage.
6. **Conclusion.** The difference between the two fstab files is not a
   boot gap in the static path. No vendor fstab row was added, no
   `vendor.img` or `super.img` was rebuilt, and the published China zip is
   unchanged. Runtime mount of the six `dm` logical devices from the real
   `super` partition remains unproven until a phone boot.

### 10.2 Driver modules

- `scripts/extract-ikconfig` on the China kernel (`work/piece2/unpack-c/kernel`,
  SHA-256 `2581a35f72b5499a6d99624344d95b5d1004d48cee47078b43f16cba84ff93f4`)
  returns the same configuration as the Global kernel (SHA-256
  `c3708f78c7e4a82aa081390849e24b9200f5aef0a5ed35597e148bf28d7fb51d`,
  6 775 lines): 2 109 `CONFIG_*=y`, **0** `=m`, 3 360 not set.
- Module support is compiled in (`CONFIG_MODULES=y`, `CONFIG_MODULE_UNLOAD=y`,
  `CONFIG_MODVERSIONS=y`, `CONFIG_MODULE_SIG=n`), and the kernel vermagic is
  `4.19.325-cip126-st10 SMP preempt mod_unload modversions aarch64`. No
  `.ko`/`.ko.*` file exists in the boot ramdisk, `vendor-c-tree`,
  `vendor-g-tree`, `vendor_dlkm` or `odm_dlkm`; `vendor_dlkm` and
  `odm_dlkm` contain only `etc/build.prop`, and the `super` table has no
  `system_dlkm`/`vendor_dlkm` partition. No vendor init `.rc` or ramdisk file
  calls `insmod` or `modprobe`.
- Built-in options include: EROFS (`EROFS_FS`, XATTR, ACL, SECURITY, ZIP),
  `DM_VERITY`, `DM_CRYPT`, `DM_USER`, `EXT4_FS`, `F2FS_FS`,
  `SECURITY_SELINUX`, `OVERLAY_FS`; storage `SCSI_UFS_EXYNOS`,
  `UFSFEATURE`, `UFSHPB`, `MMC_DW_EXYNOS`; USB `USB_DWC3_EXYNOS`,
  `PHY_EXYNOS_USBDRD`; display `EXYNOS_DPU30`, `EXYNOS_MIPI_DSIM`,
  `EXYNOS_DECON_LCD_S6E3HAB`, `MALI_MIDGARD`; touch
  `TOUCHSCREEN_SEC_TS_Y79A`; audio `SND_SOC_SAMSUNG_EXYNOS9830`,
  `SND_SOC_SAMSUNG_ABOX`, `SND_SOC_CS35L41`; camera `VIDEO_EXYNOS`,
  `EXYNOS_PABLO_ISP`, camera CIS `3J1`/`GW2`/`2LA`/`2LD`; connectivity
  `BCM4375`, `BCMDHD_PCIE`, `BCM_DHD_WLAN`, `BROADCOM_WIFI`, `BT_BCM43XX`,
  `SAMSUNG_NFC`; sensors `SENSORS_SSP` (with LSM6DSO, LPS22H, TMD4907),
  `SENSORS_SX9360`, `SENSORS_TCS3407`, `SENSORS_QBT2000`; charging
  `MFD_MAX77705`, `CHARGER_MAX77705`, `FUELGAUGE_MAX77705`,
  `BATTERY_SAMSUNG`; modem interface `EXYNOS_MODEM_IF`,
  `SEC_MODEM_S5100`.
- **Limit of this proof:** the files show that this build does not expect
  external `.ko` modules from vendor and that the listed options are
  compiled in. They do not show that every driver probes, that firmware
  files load, or that any hardware works. Those remain phone-only tests
  (display, touch, storage, radio, audio, cameras, fingerprint, Wi-Fi,
  Bluetooth, NFC, sensors and reboot stability).

### 10.3 Publication recheck (China)

- GoFile China `https://gofile.io/d/NYGyvabR` was retried on 16 December
  2026. DNS returned `23.237.53.186` and `160.202.167.55`, but TCP port 443
  timed out for `gofile.io`, `api.gofile.io` and `upload.gofile.io` (curl
  exit 28, HTTP code 000); `store10.gofile.io` IPv6 was unreachable from the
  VM. No HTTP response was received, so no stream download or second
  SHA-256 could be done. The upload evidence remains: HTTP 200 JSON `ok`,
  returned size 9 424 530 667 bytes and MD5 `73eeb22b03db52996ee0b9bce787fc86`
  matching local.
- GitHub release `v2-hyperos4-china` (release id 485121404) was fetched with
  the GitHub API. Its description contains
  `https://gofile.io/d/NYGyvabR`, size 9 424 530 667 bytes, SHA-256
  `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` and
  MD5 `73eeb22b03db52996ee0b9bce787fc86`, matching the published zip data.
