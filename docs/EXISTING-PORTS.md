# Existing HyperOS ports for the S20 family - verified survey

Written on 15 December 2026 for Matt (`camzzz67/hyperos4-s20`).
Question: can this port start from an existing HyperOS ROM or GSI for the S20
or a near device, instead of the Xiaomi 17 OTA alone?

Method: every link below was opened and its content read on 15 December 2026.
"Boots" always means the author or a tester wrote it; no file was flashed or
run on a phone for this survey. SourceForge `/download` endpoints answer
HTTP 403 to curl, so file sizes and dates come from the SourceForge listing
pages (read). Gofile links open a JavaScript shell and refuse a guest API
token (`error-notPremium`), so their file lists are not verified here.

## 1. Short list, in order

| # | Candidate | Device / SoC | HyperOS / Android | Boot evidence | Reusable for x1s |
|---|---|---|---|---|---|
| 1 | [`At30c/HyOS990`](https://github.com/At30c/HyOS990) | S20+ LTE `SM-G985F` (`y2slte`), Exynos 990, on LineageOS 24.0 vendor + kernel | HyperOS 4, Android 17 (donor `nezha`, CNXM) | On device: beta 0.2.9 / 0.3.0, `docs/beta-status.md` | Full builder: kernel patch series, SELinux 30.0 mapping generator, VNDK30, AIDL graphics, MIVI camera adapter, HIDL 6.0 audio, virtual A/B, TWRP/Odin packaging. GPL-3.0-or-later |
| 2 | [4PDA post #9678-#9679](https://4pda.to/forum/index.php?showtopic=997474&view=findpost&p=144341275), user `cackemc` | Galaxy S20 Exynos (model not stated), One UI 7 vendor (ExtremeROM) + VulcanROM odinpack | HyperOS 2.0.102.0 GSI, Android 15 (`duchamp`, Redmi K70E), MysticGSI | Booted, screenshots; bugs: Mi account, DPI, fingerprint, face unlock; 120 Hz no; camera/SIM not tested | Method (newer One UI vendor + fastbootd `flash system`), MysticGSI file on SourceForge (3.5 GB) |
| 3 | [`Android-Artisan/HyperOS-S20x`](https://github.com/Android-Artisan/HyperOS-S20x) | x1s / y2s / z3s, Exynos 990 | HyperOS 2.0.11.0.VNNEUXM, Android 15 (MysticGSI `rothko`) + ArtisanKernel v0.0.2 | Author: UI boots, front camera, touch, speaker, Wi-Fi, BT; IMEI, SIM, rear cameras, fingerprint broken | Known booting pair on x1s; ArtisanKernel tree; credits Android Artisan. Repo is docs only (6 files) |
| 4 | [XDA rothko 15 GSI](https://xdaforums.com/t/closed-hyperos-15-rothko-port-gsi.4730728) | z3s works; x1s (SM-G980F) and y2s bootloop | HyperOS 2.0.11.0.VNNEUXM, Android 15 (MysticGSI, 3.7 GB) | z3s yes; x1s no; y2s no; thread closed | Same GSI as #3; bugs list and install commands |
| 5 | [XDA HyperOS 4.0.0.6 for S10 series](https://xdaforums.com/t/hyperos-4-0-0-6-for-s10-series-gsi-17.4809546) | S10+ and S10e (Exynos 9820), ArtisanROM One UI 8 base | HyperOS 4.0.0.6 GSI (AxisGSI source) patched for S10 | Boots on S10+ and S10e; brightness, animation lag, no fingerprint | Method: flash base ROM, `system.img`, format data; AxisGSI GSI file; credits |
| 6 | [XDA HyperOS 3.0.8.0 for S10/S10+](https://xdaforums.com/t/gsi-hyperos-3-0-8-0-for-s10.4800025) | S10+ and S10 `beyond1lte` (Exynos 9820), CreckerROM + ExtremeKernel-N | HyperOS 3.0.8.0, Android 15 (AxisGSI `mondrian`, 2.4 GB) | Boots on S10+ and S10; laggy animations, camera freezes | Same recipe one generation older |
| 7 | [XDA S22 Exynos SGSI](https://xdaforums.com/t/sgsi-15-s901b-hyperos-1-1-3-0-for-galaxy-s22-exynos.4703462) | S22 `S901B`, Exynos 2200 | HyperOS 1.1.3.0, Android 15 (corot base) | Works: camera (GCam Go), Wi-Fi, RIL, IMEI; bugs: fingerprint, BT. Mega link dead (Mar 2025) | Method only |

No HyperOS port found specifically for `r8s` (S20 FE), `c1s`/`c2s` (Note 20).
Further Samsung ports with no Exynos 990 boot evidence are in section 3.

## 2. Details

### 1. HyOS990 - the closest and most complete work

- Repo: <https://github.com/At30c/HyOS990>, created 2026-11-30, 60 commits,
  last push 2026-12-15, GPL-3.0 (README: GPL-3.0-or-later). 0 stars, 2 forks.
- Targets: `y2s` (S20+ 5G SM-G986B) and `y2slte` (S20+ LTE SM-G985F).
  `docs/install.md`: SM-G985F **Tested**; SM-G986B **Not tested yet**.
- `docs/beta-status.md`: "HyperOS 4 (Android 17) for the Samsung Galaxy S20+
  LTE (SM-G985F, y2slte), on the LineageOS 24.0 vendor and kernel.
  Current version: 0.2.9". Works: boot, setup, launcher, animations, /data
  encryption, HyperOS Updater with virtual A/B, 120 Hz, in-display
  fingerprint, Wi-Fi (WPA3), calls on physical SIM, eSIM profiles, audio,
  Dolby, hardware video decode, Xiaomi camera app (since 0.2.9: preview,
  photos, 4K 30/60 fps), third-party camera, GPS, mobile data, hotspot.
  Does not work: Play Integrity (Widevine L3), VoLTE/VoWiFi/video calls,
  Xiaomi camera telephoto/beauty/HDR, eSIM data, Android Auto (China base).
- Beta 0.2.2 ZIP and OrangeFox package: <https://gofile.io/d/dQycO1N9>
  (SHA256 in `docs/beta-status.md`; file list not verifiable from CLI).
- Since 2026-11-29 the vendor base is the official LineageOS 24.0 `y2s`
  vendor and the LineageOS kernel (`At30c/HyOS990-kernel`, public); Samsung
  firmware vendor, ExtremeKRNL and CIP kernels were removed.
- Donor: `configs/hyperos.conf` = `DEVICE=nezha`, `REGION=CNXM`,
  `METHOD=Fastboot`, `VERSION=latest`.
- Structure: `port/` (HyperOS base modules), `platforms/exynos990/` (shared
  Exynos 990 modules), `devices/y2s/` and `devices/y2slte/` (device config).
- Reusable pieces named in README/docs: kernel series in
  `patches/kernel/lineage` (incl. syscall 441 `epoll_pwait2` needed by
  HyperOS 17 `libutils.so`, boot-to-recovery redirect, CACHE kernel logs,
  virtual A/B); `system/SELinux VNDK compatibility` (reads
  `ro.vndk.version`, generates `30.0.cil` mapping); VNDK30 handling;
  AIDL V2 allocator / Stable-C mapper / V5 Composer modules; Exynos MIVI
  camera adapter; HIDL 6.0 audio module; 64-bit-only ABI modules;
  `ro.hyos.*` identification props; TWRP/Odin/recovery packaging.

### 2. HyperOS 2.0.102.0 GSI on an S20 (4PDA)

- Thread: <https://4pda.to/forum/index.php?showtopic=997474>.
- 20.07.2026, #9678: "S20 booted Hiper 2 on One UI 7 vendor" with
  screenshots. #9679 (21.07.2026): **Xiaomi HyperOS 2.0.102.0 GSI,
  Android 15, port from Redmi K70E** (MysticGSI). Steps: VulcanROM odinpack
  (SourceForge), ExtremeROM One UI 7, fastbootd `fastboot flash system
  system.img`, reboot. Bugs: Mi account, DPI, fingerprint, face unlock.
  120 Hz does not work; camera and SIM not tested by the author; model not
  stated (thread covers x1s/y2s/z3s).
- GSI file: `Hyperos-duchamp-15-OS2.0.102.0.VNLCNXM-AB-20250115-MysticGSI.zip`
  on <https://sourceforge.net/projects/mystic-gsi-updates/files/HyperOS/>,
  3.5 GB, 2025-01-15 (listing read).
- VulcanROM Odin packs: `G981B_x1s_odinpack_v2.tar` 53.7 MB, 2025-10-10
  (<https://sourceforge.net/projects/vulcanrom/files/Odinpacks/>).
- ExtremeROM (One UI 7, Exynos 990 supported): GPL-3.0, EOL 2026-01-04.

### 3. Android Artisan HyperOS-S20x

- Repo: <https://github.com/Android-Artisan/HyperOS-S20x> (README.md,
  Release-Notes.md, 4 HTML pages; no code, no licence file). Commits dated
  2025-01-29 to 2025-02-21; repo created 2025-04-23; README says
  "Development Stopped Temporarily".
- `Release-Notes.md`: Build `Artisan ROM Tester Beta V0.0.2`, HyperOS
  `2.0.11.0.VNNEUXM`, Android 15 AP3A, kernel `4.19.87-ArtisanKRNL-v0.0.2`,
  build date 24 Apr 2025. Working: display, front camera, speaker, Wi-Fi,
  Bluetooth, touchscreen. Broken: IMEI, SIM/network, rear cameras,
  fingerprint, flashlight, Xiaomi/Google accounts, Play Integrity, VoLTE.
- Tested (author): x1s/SM-G980F-SM-G981B, y2s/SM-G985F-SM-G986B, z3s/SM-G988B;
  Note 20 untested.
- Download: Google Drive id `1evFw-23jmfMp_prehsbECpYtNo04d7L6`, file name
  `hyperos.img` (HTTP 200 HTML page; size not exposed; not downloaded).
- Kernel repo <https://github.com/Android-Artisan/android_kernel_samsung_exynos990>,
  branch `bpf111`; releases page has no releases.

### 4. XDA rothko 15 GSI (NeverLose)

- Thread closed: <https://xdaforums.com/t/closed-hyperos-15-rothko-port-gsi.4730728>
  (13-21 Apr 2025). Same MysticGSI `Hyperos-rothko-15-OS2.0.11.0.VNNEUXM-AB-20241128-MysticGSI.zip`
  (3.7 GB, 2024-11-28, listing read).
- Tested on z3s (SM-G988B); x1s (SM-G980F) "does not boot", y2s bootloops
  and returns to recovery. Bugs: camera not installed, SIM no, 120 Hz only
  by ADB commands, brightness, setup broken. Author later wrote that the
  build is rough and that he would restart from scratch.

### 5-6. S10 series (Exynos 9820, one generation before)

- HyperOS 4.0.0.6 thread (2026-11-20): GSI patched for S10, tested on S10+
  (Ashlan.apk) and S10e (customromgoat). Steps: repartition + cleaner,
  ArtisanROM One UI 8 base, flash `system.img`, format data. Bugs:
  brightness sometimes, app animation lag, no fingerprint. GSI folder:
  <https://gofile.io/d/Naz8xlqz> (not listable from CLI).
  "Original gsi by AxisGSI".
- HyperOS 3.0.8.0 thread (2026-08-30): CreckerROM base, kernel
  `ExtremeKernel-N-OneUi7-Exynos9820-v1.0`, AxisGSI
  `HyperOS-15-mondrian-OS3.0.8.0.VMNCNXM-28082026-AxisGSI.zip` (2.4 GB,
  2026-08-28, listing read). Boot confirmed on S10+ and S10 (`beyond1lte`)
  by Thalles4962, 2026-09-01; bug: camera freezes.

### 7. S22 Exynos SGSI

- <https://xdaforums.com/t/sgsi-15-s901b-hyperos-1-1-3-0-for-galaxy-s22-exynos.4703462>
  (17 Nov 2024). HyperOS 1.1.3.0 from Mi 13T Pro (corot) to S901B; works:
  GCam Go, Wi-Fi, RIL, IMEI, services, 120 Hz via ADB; bugs: fingerprint,
  face unlock, Bluetooth. Mega link reported dead 25 Mar 2025; author offers
  the build as a base.

## 3. GitHub and other Samsung (non-Xiaomi) ports

- [`w111user/hyperos-gsi-samsung-galaxy-a035f`](https://github.com/w111user/hyperos-gsi-samsung-galaxy-a035f)
  - Galaxy A03 SM-A035F, Unisoc UMS9230, vendor Android 11, kernel 4.14,
  HyperOS 1 (Android 14). README claims HyperOS boots; camera, Xiaomi
  Account, ThemeManager, RIL/calls fixed through framework/Smali patches
  (T1.5-T1.14.1). Own scripts/patches MIT where stated. SourceForge
  <https://sourceforge.net/projects/hyperos-gsi-sm-a035f> has files
  (3.2 MB to 2.4 GB; latest 2.4 GB). Very distant SoC, useful as recipe.
- [`mr1charles/project-hyppie`](https://github.com/mr1charles/project-hyppie)
  - Galaxy A13 4G SM-A135M, HyperOS 3 (xiaomi.eu) + LineageOS A21s vendor,
  kernel 4.19.325 patch, overlays, camera shims, SELinux permissive. Beta
  with releases. Distant.
- [`Arnav3078/Hyper371-M51`](https://github.com/Arnav3078/Hyper371-M51)
  - Galaxy M51 SM-M515F, HyperOS 3.1, v0.1 TEST, "first confirmed public
  boot is still pending". SELinux 30.0 compile pass, VINTF level 5 pass,
  AVB flags 3. Not proven.
- [`kkisdevil/m51-hyperos`](https://github.com/kkisdevil/m51-hyperos) -
  M51 documentation project; HyperOS via MysticGSI GSI, DSU trial first.
  GPL-3.0. No own ROM.
- [`vinisg61-coder/xiaomi-hyperos-a52sxq`](https://github.com/vinisg61-coder/xiaomi-hyperos-a52sxq)
  - A52s infrastructure only, "no bootable image, no boot evidence".
- `pido-ubuntu/HyperOS3-S9` and `spikelitett-oss/HyperOSSamsungS8-` are empty
  (README only).
- [`HypexLabs/hyperos-port`](https://github.com/HypexLabs/hyperos-port) -
  Xiaomi-to-Xiaomi CI porter (build.prop merge, `file_contexts` merge,
  overlays, VNDK lib copy). Needs a Xiaomi base; not usable for a Samsung
  target directly. No licence file seen.
- Gist [`minhmc2007/port_rom.md`](https://gist.github.com/minhmc2007/5a2853b39e635c1545af49f3510f5bd3)
  (Apr 2026): Samsung Exynos One UI porting reference (vendor kept, VNDK
  deprecation, AVB `--flag 2`, SELinux kernel config). Method only.

## 4. What is reusable for x1s, per candidate

| From | Take |
|---|---|
| HyOS990 | Kernel patch series for HyperOS on 4.19 (`epoll_pwait2` syscall 441, boot redirect, CACHE logs, virtual A/B); `SELinux VNDK compatibility` 30.0.cil generator; VNDK30 handling; AIDL graphics V2/V5 modules; MIVI camera adapter; HIDL 6.0 audio; 64-bit-only ABI modules; packaging (TWRP zip, Odin AP, Updater). GPL-3.0-or-later, credit `At30c`. |
| 4PDA cackemc | Method and proof that HyperOS 2 boots on S20 over a One UI 7 vendor (ExtremeROM + VulcanROM `x1s` odinpack). Credit `cackemc` (4PDA), MysticGSI. |
| Android Artisan | Booting pair on x1s: MysticGSI rothko + ArtisanKernel v0.0.2; kernel tree `bpf111`. Credit `Android Artisan`, ExtremeXT, MysticGSI, NeverLose, YacineGTI. |
| S10 HyperOS 4 | AxisGSI HyperOS 4 GSI file; method: newer base ROM, `system.img`, format data. Credit `Ashlan.apk`, `customromgoat`, AxisGSI, CreckerROM. |
| A03 project | Smali/framework recipes for Xiaomi Account, ThemeManager, RIL (MIT where stated). Credit `w111user`. |

## 5. What this changes for the HyperOS 4 port

1. The factory Android 11 vendor of the S20 is the outlier. Every HyperOS
   2/4 build that boots on Exynos 990 or on an S10 uses a **newer vendor**:
   LineageOS 24.0 for HyOS990, One UI 7 (ExtremeROM) for the 4PDA S20, One
   UI 8 (ArtisanROM) for the S10. The current plan (factory Android 11
   vendor + 30.0.cil + VNDK30) is not proven for HyperOS 4; the LineageOS
   24.0 `x1s` vendor and kernel are the closest proven path.
2. HyperOS 4 needs `epoll_pwait2` (syscall 441): check the ArtisanKRNL tree
   or take the HyOS990 kernel patch. EROFS layout 3 still has to be rebuilt
   for a 4.19 kernel (or the kernel must accept it).
3. The SELinux 30.0 mapping and VNDK30 work already done in this repo stay
   valid for a Samsung vendor; with a LineageOS vendor the version comes
   from `ro.vndk.version` (HyOS990 reads it).
4. A quick boot test on x1s is possible before a full build: AxisGSI
   HyperOS 4 GSI over a current `x1s` One UI 7/8 base or LineageOS 24
   vendor, or the MysticGSI duchamp GSI with the VulcanROM pack.
5. Credits to add to `CREDITS.md` / `THIRD-PARTY.md`: `At30c` (GPL-3.0),
   `cackemc` (4PDA), `Android Artisan`, `Ashlan.apk`, `customromgoat`,
   `AxisGSI`, `CreckerROM`, `MysticGSI`, `w111user`.

## 6. Verification log (15 Dec 2026)

| URL | Result |
|---|---|
| github.com/At30c/HyOS990 (+ raw docs, configs, API) | HTTP 200; README, `docs/beta-status.md`, `docs/install.md`, `configs/hyperos.conf`, commits, issues read |
| github.com/Android-Artisan/HyperOS-S20x (+ API tree, commits) | HTTP 200; 6 files; commits 2025-01-29..02-21; release notes read |
| github.com/Android-Artisan/android_kernel_samsung_exynos990/releases | HTTP 200; "There aren't any releases here" |
| xdaforums.com rothko 15 thread | HTTP 200; posts and dates read |
| xdaforums.com HyperOS 3.0.8.0 S10 thread | HTTP 200; posts and dates read |
| xdaforums.com HyperOS 4.0.0.6 S10 thread | HTTP 200; posts and dates read |
| xdaforums.com S22 Exynos SGSI thread | HTTP 200; posts and dates read |
| 4pda.to topic 997474 posts #9662-#9701 | HTTP 200; Russian text read |
| sourceforge.net mystic-gsi-updates /HyperOS/ | HTTP 200; file names, dates, sizes read (duchamp 15 2.0.102.0 = 3.5 GB, 2025-01-15; rothko 15 2.0.11.0 = 3.7 GB, 2024-11-28) |
| sourceforge.net axisgsiupdates /hyperos/ | HTTP 200; mondrian 3.0.8.0 = 2.4 GB, 2026-08-28; dew 4.0.6.0 = 3.5 GB, 2026-11-15 |
| sourceforge.net vulcanrom /Odinpacks/ | HTTP 200; `G981B_x1s_odinpack_v2.tar` 53.7 MB, 2025-10-10 |
| drive.usercontent.google.com id `1evFw-...` | HTTP 200 HTML; file name `hyperos.img`; size not exposed |
| gofile.io/d/dQycO1N9, gofile.io/d/Naz8xlqz | HTTP 200 shell; API `error-notPremium`; file lists not verified |
| github.com/At30c/HyOS990-kernel | HTTP 200; public, pushed 2026-12-03 |

Files not downloaded: no ROM, GSI or image was downloaded or hashed for this
survey. Sizes above are the hosts' own listings.

## 7. Sources and licences

- `At30c/HyOS990`, `At30c/HyOS990-kernel` - GPL-3.0 / GPL-3.0-or-later;
  kernel patches GPL-2.0; signed with AOSP test keys in `security/`.
- `Creeeeger/CreckerROM`, `ExtremeXT/ExtremeROM` - GPL-3.0.
- `kkisdevil/m51-hyperos` - GPL-3.0. `w111user/...a035f` - MIT where stated.
- `Android-Artisan/HyperOS-S20x`, `Android-Artisan/android_kernel_samsung_exynos990`
  - no licence file in the docs repo; kernel keeps Linux/GPL-2.0.
- `HypexLabs/hyperos-port` - no licence file seen.
- XDA and 4PDA posts, MysticGSI and AxisGSI SourceForge projects, Google Drive
  and gofile folders - community files, no licence stated; rights stay with
  their authors (Xiaomi, Samsung, MysticGSI, AxisGSI, the posters).

All texts were read at the URLs above on 15 December 2026.
