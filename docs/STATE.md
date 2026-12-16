# State of the repository

Written on 15 December 2026 against the first commits of
`camzzz67/hyperos4-s20`. Updated on 16 December 2026 after checking the two
published zips, rebuilding the installer entries, comparing the HyperOS 4
boot path with `At30c/HyOS990`, publishing the rebuilt zips as
`v2-hyperos4-china` and `v2-hyperos4`, adding the static fstab/driver proof
(section 10), the static SELinux/AVB/dm-verity proof and boot log kit
(section 11), and the static `/data` metadata-encryption proof with the
vbmeta evidence recheck (section 12). Earlier long-form details remain in git
history. This page
says what is measured and checked, and what does not exist yet. Nothing here
says that the port boots on a phone.

## 0. Current direction

The primary base is LineageOS 24.0 vendor and kernel for `x1s`, with the
HyperOS 4 adaptations of `At30c/HyOS990` (`epoll_pwait2` syscall 441 for
Linux 4.19, SELinux 30.0 generator, VNDK 30, AIDL graphics V2/V5, MIVI camera
adapter, HIDL 6.0 audio, 64-bit-only ABI). The factory Samsung Android 11
vendor is a secondary, unproven path. See [`BASE-DECISION.md`](BASE-DECISION.md).

## 1. What exists

- Repository scaffold: README, licence, provenance, device facts, source
  report, port method, obstacle list, state.
- Measured Xiaomi HyperOS 4 source (`OS4.0.1.0.XPCMIXM`, Xiaomi 17 Global):
  OTA size and SHA256, payload size and SHA256, 59-partition payload table,
  partition inspection, EROFS format, SELinux/VNDK gaps, `super` budget.
- Adapted tooling: payload reader, `super` builder and liblp reader, TWRP
  shell installer scripts, zip audit and selftest.
- Reproducible build inputs and raw images were removed on 15 December 2026
  to keep disk space free for the LineageOS-based build.
- Releases `v1-hyperos4` and `v1-hyperos4-china` were published on
  16 December 2026 and kept as unchanged archives. The corrected zips are
  published as `v2-hyperos4-china` (China, first) and `v2-hyperos4` (Global);
  their internal `FLASH-INFO.txt` still says `VERSION=v1-hyperos4-china` /
  `VERSION=v1-hyperos4` because no zip was rebuilt again.
