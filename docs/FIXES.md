# HyperOS 4 x1s (`SM-G981B`) — applied fixes and remaining exclusions

**Device:** Samsung Galaxy S20 `x1s` (`SM-G981B`, Exynos 990, firmware
`G981BXXSNHYB1`, SWREV 23, TWRP ArtisanROM 3.7.1_12).  
**Base OTA:** Xiaomi 17 Global `pudding_global` HyperOS 4
`OS4.0.1.0.XPCMIXM` (Android 17, SDK 37).  
**Vendor / kernel base:** LineageOS 24.0 `x1s` nightly 2026-12-11 and
LineageOS 4.19.325 kernel with the 25 `At30c/HyOS990` patches.  
**Repository base:** `camzzz67/hyperos4-s20`, branch `fixes/refusals` from
`main` `db97c048b94c362734efb8ed994ee753689fcead`.  
**Date:** 15 December 2026.

This branch applies the five missing HyperOS 4 fixes identified in
`docs/EXTERNAL-RESEARCH.md` (branch `research/external-sources`) and preserves the settings and
branding already proven for the port. No phone was used, nothing was flashed,
and no release was published. All checks below are offline measurements on the
built images and archives; confirmation on a physical `x1s` is still expected.

## 1. Fix summary, files and source commits

| # | Fix | Build files / installed paths | Upstream source and commit | Branch commit |
|---|---|---|---|---|
| 1 | BPF locks on kernel 4.19 | `work/bpf/{netbpfload,libnetd_updatable.so,netd.o,netd_funcs.o}`; patched `service-connectivity.jar` and rebuilt APEX installed as `/system/apex/com.android.tethering.apex` inside `work/out/system.img` | `At30c/HyOS990` module `platforms/exynos990/port/system/BPF on kernel 4.19` at `ff2d7bb687b948f8404b62bcdb786b9bf3176b21`; base `tethering_legacy` from `At30c/ShitStockModOrSomething` (GPL-3.0-or-later) | `90ddb113acd1a3ba83694d94a82bce15888900d1` |
| 2 | QBT2000 fingerprint HAL and x1s FOD geometry | `work/build/fp_hal/vendor/bin/hw/android.hardware.biometrics.fingerprint-service.samsung`, its rc and VINTF manifest, `/vendor/build.prop`, `/vendor/etc/hyos-fingerprint/*` | `At30c/HyOS990` commit `00ce229bf02e299621155060a0efb0d94a941a85`; module `modules/exynos990/fingerprint`; LineageOS HAL base `c2813c53` | `90ddb113acd1a3ba83694d94a82bce15888900d1` |
| 3 | Xiaomi `IDisplayFeature` HAL and `hyos_displayfeature` SELinux domain | `work/build/displayfeature/vendor/bin/hw/vendor.xiaomi.hardware.displayfeature-service.hyos990`, rc, VINTF manifest, vendor policy/property contexts | `At30c/HyOS990@ff2d7bb687b948f8404b62bcdb786b9bf3176b21`: `modules/exynos990/displayfeature/displayfeature_service.cpp`, `platforms/exynos990/port/vendor/Xiaomi display feature HAL`, `platforms/exynos990/port/vendor/Display feature properties on LineageOS` | `90ddb113acd1a3ba83694d94a82bce15888900d1` |
| 4 | Broadcom Wi-Fi SAE overlay | `/product/overlay/AospWifiResOverlay.apk` and `/product/overlay/AospWifiResOverlay_mainline.apk` inside `work/out/product.img` | `At30c/HyOS990` commit `dc43ae032cfdab862710660b2c5a68a3b97a7d2f`; module `platforms/exynos990/port/product/Broadcom Wi-Fi WPA3` | `90ddb113acd1a3ba83694d94a82bce15888900d1` |
| 5 | HyperOS performance HAL, service, VINTF and `hyos_perf` domain | `work/build/perf/vendor/bin/hw/vendor.hyos990.perf-service`, rc, two VINTF manifests, vendor policy and ueventd rule; kernel `CONFIG_HYOS_PERF=y` | `At30c/HyOS990@ff2d7bb687b948f8404b62bcdb786b9bf3176b21`: `modules/exynos990/hyperos_perf/hal/hyperos_perf_hal.cpp`, kernel patches `0012` and `0014` (`modules/exynos990/hyperos_perf/hyperos_perf.c`) | `90ddb113acd1a3ba83694d94a82bce15888900d1` |
| — | Preserved settings, branding and boot fstab | Product overlays, `hyperos4_defaults.sh`/rc, `mi_ext/etc/build.prop`, `work/out/boot-hyos990-x1s.img` | Repository `docs/SETTINGS.md`, `tools/boot/rebuild-boot.py`, `assets/*` | `90ddb113acd1a3ba83694d94a82bce15888900d1` |

`90ddb113acd1a3ba83694d94a82bce15888900d1` is the integration commit on
`fixes/refusals` that adds these fixes and this document; every fix above is
part of that integration commit.
The upstream commits are the source revisions the ported code and binary
patterns come from. The binaries and images under `work/` are build outputs and
are not stored in git (`.gitignore` excludes `work/`).

## 2. BPF locks on kernel 4.19 (priority 0)

### Measured cause

The HyperOS 17 connectivity module (`com.android.tethering`) refuses Linux 4.19
in four places. Searches of the HyperOS partitions found the locks only in the
tethering APEX:

- `bin/netbpfload`: quarterly platform checks require kernel 5.4 (25Q2), 5.10
  (25Q4) and 5.15 (26Q4). On 4.19 the loader reaches
  `reboot_on_failure reboot,bpfloader-failed`.
- `lib64/libnetd_updatable.so`: the 25Q2 check requires kernel 5.4 at `netd`
  startup, which aborts `netd`.
- `etc/bpf/mainline/netd.o`: the two `4_19` program definitions
  (`ingress_stats_4_19_t`, `egress_stats_4_19_t`) carry a maximum API level of
  3600 (Android 16); the loader rejects them on Android 17 and `netd` aborts
  because pinned programs are missing.
