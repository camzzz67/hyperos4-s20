# State of the repository

Written on 15 December 2026 against the first commits of
`camzzz67/hyperos4-s20`; updated 17 December 2026 (section 14 corrected:
the published v2 Tethering APEX already has the Linux 4.19 BPF patches; no
new zip, release or GoFile upload was made; section 15 added after the static
piece-5 review of the remaining first-boot stages; section 16 closes the
`keystore2`/`early_hal` ordering risk on the v2 files; section 17 closes the
five remaining static points on 17 December 2026). It was updated on 16 December
2026 after publishing `v2-hyperos4-china`/`v2-hyperos4` and adding the static
fstab/driver, SELinux/AVB, `/data` metadata-encryption, slot-suffix/first-stage
proofs and the Android 17 BPF/triage checks (sections 10-14). Earlier
long-form details remain in git history. This page says what is measured and
checked, and what does not exist yet. Nothing here says that the port boots on
a phone.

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
- Boot log kit: [`docs/BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md),
  `tools/device/capture-boot-logs.sh` and triage
  `tools/device/triage-boot.py` (test `tools/device/test-triage-boot.py`);
  sections 11.3 and 14.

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
| Android 17 fstab/first-stage proof (sections 10, 13) | PASS statically: ramdisk `/system/etc/fstab.exynos990` has six logical names in nine rows (ext4+erofs pairs for system/system_ext/product); second-stage `mount_all` skips `first_stage_mount`; missing vendor `odm`/`mi_ext` rows are harmless; no rebuild |
| Kernel IKCONFIG and modules (section 10) | 2 109 `=y`, 0 `=m`, 3 360 not set; no `.ko` in ramdisk/vendor; module support compiled but unused |
| SELinux and AVB/dm-verity static proof (section 11) | PASS statically: policy hashes match, 0 missing context types, init transition and `vendor_init` present; fstabs have no avb/verity flags; `boot.img` has no AVB footer; phone vbmeta flags=3 is unproven (only HyOS990 S20+ notes; no S20 raw dump in HyperOS/originos7); no rebuild |
| `/data` metadata-encryption static proof (section 12) | PASS statically: fstab options valid (v2), kernel `DM_DEFAULT_KEY`/FBE/FMP, `vold`/`keystore2`/keymaster 4.0/TEEGRIS and format tools present; first-boot path complete for wiped/empty `/data` or empty f2fs; no missing component; no rebuild |
| GoFile China streaming recheck (16 Dec 2026) | PASS (Range, no disk): 9 424 530 667 bytes, SHA-256 `6b6e457a…2f5e14`, central dir/small CRC match v2 zip/repo; `reports/VERDICT-FIRST-BOOT.md` |
| Tethering APEX gate re-check (17 Dec 2026) | PASS statically: v2 `system` extent SHA-256 `522ba33b…ff2a7` matches the rebuilt China system image (`66f4e0e4…c5ea1` payload); APEX 39 432 845 B SHA `ac1b2727…08a3dc`; `netbpfload` 0xc0a4/0xc0d8/0xc100 branches skip dead exit-6/7 blocks; `libnetd_updatable.so`, `netd.o` and `service-connectivity.jar` also patched; APEX v2+v3 and AVB signatures verify; no new build or release; `reports/VERDICT-FIRST-BOOT.md` section 9.1 |
| Slot suffix and first stage from `boot.img` (section 13) | PASS statically: no slot prop in boot cmdline/DTB/ramdisk/kernel cmdline; `super` names unsuffixed, attrs 0x1 only, no SLOT_SUFFIXED; fstab has no `slotselect`; static first-stage init+fstab in boot ramdisk; no `vendor_boot`/`init_boot`/GKI module; no rebuild |
| Static piece-5 review (17 Dec 2026) | PASS statically, no proven hard blocker: `super` raw/liblp 10.0 six extents match ramdisk fstab; EROFS `feature_incompat=0`; SELinux v30 critical domains/services and `bpfloader` read rules present; `/data` keymaster/TEEGRIS/keystore2 components present; VNDK v34 APEX + critical HALs present; vendor `hyper_bpfloader` secondary risk. Open: `mi_ext` path labels, absent `ro.vndk.version`, absent `light` HAL, `hyper_bpfloader` kprobe/BTF; the former `keystore2` early_hal ordering risk is closed in section 16; `reports/VERDICT-FIRST-BOOT.md` section 10, `docs/VBMETA-CHECK.md` |
| `keystore2`/`early_hal` ordering check (17 Dec 2026) | PASS / risk closed statically on China v2 files: real `keystore2` (SHA `a8ef12ee…02e65`) has no `chdir`; A17 source sets `DB_PATH` only and opens `thread_local! DB` lazily at first `DB.with`; `early_boot_ended` (`maintenance.rs:232-243`) runs via `vdc keymaster earlyBootEnded` at `init.rc:999` after `mkdir /data/misc/keystore` at line 985; vold uses `Domain::BLOB`/`kRaw` and no DB; `class_start early_hal` (`init.rc:886`) before vendor `mount_all --late` (`init.exynos990.rc:1523`) is deterministic and required (first-boot vold `deleteAllKeys` waits on keystore2 maintenance); no fix, no system/vendor change needed; `reports/VERDICT-FIRST-BOOT.md` section 11 |
| Static piece-6 closure of the five open points (17 Dec 2026) | PASS statically, no proven hard blocker: `mi_ext` `/mnt/vendor/mi_ext` vs `/mi_ext/...` contexts = cosmetic/no boot effect (embedded EROFS `system_file` xattrs; `restorecon_recursive /mnt` does not cross mount; Xiaomi init reads mi_ext overlays/build.prop via inode labels); absent `ro.vndk.version` = non-fatal (apexd accepts empty, linkerconfig LLNDK fallback, 0 unresolved vendor NEEDED); absent `android.hardware.light` = degrading, not blocking (`LightsService` handles null; VINTF incompatibility only logged; LEDs missing; brightness path not fully verified); `vendor.TEEGRIS.loaded` = dead property/no effect (default_prop dontaudit, no consumer); `hyper_bpfloader` = degrading secondary risk (only critical `filterPowerSupplyEvents.o` is a socket filter with no maps; kprobe/BTF absent affects non-critical extras; debug monitor never runs on user build); optional next-build patches in `hw/`, not applied to published zip; `reports/VERDICT-FIRST-BOOT.md` section 12 |

The `verify-zip.sh` pass uses the published `DOWNLOAD.md`, `ZIP-CHINA.txt` and
release pages carrying the v2 numbers. The internal `FLASH-INFO.txt` version
remains `v1-hyperos4-china` (China) / `v1-hyperos4` (Global), as expected.

## 5. What is not established

- No boot on a phone has been observed. On 16 December 2026 the test phone
  was in TWRP with stock boot restored and OriginOS v9 in `super`; the
  earlier HyperOS 4 test was interrupted before a boot attempt.
- The published v2 zips (and v1 zips) were not flashed on a phone. The TWRP
  3.7.1 path, backup/restore round trip and first start are unproven. The
  China v2 zip already contains the patched and re-signed Tethering APEX
  (section 14), so no v3 zip or new release was needed.
- Hardware and radio behaviour on `x1s` (display, touch, Wi-Fi, Bluetooth,
  calls/SMS/data, VoLTE/VoWiFi, audio, cameras, fingerprint, GPS, NFC,
  sensors, encryption, reboot stability) is unconfirmed.
- Google services (Play Store, Play Integrity, Widevine), Settings > About
  phone and vendor service rules remain to confirm; static branding/settings
  checks are in `docs/SETTINGS.md` and `docs/FIXES.md`.
- Static checks do not replace a real boot; remaining boot risks are in
  sections 9, 11, 12, 14, 15, 16 and 17. Static piece 6 closes the five
  remaining open points with no proven hard blocker (section 17; optional
  next-build patches are in `hw/` and are not applied to the published zip);
  the runtime boot is still unproven. The previously reported NetBpfLoad kernel gate
  is already bypassed in the published v2 APEX (section 14, corrected 17
  December 2026); the China v2 zip is a **conditional GO** after the
  read-only vbmeta check in `reports/VERDICT-FIRST-BOOT.md` section 5 and
  `docs/VBMETA-CHECK.md`.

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
| fstab | ramdisk `fstab.exynos990`: six logical names in nine `wait,logical,first_stage_mount` rows (`system`, `system_ext`, `product`: ext4 then erofs; `vendor`, `odm /odm`, `mi_ext /mnt/vendor/mi_ext` (`nofail`): erofs only); no slotselect/dlkm. Vendor fstab has four names | fstab with `slotselect`, `_a`/`_b`, dlkm, overlays on `mi_ext` |
| `super` | liblp 10.0, 2 slots, logical block 4096, group `main`, six read-only partitions, no `_a`/`_b`: Global system 745 537 536, system_ext 720 371 712, product 3 873 439 744, mi_ext 1 202 716 672, vendor 250 609 664, odm 1 048 576; China system 970 981 376, system_ext 804 257 792, product 5 522 849 792, mi_ext 458 227 712, vendor 250 609 664, odm 1 048 576 | virtual A/B with `_a`/`_b` and bootctl HAL |
| EROFS | all six logical partitions both versions: magic `0xe0f5e1e2`, `feature_compat=0x7`, `feature_incompat=0x0`, block bits 12 | LineageOS 4.19 kernel EROFS |
| Kernel options | `EROFS_FS=y` (XATTR/ACL/SECURITY/ZIP/PCPU), LZ4/ZSTD, `DM_VERITY`, `DM_USER`, `DM_SNAPSHOT`, `DM_CRYPT`, `OVERLAY_FS`, `SECURITY_SELINUX=y`, KSU, MILLET, VSOCKETS; no `.ko` | Same base |
| SELinux | vendor `precompiled_sepolicy` v30 MLS; China SHA `77ff4cd4f61bac35f806cc1c81986a199f8d98456632945a93eb814059f50e74` | HyperOS 17 SELinux 202604 policy with HyOS symbols |
| A/B | `hyos_ab.c` compiled but inactive (`hyos.ab=1` or `/hyos990.ab` marker absent); cmdline/DTB/ramdisk have no slot prop; `super` unsuffixed, attrs 0x1 only; vendor `ro.boot.dynamic_partitions=true`, `ro.build.ab_update=false`; no bootctl HAL | `slotselect` and virtual A/B active |

The OriginOS v9 flat-system blockage is absent statically: the HyperOS ramdisk
has Android 17 `init` with `first_stage_mount`, and its six logical partition
names match the `super` table. Remaining boot risks: six `dm` devices must be
created and mounted on the phone; runtime `/proc/cmdline`/slot suffix,
SELinux/AVC, vbmeta bytes and drivers are untested; `hyos_ab` must stay inactive.
First-stage/slot proof is in section 13.

## 10. Static proof: fstab path and built-in drivers (16 December 2026)

AOSP `android17-release` `545d2487e38192a2ce25040897ced877cf6b4f53`
(`init/first_stage_mount_android.cpp`, `init/first_stage_mount.cpp`) and
fs_mgr `157112fcbaa00b6e84c63146cfde249c56cd652c` (`libfstab/fstab.cpp`,
`fs_mgr.cpp`).

- **Fstab path:** `FirstStageMount::Create()` -> `ReadDefaultFstab()` ->
  `GetFstabPath()` tries `/odm/etc/fstab.`, `/vendor/etc/fstab.`,
  `/system/etc/fstab.` for suffix `exynos990` (DTB bootargs). Before `/vendor`
  is mounted, only the ramdisk `/system/etc/fstab.exynos990` exists (3 168
  bytes, SHA `d0a034c30ff85b59226885a4fa8c362eb1c4f602bffac28b38c25c85bd4c1ee6`);
  first stage reads it (six logical names, nine rows; section 13). Vendor
  init later runs `mount_all /vendor/etc/fstab.exynos990`; its four rows carry
  `first_stage_mount` and are skipped by `fs_mgr_mount_all()`. Missing vendor
  `odm`/`mi_ext` rows are not a gap; no `umount_all` exists.
- **Drivers:** extracted kernel config (China kernel SHA `2581a35f...`,
  Global `c3708f78...`, 6 775 lines): 2 109 `=y`, 0 `=m`, 3 360 not set.
  No `.ko` in ramdisk or vendor/dlkm trees; no init script calls
  `insmod`/`modprobe`. Built-in options cover EROFS, DM, EXT4/F2FS, SELinux,
  overlay, UFS/USB/display/touch/audio/camera/Wi-Fi/Bluetooth/NFC/sensors/
  charger/modem. Hardware probe and firmware loading remain phone-only tests.
- **Publication recheck:** GoFile China link streams by HTTP Range; full
  SHA-256 matches (section 12 / `reports/VERDICT-FIRST-BOOT.md`).

## 11. Static proof: SELinux, AVB/dm-verity, boot log kit (16 Dec 2026)

No phone was used and no image or zip changed. Kit:
[`BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md) and
`tools/device/capture-boot-logs.sh`.

