# First-boot GO/NO-GO verdict — Galaxy S20 `x1s`, HyperOS 4 China v2

Date: 16 December 2026; section 9.1 corrected 17 December 2026 after a
disassembly re-check of the published APEX; sections 10 and 11 added
17 December 2026 after the static piece-5 review and the v2 `keystore2`
ordering check; section 12 added 17 December 2026 after the static piece-6
review of the five remaining points. Scope: GoFile recheck, static
slot-suffix/first-stage proof, ordered failure list, Android 17
BPF/cgroup/triage checks, remaining first-boot stages and the closed
`keystore2`/`early_hal` risk (sections 7-12).
No phone was touched, no flash was done and no image or zip was rebuilt for
this review. This page is not a guarantee.

## 1. Verdict

**Conditional GO** for the next phone test of the already published China v2
zip, provided the read-only vbmeta check below passes. The previously reported
Android 17 BPF loader blocker is **not present** in the shipped zip: the
earlier section 9.1 finding was a false positive from reading log strings
without disassembling the branches. The v2 `com.android.tethering.apex`
(39 432 845 bytes, SHA-256 `ac1b2727…08a3dc`) was already built with the HyOS
4.19 BPF recipe, patched and re-signed with AOSP keys. Disassembly of the APEX
taken from the v2 `super.img` shows the Linux < 5.4 gates in `/bin/netbpfload`
and `/lib64/libnetd_updatable.so` are bypassed, `netd.o` keeps its programs on
API 3700, and `service-connectivity.jar` returns no ring-buffer listener. No
new correction, image, zip, release or GoFile upload was needed; the published
v2 zip remains intact. See section 9.1 for the measured proof.

**NO-GO immediately** if the read-only vbmeta check does not show
`00 00 00 03` at offset 120. The boot image has no AVB footer; with flags 0
(or other values without verification disabled) the bootloader can refuse it
before init. Do not flash to "try anyway".

**Complete-boot probability:** about 25-35 % (subjective estimate) on the v2
zip after the vbmeta check passes and the section 5 conditions are met. This
is not a measurement: runtime first-stage mount, SELinux, encryption, framework
and hardware remain unproven on an S20. The static piece-5 review (section 10)
found no additional proven hard blocker, and the `keystore2`/`early_hal`
ordering risk is **closed/refuted** on the v2 files (section 11): `keystore2`
does start before `/data` is mounted, by deterministic design, but it does
not open or touch `/data/misc/keystore` at startup, so this is not a harmful
race. The estimate stays **about 25-35 %** as a conservative value, with the
remaining runtime unknowns; the vbmeta check remains the first gate. Piece 6
(section 12) statically closes the five remaining points (`mi_ext` labels:
no boot effect; missing `ro.vndk.version`: no fatal fallback; missing
`android.hardware.light`: degrading, not blocking; `vendor.TEEGRIS.loaded`:
no effect; `hyper_bpfloader`/kprobe/BTF: degrading secondary risk) with no
new proven hard blocker. The estimate stays **about 25-35 %** because a real
boot is still unproven; optional next-build patches are in `hw/` and are not
applied to the published zip. The earlier 0 % figure was wrong because it
assumed an active pre-zygote netbpfload gate that is already patched in the
published APEX. Reaching kernel
logs may be possible with a diagnostic build, not as a boot goal.

## 2. GoFile streaming recheck

GoFile folder `https://gofile.io/d/NYGyvabR` (file id
`de46b072-00fd-41ae-af3d-4ab6a738069c`, `HyperOS4-S20-china.zip`) was read by
HTTP Range without a 9.4 GB disk file. Full stream (16 MiB chunks, 410.6 s)
SHA-256 `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14`
matches the local v2 zip and MD5 `73eeb22b03db52996ee0b9bce787fc86`; central
directory (9 entries, Zip64) and small-entry CRC/byte comparisons match the
published v2 zip and repo assets (`images.sha256` 257 B, `check-super.sh`
14 723 B, `install-logical.sh` 16 508 B, `FLASH-INFO.txt` 4 486 B,
`update-binary` 7 286 B, `updater-script` 276 B; large entries `super.img`
9 370 075 136 B, `boot.img` 46 051 328 B, `dtbo.img` 8 388 608 B stored).
No file changed.

## 3. What is proven statically (image side)

- **fstab and first-stage mount:** Android 17 `init` reads the ramdisk
  `/system/etc/fstab.exynos990`: six logical partitions in nine
  `wait,logical,first_stage_mount` rows (`system`, `system_ext`, `product`
  have an `ext4` row followed by an `erofs` row; `vendor`, `odm`, `mi_ext`
  are `erofs` only; `mi_ext` is `nofail`); the vendor second-stage copy is
  skipped for these rows. The ramdisk and vendor `/metadata`/`/data` rows
  agree. The earlier "six erofs rows" wording was inaccurate; see section 7.
- **Drivers:** kernel IKCONFIG has 2 109 `=y`, 0 `=m`, 3 360 not set and no
  `.ko` is shipped or loaded; built-in EROFS, DM, EXT4/F2FS, SELinux, FBE,
  FMP, overlay, UFS/USB/display/touch/audio/camera/Wi-Fi/Bluetooth/NFC/sensors/
  charger/modem options cover the expected path. Hardware probe remains
  untested.
- **SELinux:** vendor precompiled policy v30 loads from `/vendor/etc/selinux`
  (hashes match plat/system_ext/product, 0 missing context types, `init`
  transition and 39 `vendor_init` allow rules, six EROFS partition labels
  present). Runtime policy load and AVC denials remain untested.
- **AVB/dm-verity:** no fstab row has `avb`/`verity` flags, `boot.img` has no
  AVB footer, and the installer writes only `super`, `boot`, `dtbo` (never
  `vbmeta`). `dtbo.img` has its original embedded AVB0; top-level vbmeta flags
  are still unproven on the S20.
- **`/data` metadata encryption:** fstab options are valid v2
  (`fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized`,
  `metadata_encryption=aes-256-xts`,
  `keydirectory=/metadata/vold/metadata_encryption`); kernel has
  `DM_DEFAULT_KEY`, `BLK_INLINE_ENCRYPTION`, FBE, Exynos FMP; `mke2fs`,
  `e2fsdroid`, `make_f2fs`, `fsck.f2fs`, `vold`, `keystore2`, keymaster 4.0,
  TEEGRIS and all NEEDED libs exist; `qseecom` absence is normal Exynos;
  `libcryptfs_hw` has no caller. First-boot path is complete for wiped/empty
  `/data` and valid/wiped `/metadata` (a non-empty non-ext4 `/metadata` is
  not auto-formatted). Runtime key generation and dm-default-key are untested.
- **64-bit scripts and installation:** v2 `check-super.sh`/`install-logical.sh`
  use 64-bit `awk` checks (codes 10-21 and 40-49); v2 audit has 36 checks,
  0 blocking; `verify-zip.sh` passes; published images are byte-identical to
  v1; installer backs up `boot`/`dtbo` once and verifies write readback.
- **GoFile copy:** central directory, small-entry CRC and byte comparison
  match the published local v2 zip and repository assets (section 2).

## 4. What is still missing (must be proven on the S20)

0. **Read-only vbmeta flags** (item 1 below and section 5). The earlier
   netbpfload gate item is closed: the v2 APEX is already patched and re-signed
   (section 9.1).
1. **Real vbmeta flags** read by
   `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta` (expected
   `00 00 00 03`). No raw S20 dump exists in this repo, `originos7-s20` or
   HyperOS docs; `flags=3` comes only from S20+ notes.
2. First-stage mount of the six logical partitions from the real `super`,
   with all six `dm` devices created and read.
3. Android 17 `init` from this `boot.img` alone (no `vendor_boot`/`init_boot`),
   then second-stage init and SELinux load.
4. Runtime SELinux/AVC, `vendor_init` service rules and VINTF/service startup
   (keymaster HIDL 4.0/TEEGRIS/keystore2 runtime registration remains a phone
   test; the static `keystore2` early-start ordering is now proven safe and
   intentional in section 11).
5. `/data` first-boot encryption: runtime keymaster/TEEGRIS/keystore2 service
   operation, raw metadata key, `dm-default-key` mapper `userdata`, format/fsck
   and mount.
6. Hardware and radio: display, touch, storage, USB, audio, cameras,
   fingerprint, Wi-Fi/Bluetooth, NFC, sensors, calls/data, VoLTE/VoWiFi,
   reboot stability; TWRP backup/restore round trip.
7. **Open risks after piece 6 / section 12:** the five former static open
   points are now decided statically: `mi_ext` `/mnt/vendor/mi_ext` labels
   are a cosmetic path-context mismatch (embedded EROFS labels, no proven
   blocking denial); absent `ro.vndk.version` is non-fatal (apexd accepts
   empty version, linkerconfig falls back to LLNDK, 0 unresolved vendor
   NEEDED); absent `android.hardware.light` is degrading (framework lights
   missing; `LightsService` does not block); `vendor.TEEGRIS.loaded` is a
   dead property with no consumer (no keymaster/keystore2 impact);
   `hyper_bpfloader` is a secondary/degrading risk (critical socket filter
   compatible; kprobe/BTF affect non-critical extras; the user build never
   starts the debug monitor). Still open: runtime phone test (vbmeta,
   first-stage mount, SELinux/AVC, keymaster/TEEGRIS/keystore2, encryption,
   framework/hardware, lights and brightness path, hyper_bpfloader runtime).
   Optional next-build patches in `hw/` are not applied to the published v2
   zip. The former `keystore2`/`early_hal` ordering risk is closed/refuted
   (section 11).

## 5. Conditions on the phone before trying

- Battery charged (at least 70-80 %) and charger connected during flash and
  first start; working USB data cable; PC with ADB and Odin + matching
  SM-G981B/SM-G980F stock firmware ready.
- TWRP ArtisanROM 3.7.1 boots; zip copied to microSD (`/external_sd`) or PC
  and its SHA-256 checked before flashing
  (`6b6e457a…2f5e14`). Never mix v1/v2 scripts; use only the published v2 zip.
- **Read-only vbmeta check first** in TWRP > Advanced > Terminal:
  `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta`
  Expected `00 00 00 03`. If the result differs, stop: NO-GO. Exact command,
  fallback and value table: `docs/VBMETA-CHECK.md`.
- Keep logs/restore ready: `docs/BOOT-LOG-KIT.md` and
  `tools/device/capture-boot-logs.sh` on the PC; after a failed boot capture
  `/sys/fs/pstore` **first** (another boot can overwrite it), then installer
  logs `/tmp/hyperos4-update-binary.log` and `/tmp/hyperos4-install-logical.log`
  before reboot/wiping/restore. Restore path: installer backups
  `/sdcard/HyperOS4-backup/{boot,dtbo}.img`, previous ROM/restore pack for
  `super`, or Odin stock (also restores `vbmeta`). See `docs/FLASH-PLAN.md`
  sections 4-5 and `docs/BOOT-LOG-KIT.md`.
- Optional clean start: Format Data in TWRP before flashing (erases `/sdcard`,
  push the zip again or use microSD). The zip itself does not format `/data`.
- After flashing wait at least 10-15 minutes on charger before judging a
  bootloop; do not interrupt flash/readback; the installer does not reboot.
- No guarantee: static checks cannot prove bootloader acceptance, driver
  probe, SELinux runtime or encryption on this exact S20.

## 6. Documentation check

- `docs/FLASH-PLAN.md` section 7 has the read-only TWRP vbmeta command
  `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta` and the PC `adb`
  equivalent; sections 4-5 have the log capture (`docs/BOOT-LOG-KIT.md`,
  `tools/device/capture-boot-logs.sh`, pstore first) and restore path.
- `docs/VBMETA-CHECK.md` has the exact read-only TWRP command for the vbmeta
  flags at offset 120 (4 bytes), the fallback command and the conclusion for
  each value; it asks for no flash.