- `javalib/service-connectivity.jar`: two 5.10+ ring-buffer consumers
  (`LocalNetEventListener` and the loopback event consumer) abort
  `system_server` when the programs are skipped on 4.19.

The patterns were verified against the `pudding` `OS4.0.1.0` binaries. The
`OS4.0.1` binary layout differs from the `OS4.0.5.0` addresses documented in
the upstream HyOS990 module, so the offsets below are the measured `pudding`
OS4.0.1 offsets.

### Applied changes

- `work/bpf/netbpfload` (102,400 bytes, SHA-256
  `61422de7b89c509c428f4452e0b726a07712b511808ba7a820da921a8c7ff2ea`):
  three conditional branches are replaced by unconditional branches so the
  error path is never taken while the real kernel version still selects the
  4.19 program variants:
  - `0xa570`: `tbz w11, #0, 0xa594` -> `b 0xa594`;
  - `0xa5a4`: `tbz w10, #0, 0xa5bc` -> `b 0xa5bc`;
  - `0xa5cc`: `tbz w8, #0, 0xa5f0` -> `b 0xa5f0`.
- `work/bpf/libnetd_updatable.so` (103,160 bytes, SHA-256
  `d4a16f42ff36416d86bc44bc2d5b8ae66c47b959ae2b38b0b69b8d258d6e6ecb`):
  - `0x92f4`: `tbz w8, #0, 0x9684` -> `b 0x9684`.
- `work/bpf/netd.o` (460,272 bytes, SHA-256
  `05cc78cebc8b6fe0b5203096f4cd0246a9bb9eeb2ee3c72cdf2d0dad8d865b24`):
  the two matching `.android_progs` records (file offsets `0x2944c` and
  `0x29b54`) change their maximum API field from 3600 (`10 0e 00`) to 65536
  (`00 00 01`).
- `work/bpf/netd_funcs.o` (226,968 bytes, SHA-256
  `57673f6f01f0ac28a4fa321ef844663bec932be31bbc66c8192cd5589fc16ebe`):
  no change was needed; no `3600` record exists in its `.android_progs`
  section and the file is byte-identical to the stock APEX file.
- The patched `service-connectivity.jar` (2,296,177 bytes, SHA-256
  `09a6af4f416cbf5612e596cd8583d94e3903f63e109e569ac8cba4128d5958b9`):
  `ConnectivityService$Dependencies.getLocalNetEventListener(...)` returns
  `null`, and the call to `BpfEventPoller.nativeInitLoopbackEventConsumer()` is
  removed (only the native declaration remains).
- The patched files were written into the ext4 APEX payload, re-packed with
  AVB `Sha256Rsa4096`, hash tree without FEC, property
  `apex.key=com.android.tethering`, and signed as an APEX container with the
  public AOSP platform key (certificate SHA-256
  `c8a2e9bccf597c2fb6dc66bee293fc13f2fc47ec77bc6b2b0d52c11f51192ab8`).
  The `apex_pubkey` entry matches `work/keys/avb.avbpubkey` (SHA-256
  `7728e30f50bfa5cea165f473175a08803f6a8346642b5aa10913e9d9e6defef6`).
- The final APEX installed at `/system/apex/com.android.tethering.apex` is
  30,290,472 bytes, SHA-256
  `d863990d289303d3fcdbdcf6c42421ebeaf40c0efb204b2d0242a2bfb407ca9d`. Its
  `apex_payload.img` is 30,027,776 bytes, SHA-256
  `1ae93e85bc8117bc23e8febe8e1e2f22e11284c36fa8a69f211b3d3e3cad677b`,
  and `e2fsck -fn` passes on the payload (88 files,
  7266/7271 blocks), apksigner reports a valid v3 signature, zipalign verifies
  4-byte alignment and the 4096-byte payload alignment.
- Installed as uncompressed `/system/apex/com.android.tethering.apex`
  (mode 0644, SELinux `system_file`); the stock compressed
  `/system/apex/com.google.android.tethering_compressed.apex` and the six
  dexpreopt files of `service-connectivity.jar`
  (`apex@com.android.tethering@javalib@service-connectivity.jar@classes.{odex,odex.fsv_meta,vdex,vdex.fsv_meta,art,art.fsv_meta}`
  under `/system/framework/oat/arm64/`) are removed. `apexd` trusts a
  pre-installed APEX through the `apex_pubkey` it carries.

## 3. QBT2000 fingerprint HAL and x1s FOD geometry

### Measured cause

The LineageOS Samsung AIDL HAL reports the QBT2000 capture events internally
(`SEM_FINGERPRINT_EVENT_CAPTURE_STARTED` 10002, `FINGER_LEAVE` 10004/10007).
HyperOS expects the Xiaomi convention `onAcquired(VENDOR, 22)` (finger down)
and `onAcquired(VENDOR, 23)` (finger up), and expects
`vendor.xiaomi.hardware.fingerprintextension.IXiaomiFingerprint/default` next
to `IFingerprint`; without these, new fingerprint enrollment fails. After the
first fingerprint, the trustlet rejects enrollment with error 48 when no CBGE
calibration bin is close to the current sensor temperature; forced calibration
`ro.vendor.fingerprint.force_calibrate=true` (plus a request from
`Session::generateChallenge`) creates the bin before enrollment.

### Applied changes

- Source: `work/src/HyOS990/modules/exynos990/fingerprint/` on the LineageOS
  HAL base (`hardware/interfaces` `a0221f11`, Samsung HAL `c2813c53`). The HAL
  translates capture events to 22/23, implements
  `IXiaomiFingerprint` V1, sends sec_ts FOD reader-mode commands before
  enrollment and authentication, and logs Samsung events. The legacy token now
  has a defined version byte.
- Final stripped binary
  `/vendor/bin/hw/android.hardware.biometrics.fingerprint-service.samsung`:
  78,160 bytes, SHA-256
  `73207a2decfd559248f11cbb9de4bfdcea829a2c493d6a9d2358ad453585f6ac`
  (mode 0755, uid 0, gid 2000, SELinux
  `hal_fingerprint_default_exec`). Build details are in
  `work/build/fp_hal/BUILD-REPORT.md`; the final image contains the stripped
  binary, whose size and hash differ from the unstripped build artifact listed
  in that report.
