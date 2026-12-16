# HyperOS 4 China for Galaxy S20 (`x1s`) — v2-hyperos4-china

**for x1s by tt:@flobrg59**

Target: Samsung Galaxy S20 `x1s` — SM-G980F / SM-G981B (Exynos 990), TWRP
shell zip.

> **This ROM has never booted on a Galaxy S20.** It was built and checked
> offline only. No phone was used, nothing was flashed, and no physical boot,
> display, touch, radio, audio, camera, fingerprint, Wi-Fi, Bluetooth, call or
> stability test has been done. Publishing this release does not claim a phone
> test. Keep a backup and a way back to stock firmware before flashing.

> **Base:** Xiaomi 17 China HyperOS 4 OTA `OS4.0.8.0.XPCCNXM` (`pudding`,
> Android 17 / SDK 37). China is the preferred base. The older
> `v1-hyperos4-china` release and the original zip remain unchanged as an
> archive; `v2-hyperos4-china` publishes the rebuilt zip with the corrected
> 64-bit installer scripts. Nothing was rebuilt again for this tag.

## 1. Download

- **GoFile (direct file, 9.4 GB):** <https://gofile.io/d/NYGyvabR>
- **GitHub release `v2-hyperos4-china`:**
  <https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4-china>
- **Build and technical record:** [`docs/BUILD-CHINA.md`](BUILD-CHINA.md)
- **Install guide and error codes:** [`docs/INSTALL.md`](INSTALL.md)
- **First-boot capture and bootloop diagnosis:**
  [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md)
- **Download summary:** [`docs/DOWNLOAD.md`](DOWNLOAD.md)

### File identity

| Item | Value |
|---|---:|
| File | `HyperOS4-S20-china.zip` |
| Size | 9 424 530 667 bytes |
| SHA-256 | `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` |
| MD5 | `73eeb22b03db52996ee0b9bce787fc86` |
| `super.img` size / SHA-256 | 9 370 075 136 bytes / `fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2` |
| `boot.img` size / SHA-256 | 46 051 328 bytes / `bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd` |
| `dtbo.img` size / SHA-256 | 8 388 608 bytes / `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` |
| `FLASH-INFO.txt` | 4 486 bytes, SHA-256 `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d`, `VERSION=v1-hyperos4-china` |
| Audit | PASS, 36 checks, 0 blocking problems (`tools/audit-zip.sh --deep`) |
| Independent zip check | PASS (`tools/release/verify-zip.sh`) |

Verify the downloaded file on a computer before flashing:

```sh
sha256sum HyperOS4-S20-china.zip
md5sum HyperOS4-S20-china.zip
```

The upload response from `upload.gofile.io` was HTTP 200 with JSON `status=ok`,
returned size 9 424 530 667 bytes and returned MD5
`73eeb22b03db52996ee0b9bce787fc86`, both matching the local zip. The GoFile
download page returned HTTP 200. The link is recorded in
`reports/release-url-hyperos4-china-v2.txt`. The zip itself exceeds the 2 GiB
GitHub release asset limit and is served by GoFile.

### Internal `VERSION` label

The zip was not rebuilt for this publication. Its `FLASH-INFO.txt` therefore
still carries `VERSION=v1-hyperos4-china`; `v2-hyperos4-china` is the tag and
publication label of the corrected zip (same in the repository verifier). Do
not confuse the internal label with the old v1 zip: the old v1 zip has size
9 424 529 990 bytes and SHA-256 `7bedebef3552f70aee73e877f5996d21d8f9c048dab3a0947e16e12e47795a0e`,
while this v2 zip has size 9 424 530 667 bytes and SHA-256
`6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14`.

## 2. What the ROM contains

- **China base:** Xiaomi 17 China HyperOS 4 `OS4.0.8.0.XPCCNXM` (`pudding`,
  Android 17 / SDK 37) for `system`, `system_ext`, `product` and `mi_ext`,
  built on the LineageOS 24.0 `x1s` vendor (nightly 2026-12-11) and Linux
  4.19.325 kernel with the 25 `At30c/HyOS990` patches.