- Boot log kit: [`docs/BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md) and
  `tools/device/capture-boot-logs.sh` (section 11.3).

## 2. Fixed sizes of the phone

From `docs/DEVICE.md` (`originos7-s20`, same phone): `boot` 61 865 984 bytes
(59 MiB); `dtbo` 8 388 608 bytes (8 MiB); `super` 9 437 184 000 bytes
(9 000 MiB); logical group maximum 9 432 989 696 bytes; `super.img` cut
limit 9 382 658 048 bytes; factory Samsung `vendor` / `odm`
1 072 431 104 / 540 672 bytes; pinned boot image of `originos7-s20`
44 994 560 bytes, SHA256
`3521f615624f182a12c5104c6711f33352ea6ee9857286aca359e75dd9013652`.

## 3. Source measured

OTA 8 525 148 629 bytes, SHA256
`4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866`;
`payload.bin` 8 525 139 704 bytes, SHA256
`68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f`;
59 partitions; base Android 17 (SDK 37), HyperOS 4 `OS4.0.1.0.XPCMIXM`.
Stock `system` / `system_ext` / `product` / `mi_ext` are 751 710 208 /
731 672 576 / 3 939 082 240 / 1 219 289 088 bytes. Stock EROFS has
`feature_incompat=0x1` (`LZ4_0PADDING`), layout 3 inodes: the guard refuses
on 4.19. SELinux mapping `30.0.cil` is absent from `system` and `product`;
VNDK 30 APEX is absent (`system_ext` has `vndk.v34.apex` only).

## 4. Controls and results (15-16 December 2026)

| Control | Result |
|---|---|
| `tools/ota/extract-ota.py --list` vs `payload-dumper-go -l` | 59 partitions, identical sizes and operation counts |
| `extract-ota.py` rebuild of `mi_product` | SHA256 `cded19641cd2be30c55f4a060ce5c2bd5f394fb0a1c427c8b8112861b2802b0a`, equals manifest and dumper output |
| EROFS guard on stock `system.img` | FAIL: `feature_incompat 0x1`, 2 009 inodes layout 3; 4.19 cannot mount |
| `tools/super/make-super.sh` synthetic round trip | PASS: 5 partitions, table read back by `lp-read.py` |
| `bash tools/audit/selftest.sh` | PASS: safe fake zip accepted; >2^31 `product` test accepted; unsafe zips refused |
| `bash tools/audit/selftest-versions.sh` | PASS: Global and China super tables differ |
| `bash -n` on `check-super.sh`, `install-logical.sh`, `update-binary` | no error |
| `bash tools/audit-zip.sh <v2 zip> --deep` (both) | PASS: 36 checks, 0 blocking |
| `bash tools/release/verify-zip.sh <v2 zip>` (both) | PASS: entries, images, `FLASH-INFO.txt`, assets and announcement agree |
| Android 17 fstab-path proof (section 10) | PASS statically: first stage reads ramdisk `/system/etc/fstab.exynos990` (six rows); second-stage `mount_all` skips `first_stage_mount` rows; missing vendor `odm`/`mi_ext` rows are not a gap; no rebuild |
| Kernel IKCONFIG and modules (section 10) | 2 109 `=y`, 0 `=m`, 3 360 not set; no `.ko` in ramdisk/vendor; module support compiled but unused |
| SELinux and AVB/dm-verity static proof (section 11) | PASS statically: policy hashes match, 0 missing context types, init transition and `vendor_init` present; fstabs have no avb/verity flags; `boot.img` has no AVB footer; phone vbmeta flags=3 is unproven (only HyOS990 S20+ notes; no S20 raw dump in HyperOS/originos7); no rebuild |
| `/data` metadata-encryption static proof (section 12) | PASS statically: fstab options valid (v2), kernel `DM_DEFAULT_KEY`/FBE/FMP, `vold`/`keystore2`/keymaster 4.0/TEEGRIS and format tools present; first-boot path complete for wiped/empty `/data` or empty f2fs; no missing component; no rebuild |
| GoFile China link recheck (16 Dec 2026) | TCP 443 timeout to `gofile.io`, `api.gofile.io`, `upload.gofile.io`; no HTTP response or second SHA-256; release body still carries link and hashes |

The `verify-zip.sh` pass uses the published `DOWNLOAD.md`, `ZIP-CHINA.txt` and
release pages carrying the v2 numbers. The internal `FLASH-INFO.txt` version
remains `v1-hyperos4-china` (China) / `v1-hyperos4` (Global), as expected.

## 5. What is not established

- No boot on a phone has been observed. On 16 December 2026 the test phone
  was in TWRP with stock boot restored and OriginOS v9 in `super`; the
  earlier HyperOS 4 test was interrupted before a boot attempt.
- The published v2 zips (and v1 zips) were not flashed on a phone. The TWRP
  3.7.1 path, backup/restore round trip and first start are unproven.
- Hardware and radio behaviour on `x1s` (display, touch, Wi-Fi, Bluetooth,
  calls/SMS/data, VoLTE/VoWiFi, audio, cameras, fingerprint, GPS, NFC,
  sensors, encryption, reboot stability) is unconfirmed.
- Google services (Play Store, Play Integrity, Widevine), Settings > About
  phone and vendor service rules remain to confirm; static branding/settings
  checks are in `docs/SETTINGS.md` and `docs/FIXES.md`.
- Static checks do not replace a real boot; remaining boot risks are in
  sections 9, 11 and 12.

## 6. Installer refusal codes

Archived `v1-hyperos4` (Global) checks 10-15 (super only); archived
`v1-hyperos4-china` checks 10-21 (super, boot, dtbo). Both have the 32-bit
shell size bug on `product` (3 873 439 744 Global / 5 522 849 792 China):
code 13 with `FLASH-INFO PARTITION product is zero`, or code 47 in
`install-logical.sh`. Published v2 zips have 64-bit `awk` checks and codes
10-21 plus 40-49. In `check-super.sh`: 16 no boot, 17 boot size unreadable,
18 boot mismatch/too big, 19 no dtbo, 20 dtbo size unreadable, 21 dtbo
mismatch/too big. Full code table: [`FLASH-PLAN.md`](FLASH-PLAN.md) section 6.

## 7. Published v2 zips and archived v1 zips

| Version | File | Size (bytes) | SHA-256 | MD5 | GoFile |
|---|---|---:|---|---|---|
| China `v2-hyperos4-china` | `HyperOS4-S20-china.zip` | 9 424 530 667 | `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` | `73eeb22b03db52996ee0b9bce787fc86` | <https://gofile.io/d/NYGyvabR> |
| Global `v2-hyperos4` | `HyperOS4-S20-global.zip` | 9 437 113 435 | `1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3` | `069d9ae447e1261d4521f6b3c45263d0` | <https://gofile.io/d/mIOZANBm> |

Images byte-identical to v1. China `super.img` 9 370 075 136 bytes SHA
`fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2`, boot
`bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd`;
Global `super.img` 9 382 658 048 bytes SHA
`2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e`, boot
`f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56`;
common `dtbo.img` SHA
`a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf`.
Archived v1 zips (unchanged): Global 9 437 111 920 bytes SHA
`4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7`;
China 9 424 529 990 bytes SHA
`7bedebef3552f70aee73e877f5996d21d8f9c048dab3a0947e16e12e47795a0e`.
Published v2 entries: `check-super.sh` 14 723 bytes (China SHA
`9724d0b51cc8a88efd71a76d48aae9ab623ac4651803c6cbeeb1b9c74cac598f`,
Global `a9784330acb0a4ebbd305b67acb89d8044ece9c58c3956f479e5ad6e89eb75f1`);
`install-logical.sh` 16 508 bytes
`ace0728210a558297460c4a17db326ef4aa71a7d73d05dfe2aef123c75027b84`;
`update-binary` 7 286 bytes
`4595cd285843885adbf4a2d518292a2736e77a49ff25e3184bf16d49651dc039`;
`updater-script` 276 bytes
`976460cf8cfa87e357b8ca55d69bda6735d1ec994ed5b5800b340fea106b0545`.
No tracked script assembles a full zip; entries were replaced manually and the
images copied byte for byte. See [`FLASH-PLAN.md`](FLASH-PLAN.md) section 0.

## 8. `update-binary` and TWRP `OUTFD`

The TWRP error `/tmp/updater: >&35 : illegal file descriptor name` does not
come from these scripts: `update-binary`/`updater-script` have no `OUTFD`,
`ui_print`, `/proc/self/fd` write or `>&35`; `say()` uses `echo ... | tee -a`
to the log, and `updater-script` is a 276-byte comment stub with no edify
`package_extract_file`. The sibling OriginOS boot-fix zip is separate.

## 9. HyperOS 4 boot path compared with `At30c/HyOS990`

| Item | HyperOS 4 Global / China zips | `At30c/HyOS990` reference |
|---|---|---|
| `boot.img` | 46 051 328 bytes, header v2, page 2048, kernel 43 507 728, ramdisk 2 195 608, DTB 342 016, empty cmdline, no recovery_dtbo; China SHA `bdb04940...`, Global `f8e23cd9...` | LineageOS 24 boot, `universal9830` 4.19.325, HyperOS 17 init added |
| Kernel | Linux `4.19.325-cip126-st10`; China config SHA `2581a35f...`, Global `126f1526...` | LineageOS 24 `universal9830` 4.19.325 + 25 patches; booted on S20+ `y2slte` |
| Ramdisk | identical both: LZ4 legacy, 2 195 608 bytes SHA `dde867430df8d3dbe4e8f0e4260a9863cd8f2c385d0bf4d31f605c86f13db7a8`; `init` 3 568 448 bytes SHA `3e5e8ed6f766b0c857eb9e65bc86e55de480d3bda5bb6b3bd1ee06b37c52ccdc`; `system/etc/fstab.exynos990`; DTB SHA `92bb96f1ee7f03d82e7db3210a7f751dfb02e48d5edd0e591ffe721b51423653`; no `snapuserd`/`toolbox_ramdisk`/`/hyos990.ab` | `hyperos_ramdisk.sh` injects HyperOS 17 init, `snapuserd_ramdisk`, `toolbox_ramdisk`, `snapuserd.rc` for virtual A/B |
| `init` | Android 17 AOSP/LineageOS init: `first_stage_mount_android.cpp`, `switch_root.cpp`, `Created logical partition`, `Could not read logical partition metadata` | HyperOS Android 17 init plus virtual A/B tools |
| fstab | ramdisk `fstab.exynos990`: `system`, `system_ext`, `vendor`, `product`, `odm /odm`, `mi_ext /mnt/vendor/mi_ext` (`nofail`) all `erofs wait,logical,first_stage_mount`; no slotselect/dlkm. Vendor fstab has only four (`system`, `system_ext`, `vendor`, `product`) | fstab with `slotselect`, `_a`/`_b`, dlkm, overlays on `mi_ext` |
| `super` | liblp 10.0, 2 slots, logical block 4096, group `main`, six read-only partitions, no `_a`/`_b`: Global system 745 537 536, system_ext 720 371 712, product 3 873 439 744, mi_ext 1 202 716 672, vendor 250 609 664, odm 1 048 576; China system 970 981 376, system_ext 804 257 792, product 5 522 849 792, mi_ext 458 227 712, vendor 250 609 664, odm 1 048 576 | virtual A/B with `_a`/`_b` and bootctl HAL |
| EROFS | all six logical partitions both versions: magic `0xe0f5e1e2`, `feature_compat=0x7`, `feature_incompat=0x0`, block bits 12 | LineageOS 4.19 kernel EROFS |
| Kernel options | `EROFS_FS=y` (XATTR/ACL/SECURITY/ZIP/PCPU), LZ4/ZSTD, `DM_VERITY`, `DM_USER`, `DM_SNAPSHOT`, `DM_CRYPT`, `OVERLAY_FS`, `SECURITY_SELINUX=y`, KSU, MILLET, VSOCKETS; no `.ko` | Same base |
| SELinux | vendor `precompiled_sepolicy` v30 MLS; China SHA `77ff4cd4f61bac35f806cc1c81986a199f8d98456632945a93eb814059f50e74` | HyperOS 17 SELinux 202604 policy with HyOS symbols |
| A/B | `hyos_ab.c` present (`early_param(hyos.ab)`, marker `/hyos990.ab`); cmdline empty, no marker, no slot suffix; vendor `ro.boot.dynamic_partitions=true`, `ro.build.ab_update=false`; no bootctl HAL visible | `slotselect` and virtual A/B active |

The OriginOS v9 flat-system blockage is absent statically: the HyperOS ramdisk
has Android 17 `init` with `first_stage_mount`, and its six-row fstab matches
the `super` table. Remaining boot risks: six `dm` devices must be created and
mounted on the phone; no bootloader/runtime slot suffix; vendors' missing
`odm`/`mi_ext` rows are harmless (section 10); drivers are built in but probe
is untested; SELinux runtime/AVC and vbmeta bytes are untested (section 11);
Android 17 `init` must start from this `boot.img` alone (no
`vendor_boot`/`init_boot`); `hyos_ab` must stay inactive.

## 10. Static proof: fstab path and built-in drivers (16 December 2026)

AOSP `android17-release` `545d2487e38192a2ce25040897ced877cf6b4f53`
(`init/first_stage_mount_android.cpp`, `init/first_stage_mount.cpp`) and
fs_mgr `157112fcbaa00b6e84c63146cfde249c56cd652c` (`libfstab/fstab.cpp`,
`fs_mgr.cpp`).

- **Fstab path:** `FirstStageMount::Create()` calls `ReadDefaultFstab()` ->
  `GetFstabPath()`, which tries `/odm/etc/fstab.`, `/vendor/etc/fstab.`,
  `/system/etc/fstab.` for suffix `exynos990` (DTB bootargs contain
  `androidboot.hardware=exynos990`). Before `/vendor` is mounted, only the
  ramdisk `/system/etc/fstab.exynos990` exists (3 168 bytes, SHA
  `d0a034c30ff85b59226885a4fa8c362eb1c4f602bffac28b38c25c85bd4c1ee6`), so
  first stage reads it and mounts all six rows; `odm` is mandatory, `mi_ext`
  is `nofail`. Vendor init later runs `mount_all
  /vendor/etc/fstab.exynos990`; all four vendor rows carry
  `first_stage_mount`, which `fs_mgr_mount_all()` skips (lines 1541-1570).
  Missing vendor `odm`/`mi_ext` rows are not a gap; no `umount_all` exists.
  Runtime mount of the six logical devices remains unproven.
- **Drivers:** extracted kernel config (China kernel SHA `2581a35f...`,
  Global `c3708f78...`, 6 775 lines): 2 109 `=y`, 0 `=m`, 3 360 not set.
  No `.ko` in ramdisk or vendor/dlkm trees; no init script calls
  `insmod`/`modprobe`. Built-in options cover EROFS, DM, EXT4/F2FS, SELinux,
  overlay, UFS/USB/display/touch/audio/camera/Wi-Fi/Bluetooth/NFC/sensors/
  charger/modem. Hardware probe and firmware loading remain phone-only tests.
- **Publication recheck:** GoFile China link timed out on TCP 443; no second
  download/hash; release body still carries the link and hashes.

## 11. Static proof: SELinux, AVB/dm-verity, boot log kit (16 Dec 2026)

No phone was used and no image or zip changed. Kit:
[`BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md) and
`tools/device/capture-boot-logs.sh`.