- `docs/BOOT-LOG-KIT.md` section 1 has the TWRP capture block (pstore first,
  installer logs, vbmeta flags) and section 2 the restore steps; section 0
  now lists the pre-test conditions (battery, read-only vbmeta check, logs
  and restore ready).

## 7. Static proof: slot suffix, super table and first stage from boot.img (16 December 2026)

No phone, no flash, no rebuild. Sources: China `boot.img` (SHA-256
`bdb04940…`), its unpacked kernel/ramdisk/DTB, China `super.img` table,
ramdisk `fstab.exynos990`, AOSP `android17-release` `init`/`fs_mgr`/`liblp`
sources, and kernel source `init/hyos_ab.c`, `fs/eventpoll.c`,
`include/uapi/asm-generic/unistd.h`.

### 7.1 No slot property exists in the boot path

- **Boot header:** `ANDROID!` v2, page 2048, kernel 43 507 728 bytes, ramdisk
  2 195 608 bytes, DTB 342 016 bytes, header_size 1660. `cmdline[512]`
  (0x40..0x240) and `extra_cmdline[1024]` (0x260..0x660) are all zero.
- **DTB:** the boot DTB has a 64-byte Samsung header followed by FDT
  `d00dfeed` (SHA-256 `92bb96f1…`). `/chosen/bootargs` is only
  `androidboot.hardware=exynos990 ... loop.max_part=7`; there is no
  `/firmware/android` node and no `slot_suffix`/`slot` property anywhere in
  the DTB.
- **Kernel command line:** `CONFIG_CMDLINE_EXTEND=y`, `CONFIG_CMDLINE` =
  `androidboot.boot_devices=13100000.ufs cgroup_disable=pressure`; no
  `slot_suffix`, no `hyos.ab`. `CONFIG_BOOT_CONFIG` is not set (no
  bootconfig slot key). `hyos_ab.c` is compiled in (strings `hyos_ab: ...`,
  `hyos.ab`, `hyos990.ab`), but `hyos_ab_select()` returns unless
  `hyos.ab=1` on the command line **or** `/hyos990.ab` exists in the
  ramdisk; neither is present, so it never touches `misc` or appends
  `androidboot.slot_suffix`.
- **Ramdisk and properties:** the 16 ramdisk entries contain no `*.prop`,
  no `/hyos990.ab`, no default prop, and no `slot_suffix`; vendor
  `build.prop` has `ro.build.ab_update=false` and no `ro.boot.slot*` or
  `ro.virtual_ab.*`.
- **Result:** on the image side `fs_mgr_get_boot_config("slot_suffix")`
  finds neither DT, `ro.boot.slot_suffix`, bootconfig, nor cmdline value;
  `fs_mgr_get_slot_suffix()` returns `""`. The init binaries contain the
  strings `ro.boot.slot_suffix`, `slot_suffix`, `slotselect`,
  `slotselect_other`, `Error updating for slotselect` (and `liblp` symbols in
  system init), but no hard-coded suffixed partition name. `ro.boot.slot`
  (without `_suffix`) is not referenced. Actual `/proc/cmdline` on the S20
  remains to capture, but S-Boot passes its own args + DTB bootargs and not
  the boot.img cmdline (HyOS990 `docs/virtual-ab.md`); even a bootloader
  `androidboot.slot_suffix` would only select metadata slot 0/1, not add
  `_a`/`_b` to names (below).

### 7.2 Why first stage asks for `system`, `vendor`, ... without suffix

- **fstab:** ramdisk `/system/etc/fstab.exynos990` (3 168 bytes, SHA-256
  `d0a034c3…`) has six logical partitions in nine rows: `system`,
  `system_ext`, `product` each have an `ext4` row followed by an `erofs`
  row; `vendor`, `odm`, `mi_ext` have one `erofs` row each. All carry
  `wait,logical,first_stage_mount` (`mi_ext` also `nofail`); none carries
  `slotselect` or `slotselect_other`. `fs_mgr_update_for_slotselect()`
  therefore changes no name; if a `slotselect` row existed with an empty
  suffix, fstab parsing would fail with `Error updating for slotselect`
  instead of inventing `_a`.
- **`super` table:** all four metadata copies (primary/backup for metadata
  slots 0 and 1, offsets 12288, 77 824, 143 360, 208 896) have valid
  geometry/header/table SHA-256 checksums: liblp 10.0, header 128 bytes,
  metadata_max 65 536, 2 metadata slots, logical block 4096; groups
  `default` and `main` both flags 0; block device `super` flags 0, size
  9 437 184 000, first logical sector 2048. The six partitions are
  `system`, `system_ext`, `product`, `mi_ext`, `vendor`, `odm` (no `_a`/
  `_b`), each attributes `0x1` = `READONLY` only, one linear extent,
  total 9 370 075 136 bytes. `LP_PARTITION_ATTR_SLOT_SUFFIXED` (`0x2`),
  group SLOT_SUFFIXED and block-device SLOT_SUFFIXED are all clear; the
  128-byte header has no flags field (no virtual-A/B-device flag).
- **liblp lookup:** `ReadCurrentMetadata()` uses
  `SlotNumberForSlotSuffix(fs_mgr_get_slot_suffix())`: `""` maps to slot 0.
  `ReadMetadata(super, 0)` calls `AdjustMetadataForSlot(metadata, 0)`;
  although slot 0 maps to suffix `_a`, the function appends `_a` only to
  entries with the SLOT_SUFFIXED attributes, which are absent. Names stay
  `system`, `system_ext`, `product`, `mi_ext`, `vendor`, `odm`. Even a
  bootloader-provided `_a`/`_b` would read identical metadata (slot 1
  primary at 77 824 is byte-equal in content) and still not rename them.
  `IsDmLinearEnabled()` only needs any fstab row with `logical` (true), so
  `GetSuperDeviceName()` waits for `/dev/block/by-name/super`, and
  `CreateLogicalPartitions()` creates dm devices named from metadata.
  `fs_mgr_update_logical_partition()` resolves each fstab `blk_device`
  (`system`, ...) by that exact dm name; the six unsuffixed names match.
- **Where a suffix would be expected:** fstab `slotselect`/
  `slotselect_other` (none); liblp SLOT_SUFFIXED attributes (none);
  kernel `hyos_ab_select()` (needs `hyos.ab=1` or `/hyos990.ab`, neither
  present). If anyone adds one of these, the first-stage/mount logs would
  show `Could not read logical partition metadata...` or `device 'system_a'
  not found...`; do not add `slotselect` or the marker to this build.

### 7.3 First stage lives in boot.img and needs no vendor_boot/init_boot

- **Ramdisk:** LZ4 legacy at boot offset 43 511 808 (SHA-256 `dde86743…`),
  decompressed 3 573 688 bytes, 16 entries: `dev/` with char nodes
  `null` 1:3, `console` 5:1, `urandom` 1:9, `kmsg` 1:11 (mode 0644);
  directories `debug_ramdisk`, `metadata`, `mnt`, `proc`,
  `second_stage_resources`, `sys`, `system/system/etc`; `init` (mode 0750,
  3 568 448 bytes, SHA-256 `3e5e8ed6…`, ELF aarch64 statically linked,
  stripped, no interpreter) and `system/etc/fstab.exynos990`. No shared
  libraries, no module files, no property files, no `hyos990.ab`.
- **First-stage path:** the static init mounts tmpfs `/dev`, `/mnt`,
  `/debug_ramdisk`, `/second_stage_resources`, proc/sys/selinuxfs, creates
  the needed device nodes itself, reads `/proc/cmdline` and (absent)
  `/proc/bootconfig`, and reads `/system/etc/fstab.exynos990` by the
  `exynos990` hardware suffix from `/chosen/bootargs`. `/lib/modules` does
  not exist, so `LoadKernelModules()` logs `Unable to open /lib/modules,
  skipping module loading.` and returns true (not an error). It creates dm
  devices from `super`, mounts `/metadata` (if valid/empty), mounts
  `/system` via the ext4 row then the EROFS row on the same mount point,
  calls `SwitchRoot("/system")` and executes `/system/bin/init
  selinux_setup`. No `vendor_boot` or `init_boot` is used or required for
  a boot v2 image with a boot ramdisk; the vendor partition is not needed
  for the `/system` EROFS mount.
- **Second-stage start:** `/system/bin/init` is a dynamic PIE with
  interpreter `/system/bin/bootstrap/linker64`; both it and every NEEDED
  library exist in the extracted China system (including
  `lib_cust_mount_helper.so`, `lib_opcust_mount_helper.so`,
  `soc_flags_lib_cc.so`; bionic libs in `/system/lib64/bootstrap` and
  `/system/lib64`); SELinux policy paths and `plat_sepolicy.cil` exist.
- **EROFS path:** `FirstStageMount::MountPartition` calls
  `fs_mgr_update_logical_partition` -> `InitDmDevice` -> `SetUpDmVerity`
  (returns true: no `avb`/`verity` fstab flags) -> `fs_mgr_do_mount_one` ->
  `mount(2)` with `erofs`; the kernel has built-in `EROFS_FS=y`,
  `EROFS_FS_ZIP=y`, `LZ4_DECOMPRESS=y`, `EROFS_FS_SECURITY=y` and no
  `.ko`. The images have `feature_compat=0x7`, `feature_incompat=0x0`,
  4 KiB block bits; no loader binary, firmware or vendor service is needed
  to mount `/system`. If all rows for a mount point fail, first stage logs
  `Failed to mount /...`, then `Failed to mount required partitions early
  ...`, and the kernel panics because PID 1 exited.
- **Kernel match:** kernel is `4.19.325-cip126-st10` (China SHA-256
  `2581a35f…`, IKCONFIG 2 109 `=y`, 0 `=m`, no `.ko`); this is the
  expected non-GKI Exynos 990 LineageOS base, not a GKI kernel. The ramdisk
  init is static and needs no GKI modules or linker. The kernel source has
  `__NR_epoll_pwait2` 441 in `asm-generic/unistd.h` (arm64 includes it),
  `SYSCALL_DEFINE6(epoll_pwait2, ...)` and compat in `fs/eventpoll.c`,
  `CONFIG_EPOLL=y`, and capabilities 38-40 (`CAP_PERFMON`, `CAP_BPF`,
  `CAP_CHECKPOINT_RESTORE`) in `include/uapi/linux/capability.h`. The
  kernel image strings show the HyOS A/B messages and the version string;
  actual syscall behaviour at runtime is still a phone test.

**Verdict for this check:** statically **proven**: no slot suffix is
present or needed, unsuffixed names match the six fstab logical partitions
and the `super` table exactly; first stage + static init + fstab are in
`boot.img` and the EROFS mount path needs no vendor service,
`vendor_boot`/`init_boot` or GKI module. **Not proven:** runtime
`/proc/cmdline`, dm device creation/read on the S20, second-stage
init/SELinux load, vbmeta bytes. **No image or zip defect found; no
rebuild.**

## 8. Ordered likely first-boot failures, log signs and fixes (16 December 2026)

Ordered from most likely to least likely on this S20, using the static
checks and HyOS990 field logs. Signs are what to look for in
`/sys/fs/pstore` and `/proc/last_kmsg`; userspace-only lines may also be in
`dmesg`/logcat if the device reaches logd. Causes 1-3 are the main ones.