### 11.1 SELinux: policy load, init domain, first-boot contexts

Sources: vendor/China `etc/selinux`, AOSP `android17-release`
`selinux.cpp`/`first_stage_init.cpp`/`builtins.cpp`/`util.cpp`,
`external/selinux` `android_device.c`.

- **Policy/load path:** `/odm/etc/selinux` has no `precompiled_sepolicy`
  (1-byte CIL, empty contexts), so init selects
  `/vendor/etc/selinux/precompiled_sepolicy` (1 220 851 bytes, SHA-256
  `77ff4cd4f61bac35f806cc1c81986a199f8d98456632945a93eb814059f50e74`, v30
  MLS). Vendor hashes equal plat/system_ext/product (`plat f12c5223...` =
  `/system/etc/selinux/plat_sepolicy_and_mapping.sha256`, `system_ext
  7317f8cb...`, `product 26b1f582...`). Ramdisk init runs first stage then
  `/system/bin/init selinux_setup`; system init SHA `83a825d3...` holds the
  precompiled paths, and `ReadPolicy()` fails with `Unable to open SELinux
  policy` if the file is absent.
- **Kernel/enforcing:** policy version `202604`, kernel
  `POLICYDB_VERSION_MAX=31` accepts v30; `SECURITY_SELINUX=y`, `DEVELOP=y`,
  `BOOTPARAM` not set; boot cmdline has no `androidboot.selinux` or
  `veritymode`; `IsEnforcing()` defaults true.
