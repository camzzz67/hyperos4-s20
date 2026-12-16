# Vendor and kernel choice for HyperOS 4 on Galaxy S20 (x1s)

Date: 15 December 2026. Target: Galaxy S20 5G (`x1s`, SM-G981B, Exynos 990).

This page records the LineageOS 24.0 `x1s` prebuilt inputs, the
`At30c/HyOS990` changes and their applicability to `x1s`, and the remaining
vendor work for HyperOS 4. Detailed downloads and checks are in
[`reports/lineage-hyos990-inputs.md`](../reports/lineage-hyos990-inputs.md).
No phone was used, nothing was flashed, and no EROFS image, `super.img` or
ZIP was built. HyOS990 boot statements are its author's observations on
`y2s`/`y2slte` (S20+); no `x1s` boot has been observed in this repository.

## 1. Sources and fingerprints

| Source | Revision | Size (bytes) | SHA-256 |
|---|---|---:|---|
| `lineage-24.0-20261211-nightly-x1s-signed.zip` | 2026-12-11 | 1 222 111 228 | `e2ad35f2f789182b351649c0c3b017ef1c65eb2a5d485fd66f16749b02465480` |
| `x1s` `boot.img` | 2026-12-11 | 61 865 984 | `8045bc8bd48a51164222496d44275f012d858b50b5d696d254a01fbd278282bf` |
| `x1s` `dtbo.img` | 2026-12-11 | 8 388 608 | `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` |
| `x1s` `build-manifest.xml` | 2026-12-11 | 308 123 | `d5d0912f26b8d17d094d076d056af7f328463ecfa969828527f12c23c5d7ef23` |
| `x1s` `vendor.img` (derived from the ZIP block OTA) | 2026-12-11 | 253 452 288 | `6c2103a13647cba3166ba19744908745ea0db5bb876f116261b48d653195246a` |
| `At30c/HyOS990` archive | `ff2d7bb687b948f8404b62bcdb786b9bf3176b21` | 2 068 420 | `1a847cc6eaceeb774a60016d6f4df2541e4e40137276bf7ba74cedb59470018b` |
| `At30c/HyOS990-kernel` archive | `f3dcfeec57aa66ad35cd3c661cd87fa2c8f1cef2` | 210 043 511 | `ba4cb327756dfbb695b335195144114b1c285e2fbabcc27fb3e7a603c5fe1d07` |
| LineageOS kernel source archive | `1a781d0331ae4bf4dea6d99be05af1df8c333310` | 209 837 528 | `90b74273d5244243d357793644ca2de72eddfd6de9362dc08a2d2645d88117fa` |
| Android Clang `r450784d` archive | tag `android-13.0.0_r13` | 561 417 694 | `bbcb27b25284ed440904f0325453ed809ea41662df7b93ebcdcd2868c70fac2d` |

Anchors: `vendor/etc/selinux/precompiled_sepolicy` (951 840 bytes, SHA-256
`9e96f8ea091affc4bc4dc18144e9791265742c72bcdfac82a5cac713e36af0f3`);
`vendor/etc/selinux/vendor_sepolicy.cil` (423 637 bytes, SHA-256
`92cb11727f28a5d3cc370d7de8fa053147cdf90b53c25c4d2a4fb1409a4320ec`);
Clang tree digest
`70f40583227b77c7b3a28fabd3bbf95eb9aea60ac0361934fdf00576f0b61d4c`
(matches the HyOS990 pin). HyOS990's kernel base is LineageOS `universal9830`
`97369af7bbd66581d3e993fea083f3eed02d3c20`; the 20261211 build uses
`1a781d0331...` (16 media commits ahead, 21 files, no overlap with files
changed by the HyOS990 series). ZIP, archives and toolchain archive were
deleted after extraction.

## 2. What comes from LineageOS 24.0

