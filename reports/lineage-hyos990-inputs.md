# LineageOS 24.0 x1s and HyOS990 inputs

Date: 15 December 2026. Target: Galaxy S20 5G (`x1s`, SM-G981B, Exynos 990).

Sizes, SHA-256 values, extraction results, vendor inventory, kernel build and
boot verification. No image was flashed and no phone was used.

## 1. Downloaded files

| Item | Source | Size (bytes) | SHA-256 | Local result |
|---|---|---:|---|---|
| LineageOS 24.0 `x1s` signed ZIP, 20261211 | `https://mirrorbits.lineageos.org/full/x1s/20261211/lineage-24.0-20261211-nightly-x1s-signed.zip` | 1 222 111 228 | `e2ad35f2f789182b351649c0c3b017ef1c65eb2a5d485fd66f16749b02465480` | Matched LineageOS API; used to extract `vendor.img`; ZIP deleted |
| `boot.img` | `https://mirrorbits.lineageos.org/full/x1s/20261211/boot.img` | 61 865 984 | `8045bc8bd48a51164222496d44275f012d858b50b5d696d254a01fbd278282bf` | `work/los/boot.img`; identical to ZIP copy |
| `dtbo.img` | `https://mirrorbits.lineageos.org/full/x1s/20261211/dtbo.img` | 8 388 608 | `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` | `work/los/dtbo.img`; identical to ZIP copy |
| `build-manifest.xml` | `https://mirrorbits.lineageos.org/full/x1s/20261211/build-manifest.xml` | 308 123 | `d5d0912f26b8d17d094d076d056af7f328463ecfa969828527f12c23c5d7ef23` | `work/los/build-manifest.xml` |
| `vendor.img` (derived) | Block OTA in the ZIP (`vendor.new.dat.br` + `vendor.transfer.list` via `sdat2img.py` and brotli) | 253 452 288 | `6c2103a13647cba3166ba19744908745ea0db5bb876f116261b48d653195246a` | Extracted to `work/los/vendor_tree/` (449 MB); `AVBf` footer present |
| `At30c/HyOS990` archive | `https://codeload.github.com/At30c/HyOS990/tar.gz/ff2d7bb687b948f8404b62bcdb786b9bf3176b21` | 2 068 420 | `1a847cc6eaceeb774a60016d6f4df2541e4e40137276bf7ba74cedb59470018b` | Extracted to `work/src/HyOS990/`; archive deleted |
| `At30c/HyOS990-kernel` archive | `https://codeload.github.com/At30c/HyOS990-kernel/tar.gz/f3dcfeec57aa66ad35cd3c661cd87fa2c8f1cef2` | 210 043 511 | `ba4cb327756dfbb695b335195144114b1c285e2fbabcc27fb3e7a603c5fe1d07` | Extracted as reference; archive and duplicate tree deleted after verification |
| LineageOS kernel source archive | `https://codeload.github.com/LineageOS/android_kernel_samsung_universal9830/tar.gz/1a781d0331ae4bf4dea6d99be05af1df8c333310` | 209 837 528 | `90b74273d5244243d357793644ca2de72eddfd6de9362dc08a2d2645d88117fa` | Extracted to `work/src/kernel-x1s/`; archive deleted |
| Android Clang `r450784d` archive | `https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-13.0.0_r13/clang-r450784d.tar.gz` | 561 417 694 | `bbcb27b25284ed440904f0325453ed809ea41662df7b93ebcdcd2868c70fac2d` | Extracted (tree digest `70f40583227b77c7b3a28fabd3bbf95eb9aea60ac0361934fdf00576f0b61d4c` matches HyOS990 pin); archive and toolchain deleted after build |

Disk cleanup (15 December 2026): `work/los/boot.img`, `work/los/vendor.img`
and `work/los/vendor_tree/` were deleted to free space. The URLs and SHA-256
values above are enough to download or rebuild them; `work/los/dtbo.img` and
`work/los/build-manifest.xml` remain.