- **Init domain/contexts:** `/system/bin/init` -> `init_exec` with
  `(typetransition kernel init_exec process init)`; `SetupSelinux` restorecon
  and execs second stage as `init`. Context files reference existing types
  (0 missing: plat 762/1 445/551/87 file/property/service/hwservice;
  system_ext 259/342/188; product 9/2/1; vendor 484/199/41/12; odm 0);
  `vendor_init` exists with 39 vendor allow rules. All six partition root
  xattrs are non-empty; `/system`, `/vendor`, `/odm` have generic path
  entries, `/system_ext`/`/product` use EROFS xattrs. `/mi_ext` mounts at
  `/mnt/vendor/mi_ext` (`nofail`); `restorecon_recursive /mnt` does not
  cross filesystems (`FTS_XDEV`), so its xattrs stay; no explicit restorecon.
- **Unknowns:** runtime policy load, AVC denials, `vendor_init` service
  rules and bootloader `androidboot.selinux` remain phone tests.

### 11.2 AVB and dm-verity

- **`boot.img`:** `ANDROID!` header v2, page 2048, `header_size=1660`,
  kernel 43 507 728, ramdisk 2 195 608, DTB 342 016, `cmdline[512]` and
  `extra_cmdline[1024]` all zero. File is 46 051 328 bytes (header 2048 +
  padded kernel 43 509 760 + padded ramdisk 2 197 504 + DTB 342 016 at
  offset 45 709 312); last 64 bytes zero, no AVB footer/signature. Original
  LineageOS boot had `AVBf` at 61 865 920; rebuilt boot has none.
- **`dtbo.img`:** common both zips, 8 388 608 bytes; original DTBO size
  1 069 056, embedded `AVB0` vbmeta at 1 069 056 (640 bytes, `flags=0`,
  algorithm `NONE`, auth size 0, `avbtool 1.4.0`, descriptor `dtbo`) and
  `AVBf` footer at 8 388 544.
- **Phone `vbmeta` (no raw dump):** no raw dump or measured flags exists for
  the S20 (workspace, `originos7-s20` history, HyperOS docs); originOS
  sources only note Odin `vbmeta.img` 9 936 bytes "verification disabled",
  SHA unknown; `At30c/HyOS990` S20+ patches byte 123 to `03`. Thus
  `flags=3` is **not proven** for the S20. Installer writes only `super`,
  `boot`, `dtbo`, never `vbmeta`. Read-only check from TWRP:
  `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta` (expected `00 00 00 03`);
  exact command, fallback and value table in `docs/VBMETA-CHECK.md`.
- **dm-verity:** no fstab row has `avb`, `avb_keys=`, `verify` or `verity`;
  first-stage `GetDmVerityDevices()` and `fs_mgr_mount_all()` need the `avb`
  flag; kernel `DM_VERITY=y`/`FEC=y` built in. On the image side AVB does
  not block `/system`/`super`; actual vbmeta bytes/bootloader behaviour and
  runtime cmdline remain S20 tests.

### 11.3 Boot log kit

[`docs/BOOT-LOG-KIT.md`](BOOT-LOG-KIT.md) (one page),
`tools/device/capture-boot-logs.sh` and `tools/device/triage-boot.py`:
capture `/sys/fs/pstore` and
`/proc/last_kmsg` first from TWRP (ADB or terminal), save to
`hyperos-s20-logs-<date>/` or `/external_sd/hyperos-diag/`, include installer/
recovery logs, properties and read-only vbmeta flags check, then restore
stock `boot`/`dtbo` and `super` (previous ROM, `restore-v1.0.0` + ROM, or
Odin stock). No zip was rebuilt.

## 12. Static proof: `/data` mount and metadata encryption (16 December 2026)

No phone. Sources: China system/system_ext/vendor, `kconfig-c.txt`, AOSP
`android17-release` vold/`fs_mgr`.

