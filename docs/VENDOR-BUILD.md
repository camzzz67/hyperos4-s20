# Vendor image build for HyperOS 4 on Galaxy S20 (x1s)

> **Historical stage record — initial vendor rebuild.** The values below
> (249 479 168 bytes, `d32c3bcd…`, 1 357 inodes and the policy recorded here)
> describe the vendor before the three HALs and SELinux changes of
> `fixes/refusals`. The final vendor in the zip is 249 774 080 bytes
> (`1a2a9a8e…`), 1 368 entries, with `precompiled_sepolicy` 1 227 789 bytes
> (`11d5fe53…`); see [`docs/FIXES.md`](FIXES.md) sections 3–4, 6 and 8 and
> [`docs/SUPER-ASSEMBLY.md`](SUPER-ASSEMBLY.md).

Date: 15 December 2026. Target: Galaxy S20 5G (`x1s`, SM-G981B, Exynos 990).

Base: the LineageOS 24.0 `x1s` nightly vendor extracted for piece 4
(`lineage-24.0-20261211-nightly-x1s-signed.zip`, `work/los/vendor.img`,
253 452 288 bytes, SHA-256
`6c2103a13647cba3166ba19744908745ea0db5bb876f116261b48d653195246a`).

Result: `work/out/vendor.img`. No phone was used, nothing was flashed, no
`super.img` and no ZIP were built, and `system`, `system_ext`, `product` and
`mi_ext` were only read to obtain the HyperOS 202604 SELinux policy files.

## 1. Result and verification

| Item | Value |
|---|---:|
| Rebuilt `vendor.img` size | 249 479 168 bytes |
| Rebuilt `vendor.img` SHA-256 | `d32c3bcdd2decf3a8f4dc1f24f18fb5ae13d9cb979a048fd0022a1d1939a78cd` |
| Size limit | 253 452 288 bytes |
| Remaining headroom | 3 973 120 bytes |
| EROFS superblock | 4096-byte blocks, 60 908 blocks, 1 357 inodes, root nid 36 |
| Feature compat / incompat | compat `0x7` (`sb_csum`, `mtime`, `xattr_filter`), incompat `0x0` |
| Compression | `lz4hc` with legacy compression, compressed inodes use layout 1 (`FLAT_COMPRESSION_LEGACY`), no `LZ4_0PADDING` / big-pcluster feature bit, readable on the 4.19 kernel |
| Build time / UUID | 1 230 768 000 (1 January 2009) / `941cbd8e-ce28-54e0-8a0f-c75e5d9843f0`, both kept from the LineageOS vendor |
| `mkfs.erofs` | erofs-utils 1.8.1, `--tar=f -zlz4hc -E legacy-compress -T 1230768000 -U 941cbd8e-ce28-54e0-8a0f-c75e5d9843f0` |
| `fsck.erofs` | erofs-utils 1.8.1, exit status 0, no error |
| Extraction check | `fsck.erofs --extract` exit status 0; the 1 356 non-root entries have identical type, mode, content and symlink targets as the working tree |
| Metadata / xattr check | all 1 357 inodes have the same uid, gid, mode and `security.selinux` xattr as the LineageOS vendor |
| Boot test | not done: no phone was used |

The original LineageOS image used modern EROFS compression (layout 3,
`LZ4_0PADDING`). This rebuild intentionally uses the legacy compression
layout requested for the 4.19 kernel. The original vendor contains six
dangling OpenCL symlinks (`lib*/libOpenCL.so*` pointing to
`/vendor/lib*/egl/libGLES_mali.so`); they are kept unchanged.

All 1 357 entries carry a `security.selinux` xattr (64 distinct labels). The
rebuilt image keeps every original label, including
`u:object_r:vendor_configs_file:s0` on the six changed SELinux files, and
keeps uid 0 and gid 0 (1 047 entries) or gid 2000 (310 entries) from the
original image.

## 2. SELinux policy version and generation

- `ro.vndk.version` is absent from the LineageOS `x1s` vendor tree (no
  `default.prop`, `build.prop` or `etc/build.prop` declares it). No value was
  assumed, no `ro.vndk.version` property was added and no legacy VNDK 30
  mapping was created.