### 11.1 SELinux: policy load, init domain, first-boot contexts

Sources: `work/piece2/vendor-c-tree/etc/selinux` and extracted China
`system`/`system_ext`/`product`/`odm` policy files; AOSP `android17-release`
`545d2487e38192a2ce25040897ced877cf6b4f53` (`selinux.cpp`,
`first_stage_init.cpp`, `first_stage_mount.cpp`, `builtins.cpp`, `util.cpp`)
and `external/selinux` `e041cbd12d2af187567d22a8aa7a060dbfcd5f25`
(`android_device.c`).

- **Policy package and load path:** `/odm/etc/selinux` has no
  `precompiled_sepolicy` (`odm_sepolicy.cil` 1 byte, contexts 0 bytes,
  `odm_property_contexts` 163 bytes), so init selects
  `/vendor/etc/selinux/precompiled_sepolicy` (1 220 851 bytes, SHA-256
  `77ff4cd4f61bac35f806cc1c81986a199f8d98456632945a93eb814059f50e74`, v30
  MLS). Vendor hashes equal the other images: plat
  `f12c5223bb240b4c3c069d5393284a10d380b2a0921a3637a7e99355d49843f9` =
  `/system/etc/selinux/plat_sepolicy_and_mapping.sha256`; system_ext
  `7317f8cb01fcd5e092409f16191a7379cb09e84670aea1a59de2b62ea1153564`;
  product `26b1f5823c85a3be2bc06350ecaea7be99b8a2b8eee62be38d33213e744cda24`.
  Ramdisk `init` (SHA
  `3e5e8ed6f766b0c857eb9e65bc86e55de480d3bda5bb6b3bd1ee06b37c52ccdc`) runs
  first stage then `/system/bin/init selinux_setup` after mounts
  (`first_stage_init.cpp` 572-589). System `/system/bin/init` (SHA
  `83a825d3294bdc23eb03f1ea771a609c5dff6eb31028365b7f3395b442d32f07`)
  contains the precompiled paths and `.sha256` suffixes; `ReadPolicy()` uses
  `LOG(FATAL) << Unable to open SELinux policy` (`selinux.cpp` 418-430,
  690-711).