- **Fstab:** `/metadata` ext4 `first_stage_mount,formattable,check`; `/data`
  f2fs `latemount,formattable,fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized,metadata_encryption=aes-256-xts,keydirectory=/metadata/vold/metadata_encryption`.
- **Kernel/tools:** `BLK_INLINE_ENCRYPTION`+`_FALLBACK`, `FS_ENCRYPTION`+`_ALGS`+
  `_INLINE_CRYPT`, `EXT4/F2FS_FS_ENCRYPTION`, `DM_DEFAULT_KEY`, `DM_CRYPT`,
  `DM_USER`, XTS/AES/GCM, Exynos FMP/`SCSI_UFS_CRYPTO`, `TEEGRIS_VERSION=4`,
  `TZDEV`/`TZIRS` `=y` (ICE/ADIANTUM unset is normal Exynos). `mke2fs`,
  `e2fsdroid`, `make_f2fs`, `fsck.f2fs`, `vold`, `keystore2`, keymaster 4.0,
  TEEGRIS, `/dev/tzdev` and all NEEDED libs exist; `qseecom` absence is
  normal; `libcryptfs_hw` has no caller.
- **First boot:** formattable `/metadata` is formatted by `fs_mgr_mount_all`
  if wiped; `late-fs` starts early HAL (keystore2/keymaster) before vendor
  `mount_all --late` (ordering required and safe: section 16). Wiped/empty `/data` -> `encryptFstab shouldFormat=true`;
  empty f2fs -> raw mount + `encrypt_inplace`; v2 options -> raw
  `aes-xts-plain64` key in `/metadata/vold/metadata_encryption/key`,
  `dm-default-key` mapper `userdata`, `ro.crypto.metadata.enabled=true`.
- **Verdict:** proven statically for wiped/empty `/data` or empty f2fs; no
  missing component. Not proven: S20 runtime TEEGRIS/keymaster/keystore2/
  dm-default-key/fsck/SELinux and actual `/metadata` state. No rebuild.

## 13. Static proof: slot suffix, super table and first stage from boot.img (16 December 2026)

No phone, no flash, no rebuild. Full proof: `reports/VERDICT-FIRST-BOOT.md`
sections 7-8. Summary: boot v2 has zero cmdline/extra_cmdline; DTB has no
`/firmware/android` slot node; kernel `CONFIG_CMDLINE_EXTEND` has no slot;
ramdisk has no slot prop or `/hyos990.ab`; `hyos_ab_select()` is inactive and
`fs_mgr_get_slot_suffix()` returns `""`. Ramdisk fstab has six unsuffixed
logical names in nine rows, none `slotselect`; `super.img` liblp 10.0 is
unsuffixed with attrs `0x1` only and no `SLOT_SUFFIXED`. First-stage init and
static fstab are in the ramdisk (16 entries, no `.ko`, no vendor_boot/init_boot/
GKI module); system dynamic init and NEEDED libs exist; `__NR_epoll_pwait2=441`,
caps 38-40. No image/zip defect found, no rebuild. Runtime cmdline, dm
creation/mount, second-stage init/SELinux/AVC and vbmeta bytes remain phone
tests.

## 14. Android 17 BPF/static controls and log triage (16 December 2026)

No phone, no flash, no image or zip changed. Full detail:
`reports/VERDICT-FIRST-BOOT.md` section 9.

- **Closed, false positive corrected 17 December 2026 — Android 17 netbpfload
  kernel gate already bypassed in published v2:** earlier text inferred exit 6
  from strings in `/bin/netbpfload` (`Android 25Q2 requires kernel 5.4.`).
  Disassembly of the APEX extracted from the published v2 zip's `system` extent
  (SHA-256 `522ba33b…ff2a7`, matching the rebuilt China `system.img` payload `66f4e0e4…c5ea1` with zero padding) shows
  APEX `ac1b2727…08a3dc` already has `netbpfload` at `0xc0a4=09000014`,
  `0xc0d8=06000014`, `0xc100=09000014` (`b` over the error blocks), with no
  branch target in `.text` to the exit-6/7 blocks; `libnetd_updatable.so`
  0x91c4=34000014, `netd.o` `max_api=65536` at 0x2d80c/0x2de60 and
  `service-connectivity.jar` (`getLocalNetEventListener` returns null, zero
  callers of `nativeInitLoopbackEventConsumer`) are also already patched.
  APEX v2+v3 signatures verify with the AOSP platform certificate and AVB
  `SHA256_RSA4096` with `testkey_rsa4096`; `apex_pubkey` SHA-256
  `7728e30f…defef6`. No new image, zip, FLASH-INFO, release or GoFile upload
  was needed; the China v2 zip is a conditional GO after the read-only vbmeta
  check (`reports/VERDICT-FIRST-BOOT.md` section 1/9.1).
- **Degrading:** platform `bpfloader.rs` marks `fuseMedia.bpf` non-critical and
  `CONFIG_FUSE_BPF` is unset (`fs/fuse/Kconfig:55`, `kconfig-c.txt:6012`);
  `dmabufIter`/`lock_contention` skipped (< 6.1); only critical
  `bpfRingbufProg.bpf` is `skip_on_user:true` (user build). `UCLAMP_TASK`
  unset -> `init.rc` 255-256 `cpu.uclamp.*` writes fail (non-fatal).
- **No boot effect:** missing `CGROUP_PIDS/DEVICE/PERF`, `USER_NS`, `FANOTIFY`,
  `FHANDLE`, `CHECKPOINT_RESTORE`, `KPROBES` (`UPROBES=y`), `MODULE_SIG`,
  `DM_VERITY_AVB`, YAMA/LOADPIN/SAFESETID/LOCKDOWN have no static boot caller
  (hardening gap). Vendor `hyper_bpfloader` also has `reboot_on_failure`;
  stock 4.19 objects (`filterPowerSupplyEvents.o`, `miui/*.o`) untested:
  **open secondary risk**.
