# HyperOS 4 China for Galaxy S20 (`x1s`) — v1-hyperos4-china

**for x1s by tt:@flobrg59**

Target: Samsung Galaxy S20 `x1s` — SM-G980F / SM-G981B (Exynos 990), TWRP
shell zip.

> **This ROM has never booted on a Galaxy S20.** It was built and checked
offline only. No phone was used, nothing was flashed, and no physical boot,
display, radio, audio, camera, fingerprint or stability test has been done.
Publishing this release does not claim a phone test. Keep a backup and a way
back to stock firmware before flashing.

> **Base:** Xiaomi 17 China HyperOS 4 OTA `OS4.0.8.0.XPCCNXM` (`pudding`,
Android 17 / SDK 37). This is the China build on branch `build/china`,
separate from the Global `v1-hyperos4` release (`OS4.0.1.0.XPCMIXM`).

## 1. Download

- **GoFile (direct file, 9.4 GB):** <https://gofile.io/d/JBdFtiqH>
- **GitHub release `v1-hyperos4-china`:**
  <https://github.com/camzzz67/hyperos4-s20/releases/tag/v1-hyperos4-china>
- **GitHub release asset:** `FLASH-INFO.txt` (4 486 bytes, SHA-256
  `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d`).
  The 9.4 GB zip exceeds the 2 GiB GitHub asset limit and is served by GoFile.
- **Build and technical record:** [`docs/BUILD-CHINA.md`](BUILD-CHINA.md)
- **Install guide and error codes:** [`docs/INSTALL.md`](INSTALL.md)
- **First-boot capture and bootloop diagnosis:**
  [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md)
- **GApps plan for the China base:** [`docs/GAPPS-CHINA.md`](GAPPS-CHINA.md)

### File identity

| Item | Value |
|---|---:|
| File | `HyperOS4-S20.zip` |
| Size | 9 424 529 990 bytes |
| SHA-256 | `7bedebef3552f70aee73e877f5996d21d8f9c048dab3a0947e16e12e47795a0e` |
| MD5 | `5f24ad243b11db7a2d5fc28c78637241` |
| `super.img` size / SHA-256 | 9 370 075 136 bytes / `fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2` |
| `boot.img` size / SHA-256 | 46 051 328 bytes / `bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd` |
| `dtbo.img` size / SHA-256 | 8 388 608 bytes / `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` |
| `FLASH-INFO.txt` | 4 486 bytes, inside the zip and attached to the GitHub release |
| Audit | PASS, 36 checks, 0 blocking problems (`tools/audit-zip.sh --deep`) |
| Independent zip check | PASS (`tools/release/verify-zip.sh`) |

Verify the downloaded file on a computer before flashing:

```sh
sha256sum HyperOS4-S20.zip
md5sum HyperOS4-S20.zip
```

The upload response from `upload.gofile.io` was HTTP 200 with JSON `status=ok`,
returned size 9 424 529 990 bytes and returned MD5
`5f24ad243b11db7a2d5fc28c78637241`, both matching the local zip. The GoFile
page was fetched from outside this VM (this VM timed out on `gofile.io:443`):
it shows `HyperOS4-S20.zip`, 9.4 GB, 1 item, uploaded 16 December 2026. The
link is recorded in `reports/release-url-hyperos4-china.txt`.

## 2. What the ROM contains

- **China base:** Xiaomi 17 China HyperOS 4 `OS4.0.8.0.XPCCNXM` (`pudding`,
  Android 17 / SDK 37) for `system`, `system_ext`, `product` and `mi_ext`,
  built on the LineageOS 24.0 `x1s` vendor (nightly 2026-12-11) and Linux
  4.19.325 kernel with the 25 `At30c/HyOS990` patches.
- **One raw `super.img`:** 9 370 075 136 bytes, six readonly logical
  partitions in group `main`: `system` (970 981 376 bytes, start sector
  2 048), `system_ext` (804 257 792, 1 898 496), `product` (5 522 849 792,
  3 469 312), `mi_ext` (458 227 712, 14 256 128), `vendor` (250 609 664,
  15 151 104), `odm` (1 048 576, 15 640 576). Group maximum 9 370 075 136
  bytes; 1 362 100 224 bytes stay free in the group; 64 MiB margin below the
  9 437 184 000-byte `super` partition. Legacy EROFS layout readable by the
  4.19 kernel.