| # | Likely cause before the home screen | Sign in pstore/last_kmsg | Track/fix |
|---|---|---|---|
| 1 | Bootloader/AVB rejects the footerless boot (`vbmeta` flags not 3) | No new kernel/init lines; pstore/last_kmsg stay from the previous boot; S-Boot screen/recovery/download-mode message | Read-only `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta` before flashing; expected `00 00 00 03`. If different, stop and patch/provide `vbmeta` with flags 3; installer does not write `vbmeta` |
| 2 | First-stage dm-linear/EROFS/logical mount fails for `/system` or another partition | `init: Could not read logical partition metadata from ...`, `Could not locate logical partition tables in partition ...`, `Could not create logical partition: ...`, `device 'system' not found after polling timeout`, `init: Failed to mount /system: Invalid argument`, `init: Failed to mount required partitions early ...`, `Kernel panic - not syncing: Attempted to kill init task group! exitcode=0x00007f00` | Static table/fstab/EROFS checks pass (section 7); verify flashed `super` size/SHA and installer logs, dm nodes, ext4/erofs rows; no image change now |
| 3 | Second-stage init/SELinux policy/property area fails | `init: Failed to initialize property area`, `InitFatalReboot: signal 6`, `Unable to open SELinux policy`/`Failed to load SELinux policy`, `init: ...` then PID1 panic; AVC denials in logcat/kmsg | Policy hashes/mapping pass statically; if runtime, capture pstore first, then fix property/type mapping or `vendor_init` rules and recheck enforcing |
| 4 | Framework/vendor ABI or early service crash (zygote preload, 32-bit vendor libs, audio/HAL, USB config) | `init: Service 'zygote' exited with status ...` in last_kmsg; logcat `CHECK((fp = fopen(xml, "r"))) failed` (`media_profiles_vendor.xml`), `dlopen failed: cannot locate symbol ...`, `Could not register Audio Core API`, `ffs_do_functionfs_bind -19`; pstore only on watchdog/panic | Check VNDK30 `libbase`/`libutils` selection, `media_profiles_vendor.xml` link and vendor modules; capture logcat/pstore; HyOS990 fixed these in vendor modules |
| 5 | `/data` metadata encryption / `/metadata` first-boot failure (format, keymaster/TEEGRIS, keystore2, dm-default-key) | `init: Failed to mount /data`, `Failed to mount ... /metadata`, `vold`/`fs_mgr` errors, `reboot_on_failure` or init crash in last_kmsg; keymaster/TEEGRIS errors in logcat | Clean Format Data in TWRP (erases `/data`/metadata state) and keep charger; static fstab/kernel/tool path complete; check `/metadata` ext4 and keymaster 4.0/TEEGRIS service order if it fails |
| 6 | Kernel/Android 17 syscall, BPF loader or driver gap | Runtime: `ENOSYS`/`Function not implemented` for `epoll_pwait2` (syscall 441), `NetBpfLoad`/bpfloader errors, oops/panic, `Unknown symbol`/module errors. The static `Android 25Q2 requires kernel 5.4.` log string is present but its branch is dead (section 9.1) | Shipped v2 Tethering APEX is already patched for Linux 4.19 (section 9.1): `netbpfload` gates bypassed, `libnetd_updatable.so` gate skipped, `netd.o` API 3700 unlocked, jar ring-buffer consumers disabled; APEX v2+v3 and AVB signatures verify with AOSP keys. Syscall 441, caps 38-40, BPF/cgroup core options present statically. No new build; vendor `hyper_bpfloader` remains an untested secondary risk |
| 7 | Slot-suffix/A-B activation by changed bootloader/cmdline/marker/fstab (`_a`/`_b` searched) | `Could not read logical partition metadata...` or `device 'system_a' not found...` / `Failed to mount /system: No such file or directory`; `hyos_ab: booting slot ...` if `hyos.ab=1`/marker | Statically absent (section 7); keep `slotselect`, SLOT_SUFFIXED attributes and `/hyos990.ab`/`hyos.ab=1` out; names stay unsuffixed |
| 8 | Hardware/firmware bring-up or watchdog/boot loop (panel, UFS, touch, USB, charger, modem) | Probe/firmware errors in pstore/last_kmsg, kernel panic/watchdog or reboot without boot animation; `sys.boot_completed` never 1 | Read pstore first, check `/vendor/firmware` and built-in driver config; only rebuild kernel if a probe error proves it |
| 9 | Flash/install mismatch (wrong or incomplete boot/super write, bad readback) | Old init/last_kmsg or `Failed to mount ...` with unexpected `super` metadata; installer log/readback digest mismatch | Check SHA-256 against `images.sha256` and installer log/readback; reinstall only the published v2 China zip if a mismatch is measured (current files match) |

## 9. Android 17 static checks, BPF loader and triage (16 December 2026)

No phone, no flash, no image or zip changed.

### 9.1 Tethering `netbpfload` Linux < 5.4 gate: already bypassed in published v2 (corrected 17 December 2026)

**Correction.** The earlier version of this section (16 December) read strings
in `/bin/netbpfload` and inferred exit 6. It did not disassemble the branch
instructions. A direct re-check of the published `v2-hyperos4-china` zip shows
that the China APEX was already built with the HyOS 4.19 BPF recipe
(`docs/BUILD-CHINA.md` section 2.1) and that the gate code is unreachable.

- **Proof the v2 zip contains this APEX.** The published v2 zip (9 424 530 667
  bytes, SHA-256 `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14`,
  equal to the GoFile stream recheck in section 2) has a `super.img` (SHA-256
  `fab7b6ca…21df2`) whose `system` extent is at sector 2048, 970 981 376
  bytes, SHA-256
  `522ba33b9b59c4f3d4ab5a805c6897a01a5ade2e9ccb32f2d5737933117ff2a7`
  (970 051 584 bytes of image plus 929 792 zero bytes of partition padding;
  the image payload hashes to
  `66f4e0e43a278784b50f9065296d5959fccef35e0f036a6ce8296da69fec5ea1`, the
  `system.img` recorded in `docs/BUILD-CHINA.md`). Extracting
  `/system/apex/com.android.tethering.apex` from that image gives 39 432 845
  bytes, SHA-256
  `ac1b27278ac8c267762c68b420ea91cc47d353208d98dfdd382c60546708a3dc`.
- **Exact APEX and path.** Tethering manifest version `370399999`
  (`com.android.tethering`); `apex_payload.img` is 39 145 472 bytes, SHA-256
  `65600bcbc84d9d71b3564b291124edb162f0e19f8f9bcc1fcc9043d767eab3ca`, an
  ext4 image stored without compression in the APEX zip. `/bin/netbpfload` is
  an uncompressed AArch64 ELF in that ext4 payload, 102 536 bytes, SHA-256
  `64047522dc8cf8ee0c7f086bc627e4006669ff4a5bc1028f0d68f48a7eacd577`, mode
  0750, label `u:object_r:bpfloader_exec:s0`.
- **APEX signing/boot check.** APK Signature Scheme v2+v3 verify with the AOSP
  platform certificate (SHA-256
  `c8a2e9bccf597c2fb6dc66bee293fc13f2fc47ec77bc6b2b0d52c11f51192ab8`,
  `work/keys/aosp_platform.x509.pem`); `apex_pubkey` is 1 032 bytes, SHA-256
  `7728e30f50bfa5cea165f473175a08803f6a8346642b5aa10913e9d9e6defef6`, the
  AOSP `testkey_rsa4096` public key; AVB `SHA256_RSA4096` verifies with
  `testkey_rsa4096.pem`, `Prop: apex.key -> com.android.tethering`, salt
  `07ef9904…`, no FEC. No device-specific `/system/etc/security/apex` key was
  found; the bundled key matches the AOSP key expected by apexd. The container
  was already checked with `apksigner`, `zipalign` and `e2fsck -fn` during
  the China build (`docs/BUILD-CHINA.md` section 2.1).
- **`/bin/netbpfload` patches (measured in the extracted v2 APEX).** AOSP 17
  `NetBpfLoad.cpp` lines 1571-1586 would return 6 for `isAtLeast25Q2 &&
  kernel < 5.4`, 7 for 25Q4 `kernel < 5.10` and 7 for 26Q4 `kernel < 5.15`;
  the shipped AArch64 `.text` (`0x8000..0x12150`) has
  `0xc0a4: 09000014` (`b 0xc0c8`), `0xc0d8: 06000014` (`b 0xc0f0`) and
  `0xc100: 09000014` (`b 0xc124`). The 25Q2 error block at `0xc0a8` (string
  `Android 25Q2 requires kernel 5.4.` at rodata `0x2f3e`; log priority
  `mov w0,#6` at `0xc0b8`, then return `mov w0,#6` at `0xc0c0`) and the
  25Q4/26Q4 blocks at `0xc0dc`/`0xc104` (strings `Android 25Q4 requires
  kernel 5.10.` at `0x3e39`, `Android 26Q4 requires kernel 5.15.` at
  `0x33ba`; both reach log priority `mov w0,#6` at `0xc114` and return
  `mov w0,#7` at `0xc11c`) are skipped unconditionally and have **no branch
  target in `.text`**. The log strings remain, which caused the earlier false
  positive; the exit-6/7 paths are dead. Kernel
  `4.19.325-cip126-st10` also passes the `REQUIRE(4,19,236)` warning threshold,
  and the 32-bit kernel checks do not apply to arm64.
- **Other BPF locks already treated in the same v2 APEX.**
  `/lib64/libnetd_updatable.so` (103 648 bytes, SHA-256
  `2c120dac5936cbde7a45c58f0adb9a4e303b8f88742d4f68a7af6a60c76a30f2`) has
  `0x91c4: 34000014` (`b 0x9294`), which unconditionally skips the 25Q2
  kernel < 5.4 failure block starting at `0x91c8` (string at `0x1f94`).
  `/etc/bpf/mainline/netd.o` (510 600 bytes, SHA-256
  `d83e09561184e70d16708253d9e30beab1b89ce6dec1d5742782ed010a5aa038`) has
  `max_api = 65536` on the 4_19 stats programs (`0x2d80c=00 00 01 00`,
  `0x2de60=00 00 01 00`), so API 3700/25Q4 does not drop them; no active
  4.19 program references a 5.10-only map.
  `/javalib/service-connectivity.jar` (2 355 761 bytes, SHA-256
  `c56c1d6f7a1ed494e6a81e2fc83aa79e0d758721955a362f026aaf8a426fdfd7`,
  `classes.dex` 2 326 232 bytes) has
  `ConnectivityService$Dependencies.getLocalNetEventListener` compiled to
  `const/4 v0, 0; return-object v0` (null) and zero callers of
  `BpfEventPoller.nativeInitLoopbackEventConsumer()`; the ring-buffer
  consumers therefore cannot start on 4.19.
- **rc chain and success path.** APEX `/etc/netbpfload.35rc` (3 798 bytes)
  declares `service bpfloader /apex/com.android.tethering/bin/netbpfload`
  `disabled`, `oneshot`, `override`,
  `reboot_on_failure reboot,bpfloader-failed`. `/system/etc/init/netbpfload.rc`
  carries the accepted `# 2026 2 37 0 0 #` API header, runs it on
  `load-bpf-programs` (writing `kptr_restrict=1`), then waits for
  `bpf.progs_loaded=1` before `zygote-start` (`init.rc` 711/719) and restores
  `kptr_restrict=2`. With the gate dead, `NetBpfLoad` loads
  the 4.19-compatible objects, writes `/sys/fs/bpf/netd_shared/mainline_done`,
  execs `/system/bin/bpfloader`, and finishes with `bpf.progs_loaded=1`;
  `reboot_on_failure` is not triggered. On `ro.build.type=user` the platform
  loader's critical `bpfRingbufProg.bpf` is `skip_on_user:true`;
  `fuseMedia.bpf` is non-critical (`CONFIG_FUSE_BPF` unset); `dmabufIter` and
  `lock_contention` are skipped below Linux 6.1; the expected set is 16
  non-optional 4.19 `netd.o` programs (in/egress stats 4_19, xtbpf skfilter/
  allowlist/denylist, schedact ingress account, cgroupsock inet create,
  bind4/bind6, connect4/connect6, recvmsg4/recvmsg6, sendmsg4/sendmsg6),
  12 `offload.o` programs (8 required plus 4 `_opt` optional), 3 `clatd.o`
  programs, and `test.o`/`dscpPolicy.o` have no active 4.19 programs; the
  `@funcs.o` objects are not loaded because
  `isAtLeast26Q2 && kernel >= 6.6.118` is false on Linux 4.19.