- **One raw `super.img`:** 9 370 075 136 bytes, six readonly logical
  partitions in group `main`: `system` (970 981 376 bytes), `system_ext`
  (804 257 792), `product` (5 522 849 792), `mi_ext` (458 227 712), `vendor`
  (250 609 664), `odm` (1 048 576). Group maximum 9 370 075 136 bytes;
  64 MiB margin below the 9 437 184 000-byte `super` partition. Legacy EROFS
  layout readable by the 4.19 kernel.
- **`boot.img`:** 46 051 328 bytes, Linux 4.19.325 `x1s` kernel with the 25
  patches, LZ4-legacy ramdisk (2 195 608 bytes) whose first-stage
  `fstab.exynos990` mounts the six erofs logical partitions plus `odm` at
  `/odm` and `mi_ext` at `/mnt/vendor/mi_ext` (`nofail`). Fits the
  61 865 984-byte `boot` partition.
- **`dtbo.img`:** 8 388 608 bytes, unchanged LineageOS 24.0 `x1s` image;
  fills the 8 388 608-byte `dtbo` partition.
- **GApps = Google Play Store and Google Play services.** 72 manifest rows
  staged (42 APKs and 30 companion files): Play Store, `GmsCore`, GSF,
  ConfigUpdater and matching permissions/properties
  (`ro.com.google.gmsversion=17_202608`). SetupWizard is not staged; China
  `Provision` and `ManagedProvisioning` are kept.
- **Five fixes:** BPF-on-4.19 tethering APEX; QBT2000 fingerprint HAL and FOD
  geometry; Xiaomi display-feature HAL; Broadcom Wi-Fi SAE overlays; HyperOS
  performance HAL, settings and overlays (120 Hz / 0.85 animation defaults).
- **Branding:** `ro.mi.os.version.incremental=for x1s by tt:@flobrg59` in
  `mi_ext /etc/build.prop`.
- **Installer chain from `main`:** see section 2.1 and 2.2. It writes only
  `super`, `boot` and `dtbo`, backs up `boot` and `dtbo` once to
  `/sdcard/HyperOS4-backup/` (fallback `/tmp/HyperOS4-backup` only when
  `/sdcard` is not mounted), and reads each image back.

### 2.1 Installer scripts inside the v2 zip

The zip contains nine entries, no directory entries. Images are stored;
text/scripts are deflated.

| Entry | Size (bytes) | SHA-256 | Check |
|---|---:|---|---|
| `check-super.sh` | 14 723 | `9724d0b51cc8a88efd71a76d48aae9ab623ac4651803c6cbeeb1b9c74cac598f` | rendered `assets/check-super.sh` with `EXPECTED=9370075136`; 64-bit `awk` checks; validates real `super`, `boot`, `dtbo` partitions and images before write (codes 10–21) |
| `install-logical.sh` | 16 508 | `ace0728210a558297460c4a17db326ef4aa71a7d73d05dfe2aef123c75027b84` | exact copy of `assets/install-logical.sh`; 64-bit size checks, source SHA-256, backup, write and readback (codes 40–49) |
| `META-INF/com/google/android/update-binary` | 7 286 | `4595cd285843885adbf4a2d518292a2736e77a49ff25e3184bf16d49651dc039` | exact copy of `assets/update-binary`; shell installer without `OUTFD`, `ui_print` or `>&35`; `echo | tee -a` logs only |
| `META-INF/com/google/android/updater-script` | 276 | `976460cf8cfa87e357b8ca55d69bda6735d1ec994ed5b5800b340fea106b0545` | comment stub, no `package_extract_file` for `super.img` |
| `FLASH-INFO.txt` | 4 486 | `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d` | machine-readable fields, `BOOT_*`/`DTBO_*` and human summary; `VERSION=v1-hyperos4-china` |
| `images.sha256` | 257 | — | hashes and sizes of `super.img`, `boot.img`, `dtbo.img` |
| `super.img` | 9 370 075 136 | `fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2` | stored, unchanged from v1 |
| `boot.img` | 46 051 328 | `bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd` | stored, unchanged from v1 |
| `dtbo.img` | 8 388 608 | `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` | stored, unchanged from v1 |