- **Kernel and enforcing:** `plat_sepolicy_vers.txt` and
  `genfs_labels_version.txt` are `202604`; kernel
  `POLICYDB_VERSION_MAX=31` accepts v30. `CONFIG_SECURITY_SELINUX=y`,
  `DEVELOP=y`, `BOOTPARAM` not set. `boot.img` cmdline/extra_cmdline are all
  zero; DTB bootargs contain no `androidboot.selinux` or `veritymode`.
  `IsEnforcing()` defaults true.
- **Init domain:** `plat_file_contexts` line 212 maps `/system/bin/init` to
  `init_exec`; `plat_sepolicy.cil` line 46296 has
  `(typetransition kernel init_exec process init)`. `SetupSelinux` calls
  `selinux_android_restorecon(/system/bin/init, 0)` then
  `execv(/system/bin/init, second_stage)` (`selinux.cpp` 822-834), so second
  stage runs as `init`.
- **Contexts and `vendor_init`:** all context files reference existing types
  (0 missing): plat file 762, property 1 445, service 551, hwservice 87;
  system_ext 259/342/188; product 9/2/1; vendor 484/199/41/12; odm 0.
  `vendor_init` is in `plat_sepolicy.cil` line 4421; vendor CIL has 39
  `(allow vendor_init_202604 ...)` rules; system `init` contains
  `u:r:vendor_init:s0`. No `vendor_init_exec` type is needed: init runs those
  commands with `setexeccon(u:r:vendor_init:s0)`.