- **`boot.img`:** 46 051 328 bytes, Linux 4.19.325 `x1s` kernel with the 25
  patches, LZ4-legacy ramdisk (2 195 608 bytes) whose first-stage
  `fstab.exynos990` mounts the six erofs logical partitions plus `odm` at
  `/odm` and `mi_ext` at `/mnt/vendor/mi_ext` (`nofail`). Fits the
  61 865 984-byte `boot` partition.
- **`dtbo.img`:** 8 388 608 bytes, unchanged LineageOS 24.0 `x1s` image;
  fills the 8 388 608-byte `dtbo` partition.
- **GApps = Google Play Store and Google Play services.** 72 manifest rows
  staged (42 APKs and 30 companion files): Google Play Store at
  `/product/priv-app/Phonesky/Phonesky.apk`, Google Play services
  (`GmsCore`), Google Services Framework (`system_ext/priv-app/
  GoogleServicesFramework/GoogleServicesFramework.apk`, 1 128 492 bytes),
  ConfigUpdater and the matching GMS permissions/properties
  (`ro.com.google.gmsversion=17_202608`, Lens camera/gallery packages).
  SetupWizard is **not** staged; China `Provision` and `ManagedProvisioning`
  are kept.
- **Five fixes:**
  1. **BPF on kernel 4.19:** removed China `com.android.tethering.capex` and
     the six stale tethering dexpreopt files; added the China-built
     `com.android.tethering.apex` (39 432 845 bytes, SHA-256
     `ac1b27278ac8c267762c68b420ea91cc47d353208d98dfdd382c60546708a3dc`,
     payload 39 145 472 bytes), re-signed with the AOSP platform certificate
     `c8a2e9bccf597c2fb6dc66bee293fc13f2fc47ec77bc6b2b0d52c11f51192ab8`
     (v2+v3), containing the China-measured BPF patches in `netbpfload`,
     `libnetd_updatable.so` and `netd.o`.
  2. **QBT2000 fingerprint HAL and FOD geometry:** Samsung fingerprint
     service rebuilt with the `IXiaomiFingerprint` extension for `x1s` FOD
     coordinates, rc, VINTF manifest, provenance files and vendor props.
  3. **Xiaomi display feature HAL:** `vendor.xiaomi.hardware.displayfeature-
     service.hyos990`, rc, VINTF manifest, SELinux rules and 163 property
     contexts.
  4. **Broadcom Wi-Fi SAE overlays:** `AospWifiResOverlay.apk` and
     `AospWifiResOverlay_mainline.apk` rebuilt with
     `config_wifiSaeUpgradeOffloadEnabled=false`, signed with the AOSP
     platform key.
  5. **HyperOS performance HAL, settings and overlays:**
     `vendor.hyos990.perf-service`, rc, VINTF manifests, SELinux rules,
     `/dev/hyperos_perf`; `HyperOS4FrameworkOverlay.apk` (120 Hz default) and
     `HyperOS4SettingsProviderOverlay.apk` (0.85 animation scales) on
     `product` with the first-boot defaults script.
- **Branding:** `ro.mi.os.version.incremental=for x1s by tt:@flobrg59` in
  `mi_ext /etc/build.prop` line 43 (also shown in Settings > About phone).
  Window blurs enabled, 120 Hz defaults, 0.85 animation scales.
- **Installer chain from `main`:** `check-super.sh` reads `FLASH-INFO.txt`,
  checks the real `super` partition and the liblp table, and now also checks
  the real `boot` and `dtbo` partitions and their image sizes **before any
  write**. `install-logical.sh` validates `FLASH-INFO.txt`, the table and the
  source SHA-256 before writing, backs up `boot` and `dtbo` once to
  `/sdcard/HyperOS4-backup/` (fallback `/tmp/HyperOS4-backup` only when
  `/sdcard` is not mounted), writes `super.img` in one pass and reads it back.
  `update-binary` writes `boot.img` and `dtbo.img` only after `super` is
  verified and reads both back.
- **`FLASH-INFO.txt`:** machine-readable `FORMAT=1`, `VERSION=v1-hyperos4-china`,
  `SUPER_PARTITION`, `SUPER_IMAGE`, `GROUP_NAME=main`, `GROUP_MAX`,
  `PARTITION_COUNT=6`, `BOOT_PARTITION`, `BOOT_IMAGE`, `DTBO_PARTITION`,
  `DTBO_IMAGE`, six `PARTITION name size` lines and the human summary (no
  prepublication wording).