- The declared platform SELinux policy version is **202604**:
  `etc/selinux/plat_sepolicy_vers.txt` = `202604`,
  `etc/selinux/genfs_labels_version.txt` = `202604`, and the VINTF manifest
  publishes `<sepolicy><version>202604</version></sepolicy>`.
- The binary policy version is **30** (`SE Linux policy v30`), as in the
  original `precompiled_sepolicy` and compatible with the 4.19 kernel
  (`POLICYDB_VERSION_MAX` = 31 in the LineageOS kernel source).
- Compilation used `secilc` / `libsepol` 3.12-1 extracted without system
  install from `.dl/debs`. The older `secilc` 3.7 in `work/sysroot` rejects
  the Android 17 `nlmsg` xperm kind in the HyperOS 202604 platform policy.
- The compile inputs and order match the fallback compile in Android `init`:
  `plat_sepolicy.cil`, `-m -M true -G -N -c 30`, `mapping/202604.cil`,
  `system_ext_sepolicy.cil`, `system_ext/mapping/202604.cil`,
  `product_sepolicy.cil`, `product/mapping/202604.cil`,
  vendor `plat_pub_versioned.cil`, vendor `vendor_sepolicy.cil`, and
  `plat_sepolicy_genfs_202604.cil` last. There are no `202604.compat.cil`
  files in the stock system, system_ext or product images, and no odm CIL
  (the `odm_sepolicy.cil` inside the vendor tree is an empty file).
- The three `precompiled_sepolicy.*.sha256` files were updated to the
  contents of the stock HyperOS
  `plat_sepolicy_and_mapping.sha256`,
  `system_ext_sepolicy_and_mapping.sha256` and
  `product_sepolicy_and_mapping.sha256`. `init` compares these first-line
  hashes before loading `precompiled_sepolicy`; matching them avoids a
  fallback compile by the HyperOS system `secilc` on the 4.19 kernel.
- The compiled policy was checked with `secilc` again from the installed
  files: identical SHA-256. The policy was not loaded on a phone.

## 3. Files changed in the vendor

Six files changed in `vendor/etc/selinux/`, all uid 0, gid 0, mode 0644,
label `u:object_r:vendor_configs_file:s0`:

| File | Before (bytes) | After (bytes) | SHA-256 after |
|---|---:|---:|---|
| `vendor_sepolicy.cil` | 423 637 | 427 971 | `cc934c677867babbad7b1eadd19b76c29f90e5e06b62c68be93e8b14e531e4f5` |
| `vendor_property_contexts` | 3 748 | 16 406 | `124c73fd1e4cfe5af6f7577bdee5dc591801e14fb6c2449e956db32d81f5fbf1` |
| `precompiled_sepolicy` | 951 840 | 1 224 508 | `67fb8cca23db7689162ac26f55327f8429129127fb91f45448d189546081eeec` |
| `precompiled_sepolicy.plat_sepolicy_and_mapping.sha256` | 65 | 65 | `9024741580ae907533924cad7da5f0929534e3286a0387bef1e0d9a8061fc81d` |
| `precompiled_sepolicy.system_ext_sepolicy_and_mapping.sha256` | 65 | 65 | `bff0511260b4465b4746974a50216da51fcb61f021965415290c47b7c50dcfea` |
| `precompiled_sepolicy.product_sepolicy_and_mapping.sha256` | 65 | 65 | `fb63ae8502889ef3cfaae9c0f3544127c72e58b1b688d85e10e7247277e2ed62` |

### 3.1 `etc/selinux/vendor_sepolicy.cil`

1. Removed two `genfscon` lines for `sysfs` paths `/devices/virtual/powercap`
   and `/class/powercap` that labelled them `sysfs_thermal`. The stock
   HyperOS `plat_sepolicy_genfs_202604.cil` labels both paths
   `sysfs_powercap`; `secilc` rejects the duplicate with
   `Found conflicting genfscon rules`. Because the system partition must not
   change, the vendor entries were removed so the platform 202604 label wins.
   No vendor component references powercap (the LineageOS thermal config and
   init scripts only use `/sys/class/thermal`), and vendor rules for
   `sysfs_thermal` still cover `/devices/virtual/thermal` and
   `/class/thermal`. This is the same conflict HyOS990 resolves in its
   `SELinux genfs on LineageOS` module, resolved on the vendor side here.