The vendor is Android 17: `ro.vendor.build.version.release=17`,
`ro.vendor.build.version.sdk=37`, `ro.product.first_api_level=29`,
`ro.board.api_level=202604`; VINTF device manifest 9.0 with
`target-level='7'`.

| Item | LineageOS 24.0 `x1s` vendor |
|---|---|
| SELinux policy | **202604**: `etc/selinux/plat_sepolicy_vers.txt` = `202604`, `genfs_labels_version.txt` = `202604`, manifest `<sepolicy><version>202604</version></sepolicy>` |
| VNDK | **No VNDK version declared**: `ro.vndk.version` is absent from the vendor tree (searched under `vendor/`, `odm/`, `etc/`); the image is built for the current platform and declares `ro.board.api_level=202604`, matching HyOS990's 'Android 17 native ... no VNDK' description |
| Camera | AIDL `android.hardware.camera.provider.ICameraProvider/internal/0`; `etc/vintf/manifest/android.hardware.camera.provider-service.samsung.xml`; `bin/hw/android.hardware.camera.provider-service.samsung` (170 168 B); `lib64/hw/camera.exynos990.so` and `lib/hw/camera.exynos990.so` (42 976 B); `lib64/libexynoscamera3.so` (3 122 944 B); `etc/init/android.hardware.camera.provider-service.samsung.rc` |
| Audio | HIDL `android.hardware.audio@7.1::IDevicesFactory/default` and `android.hardware.audio.effect@7.0::IEffectsFactory/default` (`etc/vintf/manifest.xml`); `bin/hw/android.hardware.audio.service` (22 872 B); `etc/init/android.hardware.audio.service.rc` |
| Telephony | Samsung RIL: `bin/hw/rild` (134 360 B), `bin/hw/sehradiomanager` (48 504 B); `etc/init/vendor.samsung.rilchip.slsi.rc`, `sehradiomanager.rc`; `etc/vintf/manifest/vendor.samsung.hardware.radio_manifest_2_34.xml` (HIDL radio/radio.config/radio.deprecated overrides; AIDL radio v2 `modem/network/voice/config/sim/data/messaging`, v1 `sap`, instances `slot1`/`slot2` and `IRadioConfig/default`) and `vendor.samsung.hardware.sehradio_manifest_2_34.xml` |
| Fingerprint | AIDL `android.hardware.biometrics.fingerprint.IFingerprint/default` version 4; `etc/vintf/manifest/android.hardware.biometrics.fingerprint-service.samsung.xml`; `bin/hw/android.hardware.biometrics.fingerprint-service.samsung` (61 952 B); its `.rc` |
| Graphics | HIDL allocator `@4.0::IAllocator/default`, HIDL mapper `@4.0::IMapper/default` (32+64 passthrough), HIDL composer `@2.4::IComposer/default` (`etc/vintf/manifest.xml`), AIDL Composer3 `android.hardware.graphics.composer3.IComposer/default` v3 (`etc/vintf/manifest/hwc3-default.xml`); `bin/hw/android.hardware.graphics.allocator@4.0-service` (14 536 B), `bin/hw/android.hardware.composer.hwc3-service.slsi` (168 472 B); `lib64/hw/android.hardware.graphics.allocator@4.0-impl.so`, `lib64/hw/android.hardware.graphics.mapper@4.0-impl.so`, `lib64/hw/vulkan.mali.so`; allocator V2 NDK library in `lib/` and `lib64/` |

Other HALs present include keymaster/strongbox, gatekeeper, GNSS 2.1,
Bluetooth audio, Wi-Fi, NFC, secure element, sensors, power, thermal,
memtrack, vibrator, USB, DRM, CAS, neural networks, Codec2
(`samsung.hardware.media.c2-service`) and Lineage health/powershare.