### 2.1 Installer scripts inside the zip

The zip contains nine entries, no directory entries. Images are stored;
text/scripts are deflated.

| Entry | Size (bytes) | SHA-256 | Check |
|---|---:|---|---|
| `install-logical.sh` | 15 809 | `c76ce1c2a75890abddf05e00d03a4d02447f48b31c754634b05ad85c1c8bfc77` | exact copy of `assets/install-logical.sh` |
| `META-INF/com/google/android/update-binary` | 6 860 | `f1ce491a883c0e7e75a19e0b43d1433aceb94e3a5819b64a02c11e5bcd9e2243` | exact copy of `assets/update-binary` |
| `META-INF/com/google/android/updater-script` | 276 | `976460cf8cfa87e357b8ca55d69bda6735d1ec994ed5b5800b340fea106b0545` | exact copy of `assets/updater-script` |
| `check-super.sh` | 14 092 | `9df310e21b4336b0062b87af0b18be6db1b0bacc14d2f70c8bd1901a83fd6049` | rendered `assets/check-super.sh` (14 096 bytes, SHA-256 `5b0ddcc010d5c85c27b5d024bcd14a2267905f25d54c1ad8d56beedc57445d70`) with `EXPECTED_BYTES` replaced by `9370075136` |
| `FLASH-INFO.txt` | 4 486 | `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d` | from repository root |
| `images.sha256` | 257 | — | hashes and sizes of `super.img`, `boot.img`, `dtbo.img` |
| `super.img` | 9 370 075 136 | `fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2` | stored |
| `boot.img` | 46 051 328 | `bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd` | stored |
| `dtbo.img` | 8 388 608 | `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` | stored |

The images are unchanged from the China build. Only the installer chain,
`FLASH-INFO.txt` and the audits were updated after merging `main` into
`build/china` (merge commit `b5395b1232b8d8da6e4cd17f821cad8f6eed5ddc`,
parents `f191be803deb816ef6b4a4c08e4aef892f083908` and
`7fd556f4b0ded0f001b69cf1313af56df86344d2`; no merge conflict).

### 2.2 Installer checks and refusal codes

`check-super.sh` exits 0 when all checks pass, or refuses before any write:

| Code | Meaning |
|---:|---|
| 10 | `super` partition smaller than `super.img` |
| 11 | no `/dev/block/by-name/super` |
| 12 | size of `super` unreadable |
| 13 | `FLASH-INFO.txt` absent, invalid, unsupported `FORMAT`/`VERSION`, or missing/duplicate fields (including boot/dtbo fields). On this published release, code `13` can also be the old 32-bit shell comparison: `product=5522849792` becomes negative and prints `super size check: FLASH-INFO PARTITION product is zero`. |
| 14 | a `super` size in `FLASH-INFO.txt` differs from the real partition, the zip entry or `EXPECTED`, or the partition sizes exceed `GROUP_MAX` |
| 15 | liblp table missing or differs from `FLASH-INFO.txt` (device, group, count, names or sizes) |
| 16 | no `/dev/block/by-name/boot` |
| 17 | size of `boot` unreadable |
| 18 | `BOOT_PARTITION` differs from the real `boot` partition, `BOOT_IMAGE` differs from the `boot.img` entry, or `boot.img` is bigger than the partition |
| 19 | no `/dev/block/by-name/dtbo` |
| 20 | size of `dtbo` unreadable |
| 21 | `DTBO_PARTITION` differs from the real `dtbo` partition, `DTBO_IMAGE` differs from the `dtbo.img` entry, or `dtbo.img` is bigger than the partition |

`update-binary` propagates codes 10–21 directly; `install-logical.sh` uses
codes 40–49 and `update-binary` uses 3, 36, 37, 39, 41, 44. The full table is
in [`docs/INSTALL.md`](INSTALL.md). On this build `check-super.sh` was also
tested on a bench with sparse fake partitions: rc 0 for matching sizes, rc 16
and 19 when boot/dtbo are absent, rc 18 and 21 when boot/dtbo are one byte
too small.

> **Known issue fixed after publication (code 13).** The published
> `v1-hyperos4-china` zip contains the old `check-super.sh` and old
> `install-logical.sh`, which compare `product=5522849792` in 32-bit shell
> arithmetic; TWRP's sh makes it negative and the installer stops with
> `super size check: FLASH-INFO PARTITION product is zero` (code 13, and code
> 47 in the old `install-logical.sh`). The zip and its `images.sha256` are
> unchanged. Wait for the next build, or use the manual TWRP workaround with
> the corrected repository scripts in section 6.1 of
> [`docs/FLASH-PLAN.md`](FLASH-PLAN.md). That workaround does not modify the
> zip or `images.sha256`.