2. Appended the `HYOS990-DFPROP-BEGIN` / `HYOS990-DFPROP-END` block
   (20 CIL statements) from the HyOS990 `Display feature properties on
   LineageOS` module, adapted to this vendor:
   - declares `vendor_displayfeature_prop` with `property_type`,
     `vendor_property_type` and `vendor_public_property_type`;
   - grants read (`file`: read, getattr, map, open) to
     `system_server_202604`, `platform_app_202604`, `priv_app_202604`,
     `system_app_202604`, `surfaceflinger_202604`, `shell_202604`,
     `zygote_202604`, `radio_202604`, `appdomain`, `mediacodec` and
     `hal_light_default`;
   - grants read plus `property_service:set` to `vendor_init_202604` and
     `hal_graphics_composer_default`;
   - does not grant the HyOS990 `hyos_displayfeature` domain because that
     display feature HAL is not in the LineageOS `x1s` vendor.
3. Appended the `HYOS990-SELINUX-ACCESS-BEGIN` /
   `HYOS990-SELINUX-ACCESS-END` block (31 CIL statements) from the HyOS990
   `HyperOS SELinux access on LineageOS` rules (AVC sweep of 30 November
   2026), filtered to types and objects that exist in this vendor:
   - `radio_202604` reads `vendor_radio_prop`;
   - `system_server_202604`, `appdomain` and `bootanim_202604` read
     `vendor_hwc_prop`;
   - `system_app_202604`, `platform_app_202604` and `system_server_202604`
     read `sysfs_battery` (dir and file); the vendor `genfscon` labels
     `/class/power_supply` and battery sysfs nodes `sysfs_battery`;
   - `vendor_init_202604` gets `blk_file` setattr/getattr on
     `zram_device_202604`, matching the existing
     `chown root system /dev/block/zram0` and
     `chmod 0660 /dev/block/zram0` in `etc/init/init.exynos990.rc` and the
     `system_ext_file_contexts` label `/dev/block/zram.*` = `zram_device`;
   - `vendor_init_202604`, `gpsd`, `hal_bluetooth_default` and
     `hal_sensors_default` read `default_prop_202604`;
   - `system_server_202604` and `netd_202604` read
     `wifi_hal_prop_202604`;
   - `system_app_202604` reads `keyguard_config_prop_202604`;
   - `system_app_202604` and `radio_202604` read `qemu_hw_prop_202604`;
   - `system_app_202604` and `platform_app_36_202604` read
     `incremental_prop_202604`;
   - `audioserver_202604` reads `bootanim_system_prop_202604`;
   - declares `hyos_sysfs_soc`, adds it to `fs_type` and `sysfs_type`,
     adds `genfscon sysfs` for `/devices/soc0` and lets `domain` read,
     search, open and getattr its dir/file/lnk_file.

No AVC rule was invented: only grants from the documented HyOS990 sweep and
the donor display property module were used, and only where the target type
exists in this policy. No `permissive` domain was added.

### 3.2 `etc/selinux/vendor_property_contexts`

Appended 163 property context entries from
`platforms/exynos990/port/vendor/Display feature properties on LineageOS/property_contexts.txt`
of HyOS990 commit `ff2d7bb687b948f8404b62bcdb786b9bf3176b21`, all labelled
`u:object_r:vendor_displayfeature_prop:s0` (donor entries without
`ro.boot.*` and `init.svc.*`). None of the 163 keys duplicated the 31
existing entries. The file now has 257 lines and maps HyperOS display and
refresh-rate properties such as `ro.vendor.fps.switch.default`,
`persist.vendor.dfps.level` and `ro.vendor.mi_sf.*`.

### 3.3 `precompiled_sepolicy` and its hash files