**Graphics fact:** the 20261211 `x1s` vendor already uses gralloc4 (HIDL
allocator/mapper 4.0) and Composer3/HWC3. It has no
`lib64/hw/gralloc.universal990.so`, HIDL allocator 2.0 service or
`libGrallocMapperCamera.so`. HyOS990's `docs/lineage-base.md` reports the
same transition from the 28–29/11 nightly; its graphics install path still
assumes the older gralloc1 vendor.

## 3. What comes from `At30c/HyOS990`

HyOS990 has 25 kernel patches for LineageOS `universal9830` and platform
port modules under `platforms/exynos990/port/`, with device data only for
`y2s` and `y2slte`. There is no `x1s` device entry.

### 3.1 Kernel patches (applied and built)

All 25 patches were applied to a clean tree at `1a781d0331...`; all are
present and the tree matches `At30c/HyOS990-kernel` except for the 16
LineageOS media commits and `HYOS990.md`. The shared `universal9830` base
means the patches apply **without modification** to the `x1s` kernel source;
`arch/arm64/configs/x1s.config` supplies `CONFIG_MODEL_X1S=y`.

| Patch (`patches/kernel/lineage/`) | Files changed | `x1s` applicability |
|---|---|---|
| `0001-HyOS990-A-B-slot-selection.patch` | `fs/proc/cmdline.c`, `init/Makefile`, `init/hyos_ab.c`, `init/main.c` | Applies unchanged |
| `0002-drivers-xiaomi-hypsys_netlink.patch` | `drivers/Kconfig`, `drivers/Makefile`, `drivers/xiaomi/{Kconfig,Makefile}`, `drivers/xiaomi/hypsys_netlink/*` | Applies unchanged |
| `0003-thermal-Xiaomi-thermal_message.patch` | `drivers/thermal/thermal_core.c` | Applies unchanged |
| `0004-kernelsu-KernelSU-Next-legacy-e5f5ec998de8.patch` | 146 files under `drivers/kernelsu/` | Applies unchanged |
| `0005-kernelsu-seccomp-filter_count.patch` | `include/linux/seccomp.h` | Applies unchanged |
| `0006-kernelsu-manual-hooks.patch` | `drivers/Kconfig`, `drivers/Makefile`, `drivers/input/input.c`, `fs/exec.c`, `fs/open.c`, `fs/read_write.c`, `fs/stat.c`, `kernel/reboot.c`, `security/selinux/avc.c` | Applies unchanged |
| `0007-kernelsu-append-the-init-rc-on-a-short-read-at-EOF.patch` | `drivers/kernelsu/` (1 file) | Applies unchanged |
| `0008-HyOS990-diagnostics-CACHE-log-collector-boot-timer-f.patch` | `drivers/samsung/debug/sec_debug_last_kmsg.c`, `drivers/samsung/sec_reboot.c`, `drivers/soc/samsung/exynos-reboot.c`, `init/main.c`, `kernel/reboot.c`, `lib/debug-snapshot-pstore.c` | Applies unchanged |
| `0009-kexec-for-the-ShitBootloader-and-its-diagnostics.patch` | `arch/arm64/configs/exynos9830_defconfig`, `arch/arm64/kernel/head.S`, `arch/arm64/kernel/setup.c`, `init/main.c` | Applies unchanged |
| `0010-configs-hyos990.config-fragment.patch` | `arch/arm64/configs/hyos990.config` | Applies unchanged |
| `0011-failures-and-boot-timer-to-recovery.patch` | `drivers/samsung/debug/sec_debug_last_kmsg.c`, `drivers/samsung/sec_reboot.c`, `drivers/soc/samsung/exynos-reboot.c` | Applies unchanged |
| `0012-hyperos_perf-HyperOS-perf-hints-on-Exynos.patch` | `arch/arm64/configs/hyos990.config`, `drivers/misc/hyperos_perf.c`, `drivers/misc/Kconfig`, `drivers/misc/Makefile` | Applies unchanged |
| `0013-millet-Xiaomi-frozen-framework-on-Exynos.patch` | `drivers/android/binder.c`, `drivers/android/binder_alloc.c`, `kernel/signal.c`, `drivers/xiaomi/{Kconfig,Makefile}`, `drivers/xiaomi/millet/*`, `arch/arm64/configs/hyos990.config`, `include/uapi/linux/millet.h`, `include/linux/millet_hooks.h`, `include/linux/millet.h` | Applies unchanged |
| `0014-hyperos_perf-thermal-scenes-from-thermal_message.patch` | `drivers/thermal/thermal_core.c`, `drivers/misc/hyperos_perf.c` | Applies unchanged |
| `0015-kexec-progress-and-contended-spinlock-in-dram.patch` | `arch/arm64/kernel/machine_kexec.c`, `init/main.c`, `kernel/locking/qspinlock.c` | Applies unchanged |
| `0016-kexec-external-abort-trap.patch` | `arch/arm64/mm/fault.c` | Applies unchanged |
| `0017-pmucal-skip-lpm-init-after-sbl-kexec.patch` | `drivers/soc/samsung/cal-if/pmucal_system.c` | Applies unchanged |
| `0018-kexec-power-on-exynos-power-domains.patch` | `kernel/kexec_core.c`, `drivers/soc/samsung/exynos-pd.c` | Applies unchanged |
| `0019-cachelog-boot-state-for-the-shitbootloader.patch` | `drivers/samsung/debug/sec_debug_last_kmsg.c` | Applies unchanged |
| `0020-ois-mcu-null-camera-core.patch` | `drivers/media/platform/exynos/camera/vendor/mcd/is-ois-mcu.c` | Applies unchanged |
| `0021-hyos-loader-kernel.patch` | `drivers/misc/Kconfig`, `drivers/samsung/debug/sec_debug_last_kmsg.c`, `drivers/soc/samsung/acpm/acpm.c`, `drivers/video/fbdev/exynos/dpu30/decon_core.c` | Applies unchanged (loader-only code inactive unless `CONFIG_HYOS_LOADER`) |
| `0022-pinctrl-exynos-eint-after-domains.patch` | `drivers/pinctrl/samsung/pinctrl-exynos.c` | Applies unchanged |
| `0023-failures-restart-normally-under-the-shitbootloader.patch` | `drivers/samsung/debug/sec_debug_last_kmsg.c`, `drivers/samsung/sec_reboot.c`, `drivers/soc/samsung/exynos-reboot.c` | Applies unchanged |
| `0024-configs-AF_VSOCK-for-Perfetto-traced.patch` | `arch/arm64/configs/hyos990.config` | Applies unchanged |
| `0025-sec_ts-low-power-sensitivity-on-every-entry.patch` | `drivers/input/touchscreen/sec_ts/y79a/sec_ts.c` | Applies unchanged |

