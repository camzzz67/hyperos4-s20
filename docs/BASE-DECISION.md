# Base decision: LineageOS 24.0 vendor and kernel

Date: 15 December 2026.

The port changes its base. The primary path is the LineageOS 24.0 vendor and
kernel for the Galaxy S20 (`x1s`, SM-G981B, Exynos 990), with the HyperOS 4
adaptations proven by `At30c/HyOS990` on the Galaxy S20+ LTE (`y2slte`,
SM-G985F). The factory Samsung Android 11 vendor remains a secondary,
unproven path.

The full survey is in `docs/EXISTING-PORTS.md` on the
`research/existing-ports` branch of `camzzz67/hyperos4-s20`.

## 1. Primary path

Base components:

- LineageOS 24.0 `x1s` vendor (Android 11 vendor interface level from
  `ro.vndk.version`; the HyOS990 SELinux generator reads this property).
- LineageOS 24.0 kernel for `x1s`, Linux 4.19, with the HyOS990 patch series.
- HyperOS 4 `OS4.0.1.0.XPCMIXM` images (`system`, `system_ext`, `product`,
  `mi_ext`) rebuilt for kernel 4.19 with `erofs-utils` 1.8.1 and
  `-zlz4hc -E legacy-compress`.

The Exynos 990 platform is shared between `y2slte` and `x1s`, but the devices
differ. HyOS990 boot evidence is for `y2slte`. No boot on `x1s` has been
observed in this repository.

### Components to port from HyOS990

| Component | Role |
|---|---|
| Kernel patch series for Linux 4.19 | Includes `epoll_pwait2` (syscall 441) needed by the HyperOS 17 `libutils.so`, boot-to-recovery redirect, CACHE kernel logs, virtual A/B support |
| SELinux / VNDK compatibility | Reads `ro.vndk.version` and generates the `30.0.cil` mapping; ships VNDK 30 compatibility |
| AIDL graphics modules | AIDL V2 allocator, Stable-C mapper, V5 Composer |
| Camera adapter | Exynos MIVI camera adapter |
| Audio module | HIDL 6.0 audio module |
| ABI | 64-bit-only ABI modules |
| System properties and packaging | `ro.hyos.*` identification properties; TWRP/Odin/recovery packaging |

### Evidence from the source project

Per `At30c/HyOS990` `docs/beta-status.md` and `docs/install.md`, the
`y2slte` build (SM-G985F) boots HyperOS 4 on Android 17 with the LineageOS
24.0 vendor and kernel. The author reports working boot, setup, launcher,
animations, `/data` encryption, HyperOS Updater with virtual A/B, 120 Hz,
in-display fingerprint, Wi-Fi (WPA3), physical SIM calls, eSIM profiles,
audio, Dolby, hardware video decode, Xiaomi camera app, GPS, mobile data and
hotspot. Reported limitations include Play Integrity (Widevine L3),
VoLTE/VoWiFi/video calls, parts of the Xiaomi camera app, eSIM data and
Android Auto on the China base.

These statements are the author's observations on `y2slte`. They are not
measurements on `x1s` and not a claim from this repository.

## 2. Secondary path

The factory Samsung Android 11 `vendor` and `odm` of `x1s`, with the
`30.0.cil` mapping and VNDK 30 compatibility, have been built in this
repository. That path is not proven: no HyperOS 2/4 Exynos 990 port in the
survey boots on a factory Android 11 vendor. It stays as a fallback only.

## 3. Existing work that carries over

- Pinned `erofs-utils` 1.8.1 and the EROFS 4.19 checker; images still need
  the 4.19-compatible layout unless the kernel side is changed.
- `super` sizes and the liblp reader (`9 437 184 000` bytes device,
  `9 432 989 696` bytes group, `9 382 658 048` bytes `super.img` cut limit).
- TWRP installer guards, audit rules and `devices.conf`.
- Mapping `30.0.cil` / `30.0.compat.cil` material and file contexts; the
  generator from HyOS990 must be checked against the actual vendor property.

The vendor inputs change from factory Samsung `vendor`/`odm` to LineageOS
24.0 `x1s` `vendor` and the HyOS990-compatible kernel.

## 4. Credits and licences

- `At30c/HyOS990` and `At30c/HyOS990-kernel`: GPL-3.0-or-later; kernel
  patches GPL-2.0. Credit: `At30c`.
- Source survey and test statements: `docs/EXISTING-PORTS.md`, branch
  `research/existing-ports` of `camzzz67/hyperos4-s20`.

No file from HyOS990 was downloaded or copied for this decision page.

## 5. China base candidate (branch `base/china`, 15 December 2026)

On the branch `base/china`, the candidate Xiaomi base is the China stable
build `OS4.0.8.0.XPCCNXM` for `pudding` (Android 17, SDK 37, build
`CP2A.260605.016`, security patch 2026-11-01) in place of `pudding_global`
`OS4.0.1.0.XPCMIXM`. The source manifest (name, size, SHA-256, URL) and the
measurements are in [`BASE-CHINA-MANIFEST.md`](BASE-CHINA-MANIFEST.md).

The LineageOS 24.0 `x1s` vendor and kernel path stays the same. The China base
keeps the same 59 partition names, the same Android/SDK level and the same
EROFS 4.19 obstacle (layouts 3 and `feature_incompat 0x1`) and SELinux/VNDK
gaps (no `30.0.cil`, no VNDK 30). Its four dynamic images fit `super` with
1 838 MiB free with the Samsung `vendor` and `odm`, 249 MiB more margin than
the Global base, because `mi_ext` is 1.04 GB smaller. No new boot-stage
blocker was identified in the files. The first real rebuild must recheck the
first-boot setup flow (China has `Provision` only, no `SetupWizard`), the
32-bit ABI list added in `system`, and the Chinese services; no boot was
tested on a phone.

The China base brings the Xiaomi China apps and services (Xiaomi App Store
`MIUISuperMarket`, Mi Account, Mi Cloud, Mi Browser, XiaoAi voice, Smart
Home) and three Chinese keyboards (Sogou, Baidu, iFlytek). It removes the
Play Store (`Phonesky`), Chrome, Search, YouTube, Maps, Gmail, Photos,
Drive, Google TTS/IME and the Global `SetupWizard`; GMS core
(`AndroidPlatformServices.apk`), Google Services Framework and
`WebViewGoogle64` are present with the same sizes as in the Global base, but
Play Store, the missing Google apps and the Global Google permissions must
still be added, to the same target as the Global base. The default locale is
`zh-CN` instead of `en-GB`. The China build is newer and updates more often.

The port patch for the Settings OS version
(`ro.mi.os.version.incremental=for x1s by tt:@flobrg59` in
`mi_ext/etc/build.prop`) must be re-applied when the images are rebuilt from
this base. This branch does not replace the final images or
`work/HyperOS4-S20.zip`; they remain built from the Global
`OS4.0.1.0.XPCMIXM` base.

## 6. Open questions

1. Availability and exact provenance of the LineageOS 24.0 `x1s` vendor and
   kernel artifacts.
2. Port of the HyOS990 kernel patch series from `y2slte` to `x1s` (defconfig,
   device tree, syscall 441 and virtual A/B).
3. Device-specific parts (camera MIVI adapter, audio HIDL 6.0, fingerprint,
   telephony configuration) on `x1s`.
4. EROFS layout and SELinux policy compile with a LineageOS 24.0 vendor.
5. First boot on a real `x1s`.