- Init file `/vendor/etc/init/android.hardware.biometrics.fingerprint-service.samsung.rc`
  (SHA-256 `abfe4cf40b5e693a5a0d27ac53ea60b98ebc43f2a37ca52293fd52a5349fc8f7`)
  and VINTF manifest
  `/vendor/etc/vintf/manifest/android.hardware.biometrics.fingerprint-service.samsung.xml`
  (SHA-256 `73a4e361b016d86bbdc7b618c59c544c9db87b316e773750bfa10895eba7766d`)
  declare `IFingerprint/default` (AIDL V4) and
  `IXiaomiFingerprint/default`.
- x1s geometry taken from the stock `vendor/build.prop` line
  `ro.vendor.fingerprint.sensor_location=720|2500|150`:
  center `(720, 2500)`, 9 mm icon = 186 px (`627,2407` size 186x186), touch
  rectangle `566,2346,874,2655`. Added lines in `/vendor/build.prop`:

  ```
  persist.vendor.sys.fp.vendor=qbt2000
  ro.hardware.fp.fod.c=true
  ro.hardware.fp.fod=true
  persist.vendor.sys.fp.fod.location.X_Y=627,2407
  persist.vendor.sys.fp.fod.size.width_height=186,186
  ro.vendor.mi_sf.disable_mifod_flag=true
  ro.vendor.fingerprint.tsp_fod_rect=566,2346,874,2655
  ro.vendor.fingerprint.force_calibrate=true
  ```

- Provenance files installed under `/vendor/etc/hyos-fingerprint/`:
  `ORIGIN.txt`, `NOTICE`, `SHA256SUMS`.
- SELinux: `HYOS990-FPPROP` and `HYOS990-FPHAL` blocks added to
  `vendor_sepolicy.cil`; `vendor_fp_prop` and `vendor_fp_info_prop` contexts
  appended to `vendor_property_contexts`; service context
  `vendor.xiaomi.hardware.fingerprintextension.IXiaomiFingerprint/default ->
  hyos_fingerprint_ext_service`; existing sec_ts reader-mode and FIFO access
  granted to `hal_fingerprint_default`.

Upstream device validation: enrollment, unlock and AOD unlock passed on
`y2slte` (HyOS990 `docs/fingerprint-hal.md`); x1s geometry and calibration are
calculated from the stock x1s properties and require phone confirmation.

## 4. Xiaomi display feature HAL (`hyos_displayfeature`)

### Measured cause

HyperOS binds
`vendor.xiaomi.hardware.displayfeature_aidl.IDisplayFeature/default` for
adaptive colour, vivid/sRGB, reading mode, grayscale and white balance. The
LineageOS vendor has no such service. Samsung exposes these controls through
the mDNIe sysfs nodes `/sys/class/mdnie/mdnie/{mode,night_mode,whiteRGB,accessibility}`.
The reading-mode ramp is sent by HyperOS as a 0..255 value in small steps; the
upstream HAL was fixed to use one 0..255 scale and write only on level
changes (the first build flickered between two scales).

### Applied changes

- Source `work/src/HyOS990/modules/exynos990/displayfeature/displayfeature_service.cpp`;
  module `Xiaomi display feature HAL` and `Display feature properties on
  LineageOS` from `At30c/HyOS990`.
- Built binary
  `/vendor/bin/hw/vendor.xiaomi.hardware.displayfeature-service.hyos990`:
  291,456 bytes, SHA-256
  `56dc831dca0808c3b06e10904fc7dcb2b6130dcb9d6a77d113a16e742430e756`
  (mode 0755, uid 0, gid 2000, SELinux `hyos_displayfeature_exec`).
- `/vendor/etc/init/hyos990-displayfeature.rc` starts service
  `vendor.hyos-displayfeature` as user/group `system` with
  `interface aidl vendor.xiaomi.hardware.displayfeature_aidl.IDisplayFeature/default`;
  `/vendor/etc/vintf/manifest/vendor.xiaomi.hardware.displayfeature-hyos990.xml`
  declares AIDL V2 `IDisplayFeature/default`.
- Mode mapping: adaptive -> `mode 4`, vivid -> `mode 0`, sRGB -> `mode 2`,
  eye-care value -> `night_mode "1 <level>"`, warm/standard/cool ->
  `whiteRGB` offsets, texture colour 2 / monochrome -> `accessibility 4`
  (grayscale). Unmapped modes are logged only (tag `HyOS-DisplayFeature`).
- SELinux: `hyos_displayfeature` domain, `hyos_displayfeature_exec` and
  `hyos_displayfeature_service` types, file/service contexts, and
  `vendor_displayfeature_prop` with 163 property contexts. Grants cover
  `servicemanager`, `vendor_init_202604`, `system_server_202604`,
  `surfaceflinger_202604`, `hal_graphics_composer_default`, apps, shell and
  the HAL for property reads/writes, plus mDNIe node access.
- SELinux policy compiled to binary version 30 (`MLS 8 symbols 7 ocons`) with
  `secilc` 3.12 and platform policy `202604`; output
  `/vendor/etc/selinux/precompiled_sepolicy` is 1,227,789 bytes, SHA-256
  `11d5fe53ce1f35f5c0a00487d1d9015faecee9aa676c36d1e2e184e93d5b2963`.
  The three stock `precompiled_sepolicy.*.sha256` files are preserved
  byte-for-byte.

Upstream device validation: reading mode, colour and grayscale passed on
`y2slte` (HyOS990 `docs/displayfeature-aidl.md`); x1s phone confirmation is
expected.

## 5. Broadcom Wi-Fi SAE overlay

### Measured cause

The stock `pudding` product overlays `WifiResCommon_Sys.apk` and
`WifiResCommonMainline_Sys.apk` set
`config_wifiSaeUpgradeOffloadEnabled=true`, the Xiaomi Qualcomm path. The
`x1s` uses Broadcom BCM4375B1 with the converged `wpa_supplicant` SAE path;
leaving the Qualcomm offload flag enabled breaks WPA3 and WPA2/WPA3 mixed
networks. The AOSP default is `false`.