`precompiled_sepolicy` was rebuilt with the command in section 5 from the
stock HyperOS 202604 platform/system_ext/product CIL files plus this vendor
policy. The three hash files now contain the stock HyperOS first-line hashes:

- `precompiled_sepolicy.plat_sepolicy_and_mapping.sha256`:
  `f12c5223bb240b4c3c069d5393284a10d380b2a0921a3637a7e99355d49843f9`
- `precompiled_sepolicy.system_ext_sepolicy_and_mapping.sha256`:
  `bc0615d63dbe5b0dc22dda51c2e0ac178c000dad114068d6f51c8e703c0c30c1`
- `precompiled_sepolicy.product_sepolicy_and_mapping.sha256`:
  `9b5e2bf0fb630fe9e642b6c1f6a58887d1046aff9192de6f63a71a52027e43f8`

## 4. Refusals and reasons

### 4.1 SELinux rules and modules left out

- **`hyos_perf_service` / `hyos_perf` grants** (`audioserver` to
  `IUniperf`): refused. The LineageOS vendor has no HyperOS performance HAL
  (no `hyos_perf` service domain, no `hyos_perf_service`, no IUniperf
  manifest or binary). Granting them would target nonexistent objects.
  To apply later: build and install the HyOS990 performance HAL with its
  init rc, VINTF manifest and SELinux domain block, then add the
  `audioserver` bind/service grants.
- **`vendor_fp_prop` / `vendor_fp_info_prop` and the `Fingerprint
  properties on LineageOS` module**: refused. That module requires
  `FOD_SENSOR=qbt2000` and there is no `devices/x1s` configuration or
  `x1s` boot log proving that sensor or those property reads; the
  LineageOS vendor uses its own Samsung fingerprint HAL. Therefore the
  `zygote -> vendor_fp_prop` rule was not added either. To apply later:
  confirm the `x1s` fingerprint sensor and init configuration, add the two
  types and the five property contexts, with the existing domains only.
- **`hyos_displayfeature` setter grant**: refused with the display block
  because that HyOS990 vendor HAL domain is absent; the
  `vendor_displayfeature_prop` type and the existing domains are kept.
- **Vendor `sysfs_thermal` label on powercap**: not forced; the vendor
  duplicate was removed in favour of the platform 202604 `sysfs_powercap`
  label, as described in section 3.1.
- **HyOS990 30.0 SELinux VNDK compatibility module**: not applied; it is
  absent from the current LineageOS module tree and assumes VNDK 30
  properties absent from this vendor.

### 4.2 VNDK

The vendor declares `ro.board.api_level=202604`, target-level 7 and no
`ro.vndk.version`; there is no VNDK mapping 30.0 in this vendor. The legacy
VNDK 30 and SELinux VNDK 30 modules were refused and no fake
`ro.vndk.version` was written. To use a VNDK path later, the vendor would
have to declare a numeric `ro.vndk.version`, ship the matching
`com.android.vndk.v<ver>.apex` and matching VNDK libraries, and regenerate
the policy mappings for that version.

### 4.3 VNDK-independent graphics: chosen path and refusals

**Chosen path:** keep the LineageOS 24.0 `x1s` gralloc4 / HWC3 stack already
in the vendor: HIDL allocator 4.0, HIDL mapper 4.0, HIDL Composer 2.4,
AIDL Composer3 / `hwc3-service.slsi`, and the allocator V2 NDK library in
`lib` and `lib64`. `gralloc.universal990.so` is not present and was not
forced.

- **HyOS990 `AIDL graphics` `install_lineage`**: refused.
  `scripts/graphics_build.sh` requires
  `lib64/hw/gralloc.universal990.so` (absent), then installs allocator V2
  and mapper Stable-C over the older gralloc1 vendor while keeping HWC3.
  This vendor already has gralloc4/HWC3 and HyOS990 `docs/lineage-base.md`
  records that this path does not match the LineageOS nightlies from 28-29
  November 2026. Forcing it would duplicate services and replace working
  graphics libraries with no `x1s` validation.