**`epoll_pwait2` (syscall 441):** already in the LineageOS base kernel:
`fs/eventpoll.c:2271`, `include/uapi/asm-generic/unistd.h:747`
(`__NR_epoll_pwait2 441`), `arch/arm64/include/asm/unistd32.h:830`.
`patches/kernel/lineage/README.md` lists it as 'Not needed with this kernel
(already present)'. The ExtremeKRNL patch
`patches/kernel/extremekrnl/hyos990/0012-epoll-pwait2.patch` belongs to the
old kernel path. No duplicate patch was added; the built `x1s` kernel
exports `__arm64_sys_epoll_pwait2`.

Device data missing for `x1s`: no `devices/x1s/device.conf`, no
`configs/kernel/lineage/x1s.cfg` and no `x1s` AVB input. The y2s/y2slte DTBO
tables and `configs/avb/vbmeta-SM-G986B.img` must not be reused for `x1s`.

### 3.2 SELinux 30.0 and VNDK 30

| HyOS990 item | Current state / files | Applicability to `x1s` |
|---|---|---|
| SELinux 30.0 generator (`system/SELinux VNDK compatibility`) | Old Samsung-base module mentioned in `README.md`; absent from the current LineageOS module tree | **No**: vendor policy is 202604 and has no `ro.vndk.version` |
| `system_ext/VNDK v30` | Old Samsung-base module; absent from current LineageOS module tree | **No**: no VNDK 30 APEX/property in the LineageOS 24.0 vendor |
| `SELinux genfs on LineageOS` | `platforms/exynos990/port/system/SELinux genfs on LineageOS/{module.conf,apply.sh}` (`VENDOR_BASES=lineage`) | Platform-applicable on the LineageOS base: removes platform genfscon duplicates conflicting with LineageOS `vendor`/`odm` labels under 202604; not x1s-validated |
| `HyperOS SELinux access on LineageOS` | `platforms/exynos990/port/vendor/HyperOS SELinux access on LineageOS/{module.conf,apply.sh,rules.cil}` | Platform-applicable on the LineageOS base: CIL grants from the 30/11/2026 AVC sweep against a 202604 vendor; requires a new AVC sweep on x1s |