- **Options compared.** (a) Patch the Tethering APEX binary/rc and re-sign with
  the AOSP public keys is the option already applied in v2: minimal change,
  verified APEX v2+v3/AVB signatures and AOSP `apex_pubkey`, and the patch is
  structurally proven above. (b) Rebuilding Tethering from AOSP 17 sources
  without the gate would need an AOSP build tree and disk well beyond the
  limit and would reproduce the same effect; not needed. (c) Patching the
  kernel or faking `uname` is higher risk and unnecessary; 4.19.325 passes
  every non-gate check and other consumers expect the real version. (d)
  Disabling the service/rc or apexd registry is unsafe: init would wait
  forever for `bpf.progs_loaded=1` before zygote, and netd/tethering need the
  programs; apexd would also reject an unsigned altered APEX.
- **Result.** No new image, zip, FLASH-INFO, release or GoFile upload is needed
  for this item. The earlier report of a deterministic pre-zygote reboot was
  wrong; the remaining risks are the runtime items in section 4.

### 9.2 BPF/cgroup, properties, APEX/vold

- AOSP 17 `bpfloader.rs`: `fuseMedia.bpf` non-critical; `dmabufIter`/
  `lock_contention` skipped (< 6.1); only critical `bpfRingbufProg.bpf` is
  `skip_on_user:true` with `ro.build.type=user`. No new boot block proved.
  `CONFIG_FUSE_BPF` unset (`fs/fuse/Kconfig:55`, `kconfig-c.txt:6012`):
  FUSE-BPF passthrough/dma-buf iterator absent, **degrading**. Kernel has
  `BPF_SYSCALL`, JIT, `BPF_LSM`, `CGROUP_BPF`, `NET_CLS/ACT_BPF`, `BPF_EVENTS`,
  `PSI`, `SCHED_TUNE`, `CGROUP_FREEZER/CPUACCT` (`btf.c` built;
  `DEBUG_INFO_BTF` unset); `cgroups.json` controllers exist. Missing
  `UCLAMP_TASK` makes `init.rc` 255-256 writes fail (**non-fatal,
  degrading**). Missing `CGROUP_PIDS/DEVICE/PERF`, `USER_NS`, `FANOTIFY`,
  `FHANDLE`, `CHECKPOINT_RESTORE`, `KPROBES`, `MODULE_SIG`, `DM_VERITY_AVB`,
  YAMA/LOADPIN/SAFESETID/LOCKDOWN have no static boot caller: **no boot
  effect**, hardening gap. Vendor `hyper_bpfloader` (`reboot_on_failure`)
  with stock 4.19 objects (`filterPowerSupplyEvents.o`, `miui/*.o`) is
  untested: **open secondary risk**.
- Props: `ro.build.type=user`, `ro.zygote=zygote64_32`,
  `ro.apex.updatable=true`, `apexd.config.compressed_apex=true`,
  `ro.boot.dynamic_partitions=true`, `ro.build.ab_update=false`,
  `ro.boot.hardware=exynos990`, `androidboot.boot_devices=13100000.ufs`
  (DTB/ueventd match). No `ro.virtual_ab.enabled`: non-A/B, `snapuserd`
  disabled/unused, `dm-user` without consumer. `apexd`, 36 APEX and NEEDED
  libs exist; `vold`/`keystore2` libs `libcryptfs_hw.so`/`libmisight.so` are
  in system_ext `/lib64` (`/tmp/exv2` is Xiaomi 17 system_ext). Global
  `ro.product.cpu.abilist*` not in system/vendor prop; product/system_ext
  prop extraction failed (host erofs-utils 1.8.5), but `init.boringssl.*`
  rules are conditional: **no new blocker**.

### 9.3 Triage tool, tests and real OriginOS v9 excerpt

`tools/device/triage-boot.py` (read-only, `--json`) + `test-triage-boot.py`:
14 synthetic tests pass (causes 1-9, NetBpfLoad, boot_completed, ext4->erofs,
missing logs, TWRP exclusion). No raw HyperOS S20 logs exist in repos/handoff.
Real `originos7-s20` excerpt (`docs/FLASH-PLAN.md` §7, commit `b409d0f`, 5
lines, not HyperOS) passed verbatim gives cause **#2 First-stage mount/root
switch, high certainty** (erofs `/system` mounted, root move `/dev` ENOENT,
init panic); cmdline/slot/other partitions absent from excerpt. No phone test.

## 10. Static review piece 5 — remaining first-boot stages (17 December 2026)

No phone, no flash, no zip/release change. Sources: China v2 `super.img`,
ramdisk and vendor fstab, system/system_ext/product/mi_ext/vendor/odm trees,
kernel config/source, SELinux CIL and precompiled policy, VINTF manifests and
`hyper_bpfloader` binary/rc. Disk use stayed below 200 MB (targeted reads and
sparse slices; no full partition extraction).

### 10.1 Matrix by stage

| Stage | What the zip proves statically | Verdict | Still open |
|---|---|---|---|
| 1. First-stage mount | `super.img` is raw linear (not sparse), liblp 10.0, 2 metadata slots, block 4096, alignment 1 MiB, bdev 9 437 184 000, first logical sector 2048; six read-only partitions with one linear extent each: `system` 970 981 376 @2048, `system_ext` 804 257 792 @1 898 496, `product` 5 522 849 792 @3 469 312, `mi_ext` 458 227 712 @14 256 128, `vendor` 250 609 664 @15 151 104, `odm` 1 048 576 @15 640 576; total 9 370 075 136. Ramdisk fstab has the same six unsuffixed names in nine `wait,logical,first_stage_mount` rows (`system`/`system_ext`/`product` ext4+erofs, `vendor`/`odm`/`mi_ext` erofs only, `mi_ext` `nofail`). All six EROFS images have `feature_compat=0x7`, `feature_incompat=0x0`, 4 KiB blocks; kernel 4.19 rejects only unknown `feature_incompat` and has EROFS/LZ4 built in. No `my_*` partition exists; `mi_ext` is the only extra partition and init has `init.miui.mi_ext.rc`. | **Proven statically** | Runtime dm-linear creation/mount; `mi_ext` labels at `/mnt/vendor/mi_ext`; actual `/proc/cmdline` |
| 2. Second-stage init/SELinux | Vendor `precompiled_sepolicy` is v30, hashes match plat/system_ext/product, `plat_sepolicy_vers.txt=202604`; critical domains/services exist (`zygote`, `servicemanager`, `vold`, `netd`, `bpfloader`, `tethering_service`, `network_stack`, `keystore`, `hwservicemanager`, `vndservicemanager`, `surfaceflinger`, `audioserver`, `installd`, `logd`, `healthd`, keymaster/gatekeeper/health/power/graphics/audio/wifi/bluetooth/nfc/radio/sensors/usb/vibrator/light/memtrack/drm/cas/secure_element/oemlock/rebootescrow/authsecret/thermal/uwb/threadnetwork HAL domains). `bpfloader` is `coredomain`; `allow coredomain system_file` covers `/system/etc/bpf` and `/system_ext/etc/bpf` (both default `system_file`), and `allow domain vendor_configs_file` covers `/vendor/etc/bpf` (default `vendor_configs_file`), so no missing BPF read rule is proven. `init` transitions to `bpfloader`; `hyper_bpfloader_socket`, `fs_bpf_miui` and `bpf_progs_loaded_prop` rules exist. No `my_*` contexts are needed; `mi_ext` contexts are `/mi_ext/...` (`system_file`, `su_exec`, `remount_exec`, `system_lib_file`, `vendor_configs_file`). | **Mostly proven statically; ordering risk closed (section 11)** | Ordering closed in section 11: `init.rc` is parsed before `/vendor/etc/init/init.exynos990.rc`; `class_start early_hal` therefore runs before vendor `mount_all --late`, but `keystore2` does not touch `/data` at startup (DB lazy; first DB use is `earlyBootEnded` after `mkdir /data/misc/keystore` in `post-fs-data`). `mi_ext` has no explicit `/mnt/vendor/mi_ext` path context. Runtime AVC/policy load untested. |
| 3. `/data` encryption | Ramdisk and vendor fstab agree: `/metadata` ext4 `wait,first_stage_mount,formattable,check`; `/data` f2fs `latemount,wait,check,formattable,quota,reservedsize=128M,fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized,metadata_encryption=aes-256-xts,keydirectory=/metadata/vold/metadata_encryption,checkpoint=fs,length=-20480`. Kernel has `DM_DEFAULT_KEY`, `BLK_INLINE_ENCRYPTION`, FBE/FMP, `TEEGRIS_VERSION=4`, `TZDEV`/`TZIRS`; vendor has keymaster 4.0 default+strongbox, gatekeeper TEEGRIS, `tzdaemon`, `tzts_daemon`, `libteecl.so`, `libskeymaster4device.so`, TEE TA files; system has `vold`, `keystore2`, `gatekeeperd`, `fsck.f2fs`, `make_f2fs`, `mke2fs`, `e2fsdroid`, `e2fsck`, `blkid`. `vold` strings confirm `metadata_encryption`, `/metadata/vold/metadata_encryption`, `dm-default-key`, `checkpoint`, `f2fs`, `keystore2`. | **Components present; first-boot path statically coherent** | First boot without key: wiped/empty `/data` -> `shouldFormat=true`; empty f2fs -> raw mount + `encrypt_inplace`; v2 options -> `dm-default-key` mapper `userdata`; runtime keymaster/TEEGRIS/keystore2/dm-default-key/fsck untested. `vendor.TEEGRIS.loaded` has no explicit property context (only `vendor.secureos.`, `vendor.tzdaemon`, `vendor.tzts_daemon`); `keystore2` ordering closed in section 11; runtime only. |
| 4. ABI/VNDK/APEX/HAL | `system_ext` has `com.android.vndk.v34.apex` (payload 42 168 320 B), `com.android.art.compatible.apex`, `com.android.compos.apex`; system has 37 `.apex`/`.capex` including `com.android.tethering.apex`; product has `com.google.android.gmssystem.prodvic.apex`. Props: `ro.llndk.api_level=202604`, `ro.board.api_level=202604`, `ro.board.api_frozen=true`, `ro.vendor.build.version.sdk=37`, `ro.build.version.sdk=37`, `ro.zygote=zygote64_32`, `ro.treble.enabled=true`, `ro.apex.updatable=true`; `linkerconfig` and `system/etc/linker.config.pb` exist. Vendor keymaster NEEDED libs (`libbase`, `libcutils`, `libhardware`, `libhidlbase`, `liblog`, `libutils`, `libc++`, `libc`, `libm`, `libdl`, `libcrypto-v33`) exist. Vendor VINTF manifest/fragments declare audio, bluetooth, graphics allocator/composer/mapper, keymaster, soundtrigger, fingerprint, camera, cas, drm clearkey/widevine, gatekeeper, gnss, health, neuralnetworks, nfc, power, secure_element, sensors, thermal, usb, usb gadget, vibrator, wifi, wifi hostapd/supplicant, bluetooth audio, composer3, memtrack, media.c2, lineage health/powershare, perf2, radio, eden, tetheroffload, displayfeature, uniperf. | **Mostly present; no boot-critical HAL gap proven** | `ro.vndk.version` is absent from system/vendor/system_ext/odm build.prop (only `plat_property_contexts` entry); VNDK v34 APEX present but linker selection untested. HAL absent from vendor manifest: `android.hardware.light`, `uwb`, `threadnetwork`, `rebootescrow`, `authsecret`, `oemlock`, `identity`, `ir`, `tv`, `automotive`; `light` is the only one to watch for framework startup, others are not boot-critical. Runtime linker/VINTF/service startup untested. |
| 5. Vendor `hyper_bpfloader` | `/system_ext/bin/hyper_bpfloader` (ELF aarch64 PIE stripped, SHA `84c618df…`) runs on `load-bpf-programs` as `u:r:bpfloader:s0`, `oneshot`, `reboot_on_failure reboot,hyper-bpfloader-failed`; `dynbpfloader --monitor-mode` is disabled on user build. It loads `/vendor/etc/bpf/filterPowerSupplyEvents.o` (`critical="healthd"`, `bpfloader_min_ver=41`, `bpfloader_max_ver=65536`, `btf_min_bpfloader_ver=42`, `.BTF`), `/vendor/etc/bpf/cameraBpfGpl.o` (absent), `/system/etc/bpf/miui/*.o` (10 present), `/system_ext/etc/bpf/miui/MiuiMmStat.o` and `MiuiMmTrace.o` (present), and references `/system/etc/bpf/*.o` (most absent), `/apex/com.android.tethering/etc/bpf/...`, `/system/etc/source_apex_version`, `/sys/fs/bpf/`, `/sys/kernel/btf/vmlinux`, `/sys/kernel/debug/tracing`, `/data/miuilog/stability/miuibpfframework/error.log`. Kernel has `BPF_SYSCALL`, JIT, `BPF_LSM`, `CGROUP_BPF`, `NET_CLS/ACT_BPF`, `BPF_EVENTS`, `UPROBE_EVENTS`, `FTRACE`, `PERF_EVENTS`, `BPF_PRELOAD`; `CONFIG_KPROBES` and `CONFIG_DEBUG_INFO_BTF` are not set. | **Secondary risk; no proven hard blocker** | `MiuiMmStat.o`/`MiuiMmTrace.o` have `kprobe/*`/`tracepoint/*` sections and no `progs`/`critical`; on 4.19 without KPROBES the kprobe parts likely fail as optional, but runtime behavior is untested. `filterPowerSupplyEvents.o` is critical and present; `cameraBpfGpl.o` is absent. If a non-optional program fails, `reboot_on_failure` reboots. No runtime load/attach proof. |