- **HyOS990 `Legacy gralloc on LineageOS`**: refused. It patches the system
  `libui.so` to use HIDL mapper 2.1 and adds `/dev/ion` labels for the old
  gralloc1 stack. The system partition must not change here, and this
  vendor has no `libGrallocMapperCamera.so` or old mapper stack.
- To switch to AIDL graphics later: build and install the allocator V2 /
  mapper Stable-C / compat libraries and HWC3 contract for `x1s`, add the
  matching VINTF manifest, service contexts and SELinux labels, and test on
  the phone. The legacy path would additionally require modifying
  `libui.so` on system, which is outside this vendor-only step.

### 4.4 Xiaomi MIVI camera

Refused. The vendor keeps the LineageOS Samsung camera provider:
`bin/hw/android.hardware.camera.provider-service.samsung`,
`lib64/hw/camera.exynos990.so`, `lib64/libexynoscamera3.so` and its AIDL
VINTF manifest. HyOS990's `Xiaomi MIVI camera` module declares
`BLOBS=rodin nezha`; those proprietary blobs are not fetched or present in
this workspace, and the `micam_adapter` sources/configurations are built for
the `y2s` donor with no `x1s` configuration. Installing it would replace
the camera provider without the required blobs and could not be verified.
To apply later: obtain the rodin and nezha blobs legally, build
`micam_adapter` for `x1s` with the Samsung HAL3 camera blobs, install the
service, manifest, permissions, file and property contexts and SELinux
rules, then test camera features on the phone.

### 4.5 Audio HIDL 6.0

Refused. The vendor declares and ships HIDL audio 7.1 and audio effect 7.0
(`android.hardware.audio@7.1::IDevicesFactory/default`,
`android.hardware.audio.effect@7.0::IEffectsFactory/default`). HyOS990
`scripts/audio_build.sh` refuses to run without a numeric
`ro.vndk.version` in the vendor, a matching
`system_ext/apex/com.android.vndk.v<ver>.apex`, and an extracted Samsung
SM-G986B firmware for the audio blobs; none of these are present in the
`x1s` vendor inputs, and its installer rewrites the manifest and init rc to
6.0. To use HIDL 6.0 later: declare `ro.vndk.version`, provide the matching
VNDK APEX and the `x1s`/SM-G986B audio blobs, build the AOSP audio HAL 6.0,
update the manifest, init rc and audio configuration, and test audio on the
phone.

## 5. How to rebuild the image

All commands run from the chat workspace with `work/` present.

1. Check free space and keep the tools path:
   `df -BG .` (at least 20 GB free) and
   `export LD_LIBRARY_PATH=$PWD/work/sysroot/usr/lib/x86_64-linux-gnu:$PWD/work/sysroot/lib/x86_64-linux-gnu`.
2. Recreate the LineageOS vendor input if needed. The raw
   `work/los/vendor.img` was deleted in the 15 December 2026 disk cleanup.
   Download
   `https://mirrorbits.lineageos.org/full/x1s/20261211/lineage-24.0-20261211-nightly-x1s-signed.zip`
   (1 222 111 228 bytes, SHA-256
   `e2ad35f2f789182b351649c0c3b017ef1c65eb2a5d485fd66f16749b02465480`),
   extract `vendor.new.dat.br` and `vendor.transfer.list`, convert them with
   `sdat2img.py` and brotli to `work/los/vendor.img` (253 452 288 bytes,
   SHA-256
   `6c2103a13647cba3166ba19744908745ea0db5bb876f116261b48d653195246a`),
   then extract the tree:
   `rm -rf work/los/vendor_tree && work/sysroot/usr/bin/fsck.erofs --extract=work/los/vendor_tree work/los/vendor.img`.
3. Extract the HyperOS SELinux files to temporary directories, never
   modifying the stock images: extract `work/stock/system.img` under
   `work/tmp/selx/system`, `work/stock/system_ext.img` under
   `work/tmp/selx/system_ext` and `work/stock/product.img` under
   `work/tmp/selx/product` with `fsck.erofs --extract`. Copy the
   `etc/selinux` directory of each extracted image to
   `work/sepolicy/stock/system_selinux`,
   `work/sepolicy/stock/system_ext_selinux` and
   `work/sepolicy/stock/product_selinux` respectively. Delete
   `work/tmp/selx` when done.