### 3.3 AIDL graphics V2/V5

HyOS990 provides `modules/exynos990/graphics_aidl/**`,
`configs/graphics/CMakeLists.txt`, `scripts/graphics_build.sh` and
`platforms/exynos990/port/vendor/AIDL graphics/{module.conf,apply.sh,props.txt,file_contexts.txt}`
(allocator V2, mapper Stable-C, Composer V5). On LineageOS,
`install_lineage()` installs only allocator V2 + mapper Stable-C and
**requires** `lib64/hw/gralloc.universal990.so` and
`hal_graphics_allocator_default_exec`; HWC3 stays the composer.

The `x1s` 20261211 vendor has gralloc4 and HWC3, no
`gralloc.universal990.so`. HyOS990's `docs/lineage-base.md` records the same
incompatibility and an Actions build failure at `vendor/AIDL graphics` with
the 12/12 nightly. Therefore **AIDL graphics V2/V5 does not apply unchanged
to the x1s 20261211 vendor**; the related
`platforms/exynos990/port/vendor/Legacy gralloc on LineageOS/{module.conf,apply.sh}`
(libui HIDL mapper 2.1 and `/dev/ion` patch) also targets the older gralloc
stack and must be ported or retired. Composer V5 is not installed on the
LineageOS path.

### 3.4 Camera MIVI

Files: `platforms/exynos990/port/vendor/Xiaomi MIVI camera/{module.conf,apply.sh,compile.sh,remove.txt,file_contexts.txt,fs_config.txt,files/etc/init/hyos990-micam.rc,files/etc/vintf/manifest/hyos990-micam.xml}`,
`modules/exynos990/micam_adapter/**`,
`scripts/micam_adapter_build.sh`, `scripts/micam_stack.sh`,
`scripts/micam_graphs.pl`, `configs/micam-adapter/CMakeLists.txt`.
`module.conf` is `VENDOR_BASES=lineage`, `BLOBS=rodin nezha`.

Applicability: the x1s vendor contains the Samsung camera HAL3
(`camera.exynos990.so`) targeted by the adapter, so the module is
platform-applicable on the LineageOS base, **but not unchanged for x1s in
practice**: it needs the proprietary `rodin`/`nezha` blobs (fetched by
HyOS990 blob recipes, absent from the GitHub tarballs), and
`hyos_micam.conf` has y2s camera IDs, stream sizes and portrait settings
that must be reviewed for x1s sensors. HyOS990 tested it on `y2slte` only.

### 3.5 Audio HIDL 6.0

Files: `scripts/audio_build.sh`, `scripts/audio_sources.sh`,
`scripts/audio_dependencies.sh`,
`patches/audio/0001-configure-pool-before-start.patch`,
`0002-strictly-hidl-service.patch`, `0003-remove-mediautils-diagnostics.patch`,
`0004-register-exynos-offload.patch`, `configs/audio/{device,host}/CMakeLists.txt`,
`docs/audio-lineage.md`.