### 10.2 First-stage mount details

- **Super type and table:** China v2 `super.img` is 9 370 075 136 bytes, raw
  linear (no Android sparse header), liblp 10.0, header 128 bytes, metadata
  max 65 536, 2 slots, logical block 4096, alignment 1 048 576, block device
  `super` 9 437 184 000 bytes, first logical sector 2048, group `main` max
  9 370 075 136 bytes. Six partitions, attributes `0x1` (`READONLY` only),
  one linear extent each; total 9 370 075 136 bytes, about 63 MiB free.
- **OriginOS comparison:** OriginOS v9 `super` is also raw, liblp 10.0,
  header 128, metadata max 65 536, 2 slots, block 4096, alignment 1 MiB,
  bdev 9 437 184 000, first logical sector 2048, group `main` max
  9 435 086 848; six partitions: `system` 6 887 047 168 @2048, `system_ext`
  352 321 536 @13 453 312, `product` 589 299 712 @14 141 440, `vendor`
  1 072 693 248 @15 292 416, `odm` 1 048 576 @17 387 520, `vendor_dlkm`
  1 048 576 @17 389 568; total 8 899 297 280, about 52 MiB free. China has
  `mi_ext` and no `vendor_dlkm`; OriginOS has `vendor_dlkm` and no `mi_ext`;
  sizes/offsets differ; both use the same dm-linear/unsuffixed mechanism.
- **Extent hashes:** `system` extent SHA-256 `522ba33b…ff2a7` equals the
  rebuilt China `system-c.img`; `system_ext` `40fc05a8…daab0`; `vendor`
  `9348b564…e65cc`; `odm` `77b0c79d…90e91`; `product` `5d700cb1…61f82`;
  `mi_ext` `4723c45f…f4ab`. The `/tmp/part-*` files used for targeted reads
  were sparse slices with only 8 MiB allocated, not full images.
- **EROFS:** all six partitions have magic `0xe0f5e1e2`, `blkszbits=12`,
  `feature_compat=0x7` (`SB_CHKSUM|MTIME|XATTR_FILTER`), `feature_incompat=0x0`,
  `meta_blkaddr=0`, `xattr_blkaddr=0`. Kernel 4.19 `erofs_fs.h` defines only
  `EROFS_FEATURE_COMPAT_SB_CHKSUM=0x1` and ignores other compat bits;
  `check_layout_compatibility` rejects only `feature_incompat &
  ~EROFS_ALL_FEATURE_INCOMPAT`, so `0x0` passes. Kernel has `EROFS_FS=y`,
  XATTR/ACL/SECURITY/ZIP, `LZ4_DECOMPRESS=y`, legacy layouts 0/1/2.
- **Fstab and init:** ramdisk `/system/etc/fstab.exynos990` has six logical
  partitions in nine rows, all `wait,logical,first_stage_mount`; vendor
  `/vendor/etc/fstab.exynos990` has four first-stage rows (`system`,
  `system_ext`, `vendor`, `product`) and no `odm`/`mi_ext` rows because those
  are already mounted by first stage. `ro.hardware=exynos990` comes from DTB
  bootargs; vendor init runs `mount_all /vendor/etc/fstab.${ro.hardware}
  --early` on `fs` and `--late` on `late-fs`. `init.rc` imports
  `/vendor/etc/init/hw/init.${ro.hardware}.rc` (absent) and scans
  `/vendor/etc/init`; `init.exynos990.rc` is in `/vendor/etc/init/`.
- **`system_ext`/`product`/`mi_ext`:** `system_ext` has many Xiaomi rc files
  (`hyper_bpfloader.rc`, `hwservicemanager.rc`, `init.miui.ext.rc`,
  `init.hyos_spawner.rc`, `init.miui.cust.rc`, ...); `init.miui.ext.rc`
  imports `init.hyos_spawner.rc`, starts `system_perf_init` on
  `load-bpf-programs`, starts `mqsasd` on `post-fs`, and only adds
  `/mnt/vendor/mi_ext/root/xbin` to the overlay when `ro.debuggable=1` (user
  build). `product` has `init.hyperos4_defaults.rc`, `init.miui.atomic.rc`,
  `init.miui.opconfig.rc`, `init.mtmr.rc`, `init.qti.display.rc`,
  `vendor.qti.qvirt-service*.rc`; its `product_sepolicy_and_mapping.sha256`
  matches the precompiled policy. `mi_ext` has `init.miui.mi_ext.rc` (overlay
  `product/usr` and `product/etc/precust_theme` from `/mnt/vendor/mi_ext`),
  `build.prop` with `ro.mi.os.version.incremental=for x1s by tt:@flobrg59`,
  `ro.product.mod_device=pudding`, `ro.miui.build.region=cn`; no `my_*`
  partition exists in `super` or fstab.

### 10.3 Second-stage init and SELinux details

- **Policy:** vendor `precompiled_sepolicy` is 1 220 851 bytes, SHA-256
  `77ff4cd4f61bac35f806cc1c81986a199f8d98456632945a93eb814059f50e74`, binary
  version 30, `plat_sepolicy_vers.txt=202604`; plat/system_ext/product hashes
  match. Critical domains/services are present in CIL/precompiled policy:
  `zygote`, `servicemanager`, `vold`, `netd`, `bpfloader`, `network_stack`,
  `tethering_service`, `keystore`, `hwservicemanager`, `vndservicemanager`,
  `surfaceflinger`, `audioserver`, `installd`, `logd`, `healthd`, and the
  keymaster/gatekeeper/health/power/graphics/audio/wifi/bluetooth/nfc/radio/
  sensors/usb/vibrator/light/memtrack/drm/cas/secure_element/oemlock/
  rebootescrow/authsecret/thermal/uwb/threadnetwork HAL domains.
- **`bpfloader` rules:** `bpfloader` is in `coredomain`; `allow coredomain
  system_file (file (read getattr map execute open))` covers `/system/etc/bpf`
  and `/system_ext/etc/bpf` (both default `system_file`), and `allow domain
  vendor_configs_file (file (read getattr map open))` covers `/vendor/etc/bpf`
  (default `vendor_configs_file`). `bpfloader` has `bpfloader_exec` and
  `bpfloader_platform_exec` execute/read rules, `init` transition, `fs_bpf_miui`,
  `hyper_bpfloader_socket` and `bpf_progs_loaded_prop` rules. No missing BPF
  read rule is proven.
- **Ordering (checked and closed in section 11):** AOSP `LoadBootScripts`
  parses `/system/etc/init/hw/init.rc` first, then `/system/etc/init`,
  `/system_ext/etc/init`, `/vendor/etc/init`, `/odm/etc/init`,
  `/product/etc/init`. `init.rc` `on late-fs` has `class_start early_hal`;
  vendor `init.exynos990.rc` is in `/vendor/etc/init/` (not
  `/vendor/etc/init/hw/`), so its `on late-fs` `wait_for_prop
  hwservicemanager.ready true; mount_all /vendor/etc/fstab.${ro.hardware}
  --late` is added after `init.rc`'s action. `keystore2` is `class early_hal`,
  takes `/data/misc/keystore` as argument, and is `critical window=0`;
  `/data` is `latemount` and `/data/misc/keystore` is created in
  `post-fs-data`. The command order is therefore deterministic, but section 11
  proves with the real v2 binary and AOSP 17 source that `keystore2` does not
  access `/data` at startup; this is not a harmful race.
- **`mi_ext` contexts:** `system_ext_file_contexts` has `/mi_ext(/.*)?
  system_file`, `/mi_ext/root/xbin/su su_exec`, `/mi_ext/root/bin/remount
  remount_exec`, `/mi_ext/product/lib(64)? system_lib_file`,
  `/mi_ext/vendor/etc/cust_features vendor_configs_file`; there is no explicit
  `/mnt/vendor/mi_ext` entry. `mi_ext` is mounted at `/mnt/vendor/mi_ext`
  (`nofail`); `plat_file_contexts` has `/mnt/vendor(/.*)? mnt_vendor_file`;
  `restorecon_recursive /mnt` does not cross filesystems. The partition root
  xattr is non-empty, but runtime labels/AVC for `/mnt/vendor/mi_ext` remain
  unproven.

### 10.4 `/data` encryption details

- **Fstab:** `/metadata` ext4 `wait,first_stage_mount,formattable,check`;
  `/data` f2fs `latemount,wait,check,formattable,quota,reservedsize=128M,
  fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized,
  metadata_encryption=aes-256-xts,
  keydirectory=/metadata/vold/metadata_encryption,checkpoint=fs,length=-20480`.
- **Keymaster/TEEGRIS/keystore2:** vendor has
  `android.hardware.keymaster@4.0-service.samsung`,
  `@4.0_strongbox-service`, `gatekeeper-service.teegris`, `tzdaemon`,
  `tzts_daemon`, `libteecl.so`, `libskeymaster4device.so`, TEE TA files
  (`...4b45594d5354` KEYMST, `...474154454b45` GATEKEY, ...), and rc files
  `teegris_v4.rc`, keymaster/gatekeeper rc; VINTF declares keymaster 4.0
  default+strongbox and gatekeeper AIDL. `teegris_v4.rc` on `post-fs` creates
  `/mnt/vendor/efs/tee` and `/dev/socket/iwt`, starts `tz_service`, waits
  `vendor.tzdaemon Ready`, sets `vendor.TEEGRIS.loaded true`, writes
  `/proc/iccc_ready 1`, starts `tzts_service`, waits `vendor.tzts_daemon Ready`.
  System has `vold`, `keystore2`, `gatekeeperd`, `fsck.f2fs`, `make_f2fs`,
  `resize.f2fs`, `sload_f2fs`, `mke2fs`, `e2fsdroid`, `e2fsck`, `blkid`;
  `vold` strings confirm `metadata_encryption`,
  `/metadata/vold/metadata_encryption`, `dm-default-key`, `checkpoint`,
  `f2fs`, `keystore2`, `fsck.f2fs`, `make_f2fs`. Vendor props:
  `ro.crypto.volume.metadata.method=dm-default-key`,
  `ro.crypto.volume.options=aes-256-xts:aes-256-cts:v2`,
  `ro.crypto.dm_default_key.options_format.version=2`,
  `ro.crypto.metadata_init_delete_all_keys.enabled=true`.
