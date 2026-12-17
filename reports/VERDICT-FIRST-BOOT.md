# First-boot GO/NO-GO verdict — Galaxy S20 `x1s`, HyperOS 4 China v2

Date: 16 December 2026; section 9.1 corrected 17 December 2026 after a
disassembly re-check of the published APEX. Scope: GoFile recheck, static
slot-suffix/first-stage proof, ordered failure list and the later Android 17
BPF/cgroup/triage checks (sections 7-9). No phone was touched, no flash was
done and no image or zip was rebuilt for this correction. This page is not a
guarantee.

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
and hardware remain unproven on an S20. The earlier 0 % figure was wrong
because it assumed an active pre-zygote netbpfload gate that is already
patched in the published APEX. Reaching kernel logs may be possible with a
diagnostic build, not as a boot goal.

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
   (keymaster HIDL 4.0/TEEGRIS/keystore2 service ordering is only proven by
   the S20+ HyOS990 field report).
5. `/data` first-boot metadata encryption: key generation via keystore2 and
   keymaster, `dm-default-key` mapper `userdata`, format/fsck and mount.
6. Hardware and radio: display, touch, storage, USB, audio, cameras,
   fingerprint, Wi-Fi/Bluetooth, NFC, sensors, calls/data, VoLTE/VoWiFi,
   reboot stability; TWRP backup/restore round trip.

## 5. Conditions on the phone before trying

- Battery charged (at least 70-80 %) and charger connected during flash and
  first start; working USB data cable; PC with ADB and Odin + matching
  SM-G981B/SM-G980F stock firmware ready.
- TWRP ArtisanROM 3.7.1 boots; zip copied to microSD (`/external_sd`) or PC
  and its SHA-256 checked before flashing
  (`6b6e457a…2f5e14`). Never mix v1/v2 scripts; use only the published v2 zip.
- **Read-only vbmeta check first** in TWRP > Advanced > Terminal:
  `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta`
  Expected `00 00 00 03`. If the result differs, stop: NO-GO.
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