- **Present/coherent:** `BPF_SYSCALL`, BPF JIT/`BPF_LSM`/`CGROUP_BPF`,
  `NET_CLS/ACT_BPF`, `BPF_EVENTS`, `PSI`, `SCHED_TUNE`, `DM_USER`,
  `CGROUP_FREEZER/CPUACCT`, cgroups.json controllers (`btf.c` built,
  `DEBUG_INFO_BTF` unset); props `ro.build.type=user`, `ro.zygote=zygote64_32`,
  `ro.apex.updatable=true`, `apexd.config.compressed_apex=true`,
  `ro.boot.dynamic_partitions=true`, `ro.build.ab_update=false`,
  `ro.boot.hardware=exynos990`, `androidboot.boot_devices=13100000.ufs`; no
  virtual A/B (`snapuserd` disabled/unused, `dm-user` no consumer); apexd +
  36 APEX + NEEDED libs; vold/keystore2 libs incl. `libcryptfs_hw.so`/
  `libmisight.so` in system_ext `/lib64`. Residual unverified: global
  `ro.product.cpu.abilist*` / product/system_ext props (host erofs-utils 1.8.5
  fails on xattr_filter; `init.boringssl.*` rules conditional, non-blocking);
  runtime AVC/keymaster/TEEGRIS/keystore2/dm/vbmeta untested.
- **Triage tool:** `tools/device/triage-boot.py` (stdlib, read-only, `--json`,
  facts/cause certainty/next action; TWRP logs/current cmdline labelled
  context) + `tools/device/test-triage-boot.py`: 14 synthetic tests PASS
  (causes 1-9, NetBpfLoad gate, boot_completed, ext4->erofs fallback, missing
  logs, TWRP exclusion). Usage in `docs/BOOT-LOG-KIT.md`. Real excerpt
  `originos7-s20` FLASH-PLAN section 7 (5 lines, not HyperOS): cause #2 high
  certainty. No raw HyperOS S20 logs found; no phone test.

## 15. Static review piece 5 — remaining first-boot stages (17 December 2026)

No phone, no flash, no zip/release change; disk use stayed below 200 MB
(targeted reads and sparse slices). Full matrix and evidence:
`reports/VERDICT-FIRST-BOOT.md` section 10. Summary:

- **1. First-stage mount:** China v2 `super.img` is raw linear (not sparse),
  liblp 10.0, 2 slots, block 4096, alignment 1 MiB, bdev 9 437 184 000,
  first logical sector 2048; six read-only partitions with one linear extent
  each: `system` 970 981 376 @2048, `system_ext` 804 257 792 @1 898 496,
  `product` 5 522 849 792 @3 469 312, `mi_ext` 458 227 712 @14 256 128,
  `vendor` 250 609 664 @15 151 104, `odm` 1 048 576 @15 640 576; total
  9 370 075 136 (~63 MiB free). OriginOS v9 `super` is also raw/liblp 10.0
  but has `vendor_dlkm` instead of `mi_ext`, different sizes/offsets, total
  8 899 297 280 (~52 MiB free); same dm-linear/unsuffixed mechanism. Ramdisk
  fstab has the same six unsuffixed names in nine `wait,logical,
  first_stage_mount` rows; vendor fstab has four first-stage rows (no `odm`/
  `mi_ext`, already mounted). All six EROFS images have `feature_compat=0x7`,
  `feature_incompat=0x0`, 4 KiB blocks; kernel 4.19 rejects only unknown
  `feature_incompat` and has EROFS/LZ4 built in. No `my_*` partition exists;
  `mi_ext` is the only extra partition and init has `init.miui.mi_ext.rc`.
- **2. Second-stage init/SELinux:** vendor `precompiled_sepolicy` v30
  (1 220 851 B, SHA `77ff4cd4…50e74`), hashes match plat/system_ext/product,
  `plat_sepolicy_vers.txt=202604`; critical domains/services present
  (`zygote`, `servicemanager`, `vold`, `netd`, `bpfloader`, `tethering_service`,
  `network_stack`, `keystore`, `hwservicemanager`, `vndservicemanager`,
  `surfaceflinger`, `audioserver`, `installd`, `logd`, `healthd`, keymaster/
  gatekeeper/health/power/graphics/audio/wifi/bluetooth/nfc/radio/sensors/usb/
  vibrator/light/memtrack/drm/cas/secure_element/oemlock/rebootescrow/
  authsecret/thermal/uwb/threadnetwork HAL domains). `bpfloader` is
  `coredomain`; `allow coredomain system_file` covers `/system/etc/bpf` and
  `/system_ext/etc/bpf` (both default `system_file`), and `allow domain
  vendor_configs_file` covers `/vendor/etc/bpf` (default `vendor_configs_file`),
  so no missing BPF read rule is proven. `init` transitions to `bpfloader`;
  `hyper_bpfloader_socket`, `fs_bpf_miui` and `bpf_progs_loaded_prop` rules
  exist. No `my_*` contexts are needed; `mi_ext` contexts are `/mi_ext/...`.
  **Ordering (closed in section 16):** `init.rc` is parsed before
  `/vendor/etc/init/init.exynos990.rc`; `init.rc` `on late-fs` `class_start
  early_hal` runs before vendor `on late-fs` `wait_for_prop
  hwservicemanager.ready true; mount_all --late`. `keystore2` starts before
  `/data` is mounted and before `post-fs-data` creates `/data/misc/keystore`,
  but the real A17 binary does not touch `/data` at startup; the DB is opened
  lazily only by `earlyBootEnded` after mkdir (section 16). `mi_ext` has no
  explicit `/mnt/vendor/mi_ext` path context; runtime AVC/policy load
  untested.