- **First boot without key:** wiped/empty `/data` -> `encryptFstab
  shouldFormat=true`; empty f2fs -> raw mount + `encrypt_inplace`; v2 options
  -> raw `aes-xts-plain64` key in `/metadata/vold/metadata_encryption/key`,
  `dm-default-key` mapper `userdata`, `ro.crypto.metadata.enabled=true`.
  Vendor `build.prop` line 63 also sets
  `ro.crypto.metadata_init_delete_all_keys.enabled=true`. `metadata_encryption=
  aes-256-xts` selects `KeyType::kRaw` (MetadataCrypt.cpp 65/229-253;
  KeyUtil.cpp 114-122), so metadata-key generation uses `ReadRandomBytes`, not
  keystore2. On first boot `read_key` is called with `first_key=true`
  (`MetadataCrypt.cpp:358`); `MkdirsSync(dir)` creates only parent
  directories (`Utils.cpp:1432-1456`), so the missing `/key` makes
  `!pathExists(dir)` true; vendor `build.prop:63` sets
  `ro.crypto.metadata_init_delete_all_keys.enabled=true`, then vold calls
  `Keystore::deleteAllKeys()` (`MetadataCrypt.cpp:130-138`), which waits
  for keystore2's `android.security.maintenance` service
  (`Keystore.cpp:239-250`) and uses KeyMint only
  (`maintenance.rs:382-389`, no DB). `class_start early_hal` before
  `mount_all --late` is therefore required on first boot: `mount_all` waits
  synchronously for vdc (`fs_mgr_main.cpp:1105-1122,1688-1692`), and
  reversing the order would deadlock vold/init before `class_start`.
  `vendor.TEEGRIS.loaded` has no explicit property context (only
  `vendor.secureos.`, `vendor.tzdaemon`, `vendor.tzts_daemon`); runtime
  keymaster/TEEGRIS/keystore2/dm-default-key/fsck and actual `/metadata` state
  remain untested.

### 10.5 ABI/VNDK/APEX/HAL details

- **APEX/VNDK:** `system_ext` has `com.android.vndk.v34.apex` (payload
  42 168 320 B), `com.android.art.compatible.apex`, `com.android.compos.apex`;
  system has 37 `.apex`/`.capex` including `com.android.tethering.apex`;
  product has `com.google.android.gmssystem.prodvic.apex`. Props:
  `ro.llndk.api_level=202604`, `ro.board.api_level=202604`,
  `ro.board.api_frozen=true`, `ro.vendor.build.version.sdk=37`,
  `ro.build.version.sdk=37`, `ro.zygote=zygote64_32`,
  `ro.treble.enabled=true`, `ro.apex.updatable=true`. `linkerconfig` and
  `system/etc/linker.config.pb` exist. **No `ro.vndk.version`** was found in
  system/vendor/system_ext/odm build.prop; only `plat_property_contexts` has
  `ro.vndk.version u:object_r:vndk_prop:s0 exact string`. Vendor keymaster
  NEEDED libs (`libbase.so`, `libcutils.so`, `libhardware.so`, `libhidlbase.so`,
  `liblog.so`, `libutils.so`, `libc++.so`, `libc.so`, `libm.so`, `libdl.so`,
  `libcrypto-v33.so`) exist.
- **VINTF/HAL:** vendor manifest/fragments declare audio, bluetooth, graphics
  allocator/composer/mapper, keymaster, soundtrigger, fingerprint, camera, cas,
  drm clearkey/widevine, gatekeeper, gnss, health, neuralnetworks, nfc, power,
  secure_element, sensors, thermal, usb, usb gadget, vibrator, wifi, wifi
  hostapd/supplicant, bluetooth audio, composer3, memtrack, media.c2, lineage
  health/powershare, perf2, radio, eden, tetheroffload, displayfeature,
  uniperf. `android.hardware.graphics` is present through its allocator/
  composer/mapper sub-HALs. HAL absent from the vendor manifest:
  `android.hardware.light`, `uwb`, `threadnetwork`, `rebootescrow`,
  `authsecret`, `oemlock`, `identity`, `ir`, `tv`, `automotive`; `light` is the
  only one to watch for framework startup, the others are not boot-critical.
  Runtime linker/VINTF/service startup remains untested.

### 10.6 Vendor `hyper_bpfloader` details

- **Service:** `/system_ext/bin/hyper_bpfloader` (ELF aarch64 PIE stripped,
  SHA-256 `84c618df…`) runs on `load-bpf-programs` as `u:r:bpfloader:s0`,
  `oneshot`, capabilities CHOWN/SYS_ADMIN/NET_ADMIN, groups root graphics
  network_stack net_admin net_bw_acct net_bw_stats net_raw system, rlimit
  memlock 1 GiB, `reboot_on_failure reboot,hyper-bpfloader-failed`;
  `dynbpfloader --monitor-mode` is disabled on user build.
- **Objects:** `/vendor/etc/bpf/filterPowerSupplyEvents.o` (`critical="healthd"`,
  `bpfloader_min_ver=41`, `bpfloader_max_ver=65536`, `btf_min_bpfloader_ver=42`,
  `btf_user_min_bpfloader_ver=0xffffffff`, `.BTF`, `progs` 92 B);
  `/vendor/etc/bpf/cameraBpfGpl.o` (absent); `/system/etc/bpf/miui/*.o` (10
  present: `HyperWifiWmm`, `MiuiBpfDefineset`, `MiuiBpfDmabuf`,
  `MiuiBpfGplDefineset`, `MiuiBpfGpuMem`, `MiuiBpfTimeInState`,
  `MiuiDamonAggr`, `MiuiMmPerf`, `pic_watch`, `tclimiter`);
  `/system_ext/etc/bpf/miui/MiuiMmStat.o` and `MiuiMmTrace.o` (present);
  `/system/etc/bpf/*.o` referenced but mostly absent; `/apex/com.android.tethering/etc/bpf/...`;
  `/system/etc/source_apex_version`; `/sys/fs/bpf/`; `/sys/kernel/btf/vmlinux`;
  `/sys/kernel/debug/tracing`; `/data/miuilog/stability/miuibpfframework/error.log`.
- **Kernel:** `CONFIG_BPF=y`, `BPF_SYSCALL=y`, `BPF_JIT=y`,
  `BPF_JIT_ALWAYS_ON=y`, `BPF_JIT_DEFAULT_ON=y`, `BPF_LSM=y`, `CGROUP_BPF=y`,
  `NET_CLS_BPF=y`, `NET_ACT_BPF=y`, `BPF_EVENTS=y`, `UPROBE_EVENTS=y`,
  `FTRACE=y`, `PERF_EVENTS=y`, `BPF_PRELOAD=y`; **`CONFIG_KPROBES` is not
  set**, **`CONFIG_DEBUG_INFO_BTF` is not set**, `BPF_UNPRIV_DEFAULT_OFF` not
  set. `MiuiMmStat.o`/`MiuiMmTrace.o` are libbpf objects with `.maps`, `.BTF`,
  `kprobe/...` and `tracepoint/...` sections, no `progs`/`bpfloader_min_ver`/
  `critical`; on 4.19 without KPROBES the kprobe parts likely fail as optional,
  but runtime behavior is untested. `filterPowerSupplyEvents.o` is critical and
  present; `cameraBpfGpl.o` is absent. If a non-optional program fails,
  `reboot_on_failure` reboots. No runtime load/attach proof.

### 10.7 Conclusion of piece 5

No additional **proven** hard blocker was found in the five remaining stages.
The first-stage table/fstab/EROFS path is statically coherent; SELinux policy
v30 contains the critical domains/services and the BPF read rules are present
through `coredomain`/`system_file` and `domain`/`vendor_configs_file`; the
`/data` encryption components are present; VNDK v34 APEX and the critical HALs
are present; vendor `hyper_bpfloader` is a secondary risk. The former top
risk, the `keystore2` (`early_hal`) ordering against vendor `mount_all --late`,
is **closed/refuted** in section 11; the `mi_ext` path labels, absent
`ro.vndk.version`, absent `light` HAL, vendor runtime service startup and
`hyper_bpfloader` kprobe/BTF behavior remain open. The complete-boot estimate
stays **about 25-35 %** (conservative) after the read-only vbmeta check passes;
the vbmeta check remains the first gate (`docs/VBMETA-CHECK.md`). No zip,
release, image or GoFile file was changed.

## 11. Risk 1 closed: `keystore2` / `early_hal` timing (17 December 2026)

No phone, no flash, no image/zip/release change. Sources are the real files
extracted from the published China v2 zip (`system-c.img` SHA-256
`522ba33b…ff2a7`, `vendor-c.img` `9348b564…e65cc`; zip SHA
`6b6e457a…2f5e14`) and AOSP `android17-release` sources (`init`, `keystore2`,
`vold`). Temporary extracts were deleted; disk stayed far below 200 MB.

**Answer:** the command order is **certain**, but the harmful race is
**impossible/refuted**. `init` starts `keystore2` before `mount_all --late`
mounts `/data` and before `post-fs-data` creates `/data/misc/keystore`; this
is deterministic and required by the first-boot vold path (section 11.2).
The real Android 17 `keystore2` binary does
not `chdir` into, open or query its database at startup. It only stores the
database path and registers its Binder services; the database is opened
lazily on the first `DB.with(...)`, which is the `earlyBootEnded` call made
in `post-fs-data` **after** the directory exists. No caller opens the database
before that. This is not a boot blocker.

### 11.1 Real v2 files and command order

- **Target files (v2 hashes):** `/system/etc/init/hw/init.rc`
  `4a55170c…b4928f`; `/system/etc/init/keystore2.rc` `8e8688dd…5ce465`;
  `/system/bin/keystore2` `a8ef12ee…02e65`; `/vendor/etc/init/
  init.exynos990.rc` `2f8931f5…a7ff77`; `/vendor/etc/fstab.exynos990`
  `369d8a6b…64398c`. `ro.hardware=exynos990` (DTB bootargs).
- **Parse order:** `init.rc` line 10 imports
  `/vendor/etc/init/hw/init.${ro.hardware}.rc`; `/vendor/etc/init/hw/` does
  **not** exist in the vendor image, and `/init.exynos990.rc` does not exist
  either (`init.rc` line 9). `init.exynos990.rc` is found only in
  `/vendor/etc/init/`. AOSP `LoadBootScripts` (`init.cpp:347-371`) parses
  `/system/etc/init/hw/init.rc` first, then `/system/etc/init`,
  `/system_ext/etc/init`, `/vendor/etc/init`, `/odm/etc/init`,
  `/product/etc/init`; `ParseConfigDir` (`parser.cpp:159-184`) sorts each
  directory. Action objects are appended in parse order, and
  `ActionManager::ExecuteOneCommand` (`action_manager.cpp:72-138`) runs
  matching actions in that order for a trigger.
- **Services:** `keystore2.rc:9-17` defines
  `service keystore2 /system/bin/keystore2 /data/misc/keystore` with
  `class early_hal` (line 10) and `critical window=0` (line 17). Vendor
  keymaster default and strongbox (`android.hardware.keymaster@4.0-service.
  samsung.rc:1-4`, `..._strongbox-service.rc:1-4`) are also `class early_hal`.
  `hwservicemanager` is started in `on init` at `init.rc:623`.
- **The exact `late-fs` order:**
  1. `init.rc:875-886` `on late-fs` ... `class_start early_hal` (line 886).
     The action is parsed before the vendor file.
  2. `init.exynos990.rc:1521-1523` `on late-fs`:
     `wait_for_prop hwservicemanager.ready true` (line 1522), then
     `mount_all /vendor/etc/fstab.${ro.hardware} --late` (line 1523).
  3. `wait_for_prop` (`builtins.cpp:1102-1115`, `init.cpp:171-188, 1304`)
     does not reorder actions: if the property already equals `true`, it
     continues immediately; otherwise it pauses the init main loop before
     `mount_all`, while `hwservicemanager` was already started at `on init`.
  4. `fstab.exynos990:18` marks `/data` `latemount` with
     `metadata_encryption=aes-256-xts`. `fs_mgr_main.cpp:1499-1503` makes
     `--early` (`init.exynos990.rc:1526`, on `fs`) skip `late_mount` and
     `--late` mount only `late_mount`. Thus `/data` is mounted in step 2,
     **after** `class_start early_hal`.
  5. `init.rc:676-708` triggers `late-fs` (704) before `post-fs-data` (708).
     The `on post-fs-data` action (`init.rc:940`) creates `/data/misc` (984)
     and `/data/misc/keystore 0700 keystore keystore` (985), runs `restorecon`
     (987), sets `keystore.boot_level 30` (993), then runs
     `exec - system system -- /system/bin/vdc keymaster earlyBootEnded` (999).
     The comment at lines 995-998 explicitly says this is "Now that /data is
     mounted and we have created /data/misc/keystore ... access its database
     for the first time".

  **Result:** the literal order is certain: `keystore2` is forked before
  `/data` is mounted and before `/data/misc/keystore` exists.