- **Six partitions:** `/system`, `/vendor`, `/odm` have generic root path
  entries in plat `file_contexts` (lines 194, 385, 409) and label xattrs in
  the images. `/system_ext` and `/product` have no root path entry; labels
  come from EROFS `security.selinux` xattrs (0 missing at rebuild; all six
  root inodes have non-empty xattrs: 44 bytes system, 48 bytes other five).
  `/mi_ext` mounts at `/mnt/vendor/mi_ext` (`nofail`); first-stage init
  mounts tmpfs `/mnt` and creates `/mnt/vendor` (ramdisk init also has
  `mkdir(/mnt/vendor, 0755) failed`), and
  `fs_mgr_create_canonical_mount_point()` creates the mountpoint.
  `system_ext_file_contexts` line 101 labels `/mi_ext(/.*)?`, not the mount
  path; plat `plat_file_contexts` line 755 labels `/mnt/vendor(/.*)?` as
  `mnt_vendor_file`; no rc calls `restorecon` on `/mnt/vendor/mi_ext`.
  `init.rc` line 329 runs `restorecon_recursive /mnt`; init adds only
  `--recursive` (no `--cross-filesystems`; `util.cpp`), and
  `selinux_android_restorecon_common` sets `FTS_XDEV` when
  `CROSS_FILESYSTEMS` is absent (`android_device.c` 442-458), so mi_ext
  xattrs are not rewritten by that call. Caveat: an explicit `restorecon`
  there would use `mnt_vendor_file`; none exists.