- **3. `/data` encryption:** ramdisk and vendor fstab agree: `/metadata` ext4
  `wait,first_stage_mount,formattable,check`; `/data` f2fs `latemount,wait,
  check,formattable,quota,reservedsize=128M,fileencryption=aes-256-xts:
  aes-256-cts:v2+inlinecrypt_optimized,metadata_encryption=aes-256-xts,
  keydirectory=/metadata/vold/metadata_encryption,checkpoint=fs,length=-20480`.
  Kernel has `DM_DEFAULT_KEY`, `BLK_INLINE_ENCRYPTION`, FBE/FMP,
  `TEEGRIS_VERSION=4`, `TZDEV`/`TZIRS`; vendor has keymaster 4.0 default+
  strongbox, gatekeeper TEEGRIS, `tzdaemon`, `tzts_daemon`, `libteecl.so`,
  `libskeymaster4device.so`, TEE TA files; system has `vold`, `keystore2`,
  `gatekeeperd`, `fsck.f2fs`, `make_f2fs`, `mke2fs`, `e2fsdroid`, `e2fsck`,
  `blkid`. `vold` strings confirm `metadata_encryption`,
  `/metadata/vold/metadata_encryption`, `dm-default-key`, `checkpoint`,
  `f2fs`, `keystore2`. First boot without key: wiped/empty `/data` ->
  `shouldFormat=true`; empty f2fs -> raw mount + `encrypt_inplace`; v2 options
  -> `dm-default-key` mapper `userdata`. `vendor.TEEGRIS.loaded` has no
  explicit property context (only `vendor.secureos.`, `vendor.tzdaemon`,
  `vendor.tzts_daemon`); runtime keymaster/TEEGRIS/keystore2/dm-default-key/
  fsck untested.
- **4. ABI/VNDK/APEX/HAL:** `system_ext` has `com.android.vndk.v34.apex`
  (payload 42 168 320 B), `com.android.art.compatible.apex`,
  `com.android.compos.apex`; system has 37 `.apex`/`.capex` including
  `com.android.tethering.apex`; product has
  `com.google.android.gmssystem.prodvic.apex`. Props: `ro.llndk.api_level=
  202604`, `ro.board.api_level=202604`, `ro.board.api_frozen=true`,
  `ro.vendor.build.version.sdk=37`, `ro.build.version.sdk=37`,
  `ro.zygote=zygote64_32`, `ro.treble.enabled=true`, `ro.apex.updatable=true`;
  `linkerconfig` and `system/etc/linker.config.pb` exist. **No `ro.vndk.version`**
  in system/vendor/system_ext/odm build.prop (only `plat_property_contexts`
  entry); VNDK v34 APEX present but linker selection untested. Vendor keymaster
  NEEDED libs (`libbase`, `libcutils`, `libhardware`, `libhidlbase`, `liblog`,
  `libutils`, `libc++`, `libc`, `libm`, `libdl`, `libcrypto-v33`) exist.
  Vendor VINTF manifest/fragments declare audio, bluetooth, graphics
  allocator/composer/mapper, keymaster, soundtrigger, fingerprint, camera, cas,
  drm clearkey/widevine, gatekeeper, gnss, health, neuralnetworks, nfc, power,
  secure_element, sensors, thermal, usb, usb gadget, vibrator, wifi, wifi
  hostapd/supplicant, bluetooth audio, composer3, memtrack, media.c2, lineage
  health/powershare, perf2, radio, eden, tetheroffload, displayfeature,
  uniperf. HAL absent from vendor manifest: `android.hardware.light`, `uwb`,
  `threadnetwork`, `rebootescrow`, `authsecret`, `oemlock`, `identity`, `ir`,
  `tv`, `automotive`; `light` is the only one to watch for framework startup,
  others are not boot-critical. Runtime linker/VINTF/service startup untested.
- **5. Vendor `hyper_bpfloader`:** `/system_ext/bin/hyper_bpfloader` (ELF
  aarch64 PIE stripped, SHA `84c618df…`) runs on `load-bpf-programs` as
  `u:r:bpfloader:s0`, `oneshot`, `reboot_on_failure reboot,
  hyper-bpfloader-failed`; `dynbpfloader --monitor-mode` disabled on user
  build. Loads `/vendor/etc/bpf/filterPowerSupplyEvents.o` (`critical=
  "healthd"`,   `bpfloader_min_ver=41`, `bpfloader_max_ver=65536`,
  `btf_min_bpfloader_ver=42`, `.BTF`), `/vendor/etc/bpf/cameraBpfGpl.o`
  (absent), `/system/etc/bpf/miui/*.o` (10 present),
  `/system_ext/etc/bpf/miui/MiuiMmStat.o` and `MiuiMmTrace.o` (present), and
  references `/system/etc/bpf/*.o` (most absent), `/apex/com.android.tethering/
  etc/bpf/...`, `/system/etc/source_apex_version`, `/sys/fs/bpf/`,
  `/sys/kernel/btf/vmlinux`, `/sys/kernel/debug/tracing`,
  `/data/miuilog/stability/miuibpfframework/error.log`. Kernel has
  `BPF_SYSCALL`, JIT, `BPF_LSM`, `CGROUP_BPF`, `NET_CLS/ACT_BPF`, `BPF_EVENTS`,
  `UPROBE_EVENTS`, `FTRACE`, `PERF_EVENTS`, `BPF_PRELOAD`; **`CONFIG_KPROBES`
  and `CONFIG_DEBUG_INFO_BTF` are not set**. `MiuiMmStat.o`/`MiuiMmTrace.o`
  have `kprobe/*`/`tracepoint/*` sections and no `progs`/`critical`; on 4.19
  without KPROBES the kprobe parts likely fail as optional, but runtime
  behavior is untested. `filterPowerSupplyEvents.o` is critical and present;
  `cameraBpfGpl.o` is absent. If a non-optional program fails,
  `reboot_on_failure` reboots. No runtime load/attach proof.
- **Verdict:** no additional **proven** hard blocker in the five stages; the
  complete-boot estimate stays **about 25-35 %** (conservative) after the
  read-only vbmeta check passes. The former top risk, the `keystore2`
  (`early_hal`) ordering against vendor `mount_all --late`, is **closed/
  refuted** in section 16; `mi_ext` path labels, absent `ro.vndk.version`,
  absent `light` HAL, vendor runtime startup and `hyper_bpfloader` kprobe/BTF
  behavior remain open. Exact read-only TWRP vbmeta command and value table:
  `docs/VBMETA-CHECK.md`. No zip, release, image or GoFile file was changed.

## 16. `keystore2` / `early_hal` ordering closed (17 December 2026)

No phone, no flash, no image/zip/release change. Real v2 files (China
`system-c.img` `522ba33b…ff2a7`, `vendor-c.img` `9348b564…e65cc`) and AOSP
`android17-release` sources; temporary extracts deleted. Full proof:
`reports/VERDICT-FIRST-BOOT.md` section 11.