### 11.2 Why this order cannot make `keystore2` fail on `/data`

- **Real binary:** `/system/bin/keystore2` in the v2 system image has SHA-256
  `a8ef12eefe345565b1683f556650d9d3f801620d12fe3d5b8ffb2c62f5e02e65`; it
  imports no `chdir`, `fchdir` or `chroot` symbol. Its strings include the
  lazy-DB panic path (`Has /data been mounted correctly?`, `Failed to open
  database for Keystore, cannot continue:`, `Touching Keystore 2.0 database
  for this first time since boot.`), matching the A17 source below. The
  `keystore2.rc` lines 2-4 comment saying it changes working directory is
  stale.
- **Startup path (A17 `keystore2_main.rs:60-161`):** no `chdir`; lines 88-92
  only store the argv path in `DB_PATH` and call `IdRotationState::new`.
  Lines 76-82 run only the crash-count property update and
  `Maintenance::check_send_module_info` (which spawns a thread waiting for
  `apexd.status`, no DB). Lines 101-103 start the boot-completed watcher,
  entropy feeder and shared-secret negotiation (no DB). Lines 112-117 build
  and register `android.system.keystore2.IKeystoreService/default` after
  `KeystoreService::new_native_binder`; lines 135-137 build
  `LegacyKeystore::new_native_binder`; lines 139-161 register maintenance,
  metrics and legacy services and log `Successfully registered Keystore 2.0
  service.`.
- **KeyMint wait is before registration, not a `/data` access:**
  `KeystoreService::new_native_binder` (`service.rs`) constructs
  `KeystoreSecurityLevel` for TEE/StrongBox, connecting to KeyMint through
  `globals::connect_keymint` with `retry_get_interface`
  (`utils.rs:715-740`, exponential backoff), then sets
  `LEGACY_IMPORTER.set_init(...)` lazily (`service.rs:94-96`); the closure
  that calls `create_thread_local_db()` is not run at startup.
- **Database is lazy:** `globals.rs:60-99` defines
  `DB: RefCell<KeystoreDB> = RefCell::new(create_thread_local_db())` as a
  `thread_local!`, so `create_thread_local_db()` runs only at the first
  access to `DB` on a thread. `create_thread_local_db()` (`globals.rs:68-91`)
  opens `KeystoreDB::new(&db_path, ...)`, logs `Has /data been mounted
  correctly?` and panics on failure, and logs `Touching Keystore 2.0 database
  for this first time since boot.` on the first open. `IdRotationState::new`
  (`id_rotation.rs:46-50`) only records the timestamp path; its comment
  lines 34-35 says "The data partition is usually not available when Keystore
  2.0 starts up."; `LegacyBlobLoader::new` (`legacy_blob.rs:293-295`) only
  stores the path, and `LegacyKeystore::new_native_binder`
  (`legacykeystore/lib.rs:290-303`) + `init_shelf` (414-421) only queue that
  state; `LegacyKeystore` opens its own DB only in `get`/`put`/`remove`/
  `get_legacy` when a caller asks.
- **First actual DB user is after mkdir:** `Maintenance::early_boot_ended`
  (`maintenance.rs:232-243`) does `DB.with(|db| SuperKeyManager::
  set_up_boot_level_cache(...))`; `vold` `Keystore::earlyBootEnded`
  (`Keystore.cpp:226-237`) waits for `android.security.maintenance` and calls
  it. That is triggered by `vdc keymaster earlyBootEnded` at `init.rc:999`,
  after `mkdir /data/misc/keystore` at line 985. `check_send_module_info`
  (`maintenance.rs:255-269`) only reads a property and spawns a thread;
  `metrics_store::update_keystore_crash_sysprop` (`metrics_store.rs:816-847`)
  only reads/writes `keystore.crash_count`. None opens the DB.
- **Early callers do not open the DB:** `vold` `Keystore` constructor
  (`Keystore.cpp:106-128`) only `waitForService(keystore2)` and
  `getSecurityLevel`; `generateKey`/`exportKey`/`deleteKey`/`begin`
  (`Keystore.cpp:130-224`) use `Domain::BLOB` (KeyMint blobs, not the
  database); `deleteAllKeys` (`Keystore.cpp:239-250`) calls the maintenance
  service (KeyMint wipe, no DB). With `metadata_encryption=aes-256-xts`
  (`fstab.exynos990:18`), `MetadataCrypt` selects `KeyType::kRaw`
  (`MetadataCrypt.cpp:65,229-253`) and `KeyUtil::generateStorageKey`
  (`KeyUtil.cpp:114-122`) uses `ReadRandomBytes`, so the first-boot metadata
  key does not need keystore2 at all. On first boot `read_key` is called
  with `first_key=true` (`MetadataCrypt.cpp:358`); `MkdirsSync(dir)` creates
  only parent directories (`Utils.cpp:1432-1456`), so the missing `/key`
  makes `!pathExists(dir)` true; vendor `build.prop:63` sets
  `ro.crypto.metadata_init_delete_all_keys.enabled=true`, then vold calls
  `Keystore::deleteAllKeys()` (`MetadataCrypt.cpp:130-138`). That waits for
  `android.security.maintenance` (`Keystore.cpp:239-250`), exposed by
  keystore2; `Maintenance::delete_all_keys` (`maintenance.rs:382-389`) calls
  KeyMint only (no DB). `class_start early_hal` before `mount_all --late` is
  therefore **required** on first boot: `mount_all` waits synchronously for
  vdc (`fs_mgr_main.cpp:1105-1122,1688-1692`); reversing the order would make
  vold wait on `waitForService(maintenance)` while init is blocked in
  `mount_all` and never reaches `class_start` (deadlock). No other static
  caller touches the DB before line 999.
- **Runtime caveat:** `keystore2` uses `critical window=0` (`keystore2.rc:17`);
  its runtime KeyMint/TEEGRIS connection and registration still have to
  succeed on the S20 (section 4 item 4), and any crash before
  `sys.boot_completed` could trigger the critical-service policy. That is a
  runtime HAL test, not a `/data`/ordering failure.

### 11.3 Verdict, fix and scope

- **Verdict:** deterministic early launch is **proven**; the harmful race is
  **impossible/refuted**. The order is intentional and required by vold's
  first-boot `deleteAllKeys` wait; remove this item from the top open risks.
  No `/data` mount, `/data/misc/keystore` mkdir, or keystore2 database failure
  is caused by the order. The complete-boot estimate stays **about 25-35 %**
  (subjective, conservative) after the vbmeta gate; the remaining risks are
  runtime (vbmeta, SELinux/AVC, keymaster/TEEGRIS, encryption, framework,
  hardware) plus the open static items in sections 4, 10 and 11.