The images are byte-identical to the old v1 zip (`super`, `boot`, `dtbo`
and `images.sha256` were copied byte for byte). Only the text entries changed:
the scripts are the fixed 64-bit versions and `FLASH-INFO.txt` is the complete
version. The old v1 entries (14 092-byte `check-super.sh`, 15 809-byte
`install-logical.sh`, 6 860-byte `update-binary`) are not used by this zip.

### 2.2 Installer checks and refusal codes

`check-super.sh` exits 0 when all checks pass, or refuses before any write:

| Code | Meaning |
|---:|---|
| 10 | `super` partition smaller than `super.img` |
| 11 | no `/dev/block/by-name/super` |
| 12 | size of `super` unreadable |
| 13 | `FLASH-INFO.txt` absent, invalid, unsupported `FORMAT`/`VERSION`, or missing/duplicate fields |
| 14 | a `super` size in `FLASH-INFO.txt` differs from the real partition, the zip entry or `EXPECTED`, or the partition sizes exceed `GROUP_MAX` |
| 15 | liblp table missing or differs from `FLASH-INFO.txt` |
| 16 | no `/dev/block/by-name/boot` |
| 17 | size of `boot` unreadable |
| 18 | `BOOT_PARTITION` differs from the real `boot` partition, `BOOT_IMAGE` differs from the `boot.img` entry, or `boot.img` is bigger than the partition |
| 19 | no `/dev/block/by-name/dtbo` |
| 20 | size of `dtbo` unreadable |
| 21 | `DTBO_PARTITION` differs from the real `dtbo` partition, `DTBO_IMAGE` differs from the `dtbo.img` entry, or `dtbo.img` is bigger than the partition |

All size comparisons use 64-bit `awk`, so `product=5 522 849 792` is accepted
when the table matches. `install-logical.sh` uses codes 40–49 and repeats the
64-bit checks; `update-binary` uses 3, 36, 37, 39, 41, 44 and propagates
codes 10–21. Full table: [`docs/INSTALL.md`](INSTALL.md).

> **Fixed since v1.** The archived `v1-hyperos4-china` zip contains the old
> `check-super.sh` and `install-logical.sh` that compare
> `product=5 522 849 792` in 32-bit shell arithmetic and stop with
> `super size check: FLASH-INFO PARTITION product is zero` (code 13, or code
> 47 in the old `install-logical.sh`). That old zip is unchanged; use this
> v2 zip instead.

## 3. What the ROM does not contain

- **No root patch:** no Magisk, KernelSU or APatch. Root is a separate step.
- **No `vbmeta`, `metadata`, `userdata`, bootloader, recovery, modem or EFS
  image.** The installer writes only `super`, `boot` and `dtbo` and does not
  back up `super`.
- **No SetupWizard and none of the excluded packages from the China GApps
  plan**, and no Google mainline APEX modules.
- **No MIVI camera adapter, AIDL graphics V2 / legacy gralloc path, HIDL 6.0
  audio module or VNDK 30 layer.**
- **No fix for IMS VoLTE/VoWiFi, eSIM data, Play Integrity Device/Strong,
  Widevine L1, Wi-Fi Display, NFC payments, Android Auto or full Xiaomi
  camera processing.**
- **No physical phone validation:** the ROM has never booted on a Galaxy S20.
  TWRP installation, mounting of the six logical partitions, first boot,
  display, touch, radio, audio, cameras, fingerprint, Wi-Fi, Bluetooth and
  calls remain unproven on the phone.

## 4. Flash in TWRP

Target: Samsung Galaxy S20 `x1s`, SM-G980F / SM-G981B (Exynos 990). Another
model is refused by the installer with code 3.

1. Verify the size, SHA-256 and MD5 above on a computer.
2. Copy `HyperOS4-S20-china.zip` to a microSD card when possible and keep a
   backup off the phone.
3. Boot the phone into TWRP. The installer needs `unzip`, `dd`, `sha256sum`,
   `od`, `awk`, `stat` and `blockdev` (or the block-size sysfs entry) in TWRP.
4. For a clean start, run **Wipe > Format Data** before flashing. Format Data
   erases `/sdcard`, including the installer backup folder; copy the zip again
   or keep it on the microSD card.