## 3. What the ROM does not contain

- **No root patch:** no Magisk, KernelSU or APatch. Root is a separate step;
  the boot image is a 4.19 non-GKI kernel and can be patched separately.
- **No `vbmeta`, `metadata`, `userdata`, bootloader, recovery, modem or EFS
  image.** The installer writes only `super`, `boot` and `dtbo`.
- **No Samsung stock firmware or restore pack** in this release. Keep a way
  back to stock; the installer does not back up `super`.
- **No SetupWizard and none of the excluded Google packages from the China
  GApps plan:** 18 packages / 26 APKs / 24 177 304 bytes are not staged
  (SetupWizard, Google NetworkStack, CaptivePortalLogin, HotwordEnrollment,
  unsigned AiCore config overlay, mainline stubs, Settings safety-center
  overlay and the other entries listed in [`docs/GAPPS-CHINA.md`](GAPPS-CHINA.md)),
  and 29 Google mainline APEX modules (141 091 073 bytes) are not staged.
  `GooglePlayServicesUpdater` is removed from `product`; China keeps its AOSP
  `com.android.*` APEX equivalents.
- **No MIVI camera adapter, AIDL graphics V2 / legacy gralloc path, HIDL 6.0
  audio module or VNDK 30 layer.**
- **No fix for IMS VoLTE/VoWiFi, eSIM data, Play Integrity Device/Strong,
  Widevine L1, Wi-Fi Display, NFC payments, Android Auto or full Xiaomi
  camera processing.**
- **No physical phone validation:** the ROM has never booted on a Galaxy S20.
  The fingerprint binary hash, kernel build timestamp and overlay hashes differ
  from the Global reference build; see [`docs/BUILD-CHINA.md`](BUILD-CHINA.md)
  section 9.

## 4. Flash in TWRP

Target: Samsung Galaxy S20 `x1s`, SM-G980F / SM-G981B (Exynos 990). Another
model is refused by the installer with code 3.

1. Verify the size and SHA-256 above on a computer.
2. Copy `HyperOS4-S20.zip` to a microSD card when possible and keep a backup
   off the phone.
3. Boot the phone into TWRP. The installer needs `unzip`, `dd`, `sha256sum`,
   `od`, `awk`, `stat` and `blockdev` (or the block-size sysfs entry) in TWRP.
4. For a clean start, run **Wipe > Format Data** before flashing. Format Data
   erases `/sdcard`, including the installer backup folder; copy the zip again
   or keep it on the microSD card.
5. Choose **Install**, select `HyperOS4-S20.zip` and confirm. Do not interrupt
   the flash or disconnect the phone. Before writing, the installer validates
   `FLASH-INFO.txt`, the real `super`, `boot` and `dtbo` partitions and their
   image sizes, the liblp table and the source SHA-256 of the images. It backs
   up `boot` and `dtbo` once to `/sdcard/HyperOS4-backup/` (fallback
   `/tmp/HyperOS4-backup` only when `/sdcard` is not mounted), writes
   `super.img` in one pass, then writes `boot.img` and `dtbo.img`, with
   SHA-256 readback for each. The pre-write source check adds time to the
   flash.
6. Success ends with `done: super, boot and dtbo are written and read back`
   and exit code 0. Reboot to **System**; the first start can take several
   minutes.
7. If it bootloops or fails, read [`docs/INSTALL.md`](INSTALL.md) and
   [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md) before restoring backups or
   Samsung stock firmware.

The installer does not write `vbmeta`, `metadata`, `userdata`, bootloader,
recovery, modem, EFS or any other partition. Logs:
`/tmp/hyperos4-update-binary.log` and `/tmp/hyperos4-install-logical.log`.

## 5. Offline verification

Run from the repository root:

```sh
bash tools/audit-zip.sh work/HyperOS4-S20.zip --deep
bash tools/audit/audit-zip.sh work/HyperOS4-S20.zip --deep
bash tools/release/verify-zip.sh work/HyperOS4-S20.zip
```

Results on the published zip:

- `tools/audit-zip.sh --deep`: **AUDIT: PASS — 36 checks passed, 0 blocking
  problems** (29 structural checks + 7 semantic checks read from the zip
  alone: China super table six partitions, tethering APEX v2+v3 signature and
  AOSP certificate, China BPF offsets, 708 vendor ELF `DT_NEEDED` resolved,
  SELinux rules for the five HAL interfaces, `mi_ext` branding line 43, boot
  first-stage fstab).
- `tools/audit/audit-zip.sh --deep`: **VERDICT: PASS** — legacy deep scan
  read 9 370 075 136 bytes of `super.img`, SHA-256
  `fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2`, last
  non-zero byte 8 007 979 104, 1 298 MiB zero tail. It reports one legacy
  warning that `update-binary` has no boot backup before the first write,
  because the automatic audit does not follow the backup inside
  `install-logical.sh`; the actual single backup runs in `install-logical.sh`
  before the `super` write (code 39 on failure). All table, image, script and
  phone-size checks pass and the old `check-super.sh` boot/dtbo warning is
  gone.
- `tools/release/verify-zip.sh`: **VERIFY: PASS** — required entries, image
  hashes/sizes, `FLASH-INFO.txt` fields and absence of prepublication wording,
  exact script assets (size + SHA-256), rendered `check-super.sh` with
  `EXPECTED=9370075136`, boot/dtbo checks and codes 16–21, release docs, and
  zip against the announcement in `docs/ZIP-CHINA.txt`.
- Script comparison inside the zip against the repository:
  `install-logical.sh` 15 809 bytes / `c76ce1c2…`, `update-binary` 6 860 bytes
  / `f1ce491a…`, `updater-script` 276 bytes / `976460cf…` (all exact), and
  `check-super.sh` 14 092 bytes / `9df310e2…` equals rendered
  `assets/check-super.sh`.

### Semantic values checked for China

| Check | China value |
|---|---|
| `super` group | `main`, max 9 370 075 136; device 9 437 184 000 |
| Partitions | `system`=970 981 376@2048, `system_ext`=804 257 792@1 898 496, `product`=5 522 849 792@3 469 312, `mi_ext`=458 227 712@14 256 128, `vendor`=250 609 664@15 151 104, `odm`=1 048 576@15 640 576 |
| Tethering APEX | 39 432 845 bytes, SHA-256 `ac1b2727…`; payload 39 145 472 bytes; `apex_pubkey` SHA-256 `7728e30f50bfa5cea165f473175a08803f6a8346642b5aa10913e9d9e6defef6`; certificate `c8a2e9bc…`; v2+v3 |
| BPF patches | `netbpfload` 102 536 B: `@0xc0a4=09000014`, `@0xc0d8=06000014`, `@0xc100=09000014`; `libnetd_updatable.so` 103 648 B: `@0x91c4=34000014`; `netd.o` 510 600 B: `@0x2d80c=000001`, `@0x2de60=000001` |
| ELF `DT_NEEDED` | 708 vendor ELF, 0 unresolved in vendor or system |
| SELinux | IFingerprint=38, IXiaomiFingerprint=3, IDisplayFeature=24, IPerf/IUniperf=23, perf_service=5, property_contexts=163, file_contexts=4/4, compiled_symbols=8/8 |
| Branding | `mi_ext/etc/build.prop` line 43: `ro.mi.os.version.incremental=for x1s by tt:@flobrg59` |
| Boot fstab | six first-stage erofs rows; `odm=/odm`; `mi_ext=/mnt/vendor/mi_ext` (`nofail`) |

The China SELinux allow-rule counts (24/23/5) are lower than Global
(26/26/6) and were measured from the final China `vendor_sepolicy.cil`; the
other semantic checks use the China final images.

## 6. Release assets and links

- Tag: `v1-hyperos4-china`, created on `build/china`.
- Release URL:
  <https://github.com/camzzz67/hyperos4-s20/releases/tag/v1-hyperos4-china>
- GoFile: <https://gofile.io/d/JBdFtiqH>
- Attached GitHub asset: `FLASH-INFO.txt` (4 486 bytes, SHA-256
  `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d`).
- The release asset is downloaded after publication and compared with the
  repository / zip copy by size and SHA-256; the result is recorded in the
  release body and in `docs/BUILD-CHINA.md`.
- The Global release `v1-hyperos4` is untouched; this release is separate and
  is not marked as the repository's latest release.

---

**for x1s by tt:@flobrg59** — author: Matt (camzzz), TikTok `@flobrg59`.