- **Minimal fix:** **none required; do not reorder.** Moving the vendor file
  to `/vendor/etc/init/hw/init.exynos990.rc` (so `init.rc:10` would parse its
  `on late-fs` action before `init.rc`'s `class_start early_hal`) would put
  `mount_all --late` first; vold's `read_key` would then call `deleteAllKeys`
  and block on `waitForService(android.security.maintenance)` while init waits
  synchronously in `mount_all` (`call_vdc`) and never runs `class_start`
  (`init.rc:886`) -> deadlock on first boot with vendor `build.prop:63` true.
  It would also require a **vendor** change, not a system-only rebuild.
  Delaying `class_start early_hal` in system `init.rc` has the same deadlock
  risk and contradicts `init.rc:885` ("HALs required before storage
  encryption can get unlocked (FBE)"). No image, zip or release was changed.

## 12. Static review piece 6 — five remaining points closed statically (17 December 2026)

No phone, no flash, no image/zip/release change. Sources: China v2 images
(`system-c.img` SHA-256 `522ba33b…ff2a7`, `vendor-c.img` `9348b564…e65cc`,
zip SHA `6b6e457a…2f5e14`), the `mi_ext` EROFS image, AOSP
`android17-release` (`apexd`, `linkerconfig`, `init`, VINTF, `LightsService`,
`ServiceManager`), the kernel config and the init/HAL rc and binary files.
Prepared next-build patches are in `hw/` (`hw/README.md`) and are **not**
applied to the published v2 images or zip. Temporary extracts were deleted;
disk stayed far below 200 MB.

### 12.1 `mi_ext` path contexts — no boot effect (cosmetic)

- **Mount point:** ramdisk `/system/etc/fstab.exynos990:15` mounts `mi_ext` at
  `/mnt/vendor/mi_ext` with `nofail`. `system_ext_file_contexts:101-105`
  expects `/mi_ext(/.*)?` (`system_file`), `/mi_ext/root/xbin/su`
  (`su_exec`), `/mi_ext/root/bin/remount` (`remount_exec`),
  `/mi_ext/product/lib(64)?(/.*)?` (`system_lib_file`) and
  `/mi_ext/vendor/etc/cust_features(/.*)?` (`vendor_configs_file`).
  `plat_file_contexts:755` maps `/mnt/vendor(/.*)?` to `mnt_vendor_file`.
- **Embedded labels:** the EROFS `mi_ext` image stores `security.selinux`
  xattrs in its inodes (root nid 36, `/product`, `/etc`, `/etc/build.prop` =
  `u:object_r:system_file:s0`; xattr metadata is also present on `/etc/init`,
  `/etc/init/init.miui.mi_ext.rc` and `/product/usr`). SELinux checks use
  these inode labels; the path mapping only matters for relabeling or newly
  created inodes, not for reads of existing files.
- **Real boot use:** the Xiaomi-patched `/system/bin/init` has strings
  `/mnt/vendor/mi_ext/etc/init`, `/mnt/vendor/mi_ext/etc/build.prop` and
  overlay lowerdir `/mnt/vendor/mi_ext/product/etc:...`; the `mi_ext` image
  has `/etc/init/init.miui.mi_ext.rc` with `on boot` mounting overlays of
  `product/usr` and `product/etc/precust_theme` from
  `/mnt/vendor/mi_ext/product/...`. These are `system_file` inodes readable
  by init; a failed mount command is logged and does not abort init.
- **Relabel path:** `init.rc:329` runs `restorecon_recursive /mnt`;
  `builtins.cpp:1045-1049` adds only `--recursive` (no
  `--cross-filesystems`), `init/util.cpp:565-605` and libselinux set
  `FTS_XDEV` by default, so it does not descend into the `mi_ext` mount and
  does not relabel it. The partition is read-only; any relabel attempt would
  fail harmlessly and only log an init command error.
- **Debug paths:** text references in `system_ext` `init.miui.ext.rc:200-222`
  to `/mnt/vendor/mi_ext/root/...` are gated by `ro.debuggable=1`; the build
  is `ro.build.type=user` and `ro.debuggable=0`
  (`system/build.prop:47,235`). `mi_ext` is `nofail`.

**Verdict:** the path mismatch is a documentation/cosmetic gap, not a proven
blocking denial and not a boot blocker statically. Runtime AVC/policy load
remains untested. **Next-build patch:** `hw/mi_ext_file_contexts.patch` adds
five `/mnt/vendor/mi_ext` aliases beside the `/mi_ext` entries (cosmetic; not
needed to try the published v2 zip).

### 12.2 Missing `ro.vndk.version` — no effect / not fatal statically

- **Absent everywhere:** no `ro.vndk.version` in system, vendor, system_ext or
  odm `build.prop` (only `plat_property_contexts` has its entry).
  `ro.treble.enabled=true` (`system/build.prop:227`), SDK 37
  (`vendor/build.prop:21`), `ro.product.first_api_level=29` (`:155`),
  `ro.board.api_level=202604` (`:157`); `com.android.vndk.v34.apex` is in
  `system_ext` and its 24-byte `apex_manifest.pb` has no `vndkVersion`.
- **Apexd:** AOSP A17 `apexd.cpp:182-185` adds
  `com.android.vndk.v<prop>` to `kBootstrapApexes` only when the prop is
  non-empty; `VerifyVndkVersion` (`:799-828`, call at `:855`) accepts an
  empty `vndkVersion`. No apexd failure.
- **Linkerconfig:** `modules/variables.cc:27-42` returns `nullopt` for an
  empty prop; `modules/environment.cc:35-49` `IsVendorVndkVersionDefined()`
  is false; `generator/variableloader.cc:41-44,73-114` skips VNDK library
  lists and `:116-149` falls back to `llndk.libraries.txt`; VNDK namespaces
  in `contents/namespace/{vendordefault,sphal,rs,system,vendor,apexdefault}.cc`
  and `system_links.cc:64-74` are gated by that false predicate.
  `builtins.cpp:1199-1217` `GenerateLinkerConfiguration()` runs in
  `do_perform_apex_config` (`:1247-1277`, call at `:1264-1266`); failure is
  logged with `LOG(ERROR)`, not fatal.
- **Libraries:** `system/etc/llndk.libraries.txt` has 30 libs (`libc`,
  `libm`, `libdl`, `liblog`, `libselinux`, `libbinder_ndk`, ...). A scan of
  the 896 vendor-c ELF files found **0 unresolved `NEEDED`**: non-LLNDK
  libraries are supplied inside vendor (`libbase.so`, `libcutils.so`,
  `libutils.so`, `libhidlbase.so`, `libhardware.so`, `libc++.so`,
  `libcrypto-v33.so`, ...); keymaster's NEEDED list resolves to vendor libs
  plus LLNDK `liblog`, `libc`, `libm`, `libdl`.

**Verdict:** no fatal or blocking path statically; linkerconfig uses its
no-VNDK/LLNDK fallback. Runtime `dlopen` calls remain untested. **Fix:** none
needed; do not add `ro.vndk.version=34` blindly (it would activate VNDK
namespace/list processing that is not runtime-tested). Add it only if a
future runtime log shows a missing VNDK library.

### 12.3 Missing `android.hardware.light` HAL — degrading, not blocking

- **Absent from vendor:** no `android.hardware.light` in
  `/vendor/etc/vintf/manifest.xml:6` (`version="9.0" type="device"
  target-level="7"`) or any of the 34 fragments in
  `/vendor/etc/vintf/manifest/`; absent from system_ext and odm VINTF too;
  no light HAL binary/rc in vendor-c (only a sensor permission XML and sysfs
  chown for light/backlight).
- **Required by system FCM:** `compatibility_matrix.202604.xml:287-294`
  requires AIDL `android.hardware.light` versions 2-3 (`ILights/default`, not
  optional); also `compatibility_matrix.7.xml:363-370`, `8.xml:294-300`,
  `202404.xml:283-289`, `202504.xml:283-289`.
- **Incompatibility is logged, not fatal:** `VintfObject.cpp:725-731`
  returns `INCOMPATIBLE`; JNI `p6_VintfObject.cpp:146-156`
  (`verifyBuildAtBoot`) only logs a warning; `Build.java:1783-1794` logs
  `Slog.e("Vendor interface is incompatible, error=...")` and returns false.
  No `system/core/init` fatal VINTF check was found.
- **Framework handles null:** `LightsService.java:888-907` accepts a null
  service and logs `Failed to populate available lights, no ILights HAL
  service available`; `VintfHalCache:965-984` uses
  `ServiceManager.waitForDeclaredService(...)`; `ServiceManager.java:303-318`
  returns null when the service is not declared, so it does **not** block in
  `waitForService`; `setLightUnchecked:774-795` logs `Failed issuing
  setLightState, no ILights HAL service available` and is a no-op; `onStart:930-934` still publishes `LightsManager`.

**Verdict:** degrading, not a proven boot blocker. Notification/charge LEDs,
button/keyboard lights and attention lights driven through the framework will
not work. Screen brightness on A17 goes through
`DisplayPowerController`/`DisplayBrightnessController` and
`DisplayDevice`/`SurfaceControl`; the exact composer/backlight path was not
fully verified and must not be claimed to work. Runtime framework/HAL
behavior is untested. **Fix:** no text-only fix exists; declaring the HAL in
`manifest.xml` alone would make `waitForDeclaredService` call
`waitForService` and block `LightsService`. A real AIDL
`android.hardware.light.ILights/default` service plus manifest fragment is
needed at a future build; no rebuild was done.

### 12.4 `vendor.TEEGRIS.loaded` — no effect (dead property)

- `vendor_property_contexts:42-44` defines only `vendor.secureos.`,
  `vendor.tzdaemon` and `vendor.tzts_daemon`; `vendor.TEEGRIS.loaded` gets
  the default context (`property_service.cpp:1317`). Vendor rc actions run as
  `vendor_init` (`subcontext.h:23`); `CheckMacPerms` (`:162-175`) and
  `CheckPermissions` (`:498-537`) reject the set.
- Compiled policy has only
  `(dontaudit vendor_init_202604 default_prop_202604 (property_service (set)))`
  (`vendor_sepolicy.cil:5893`) and no allow. Only `tzdaemon` itself has
  `(allow tzdaemon vendor_tzdaemon_prop (property_service (set)))` (`:4959`).
  The denial is silent (dontaudit) and the property is never defined.
- `teegris_v4.rc:1-11`: `on post-fs` starts `tz_service`, waits for
  `vendor.tzdaemon Ready` (line 7), runs `setprop vendor.TEEGRIS.loaded true`
  (line 8), writes `/proc/iccc_ready 1` (line 9), starts `tzts_service`
  (line 10), then waits for `vendor.tzts_daemon Ready` (line 11).
  `do_setprop` (`builtins.cpp:708-720`) does not handle a failed set and the
  action continues. `tzdaemon`/`tzts_daemon` are `class core`, `disabled`;
  keymaster 4.0 rc services are `class early_hal` without a dependency on
  this property.
- **No consumer:** the string `TEEGRIS.loaded` appears only in
  `teegris_v4.rc:8`, not in any vendor/system/system_ext/odm binary; keymaster
  and keystore2 are unaffected by this dead property.

**Verdict:** no effect at boot; the denial is a hidden dead property, not a
keymaster/keystore2 failure. Runtime TEEGRIS/keymaster still needs a phone
test for other reasons. **Next-build fix (optional):**
`hw/teegris_property_contexts.patch` labels the property
`vendor_default_prop`; `vendor_init` is already allowed to set it
(`plat_sepolicy.cil:78002`). Mapping it to `vendor_tzdaemon_prop` would need
an explicit `allow vendor_init vendor_tzdaemon_prop (property_service
(set))`; alternatively remove the unused line 8 from `teegris_v4.rc`.

### 12.5 `hyper_bpfloader` kprobe/BTF — degrading / secondary risk

- **Call path:** `/system/etc/init/hw/init.rc:711` triggers
  `load-bpf-programs` in `boot`, after `post-fs-data` and before
  `zygote-start` at `:719`; `/system_ext/etc/init/hyper_bpfloader.rc:17-18`
  runs `exec_start hyper_bpfloader` synchronously. Service (lines 27-91) is
  `oneshot` (`:65`), `seclabel u:r:bpfloader:s0` (`:90`), and has
  `reboot_on_failure reboot,hyper-bpfloader-failed` (`:91`).
  `dynbpfloader --monitor-mode` (`:21-22,95-101`) runs only when
  `sys.boot_completed=1 && ro.debuggable=1`; the user build has
  `ro.debuggable=0` (`system/build.prop:235`), so the monitor/kprobe dynamic
  path never runs on the China user zip.
- **Kernel config (`work/piece2/kconfig-c.txt`):** `CONFIG_BPF=y`,
  `CONFIG_BPF_SYSCALL=y` (`:221`), `CONFIG_BPF_JIT=y` (`:1344`),
  `CONFIG_BPF_EVENTS=y` (`:6716`), `CGROUP_BPF`, `UPROBES`, `FTRACE`
  enabled; **`# CONFIG_KPROBES is not set`** (`:647`),
  **`# CONFIG_DEBUG_INFO_BTF is not set`** (`:6571`), and
  `# CONFIG_FUNCTION_TRACER is not set` (`:6701`).
- **Only critical object:** `/vendor/etc/bpf/filterPowerSupplyEvents.o` has
  section `critical` = `"healthd"`, `bpfloader_min_ver` = `41`,
  `bpfloader_max_ver` = `65536` (`00 00 01 00` little-endian), license
  `Apache 2.0`, program section `skfilter/power_supply`, no maps, `progs`
  `min_kver=0`, `max_kver=0xffffffff`, `optional=0`. The AOSP old loader
  (`Loader.cpp:255-262`) maps `skfilter/` to `BPF_PROG_TYPE_SOCKET_FILTER`,
  has **no BTF handling** (grep `btf` empty), checks `min_kver/max_kver`
  (`:442-448`), fails a non-optional program if its load fails (`:488-492`),
  and propagates failure only for `critical` objects (`:575-579`). A socket
  filter with no maps needs neither BTF nor kprobes. The hyper binary has
  matching old-loader strings (`skfilter/`, `critical for`, `Failed to load
  programs`, `=== CRITICAL FAILURE LOADING BPF PROGRAMS FROM %s ===`) plus
  libbpf; its exact internal path was not disassembled and runtime load is
  untested.
- **Other objects are non-critical:** e.g.
  `/system_ext/etc/bpf/miui/MiuiMmStat.o`, `MiuiMmTrace.o` and
  `/system/etc/bpf/miui/*.o` have kprobe/tracepoint/libbpf/BTF sections but
  no `critical` section; the loader ignores failures for non-critical objects,
  so missing kprobes/BTF degrades Xiaomi performance/observability extras
  only. Missing `cameraBpfGpl.o` is non-critical too.
- **Residual risk:** if the proprietary `hyper_bpfloader` exits non-zero for
  an unexpected reason, `reboot_on_failure` forces a reboot
  (`init/service.cpp:307-311`). It writes `bpf.hyperos_progs_loaded`, not AOSP
  `bpf.progs_loaded`; the already-patched Tethering APEX `netbpfload`
  (section 9.1) is independent.

**Verdict:** degrading/secondary risk, not blocking statically; the single
critical object is an old-style socket filter compatible with 4.19 BPF, and
missing kprobe/BTF affects only non-critical extras and the debug-only
monitor. Runtime load path and proprietary behavior remain untested.
**Next-build patch (recommended):** `hw/hyper_bpfloader.rc.patch` comments
out `reboot_on_failure`, so a future failure of this secondary loader logs
without a boot loop. It is not applied to the published v2 zip.

### 12.6 Prepared next-build corrections and scope

| File in `hw/` | Target path (next build only) | Status |
|---|---|---|
| `README.md` | documentation of the five verdicts and fixes | new, docs only |
| `mi_ext_file_contexts.patch` | `system_ext/etc/selinux/system_ext_file_contexts` | optional/cosmetic; adds `/mnt/vendor/mi_ext` aliases |
| `teegris_property_contexts.patch` | `vendor/etc/selinux/vendor_property_contexts` | optional; maps the dead prop to `vendor_default_prop` |
| `hyper_bpfloader.rc.patch` | `system_ext/etc/init/hyper_bpfloader.rc` | recommended hardening; removes `reboot_on_failure` |

All three patches dry-run cleanly with `patch -p1 --dry-run` against the v2
files. No patch is needed for `ro.vndk.version` or `light` (no text-only fix
for `light`). None of them is applied to the published v2 images or zip; no
phone, flash, image rebuild, zip rebuild or release change was made. The
conditional GO after the read-only vbmeta check `00 00 00 03` at offset 120
is unchanged, and the complete-boot estimate stays **about 25-35 %**
(conservative), because the runtime boot remains unproven.