5. Choose **Install**, select `HyperOS4-S20-china.zip` and confirm. Do not
   interrupt the flash or disconnect the phone. Before writing, the installer
   validates `FLASH-INFO.txt`, the real `super`, `boot` and `dtbo` partitions
   and their image sizes, the liblp table and the source SHA-256 of the images.
   It backs up `boot` and `dtbo` once to `/sdcard/HyperOS4-backup/` (fallback
   `/tmp/HyperOS4-backup` only when `/sdcard` is not mounted), writes
   `super.img` in one pass, then writes `boot.img` and `dtbo.img`, with
   SHA-256 readback for each.
6. Success ends with `done: super, boot and dtbo are written and read back`
   and exit code 0. Reboot to **System**; the first start can take several
   minutes. `update-binary` logs with `echo | tee -a`; it has no `OUTFD`,
   `ui_print` or `>&35` updater descriptor.
7. If it bootloops or fails, read [`docs/INSTALL.md`](INSTALL.md) and
   [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md) before restoring backups or
   Samsung stock firmware.

The installer does not write `vbmeta`, `metadata`, `userdata`, bootloader,
recovery, modem, EFS or any other partition. Logs:
`/tmp/hyperos4-update-binary.log` and `/tmp/hyperos4-install-logical.log`.

## 5. Offline verification

Run from the repository root:

```sh
bash tools/audit-zip.sh work/rebuilt/HyperOS4-S20-china.zip --deep
bash tools/release/verify-zip.sh work/rebuilt/HyperOS4-S20-china.zip
```

Results on this v2 zip:

- `tools/audit-zip.sh --deep`: **AUDIT: PASS — 36 checks passed, 0 blocking
  problems** (29 structural checks + 7 semantic checks read from the zip
  alone).
- `tools/release/verify-zip.sh`: **VERIFY: PASS** — required entries, image
  hashes/sizes, `FLASH-INFO.txt` fields and absence of prepublication wording,
  exact script assets (size + SHA-256), rendered `check-super.sh` with
  `EXPECTED=9370075136`, boot/dtbo checks and codes 16–21, release docs, and
  zip against the announcement in `docs/ZIP-CHINA.txt`. The internal
  `FLASH-INFO.txt` version `v1-hyperos4-china` is expected by the verifier.
- Script comparison inside the zip against the repository:
  `install-logical.sh` 16 508 bytes / `ace07282…`, `update-binary` 7 286 bytes
  / `4595cd28…`, `updater-script` 276 bytes / `976460cf…` (all exact), and
  `check-super.sh` 14 723 bytes / `9724d0b5…` equals rendered
  `assets/check-super.sh` with `EXPECTED=9370075136`.
- The Global v2 zip carries the same installer version with
  `check-super.sh` 14 723 bytes / `a9784330…` and `EXPECTED=9382658048`; its
  `FLASH-INFO.txt` adds `BOOT_*`/`DTBO_*` (4 369 bytes, SHA-256
  `745bbca8c141c48c234069f5f0cebd47ac7f1e10a1a7a3d14e9b1688f9d9873e`).

The images and semantic checks are the same as the China build: China super
table six partitions (`system`=970 981 376, `system_ext`=804 257 792,
`product`=5 522 849 792, `mi_ext`=458 227 712, `vendor`=250 609 664,
`odm`=1 048 576), tethering APEX/BPF patches, 708 vendor ELF with 0 unresolved
`DT_NEEDED`, SELinux rules for the five HAL interfaces, branding line 43 and
the six-row first-stage fstab.

## 6. Release assets and links

- **Tag:** `v2-hyperos4-china`, created from `main`.
- **Release URL:**
  <https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4-china>
- **GoFile:** <https://gofile.io/d/NYGyvabR>
- **Link record:** `reports/release-url-hyperos4-china-v2.txt`
- **Publication report:** [`reports/PUBLISH-v2.md`](../reports/PUBLISH-v2.md)
- The old `v1-hyperos4-china` and `v1-hyperos4` releases and tags are
  untouched. China is published first; the v2 Global publication is
  `v2-hyperos4`.

---

**for x1s by tt:@flobrg59** — author: Matt (camzzz), TikTok `@flobrg59`.