- **Unknowns:** actual policy load in the kernel, runtime AVC denials and
  `vendor_init` service rules, bootloader-supplied `androidboot.selinux`, and
  first-boot service ordering remain for the phone.

### 11.2 AVB and dm-verity

- **`boot.img` bytes:** magic `ANDROID!`, header v2 (no flags field), page
  2048, `header_size=1660`, kernel 43 507 728, ramdisk 2 195 608, DTB
  342 016, second/recovery_dtbo 0. `cmdline[512]` (0x40..0x240) and
  `extra_cmdline[1024]` (0x260..0x660) are entirely zero. File is exactly
  46 051 328 bytes: header 2048 + padded kernel 43 509 760 + padded ramdisk
  2 197 504 + DTB 342 016 (DTB at 45 709 312). Last 64 bytes are zero, no
  AVB footer/signature; `AVB0`/`AVBf` bytes inside the file (for example
  offset 43 557 827) are inside the LZ4 ramdisk. Original LineageOS boot had
  `AVBf` at 61 865 920; rebuilt boot has none.
- **`dtbo.img`:** common both zips (LineageOS `x1s` kept): 8 388 608 bytes;
  original DTBO size 1 069 056, `AVBf` footer at 8 388 544 (last 64 bytes);
  embedded `AVB0` vbmeta at 1 069 056 (640 bytes), `flags=0`, algorithm
  `NONE`, auth size 0, `avbtool 1.4.0`, hash descriptor `dtbo`. Recorded for
  completeness; with top-level flags 3 it is not an extra requirement.