- **Order is certain:** `init.rc` (SHA `4a55170c…b4928f`) line 10 imports
  `/vendor/etc/init/hw/init.${ro.hardware}.rc`, absent; `init.exynos990.rc`
  (SHA `2f8931f5…a7ff77`) is in `/vendor/etc/init/`, parsed after system
  files. `init.rc:875-886` `on late-fs` runs `class_start early_hal` before
  vendor `init.exynos990.rc:1521-1523` `wait_for_prop hwservicemanager.ready
  true; mount_all /vendor/etc/fstab.${ro.hardware} --late`. `/data` (fstab
  line 18, `latemount,metadata_encryption=aes-256-xts`) is mounted by `--late`
  (`fs_mgr_main.cpp:1499-1503`); `/data/misc/keystore` is created later in
  `post-fs-data` (`init.rc:984-985`). `keystore2.rc:9-17` is
  `class early_hal`, `critical window=0`, arg `/data/misc/keystore`.
- **Harmful race refuted:** `/system/bin/keystore2` (SHA `a8ef12ee…02e65`) has
  no `chdir` symbol. A17 `keystore2_main.rs:60-161` only stores argv in
  `DB_PATH` (`88-92`) and registers services; `IdRotationState::new` stores a
  path only (`id_rotation.rs:34-35,46-50`); `LegacyKeystore::init_shelf`
  (`legacykeystore/lib.rs:414-421`) stores path/state only. `DB` is a
  `thread_local!` (`globals.rs:93-99`) whose `create_thread_local_db()` opens
  SQLite lazily (`globals.rs:68-91`). First DB access is
  `Maintenance::early_boot_ended` (`maintenance.rs:232-243`, `DB.with`)
  called by `vdc keymaster earlyBootEnded` at `init.rc:999`, after `mkdir`.
  `vold` uses `Domain::BLOB` (`Keystore.cpp:130-224`), raw metadata key
  (`KeyUtil.cpp:114-122`), and maintenance `deleteAllKeys`/`earlyBootEnded`
  without DB; `check_send_module_info` (`maintenance.rs:255-269`) and
  crash-sysprop update (`metrics_store.rs:816-847`) do not open DB. On first
  boot `MetadataCrypt::read_key` (`first_key=true`) leaves `/key` absent
  (`MkdirsSync` creates only parents), so vendor
  `ro.crypto.metadata_init_delete_all_keys.enabled=true` (`build.prop:63`)
  makes vold call `Keystore::deleteAllKeys()`, which waits for keystore2
  maintenance; `Maintenance::delete_all_keys` calls KeyMint only (no DB).
  `mount_all` runs vdc synchronously, so `class_start early_hal` before
  `mount_all --late` is **required**; reversing the order deadlocks first
  boot.