This handles the older Samsung-base path and **does not apply unchanged to
x1s on the LineageOS vendor**: `audio_build.sh` reads `ro.vndk.version`,
requires `system_ext/apex/com.android.vndk.v<ver>.apex` and an extracted
Samsung SM-G986B base; the LineageOS vendor has no `ro.vndk.version` and
already ships HIDL audio **7.1** and effect **7.0** (`etc/vintf/manifest.xml`,
`bin/hw/android.hardware.audio.service`). HyOS990's current
`platforms/exynos990/port/vendor/LineageOS/apply.sh` states that the Samsung
vendor HIDL audio part was removed on 29/11/2026.

### 3.6 Other LineageOS-base modules

- `platforms/exynos990/port/vendor/LineageOS/{apply.sh,module.conf,file_contexts.txt,fs_config.txt,bootctl/apply.sh,fingerprint/apply.sh,vibrator/apply.sh}`:
  AOSP boot control HAL for virtual A/B, HyOS990 fingerprint HAL and
  vibrator HAL; gated by `AB=virtual`, `FOD_SENSOR=qbt2000`,
  `HAPTICS=cs40l25`; no x1s device config exists.
- `platforms/exynos990/port/vendor/HyperOS partitions on LineageOS/{module.conf,apply.sh}`:
  adds `odm`, `mi_ext`, `system_dlkm`, `vendor_dlkm` and mi_ext overlays to
  `fstab.exynos990`; uses the HyperOS donor `fstab.qcom`.
- `platforms/exynos990/port/vendor/Virtual A-B/{module.conf,apply.sh}`,
  `platforms/exynos990/port/product/Virtual A-B/{module.conf,props.txt}`,
  `platforms/exynos990/port/mi_ext/OTA A-B partitions/{module.conf,props.txt}`:
  slotselect and HyperOS A/B properties; depends on donor props.
- `platforms/exynos990/port/vendor/64-bit only ABI/{module.conf,props.txt}`,
  `platforms/exynos990/port/odm/64-bit only ABI/{module.conf,props.txt}`:
  arm64-only app ABI and zygote64 properties; no x1s validation yet.
- Additional platform modules under `platforms/exynos990/port/` cover
  Xiaomi perf/touch/charge/display-feature HALs, fingerprint, NFC, Dolby and
  display properties; they are shared Exynos 990 modules awaiting x1s
  validation.

## 4. Kernel application and build

The 25 patches were applied to a clean tree at `1a781d0331...`; all are
present and no x1s-specific rewrite was needed. Configuration:
`exynos9830_defconfig x1s.config hyos990.config`, with
`CONFIG_MODEL_X1S=y`, `CONFIG_KSU=y`, `CONFIG_KSU_MANUAL_HOOK=y`,
`CONFIG_HYOS_PERF=y`, `CONFIG_MILLET=y`, `CONFIG_MI_HYPSYS_NETLINK=y`,
`CONFIG_VSOCKETS=y`, `CONFIG_VIRTIO_VSOCKETS=y`, `CONFIG_KEXEC=y` and
`CONFIG_TRACE_GPU_MEM=y`. Compiler: Android Clang r450784d (`clang version
14.0.6`, LLD 14.0.6; tree digest matches the pin). Host helpers absent from
the VM (Bison, Flex, m4, bc, cpio, libssl-dev headers) were extracted
locally for the build and removed with the build directory and toolchain
afterwards.

| Output | Size (bytes) | SHA-256 |
|---|---:|---|
| `Image` (Linux `4.19.325-cip126-st10`, clang 14.0.6) | 43 507 728 | `126f1526cdd48e8f6ccf54cfabc9f1cf12ec78ac3f62ea55dfd1f727f4355d08` |
| `boot-hyos990-x1s.img` (repacked from the LineageOS 20261211 `x1s` boot; fstab rebuilt in `docs/SETTINGS.md`) | 46 051 328 | `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56` |