- **Phone vbmeta (no raw dump):** no raw dump or measured flags of the S20
  vbmeta exists in this workspace, in `camzzz67/originos7-s20` (cloned at
  `8c7bbbb`, all branches/history) or in the HyperOS docs/reports. OriginOS
  sources only record the Odin pack `vbmeta.img` as 9 936 bytes,
  "verification disabled", SHA-256 unknown (`odin/README.md`,
  `docs/SOURCES.md` lines 50, 78, 176); its `twrp-collect.sh` reads the u32
  flags at offset 120 (bit 0 hashtree, bit 1 verification). `At30c/HyOS990`
  `docs/packages.md` lines 44-46 and `scripts/patch_vbmeta.sh` (byte 123 set
  to `03`) are S20+ sources, not an `x1s` dump. Thus `flags=3` is **not
  proven** for the S20. The `x1s` installer writes only `super`, `boot`,
  `dtbo` (`update-binary` lines 128/130, `install-logical.sh` line 272) and
  never `vbmeta`, so the phone keeps its vbmeta. If it holds flags 3, AVB
  accepts the footerless boot; if flags 0, the missing boot footer would
  fail. Read-only check from TWRP:
  `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta` (expected `00 00 00 03`).
  From a PC with the phone in TWRP/Android (nothing written to the phone):
  `adb exec-out 'dd if=/dev/block/by-name/vbmeta bs=1 skip=120 count=4 2>/dev/null' > vbmeta-flags.bin`
  (4 bytes at offset 120); full 256-byte header: `skip=0 count=256`.
- **dm-verity:** both fstabs have no `avb`, `avb_keys=`, `verify` or
  `verity` flags (rows are `wait,logical,first_stage_mount`, plus `nofail`
  for `mi_ext`). `libfstab/fstab.cpp` lines 329-336 parse those fields;
  `fs_mgr_mount_all()` calls `AvbHandle::Open()`/`SetUpAvbHashtree()` only
  when `fs_mgr_flags.avb` is set (`fs_mgr.cpp` 1625-1641), and first-stage
  `GetDmVerityDevices()` sets `need_dm_verity` only from that flag
  (`first_stage_mount.cpp` 415-438). Kernel has `CONFIG_DM_VERITY=y`,
  `FEC=y`, `CONFIG_DM_VERITY_AVB` not set,
  `DM_ANDROID_VERITY_AT_MOST_ONCE_DEFAULT_ENABLED=y`; no fstab row starts
  dm-verity or a hashtree.
- **Conclusion/unknowns:** on the image side AVB/dm-verity do not block
  mounting `super` or starting init (no fstab AVB/verity flags, no boot AVB
  footer, documented vbmeta flags 3, installer does not touch vbmeta). The
  actual vbmeta bytes, bootloader behavior and runtime cmdline values remain
  to confirm on the physical S20.