- **Verdict/fix:** deterministic early start is **proven**, harmful race
  **impossible/refuted**; no fix required, do not reorder. Moving the vendor
  file to `/vendor/etc/init/hw/init.exynos990.rc` would run `mount_all --late`
  before `class_start early_hal` and deadlock on the first-boot `deleteAllKeys`
  wait (vendor change, not system-only); delaying `class_start` in system
  `init.rc` has the same risk and contradicts `init.rc:885`. Remaining
  open: runtime vbmeta read (Matt), SELinux/AVC, keymaster/TEEGRIS/keystore2
  runtime registration, encryption/dm-default-key, framework/hardware,
  `mi_ext` labels, `ro.vndk.version`, `light` HAL, `hyper_bpfloader`
  kprobe/BTF. Estimate stays about 25-35 % (conservative). vbmeta command
  unchanged: `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta` expected
  `00 00 00 03`; Matt reads it on the phone.

  ## 17. Five remaining static points closed (17 December 2026)

  No phone, no flash, no image/zip/release change. Sources: real China v2 files
  (`system-c.img` `522ba33b…ff2a7`, `vendor-c.img` `9348b564…e65cc`, zip SHA
  `6b6e457a…2f5e14`), `mi_ext` EROFS image, AOSP `android17-release` sources,
  kernel config and parsed rc/binary files. Full proof and exact
  file:line references: `reports/VERDICT-FIRST-BOOT.md` section 12. Optional
  next-build patches are in `hw/README.md`; **none is applied to the published
  v2 zip** and no image was rebuilt.

  - **1. `mi_ext` labels — no boot effect statically (cosmetic).** Ramdisk
    `fstab.exynos990:15` mounts `mi_ext` at `/mnt/vendor/mi_ext` (`nofail`);
    `system_ext_file_contexts:101-105` expects `/mi_ext(/.*)?` and
    `plat_file_contexts:755` maps `/mnt/vendor(/.*)?` to `mnt_vendor_file`. But
    the EROFS inodes have embedded `security.selinux` xattrs (root nid 36,
    `/product`, `/etc`, `/etc/build.prop` = `system_file`; xattr metadata also
    on `/etc/init`, `init.miui.mi_ext.rc`, `/product/usr`). SELinux checks use
    inode labels, not the mount path. The Xiaomi-patched `/system/bin/init`
    references `/mnt/vendor/mi_ext/etc/init` and
    `/mnt/vendor/mi_ext/etc/build.prop`; `mi_ext` `/etc/init/init.miui.mi_ext.rc`
    only mounts overlays of `product/usr` and `product/etc/precust_theme` from
    `/mnt/vendor/mi_ext/product/...` on `boot` (a failed mount logs; init
    continues). `init.rc:329 restorecon_recursive /mnt` does not add
    `--cross-filesystems` (`builtins.cpp:1045-1049`; `FTS_XDEV`), so it does
    not relabel `mi_ext`; the partition is read-only. Debug uses of
    `/mnt/vendor/mi_ext/root/...` in `init.miui.ext.rc:200-222` require
    `ro.debuggable=1`, while the build is user/`0` (`system/build.prop:47,235`).
    **Verdict: cosmetic mismatch, no proven blocking denial; runtime untested.**
    Optional patch `hw/mi_ext_file_contexts.patch` adds `/mnt/vendor/mi_ext`
    aliases.
  - **2. Missing `ro.vndk.version` — no effect / not fatal statically.** Absent
    from all build.prop files (`system/build.prop:227 ro.treble.enabled=true`;
    vendor `:21` SDK 37, `:155` first_api_level=29, `:157` board api 202604).
    A17 `apexd.cpp:182-185` only adds `com.android.vndk.v<prop>` when non-empty;
    `VerifyVndkVersion` (`:799-828`) accepts empty. Linkerconfig
    `variables.cc:27-42` returns `nullopt`; `environment.cc:35-49`
    `IsVendorVndkVersionDefined()` is false; `variableloader.cc:41-44,73-114`
    skips VNDK lists and `:116-149` falls back to `llndk.libraries.txt` (30
    libs). `GenerateLinkerConfiguration()` failure is only `LOG(ERROR)`
    (`builtins.cpp:1264-1266`, non-fatal). Scan of 896 vendor-c ELF: **0
    unresolved NEEDED** (vendor libs + 30 LLNDK). **Verdict: no fatal path;
    runtime dlopen untested.** No patch; do not add `ro.vndk.version=34`
    blindly.
  - **3. Missing `android.hardware.light` — degrading, not blocking
    statically.** Absent from vendor `manifest.xml:6`, all 34 fragments,
    system_ext and odm VINTF; no light HAL binary/rc in vendor-c. System FCM
    requires AIDL `ILights/default` versions 2-3
    (`compatibility_matrix.202604.xml:287-294`; also 7/8/202404/202504).
    `VintfObject.cpp:725-731` returns INCOMPATIBLE, but JNI
    `p6_VintfObject.cpp:146-156` only logs a warning and `Build.java:1783-1794`
    logs `Slog.e` and returns false; no init fatal check.
    `LightsService.java:888-907` accepts null; `VintfHalCache:965-984` uses
    `waitForDeclaredService`; `ServiceManager.java:303-318` returns null when
    undeclared (no block); `setLightUnchecked:774-795` logs/no-ops;
    `onStart:930-934` still publishes. **Verdict: LEDs/notification/button/attention
    lights degrade; no crash proven; brightness path in A17 goes through
    DisplayPowerController/composer and is not fully verified; runtime
    untested.** No text-only fix; a real AIDL `ILights/default` service +
    manifest fragment is needed (declaring without service would block
    `LightsService`); no rebuild.
  - **4. `vendor.TEEGRIS.loaded` — dead property, no effect.**
    `vendor_property_contexts:42-44` has only `vendor.secureos.`,
    `vendor.tzdaemon`, `vendor.tzts_daemon`; the prop gets `default_prop`
    (`property_service.cpp:1317`) and vendor rc runs as `vendor_init`
    (`subcontext.h:23`), rejected by `CheckMacPerms:162-175`/
    `CheckPermissions:498-537`. Policy only has a `dontaudit` from
    `vendor_init_202604` to `default_prop_202604` for
    `(property_service (set))` (`vendor_sepolicy.cil:5893`) and no allow. `teegris_v4.rc:7-11` continues after `do_setprop`
    (`builtins.cpp:708-720`): writes `/proc/iccc_ready 1` and starts
    `tzts_service`. No binary in vendor/system/system_ext/odm references the
    string; keymaster 4.0 `early_hal` rc has no dependency. **Verdict: no
    effect; keymaster/keystore2 not affected by this prop; runtime TEEGRIS
    still untested for other reasons.** Optional next-build patch
    `hw/teegris_property_contexts.patch` maps it to `vendor_default_prop`
    (`vendor_init` allowed by `plat_sepolicy.cil:78002`); or remove the dead
    line.
  - **5. `hyper_bpfloader` with missing kprobe/BTF — degrading / secondary
    risk.** Called by `init.rc:711 trigger load-bpf-programs` before
    `zygote-start` (`:719`) via `hyper_bpfloader.rc:17-18 exec_start`; service
    lines 27-91 (`seclabel bpfloader` :90, `oneshot` :65,
    `reboot_on_failure` :91). `dynbpfloader --monitor-mode` (`:21-22,95-101`)
    requires `ro.debuggable=1`; build is `0` (`system/build.prop:235`), so it
    never runs on China user. Kernel config: BPF_SYSCALL/JIT/EVENTS enabled
    (`kconfig-c.txt:221,1344,6716`); KPROBES off (`:647`), DEBUG_INFO_BTF off
    (`:6571`), FUNCTION_TRACER off (`:6701`). Only critical object:
    `/vendor/etc/bpf/filterPowerSupplyEvents.o` (`critical="healthd"`,
    `bpfloader_min_ver=41`, `bpfloader_max_ver=65536`, license Apache 2.0,
    section `skfilter/power_supply`, no maps, `progs` min_kver=0
    max_kver=0xffffffff optional=0). AOSP old loader `Loader.cpp:255-262` maps
    `skfilter/` to `BPF_PROG_TYPE_SOCKET_FILTER` and has no BTF code; failures
    propagate only for `critical` objects (`:575-579`). Socket filter needs no
    BTF/kprobe; static expectation is load success on 4.19. All MIUI/AOSP
    objects (`MiuiMmStat.o`, `MiuiMmTrace.o`, `/system/etc/bpf/miui/*.o`) have
    kprobe/tracepoint/libbpf/BTF sections but **no `critical`**; their failure
    degrades perf/observability only. Residual risk: a nonzero exit triggers
    `reboot_on_failure` (`init/service.cpp:307-311`); hyper sets
    `bpf.hyperos_progs_loaded`, not AOSP `bpf.progs_loaded` (patched APEX
    unaffected). **Verdict: degrading/secondary, no proven static blocker;
    runtime untested.** Recommended next-build patch
    `hw/hyper_bpfloader.rc.patch` removes `reboot_on_failure`.

  **Scope and estimate:** no new proven hard blocker; the complete-boot
  estimate stays **about 25-35 %** (conservative) because the runtime boot is
  still unproven (vbmeta read, first-stage mount, SELinux/AVC,
  keymaster/TEEGRIS/keystore2, encryption, framework/hardware, lights and
  brightness path, hyper_bpfloader runtime). Patches in `hw/` dry-run cleanly
  against the v2 files but are for a future build only; no image, zip, release
  or GoFile file was changed.