LineageOS API sizes/SHA-256 matched the four files above. HyOS990 pins:
repository `ff2d7bb687b948f8404b62bcdb786b9bf3176b21`, kernel branch
`lineage` `f3dcfeec57aa66ad35cd3c661cd87fa2c8f1cef2` (base
`97369af7bbd66581d3e993fea083f3eed02d3c20`), kernel source for the
20261211 build `1a781d0331ae4bf4dea6d99be05af1df8c333310`. Compare of
`97369af...1a781d...` shows 16 media commits / 21 files, no overlap with
HyOS990-patched files. The 20261211 build-manifest lists kernel commit
`1a781d...`, `x1s` device `0444995ca237c9ad1db95e5059f02108757af7aa`,
common `4d69724f7a54ec82dd1f1d87b7051eddd23e208d`.

## 2. Vendor inventory (read only)

- Android 17 vendor: `ro.vendor.build.version.release=17`,
  `ro.vendor.build.version.sdk=37`, `ro.product.first_api_level=29`,
  `ro.board.api_level=202604`; VINTF manifest 9.0, `target-level='7'`.
- SELinux: `etc/selinux/plat_sepolicy_vers.txt` = `202604`,
  `genfs_labels_version.txt` = `202604`, manifest `<sepolicy>` = `202604`.
  `precompiled_sepolicy` 951 840 B, SHA-256
  `9e96f8ea091affc4bc4dc18144e9791265742c72bcdfac82a5cac713e36af0f3`;
  `vendor_sepolicy.cil` 423 637 B, SHA-256
  `92cb11727f28a5d3cc370d7de8fa053147cdf90b53c25c4d2a4fb1409a4320ec`.
- VNDK: `ro.vndk.version` absent from the vendor tree; no VNDK 30 declared.
  Expected VNDK version: none; current-platform vendor with API level 202604.
- Camera: AIDL `android.hardware.camera.provider.ICameraProvider/internal/0`;
  provider service (170 168 B), `camera.exynos990.so` (42 976 B, `lib/` and
  `lib64/`), `libexynoscamera3.so` (3 122 944 B), Samsung provider init `.rc`.
- Audio: HIDL `android.hardware.audio@7.1::IDevicesFactory/default` and
  `android.hardware.audio.effect@7.0::IEffectsFactory/default`;
  `bin/hw/android.hardware.audio.service` (22 872 B) and init `.rc`.
- Telephony: `rild` (134 360 B), `sehradiomanager` (48 504 B); Samsung RIL
  init `.rc` files; `vendor.samsung.hardware.radio_manifest_2_34.xml`
  (HIDL radio overrides; AIDL radio v2/v1 instances `slot1`/`slot2`, config
  default) and SehRadio manifest.
- Fingerprint: AIDL `android.hardware.biometrics.fingerprint.IFingerprint/default`
  v4; service (61 952 B), fragment `android.hardware.biometrics.fingerprint-service.samsung.xml`.
- Graphics: HIDL allocator `@4.0::IAllocator/default`, mapper `@4.0::IMapper/default`
  (32+64), composer `@2.4::IComposer/default`; AIDL Composer3
  `android.hardware.graphics.composer3.IComposer/default` v3
  (`hwc3-default.xml`); `android.hardware.graphics.allocator@4.0-service`,
  `android.hardware.composer.hwc3-service.slsi` (168 472 B);
  allocator/mapper 4.0 impl libs, `vulkan.mali.so`; allocator V2 NDK in
  `lib/` and `lib64/`. No `gralloc.universal990.so`, no HIDL allocator 2.0
  service, no `libGrallocMapperCamera.so`.

## 3. HyOS990 applicability summary

Full per-file table is in `docs/VENDOR-CHOICE.md`.

- Kernel: 25 patches `patches/kernel/lineage/0001..0025` apply and are
  present on the clean kernel tree; all apply unchanged to the `x1s`
  `universal9830` source. `epoll_pwait2` is already in the base kernel
  (`fs/eventpoll.c:2271`, `include/uapi/asm-generic/unistd.h:747`,
  `arch/arm64/include/asm/unistd32.h:830`); no extra patch needed.
- SELinux 30.0 / VNDK 30: old Samsung-path modules, absent from the current
  LineageOS module tree; not applicable (vendor policy 202604, no VNDK).
- `SELinux genfs on LineageOS` and `HyperOS SELinux access on LineageOS`:
  platform-applicable on the LineageOS base; AVC sweep is y2s data and needs
  re-audit on `x1s`.