### 11.3 Boot log kit

[`docs/BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md) (one page) and
`tools/device/capture-boot-logs.sh`: capture `/sys/fs/pstore` and
`/proc/last_kmsg` first from TWRP (ADB or terminal), save to
`hyperos-s20-logs-<date>/` or `/external_sd/hyperos-diag/`, include installer/
recovery logs, properties and read-only vbmeta flags check, then restore
stock `boot`/`dtbo` and `super` (previous ROM, `restore-v1.0.0` + ROM, or
Odin stock). No zip was rebuilt.

## 12. Static proof: `/data` mount and metadata encryption (16 December 2026)

No phone. Sources: China system/system_ext (v2), vendor fstab/init/`build.prop`/VINTF, `kconfig-c.txt`, AOSP `android17-release` vold/`fs_mgr`.

- **Fstab (ramdisk = vendor):** `/metadata` ext4 `first_stage_mount,formattable,check`; `/data` f2fs `latemount,formattable,fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized,metadata_encryption=aes-256-xts,keydirectory=/metadata/vold/metadata_encryption`.
- **Kernel:** `BLK_INLINE_ENCRYPTION`+`_FALLBACK`, `FS_ENCRYPTION`+`_ALGS`+`_INLINE_CRYPT`, `EXT4/F2FS_FS_ENCRYPTION`, `DM_DEFAULT_KEY`, `DM_CRYPT`, `DM_USER`, `CRYPTO_XTS/AES/GCM`, `SCSI_UFS_EXYNOS_FMP`, `SCSI_UFS_CRYPTO`, `EXYNOS_FMP`, `TEEGRIS_VERSION=4`, `TZDEV`, `TZIRS` `=y`; unset `CONFIG_ICE`/`ADIANTUM` is normal (Exynos FMP, `aes-xts-plain64`).
- **Tools/services:** `mke2fs`, `e2fsdroid`, `make_f2fs`, `fsck.f2fs`, `vold`, `keystore2` exist; all NEEDED libs resolve; vendor `build.prop` forces options version 2 and `metadata_init_delete_all_keys.enabled=true`; keymaster 4.0 HIDL, TEEGRIS `tzdaemon`/`tzts_daemon`, `/dev/tzdev` `0666`, `libkm_compat*` exist; `qseecom` absent is normal Exynos. `libcryptfs_hw` is only `DT_NEEDED` (no caller); raw key (`KeyType::kRaw`) needs no QTI `cryptfshw`.
- **First boot:** formattable `/metadata` is skipped by first stage and formatted by `fs_mgr_mount_all` (`mke2fs -t ext4`, `e2fsdroid -e`) if wiped; `late-fs` runs `class_start early_hal` (keystore2/keymaster) before vendor `mount_all --late` (rc in `/vendor/etc/init`, no `hw/`). Wiped/empty `/data` -> `vdc cryptfs encryptFstab shouldFormat=true`; empty valid f2fs -> raw mount then `shouldFormat=false` + `encrypt_inplace`. Options v2 -> 64-byte raw `aes-xts-plain64`; key in `/metadata/vold/metadata_encryption/key` via `Keystore` (Keymaster wrapper); dm `userdata` `dm-default-key`, format/encrypt, `fs_mgr_do_mount`, `ro.crypto.metadata.enabled=true`. HyOS990 reports S20+ first encrypted boot (`AGENTS.md` 225-242, `docs/virtual-ab.md` 220-239).
- **Verdict:** **proven statically**: no missing image component; path complete for wiped/empty `/data` or empty f2fs. **Not proven:** S20 runtime (TEEGRIS/keymaster, keystore2 keygen, dm-default-key, fsck, SELinux), actual `/metadata`/`/data` state (non-zero non-ext4 `/metadata` is not formatted), vbmeta bytes. No blocking defect; **no zip rebuilt**.