### Applied changes

- Rebuilt the two Xiaomi resource overlays after changing the resource:
  - `/product/overlay/AospWifiResOverlay.apk`: 8,339 bytes, SHA-256
    `1e201d8f472cf7470f06612a412742f2c4509d8c4961e633f35ab6c193917bae`;
    package `com.android.wifi.resources.xiaomi`, target
    `com.android.wifi.resources`, priority 1024, targetName
    `WifiCustomization`;
  - `/product/overlay/AospWifiResOverlay_mainline.apk`: 8,339 bytes, SHA-256
    `7e0d1a9f40be6abc5791db6fa07332593d5e2d08fafd999ac8e4e67882697306`;
    package `com.google.android.wifi.resources.xiaomi`, target
    `com.google.android.wifi.resources`, priority 1024, targetName
    `WifiCustomization`.
- Both declare `bool/config_wifiSaeUpgradeOffloadEnabled = false` (verified
  with `aapt2 dump resources`), are mode 0644 / SELinux `system_file`, and
  are signed with the same public AOSP platform key (v3 signature).
- The stock `WifiResCommon_Sys.apk` and `WifiResCommonMainline_Sys.apk`
  (12,638 bytes each) remain in `/product/overlay/`; the higher-priority
  `x1s` overlays (1024) override the resource to `false`.