`System.map` contains `__arm64_sys_epoll_pwait2`
(`ffffff8008352670 T __arm64_sys_epoll_pwait2`). Boot verification of
`work/out/boot-hyos990-x1s.img`: magic `ANDROID!`, header version 2,
`header_size=1660`, `page_size=2048`, `kernel_size=43 507 728` (byte-identical
to `work/out/Image`), `ramdisk_size=2 195 608` and `dtb_size=342 016`
(kernel and DTB section preserved byte-for-byte; the ramdisk was rebuilt to
add `odm` and `mi_ext` to the first-stage fstab, see `docs/SETTINGS.md`),
header ID recomputed as SHA-1 of kernel + ramdisk + second + recovery_dtbo +
dtb. Total size is **46 051 328 < 61 865 984 bytes** (margin 15 814 656).
The output has no AVB footer/signature (the original LineageOS boot had
`AVBf` at offset 61 865 920; replacing the kernel invalidates it) and was
not flashed or tested on a phone. `dtbo.img` was not rebuilt; the LineageOS
`x1s` `dtbo.img` is retained because HyOS990 has no `x1s` DTBO table. After
verification, `work/build/kernel-x1s/`, `work/tools/` and the duplicate
`work/src/HyOS990-kernel/` were removed; 42 GB remain free.

## 5. What remains to do on the vendor for HyperOS

1. Create an `x1s` device configuration (model SM-G981B, panel/FOD geometry,
   haptics, NFC, eSIM/slots, `AB=virtual`, partition sizes,
   `KERNEL_DEVICE_FRAGMENT=x1s.config`, `x1s` DTBO table and AVB inputs);
   do not reuse y2s/y2slte tables or `vbmeta-SM-G986B.img`.
2. Port or retire the AIDL graphics V2 / Legacy gralloc modules for the
   LineageOS 20261211 vendor: keep the vendor's gralloc4 + HWC3/Composer3 or
   adapt the install path to the new stack.
3. Re-audit SELinux against policy 202604 with the genfs cleanup and
   HyperOS CIL grants, then collect fresh AVCs on x1s; no 30.0.cil/VNDK 30
   mapping is needed.
4. Validate HyperOS audio with the LineageOS HIDL 7.1 / effect 7.0 HAL;
   do not reuse the HIDL 6.0 script that requires `ro.vndk.version` and a
   Samsung extraction.
5. Wire MIVI camera for x1s: fetch/verify proprietary `rodin` and `nezha`
   blobs, review `hyos_micam.conf` camera IDs/stream sizes for x1s sensors,
   and validate on device (or keep the LineageOS Samsung camera provider).
6. Add HyperOS partitions (`odm`, `mi_ext`, `system_dlkm`, `vendor_dlkm`),
   mi_ext overlays, `slotselect`, boot control HAL, A/B props and x1s AVB;
   check the fstab against the x1s `super` layout and donor `fstab.qcom`.
7. Port remaining vendor HALs/services to x1s: fingerprint, touch/display/
   touchfeature, charge/perf HAL, NFC, eSIM, telephony (Samsung RIL), 64-bit
   ABI, and x1s boot/ramdisk/DTB/AVB handling.
8. Assemble/test images in a later step: build EROFS partitions and
   `super.img`, then attempt first boot on a real x1s. This piece builds no
   EROFS image, no `super.img`, no ZIP and flashes nothing.

## 6. Credits and licences

`At30c/HyOS990` and `At30c/HyOS990-kernel`: GPL-3.0-or-later (kernel
patches GPL-2.0; KernelSU-Next GPL-2.0). Credit: `At30c`.
LineageOS 24.0 `x1s` artifacts and source: LineageOS project and
contributors; proprietary blobs remain under their own licences.
Android Clang `r450784d`: Android Open Source Project. No boot on `x1s` is
claimed.