- AIDL graphics V2/V5: not applicable unchanged; `install_lineage` requires
  `gralloc.universal990.so`, absent from the `x1s` 20261211 vendor (gralloc4
  + HWC3). Same limitation recorded in HyOS990 `docs/lineage-base.md`.
- MIVI camera: module + `modules/exynos990/micam_adapter` target the Samsung
  camera HAL3 present in the vendor; needs proprietary `rodin`/`nezha` blobs
  and `hyos_micam.conf` review for `x1s`; tested by HyOS990 on `y2slte` only.
- Audio HIDL 6.0: legacy Samsung-base script requires `ro.vndk.version` and
  SM-G986B extraction; not applicable unchanged. Vendor already ships HIDL
  audio 7.1 / effect 7.0.
- Other modules: LineageOS bootctl/fingerprint/vibrator, HyperOS partitions,
  Virtual A/B and 64-bit ABI exist; require `x1s` device configuration (no
  `devices/x1s` in HyOS990; y2s/y2slte and `vbmeta-SM-G986B.img` are not
  reusable).

## 4. Kernel application and build

- Base: clean kernel at `1a781d...` in `work/src/kernel-x1s/`; all 25
  patches applied in order; tree matches HyOS990 reference except media
  commits and `HYOS990.md`.
- Config: `exynos9830_defconfig x1s.config hyos990.config`. Enabled:
  `CONFIG_MODEL_X1S=y`, `CONFIG_KSU=y`, `CONFIG_KSU_MANUAL_HOOK=y`,
  `CONFIG_HYOS_PERF=y`, `CONFIG_MILLET=y`, `CONFIG_MI_HYPSYS_NETLINK=y`,
  `CONFIG_VSOCKETS=y`, `CONFIG_VIRTIO_VSOCKETS=y`, `CONFIG_KEXEC=y`,
  `CONFIG_TRACE_GPU_MEM=y`.
- Toolchain: Android Clang r450784d (`clang 14.0.6`, LLD 14.0.6), tree
  digest verified. Missing VM helpers (Bison 3.8.2, Flex 2.6.4, m4 1.4.19,
  bc 1.07.1, cpio 2.15, libssl-dev headers) were extracted locally from
  Ubuntu packages and removed after build.
- Build result: `make ... -j4 Image` exit 0. `work/out/Image` 43 507 728 B,
  SHA-256 `8580e5e3e56efbad95c79c3aa645e0cf3ff6f78df3dcf867c41f6472c718dd5d`;
  version `Linux version 4.19.325-cip126-st10 ... clang version 14.0.6 ...
  LLD 14.0.6`; `System.map` has
  `ffffff8008352670 T __arm64_sys_epoll_pwait2`.
- Boot repack: from LineageOS `x1s` `boot.img`, kernel replaced by
  `Image`; ramdisk (1 834 424 B) and DTB section (342 016 B) preserved
  byte-for-byte; header ID recomputed.
- Boot verification (`work/out/boot-hyos990-x1s.img`): magic `ANDROID!`,
  header version 2, `header_size=1660`, `page_size=2048`,
  `kernel_size=43 507 728`, `ramdisk_size=1 834 424`, `dtb_size=342 016`,
  `second_size=0`, `recovery_dtbo_size=0`; total 45 688 832 B, **less than
  61 865 984 B** (margin 16 177 152 B), SHA-256
  `a0dc569af2a6fbc15a806b4652c76c07f4e96af19c3d114ffcc5c8c9bb3f3213`.
- AVB: original LineageOS boot had `AVBf` at offset 61 865 920; repacked
  image is unsigned with no AVB footer. `dtbo.img` was not rebuilt
  (LineageOS `x1s` `dtbo.img` retained).
- Not flashed and not tested on a phone; no EROFS image, no `super.img`, no
  ZIP. `work/build/`, `work/tools/` and duplicate `work/src/HyOS990-kernel/`
  were removed after verification; 42 GB free. Patched source
  `work/src/kernel-x1s/`, HyOS990 `work/src/HyOS990/`, inputs `work/los/`
  and outputs `work/out/` remain.