Upstream validation: fixed WPA2/WPA3 and mixed networks on `y2slte`
(At30c/HyOS990 commit `dc43ae0`, issue #2 reported by `bbeguinstl`); x1s
phone confirmation is expected.

## 6. HyperOS performance HAL, service, VINTF and `hyos_perf`

### Measured cause

HyperOS looks up the Qualcomm/Xiaomi performance services
`vendor.qti.hardware.perf2.IPerf/default` and
`vendor.xiaomi.hardware.uniperf.IUniperf/default`; the LineageOS vendor only
provides the AOSP Pixel power HAL. On the upstream `y2s` port, 6 minutes of
uptime produced 567 lookups of `IPerf` and 35 of `IUniperf`. The Exynos 990
kernel has the `hyperos_perf` driver (kernel patches `0012` and `0014`,
`CONFIG_HYOS_PERF=y`) exposing timed PM QoS floors for the CPU clusters, GPU
and MIF, EMS boost and six behaviour classes (touch, scroll, anim, launch,
heavy, lock), plus thermal scene counters from `thermal_message/sconfig`.

### Applied changes

- Built binary `/vendor/bin/hw/vendor.hyos990.perf-service`: 296,136 bytes,
  SHA-256
  `cdfc51dc2038c2ca3dcb62c7633205ac61c47a516ffb31fe735cd5ea0eb1bb81`
  (mode 0755, uid 0, gid 2000, SELinux `hyos_perf_exec`). It implements
  `IPerf` (17 transaction codes) and `IUniperf` (18 transaction codes) over
  raw `libbinder_ndk`, forwards each hint to the kernel driver with one write,
  returns neutral answers to queries, and keeps handles locally.
- `/vendor/etc/init/hyos990-perf.rc` starts service `vendor.hyos-perf` with
  both AIDL interfaces;
  `/vendor/etc/vintf/manifest/vendor.qti.hardware.perf2-hyos990.xml` and
  `/vendor/etc/vintf/manifest/vendor.xiaomi.hardware.uniperf-hyos990.xml`
  declare the two HALs.
- `/vendor/etc/ueventd.rc` adds
  `/dev/hyperos_perf 0660 system system`.
- SELinux: `hyos_perf` domain, `hyos_perf_exec`, `hyos_perf_service` and
  `hyos_perf_device` types; file contexts for the binary and `/dev/hyperos_perf`;
  service contexts for both interfaces; rules for `servicemanager`,
  `system_server_202604`, `radio_202604`, `appdomain`, `vendor_perfservice`,
  `audioserver_202604` and logd/logdw sockets; property/file/process access is
  included in the compiled policy. No Qualcomm/Xiaomi frequency values were
  copied; the Exynos PM QoS and EMS values are the HyOS990 Exynos choices.
- The built kernel (`work/build/kernel-x1s/arch/arm64/boot/Image`, 43,507,728
  bytes, SHA-256
  `126f1526cdd48e8f6ccf54cfabc9f1cf12ec78ac3f62ea55dfd1f727f4355d08`)
  contains `CONFIG_HYOS_PERF=y`, `CONFIG_BPF_SYSCALL=y`, `CONFIG_CGROUP_BPF=y`,
  `CONFIG_BPF_JIT=y`, `CONFIG_BPF_JIT_ALWAYS_ON=y`,
  `CONFIG_EROFS_FS=y`, `CONFIG_KSU=y`, `CONFIG_MILLET=y` and
  `CONFIG_VSOCKETS=y`.

Upstream state: the HAL and policy were built and policy-checked but not
device-validated; performance benefit on `x1s` remains to be measured.

## 7. Preserved settings, branding and boot image

- `mi_ext` `/etc/build.prop` line 42 contains the already-proven branding
  `ro.mi.os.version.incremental=for x1s by tt:@flobrg59`.
- New product overlays signed with the same AOSP platform key (static, priority
  10000):
  - `/product/overlay/HyperOS4FrameworkOverlay.apk` (8,339 bytes, SHA-256
    `bf07b292d42c05a0d842eb1d1cc9c2e413d8123530b988bb544960f632a85958`),
    target `android`, sets `config_defaultPeakRefreshRate=120` and
    `config_defaultRefreshRate=60`;
  - `/product/overlay/HyperOS4SettingsProviderOverlay.apk` (8,339 bytes,
    SHA-256 `df7855a22d60c173064ae269f6b98d4d40aec4753233d1d4bdeac9a9993b2b61`),
    target `com.android.providers.settings`, sets
    `def_window_animation_scale` and `def_window_transition_scale` to 0.85.
- `/product/etc/hyperos4_defaults.sh` (executable) and
  `/product/etc/init/init.hyperos4_defaults.rc` apply on first boot after
  `sys.boot_completed=1`, only when `animator_duration_scale` is null:
  `window_animation_scale=0.85`, `transition_animation_scale=0.85`,
  `animator_duration_scale=0.85`, `disable_window_blurs=0`,
  `peak_refresh_rate=120.0`, `min_refresh_rate=120.0`.
- `work/out/boot-hyos990-x1s.img` is 46,051,328 bytes, SHA-256
  `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56`.
  It replaces the LineageOS kernel with the built 4.19.325 `x1s` Image, keeps
  the second, recovery_dtbo and dtb sections byte-for-byte, and rebuilds the
  LZ4-legacy ramdisk (1,834,424 -> 2,195,608 bytes) with the first-stage fstab
  additions:

  ```
  odm     /odm                erofs ro wait,logical,first_stage_mount
  mi_ext  /mnt/vendor/mi_ext  erofs ro wait,logical,first_stage_mount,nofail
  ```

  Ramdisk entries stay 16 of 16; only
  `system/etc/fstab.exynos990` changes. The kernel extracted from the final
  boot image matches the built Image (43,507,728 bytes, SHA-256
  `126f1526cdd48e8f6ccf54cfabc9f1cf12ec78ac3f62ea55dfd1f727f4355d08`).

## 8. Rebuilt images, `super.img` and zip verification

All six EROFS images were rebuilt with erofs-utils 1.8.1 and
`--tar=f -zlz4hc -E legacy-compress -T 1230768000 -U <uuid>` (the 4.19
readable legacy layout: `feature_compat=0x7`, `feature_incompat=0x0`,
layouts 0/1/2). Each image passed `fsck.erofs -d2`, full extraction and
metadata/content verification against the stock metadata with 0 metadata
differences and 0 content differences:

| Image | Size (bytes) | SHA-256 | Entries | UUID |
|---|---:|---|---:|---|
| `system.img` | 744,517,632 | `b4e339346e8aa65d51fe268532207180e298ef2cabb9a5b6374a95de1d3b1698` | 3,655 | `c11a7c13-3e67-540b-b464-d10f5256acbe` |
| `system_ext.img` | 719,745,024 | `b5c6a7c5a82207402740f194d23f85f80b2c9b67ecae0ecc5c091e86dbf7d8f0` | 3,174 | `7ed19b50-4d8e-5572-a783-6ca35f56fa4f` |
| `product.img` | 3,873,394,688 | `3a04ea4b77e2e5ce3d85a53988340d6e1a5661e3b955774a6c58b701a2d1a418` | 2,216 | `e095760e-2968-533c-9aac-0c0338e504fe` |
| `mi_ext.img` | 1,202,286,592 | `8f5247c48e084a9dbc72c8197a60ca09fb0ac6cd104df13dd876c9a8e768c656` | 351 | `9e3d169a-6b13-5ec3-b3f6-4be8afde2f3c` |
| `vendor.img` | 249,774,080 | `1a2a9a8e9056394da5053208689ef4fc7a5af1094934f74d269a962d44f1aee5` | 1,368 | `941cbd8e-ce28-54e0-8a0f-c75e5d9843f0` |
| `odm.img` | 8,192 | `6b97896e6a9f6906317f05ec6a4ea0bc5ffd495da1006f9291a68db623bc3a9b` | 13 | `279f297e-5a3a-584a-9003-fae66731c0ec` |

`system` drops the old compressed APEX and six stale OAT files and adds the
new APEX (3,655 entries). `product` adds two overlays and two settings files and
replaces two Wi-Fi overlays (2,216 entries). `mi_ext` changes
`/etc/build.prop` (351 entries). `vendor` adds the three HAL binaries, their rc
and VINTF files, `/etc/hyos-fingerprint/`, and updates `build.prop`, SELinux
policy/contexts, `ueventd.rc` and `precompiled_sepolicy` (1,368 entries);
`system_ext` and `odm` are rebuilt unchanged. New binary permissions and SELinux
labels are preserved: display/perf executables `0755 0:2000` with
`hyos_displayfeature_exec`/`hyos_perf_exec`; fingerprint binary `0755 0:2000`
with `hal_fingerprint_default_exec`; configs/manifests and
`/vendor/etc/hyos-fingerprint` under `vendor_configs_file`.

`super.img` (6,793,723,904 bytes of partition data, `main` group, six readonly
partitions, 52 MiB margin) is 9,382,658,048 bytes, SHA-256
`2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e`:
`system` 745,537,536, `system_ext` 720,371,712, `product` 3,873,439,744,
`mi_ext` 1,202,716,672, `vendor` 250,609,664, `odm` 1,048,576 bytes.
`tools/super/make-super.sh` wrote and read back the table with `lpdumps` and
`lp-read.py`; `check-super.sh` carries `EXPECTED=9382658048`.

Final zip `work/HyperOS4-S20.zip` has the nine expected entries
(`super.img`, `boot.img`, `dtbo.img` stored; the six text/script entries
deflated), size **9,437,106,850 bytes**, SHA-256
`f243579f02cd2c12c6553fd591c7c8f1ba76ad408a2956343d7b511763a046b6`, MD5
`e833e6a03043ef5b538d30d569a87ab0`. `dtbo.img` is the LineageOS 24.0 `x1s`
image 8,388,608 bytes, SHA-256
`a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf`.
`FLASH-INFO.txt` (2,603 bytes) was regenerated with final sizes/hashes, log and
backup paths, error codes 0/3/10-12/30-46, and the wording that phone
confirmation is expected on a physical x1s. `bash tools/audit-zip.sh
work/HyperOS4-S20.zip` returned **AUDIT: PASS — 29 check(s) passed, 0 blocking
problem(s)**.

**Independent re-verification (fresh extraction, 15 December 2026).** The zip
was re-extracted into a fresh folder and checked without relying on the
intermediate files. Re-measured results: size **9,437,106,850 bytes**, SHA-256
`f243579f02cd2c12c6553fd591c7c8f1ba76ad408a2956343d7b511763a046b6`, MD5
`e833e6a03043ef5b538d30d569a87ab0`; `FLASH-INFO.txt` and `images.sha256`
sums match the zip. The active `super.img` table is the one recorded in
`docs/SUPER-ASSEMBLY.md` (not the old section 4 offsets): `system`
745,537,536 bytes at sector 2048, `system_ext` 720,371,712 at 1,458,176,
`product` 3,873,439,744 at 2,865,152, `mi_ext` 1,202,716,672 at 10,430,464,
`vendor` 250,609,664 at 12,779,520, `odm` 1,048,576 at 13,268,992; group
`main` maximum 9,435,086,848, total data 6,793,723,904, last extent ends at
byte 6,794,772,480 and the 2,587,885,568-byte tail is all zero. All six
partitions were extracted again, their prefix hashes match the table in
section 8, their padded tails are zero and `fsck.erofs -d2` returns 0 for all
six.

The tethering APEX is `/system/apex/com.android.tethering.apex` (30,290,472
bytes, SHA-256 `d863990d…`); its payload is `1ae93e85…`, `apex_pubkey`
SHA-256 `7728e30f…` matches `work/keys/avb.avbpubkey`, the v2+v3 container
signatures and payload digest verify with the AOSP certificate, and the
`netbpfload` bytes at `0xa570`, `0xa5a4`, `0xa5cc` are `09/06/09 00 00 14`
(patched branches), `libnetd_updatable.so` at `0x92f4` is `e4 00 00 14`,
and `netd.o` at `0x2944c`/`0x29b54` is `00 00 01`; the stock compressed
tethering APEX and stale OAT files are absent. The vendor contains the three
HAL binaries/services (fingerprint, display feature, perf) with five AIDL
interfaces (`IFingerprint`, `IXiaomiFingerprint`, `IDisplayFeature`, `IPerf`,
`IUniperf`), VINTF manifests, rc files, fingerprint properties, ueventd rule,
SELinux CIL/property/service/file contexts and compiled policy symbols; the
product tree contains the four signed overlays (Wi-Fi false for both normal
and mainline, 120/60 Hz, 0.85 scales) and defaults script/rc; `mi_ext
/etc/build.prop` line 42 carries `ro.mi.os.version.incremental=for x1s by tt:@flobrg59`.
The boot image header v2 has kernel `126f1526…` (43,507,728 bytes), ramdisk
2,195,608 bytes, DTB 342,016 bytes, header ID `6cc5d706…`; the first-stage
`system/etc/fstab.exynos990` has all six logical entries with `/odm` and
`/mnt/vendor/mi_ext`; `dtbo.img` is the 8,388,608-byte LineageOS image.

**Negative tests on a copy of the zip.** Three separate altered copies were
tested with unchanged `images.sha256`: (1) one byte of `netbpfload` changed in
the APEX payload (system EROFS rebuilt, then injected into the zip's
`super.img`), (2) all `hyos_displayfeature` domain/context lines removed from
the vendor policy files (vendor EROFS rebuilt and injected), (3) the branding
changed to `…@flobrg58` in `mi_ext /etc/build.prop` (injected). For each case
`bash tools/audit-zip.sh <copy>` returned **exit code 1** with
`AUDIT: REFUS - 1 blocking problem(s), 27 check(s) passed`; the single
refusal is the `super.img` SHA-256 mismatch against `images.sha256`. This
shell audit therefore protects integrity through the super image hash; it
does not parse EROFS, APEX, SELinux or `build.prop` (the semantic checks are
the independent checks above), and an altered super with a regenerated
`images.sha256` would not be rejected by this script alone.

## 9. Permanent exclusions and items that remain impossible

The following are **definitive exclusions** for this `x1s` build; they are not
missing work:

- **VNDK 30.** The LineageOS 24.0 `x1s` vendor of 2026-12-11 has no
  `ro.vndk.version`; it is a platform-202604 vendor with a policy-202604
  SELinux base. The old VNDK 30 modules and `30.0.cil` rules belong to a
  Samsung Android 11 vendor that this port does not use. Forcing VNDK 30 would
  conflict with platform 202604, the vendor namespace and the HyperOS 17
  system libraries, so it is not ported.
- **AIDL graphics V2 / Stable-C mapper / Composer V5 / legacy gralloc.** The
  target vendor already provides gralloc4 (HIDL allocator/mapper 4.0),
  HWC3/Composer3 and the vendor Codec2/Exynos path. The HyOS990 AIDL graphics
  modules target an older gralloc1/HWC2 vendor and pin an older Lineage
  nightly; applying them here would replace working gralloc4/Codec2 with a
  mismatched stack. They are not ported.
- **HIDL 6.0 audio.** The target vendor ships HIDL audio 7.1 and effect 7.0,
  and the LineageOS-base HyOS990 work removed the Samsung vendor HIDL audio
  path on 29 November 2026. The HIDL 6.0 scripts target the old
  Samsung/VNDK30 vendor and would regress audio compatibility; they are not
  ported.

Items documented in `docs/EXTERNAL-RESEARCH.md` (branch
`research/external-sources`) §6 that
remain unresolved and have no tested fix for `x1s`:

- **IMS (VoLTE, VoWiFi, video calls):** Xiaomi's QTI IMS requires Qualcomm
  QMI services; adapting Samsung Shannon IMS was not completed.
- **eSIM:** profiles can be managed, but data and network stability are broken
  on the upstream Exynos 990 port.
- **Full Xiaomi camera processing:** night, HDR, portrait blur and
  multi-frame processing require proprietary Xiaomi/Qualcomm blobs (portrait
  depth needs QNN); the target uses the LineageOS Samsung camera provider.
  The MIVI adapter is not applied because the required proprietary
  rodin/nezha blobs and x1s camera stream configuration are absent.
- **AOD and double-tap:** AOD can self-light; intermittent double-tap loss
  (`04` touch firmware flag) has no identified cause. Kernel patch 0025 only
  mitigates low-power sensitivity.
- **Blur privacy / PassBlur:** `IMiHwcExtension` is absent and its
  implementation is only a proposed design.
- **Play Integrity Device/Strong on an unlocked bootloader and Widevine L1:**
  not fixed by public PIF modules; forcing legacy verdicts breaks parts of
  Play Store.
- **Wi-Fi Display:** upstream 0.3.0 was not installed/tested and Spotify
  casting interruptions were recorded; not included in this build.
- **NFC payments/NDEF, Android Auto:** unconfirmed on the target.
- **Performance HAL benefit:** built and policy-checked, not device-validated;
  benefit on `x1s` is unknown.
- **Physical x1s validation:** none of the changes in this branch was exercised
  on a phone here; first boot, audio HIDL 7.1/7.0 interoperability, SELinux AVC
  profile and FOD geometry require confirmation on a physical `x1s`.

## 10. Licences and credits

| Component / source | Contribution | Licence / terms |
|---|---|---|
| Xiaomi HyperOS 4 OTA `pudding_global` `OS4.0.1.0.XPCMIXM` | `system`, `system_ext`, `product`, `mi_ext` base images, framework, apps, Settings | Proprietary Xiaomi firmware; not redistributed in the repository. |
| LineageOS 24.0 `x1s` (device trees, kernel, vendor, 2026-12-11) | Vendor base, HIDL audio 7.1/effect 7.0, gralloc4/HWC3/Codec2, Samsung camera/fingerprint base, `dtbo.img`, Linux 4.19.325 kernel and `epoll_pwait2` | Device trees Apache-2.0; kernel GPL-2.0 WITH Linux-syscall-note; Samsung HAL/fingerprint base Apache-2.0 (HAL commit `c2813c53`); proprietary blobs remain under their own terms. |
| [`At30c/HyOS990`](https://github.com/At30c/HyOS990) and [`At30c/HyOS990-kernel`](https://github.com/At30c/HyOS990-kernel) (`At30c`) | Exynos 990 HyperOS 4 port, BPF kernel-4.19 module, fingerprint HAL, display feature HAL, Wi-Fi SAE overlay, `hyos_perf` driver/HAL, SELinux rules/modules, MIVI/audio/display research, kernel patch series | Own code GPL-3.0-or-later; kernel patches GPL-2.0; AOSP-derived files Apache-2.0; KernelSU-Next GPL-2.0; Xiaomi Millet GPL-2.0. Credit: At30c. |
| `At30c/ShitStockModOrSomething` (UN1CA fork, author Ats0c_) | Base `tethering_legacy` idea/patterns for the BPF APEX fix | GPL-3.0-or-later. |
| [`bbeguinstl`](https://github.com/bbeguinstl) | Reported the Wi-Fi WPA3 and Wi-Fi Display issues that led to the upstream fixes; maintains `HyOS990-Unofficial` | GPL-3.0 fork; issue reports. |
| Android Open Source Project / Android build tools | Public AOSP platform test key for APK/APEX signing (certificate SHA-256 `c8a2e9bccf597c2fb6dc66bee293fc13f2fc47ec77bc6b2b0d52c11f51192ab8`), `aapt2`/`apksigner`/`zipalign`, AIDL, overlays, Binder NDK headers | Apache-2.0; public test platform key. |
| Linux kernel and kernel patches | Linux 4.19.325, 25 HyOS990 patches, `hyperos_perf` driver, KernelSU-Next legacy integration, Millet | GPL-2.0 (kernel and patches); KernelSU-Next GPL-2.0; Millet GPL-2.0. |
| [`Android-Artisan/android_kernel_samsung_exynos990`](https://github.com/Android-Artisan/android_kernel_samsung_exynos990) (`bpf111`), [`ExtremeXT`](https://github.com/ExtremeXT) kernel/device trees | Exynos 990 kernel and TWRP device-tree upstream reference | GPL-2.0; see upstream repositories for credits. |
| [`MysticGSI/mysticgsi`](https://github.com/MysticGSI/mysticgsi) | GSI build reference | Apache-2.0. |
| [`camzzz67/originos7-s20`](https://github.com/camzzz67/originos7-s20) | Reused and adapted TWRP installer, `make-super.sh`, `lp-read.py`, zip audit/deep-scan tools, release/device facts (commit `70d0f0550b611b9d7389474c8889d0d423f4c6e6`) | GPL-3.0-or-later for reused code, copyright camzzz (Matt). |
| [`camzzz67/hyperos4-s20`](https://github.com/camzzz67/hyperos4-s20) | This port's scripts, docs, installer and audit | GPL-3.0-or-later, copyright camzzz (Matt). |
| Other references in `docs/EXTERNAL-RESEARCH.md` | PlayIntegrityFork/PlayIntegrityFix (GPL-3.0), Magisk (GPL-3.0), GalaxyHz (MIT), kernel/device references from LineageOS/ExtremeXT/ArtisanKRNL | As listed in the repository `THIRD-PARTY.md` and `CREDITS.md`. |

Build tooling used locally (not committed): erofs-utils 1.8.1 (GPL-2.0, with
its liblz4 exception), AOSP `lpmake`/`lpdumps`/`lpunpack` (Apache-2.0),
`apktool` (Apache-2.0), `avbroot`, Android NDK r25c and AOSP build-tools
(each under its own licence). Signing keys and AVB material remain outside
git in `work/keys/` and are not distributed.

## 11. Final artifacts

- Zip: `work/HyperOS4-S20.zip` — 9,437,106,850 bytes, SHA-256
  `f243579f02cd2c12c6553fd591c7c8f1ba76ad408a2956343d7b511763a046b6`, MD5
  `e833e6a03043ef5b538d30d569a87ab0`; audit PASS, 29 checks, 0 blocking
  problems.
- Final images: `work/out/system.img`, `system_ext.img`, `product.img`,
  `mi_ext.img`, `vendor.img`, `odm.img`, `super.img`,
  `boot-hyos990-x1s.img`, `dtbo.img`.
- Kernel source kept: `work/src/kernel-x1s/`.
- Repository integration: branch `fixes/refusals`, commit
  `90ddb113acd1a3ba83694d94a82bce15888900d1` (this document); all five fixes are
  recorded in that commit.
- No release, upload, phone flash or publication was performed.

## 12. Reconstruction on the China base `OS4.0.8.0.XPCCNXM`

The China base is documented on the `base/china` branch
(`docs/BASE-CHINA-MANIFEST.md`, `docs/BASE-DECISION.md`). That branch and those
files were not modified. The GApps layer is prepared separately. Do not copy
the final `work/out/*.img`, `work/HyperOS4-S20.zip`, `FLASH-INFO.txt`,
`images.sha256`, `check-super.sh` (`EXPECTED=9382658048`) or the final hashes
below onto the China base: `OS4.0.8.0.XPCCNXM` has different stock images and
sizes, and the BPF branch offsets and APEX contents must be measured again.
Reapply the source changes from sections 2–7 to the China base, then rebuild
all six EROFS images, `super.img`, `boot.img` and the zip (sections 7–8).

### 12.1 Repository files changed by the merge into `main`

After the merge commit of `fixes/refusals` into `main`, the repository changes
relative to the previous `main` are documentation only:

- added: `docs/FIXES.md`;
- modified: `docs/INSTALL.md`, `docs/RELEASE-HYPEROS4.md`, `docs/SETTINGS.md`,
  `docs/SUPER-ASSEMBLY.md`, `docs/DISK-BUDGET.md`, `docs/VENDOR-CHOICE.md`,
  `docs/IMAGES-REBUILD.md`, `docs/VENDOR-BUILD.md`.

No file under `tools/`, `assets/` or `base/china` is changed by the merge.

### 12.2 Files added, replaced, modified or removed in the installed images

This is the exact path list relative to the `OS4.0.1.0.XPCMIXM` + LineageOS
24.0 `x1s` reference used here. Check each path against the China base
manifest before applying; apply the same content/recipes and rebuild the
images with the shared legacy-EROFS recipe.

- `system.img` (new EROFS, 3,655 entries):
  - add `/system/apex/com.android.tethering.apex` (patched `netbpfload`,
    `libnetd_updatable.so`, `netd.o` and `service-connectivity.jar`, re-signed
    APEX; measure the `OS4.0.8.0` offsets again);
  - remove `/system/apex/com.google.android.tethering_compressed.apex`;
  - remove the six stale dexpreopt files
    `/system/framework/oat/arm64/apex@com.android.tethering@javalib@service-connectivity.jar@classes.{odex,odex.fsv_meta,vdex,vdex.fsv_meta,art,art.fsv_meta}`;
  - no other path change.
- `system_ext.img`: no path change (rebuilt unchanged with the shared recipe).
- `product.img` (new EROFS, 2,216 entries):
  - replace `/product/overlay/AospWifiResOverlay.apk` and
    `/product/overlay/AospWifiResOverlay_mainline.apk`;
  - add `/product/overlay/HyperOS4FrameworkOverlay.apk`,
    `/product/overlay/HyperOS4SettingsProviderOverlay.apk`,
    `/product/etc/hyperos4_defaults.sh` (mode 0755) and
    `/product/etc/init/init.hyperos4_defaults.rc`.
- `mi_ext.img` (351 entries):
  - modify `/etc/build.prop` (image path; mounted at
    `/mnt/vendor/mi_ext/etc/build.prop`), line 42,
    `ro.mi.os.version.incremental=for x1s by tt:@flobrg59`.
- `vendor.img` (new EROFS, 1,368 entries):
  - add the 11 new entries: the display-feature HAL
    `/vendor/bin/hw/vendor.xiaomi.hardware.displayfeature-service.hyos990`,
    `/vendor/etc/init/hyos990-displayfeature.rc`,
    `/vendor/etc/vintf/manifest/vendor.xiaomi.hardware.displayfeature-hyos990.xml`;
    the perf HAL `/vendor/bin/hw/vendor.hyos990.perf-service`,
    `/vendor/etc/init/hyos990-perf.rc`,
    `/vendor/etc/vintf/manifest/vendor.qti.hardware.perf2-hyos990.xml`,
    `/vendor/etc/vintf/manifest/vendor.xiaomi.hardware.uniperf-hyos990.xml`;
    `/vendor/etc/hyos-fingerprint/ORIGIN.txt`,
    `/vendor/etc/hyos-fingerprint/NOTICE`,
    `/vendor/etc/hyos-fingerprint/SHA256SUMS` and their directory;
  - replace the existing fingerprint HAL files:
    `/vendor/bin/hw/android.hardware.biometrics.fingerprint-service.samsung`,
    `/vendor/etc/init/android.hardware.biometrics.fingerprint-service.samsung.rc`
    and
    `/vendor/etc/vintf/manifest/android.hardware.biometrics.fingerprint-service.samsung.xml`;
  - modify `/vendor/build.prop` (the eight fingerprint/FOD lines of section 3),
    `/vendor/etc/ueventd.rc` (`/dev/hyperos_perf 0660 system system`),
    `/vendor/etc/selinux/vendor_sepolicy.cil`,
    `/vendor/etc/selinux/precompiled_sepolicy`,
    `/vendor/etc/selinux/vendor_property_contexts`,
    `/vendor/etc/selinux/vendor_service_contexts` (the four new service
    contexts of section 3/4/6) and
    `/vendor/etc/selinux/vendor_file_contexts` (the display-feature, perf and
    `/dev/hyperos_perf` entries, plus the fingerprint regex already present).
- `odm.img`: no path change (rebuilt unchanged, 13 entries).
- Boot: replace `boot.img` with the built 4.19.325 kernel (`Image`
  `126f1526…` including `CONFIG_HYOS_PERF=y`) and the rebuilt LZ4-legacy
  ramdisk whose only changed entry is `system/etc/fstab.exynos990` (adds the
  `odm` `/odm` and `mi_ext` `/mnt/vendor/mi_ext` lines); keep the LineageOS
  `dtbo.img` unchanged.
- Zip/installer: regenerate `FLASH-INFO.txt`, `images.sha256` and
  `check-super.sh` (`EXPECTED`) from the China-base sizes; `install-logical.sh`,
  `update-binary` and `updater-script` need no change unless the asset scripts
  themselves change.

After rebuilding on China base, rerun the full audit and all semantic checks
above (APEX signature, HAL/VINTF/SELinux, overlays, branding, boot/fstab,
`super` table, `FLASH-INFO`/zip hashes) before reporting PASS.