4. Apply the six vendor file changes from section 3:
   remove the two powercap `genfscon` lines from
   `vendor/etc/selinux/vendor_sepolicy.cil`; append the two HyOS990 blocks
   (the 20 DFPROP statements and the 31 ACCESS statements listed in
   section 3.1); append the 163 entries from HyOS990's display
   `property_contexts.txt` to `vendor/etc/selinux/vendor_property_contexts`.
5. Extract `secilc` and `libsepol` 3.12 from
   `.dl/debs/secilc_3.12-1_amd64.deb` and
   `.dl/debs/libsepol2_3.12-1_amd64.deb` with `dpkg-deb -x` into
   `work/sepolicy/tools312`, set
   `export LD_LIBRARY_PATH=$PWD/work/sepolicy/tools312/usr/lib/x86_64-linux-gnu:$PWD/work/sysroot/usr/lib/x86_64-linux-gnu:$PWD/work/sysroot/lib/x86_64-linux-gnu`
   and compile the policy from the stock 202604 files and the modified
   vendor files with this one-line command:
   `work/sepolicy/tools312/usr/bin/secilc work/sepolicy/stock/system_selinux/plat_sepolicy.cil -m -M true -G -N -c 30 work/sepolicy/stock/system_selinux/mapping/202604.cil work/sepolicy/stock/system_ext_selinux/system_ext_sepolicy.cil work/sepolicy/stock/system_ext_selinux/mapping/202604.cil work/sepolicy/stock/product_selinux/product_sepolicy.cil work/sepolicy/stock/product_selinux/mapping/202604.cil work/los/vendor_tree/etc/selinux/plat_pub_versioned.cil work/los/vendor_tree/etc/selinux/vendor_sepolicy.cil work/sepolicy/stock/system_selinux/plat_sepolicy_genfs_202604.cil -o work/tmp/precompiled_sepolicy.new -f /dev/null`.
   Copy the output to `vendor/etc/selinux/precompiled_sepolicy` and copy the
   three stock system/system_ext/product `*_sepolicy_and_mapping.sha256`
   files to the three `precompiled_sepolicy.*.sha256` paths.
6. Recreate the metadata-preserving tar. The original EROFS image stores
   uid/gid/mode and a `security.selinux` xattr on every entry; the extracted
   tree as a non-root user does not keep ownership or security xattrs. The
   build used a PAX tar with numeric uid/gid/mode, mtime 1230768000, root as
   `.` and PAX headers `SCHILY.xattr.security.selinux` taken from the
   original image (all uid 0; gid 0 for 1 047 entries and gid 2000 for 310
   entries; 64 labels). The metadata table is kept at
   `work/sepolicy/vendor_meta_full.json`; if it is missing, read each path
   with `dump.erofs --path=PATH work/los/vendor.img` and parse the EROFS
   inline/shared xattr entries from the original inode bytes. Build the tar
   in sorted path order (root first) from `work/los/vendor_tree`.
7. Build the image:
   `work/sysroot/usr/bin/mkfs.erofs --tar=f -zlz4hc -E legacy-compress -T 1230768000 -U 941cbd8e-ce28-54e0-8a0f-c75e5d9843f0 --workers=4 work/out/vendor.img work/tmp/vendor.tar`.
8. Verify:
   `work/sysroot/usr/bin/fsck.erofs -d2 work/out/vendor.img` must return 0;
   `work/sysroot/usr/bin/dump.erofs -s work/out/vendor.img` must show
   1 357 inodes, 4 096-byte blocks, feature incompat `0x0` and build time
   1230768000; `file work/los/vendor_tree/etc/selinux/precompiled_sepolicy`
   must report `SE Linux policy v30 MLS 8 symbols 7 ocons`; compare
   `stat -c %s` and
   `sha256sum` with the values in section 1. Extract with
   `fsck.erofs --extract` and compare content and links with the vendor
   tree, then delete `work/tmp/vendor.tar` and the temporary extraction
   directories.
