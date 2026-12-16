# Download HyperOS 4 for Galaxy S20 (`x1s`) — v2-hyperos4-china and v2-hyperos4

Published 16 December 2026. **China is the recommended base.** These are the
same rebuilt zips produced earlier on 16 December 2026 with the corrected
64-bit installer scripts; nothing was rebuilt for this publication.

> **Warning: this ROM has never booted on a Galaxy S20.** It was built and
> verified offline only. No phone was used, nothing was flashed, and no
> physical boot, display, touch, radio, audio, camera, fingerprint, Wi-Fi,
> Bluetooth or call test has been done. Keep a backup and a way back to stock
> firmware before flashing.

## What the v2 zips correct

The older `v1-hyperos4-china` and `v1-hyperos4` zips are kept unchanged as
archives, but their installer scripts stop with code 13 or 47 on the `product`
size (32-bit shell arithmetic in TWRP). The new **v2** zips contain the fixed
installer chain from `main`:

- **64-bit size checks** (`awk`) in `check-super.sh` and `install-logical.sh`;
  the 32-bit overflow on the `product` size is fixed (no more code 13 / 47 on
  that check).
- **`check-super.sh` also checks `boot` and `dtbo`** before any write: real
  partition sizes and image sizes, refusal codes 16–21.
- **Installer without `OUTFD`**: `update-binary` (7 286 bytes) is the shell
  installer from `main`; it uses `echo | tee -a` logs and has no `OUTFD`, no
  `ui_print`, no `/proc/self/fd` write and no `>&35` updater descriptor.
  `updater-script` remains a 276-byte comment stub.
- **Complete `FLASH-INFO.txt`**: machine-readable fields plus the human summary;
  the Global file now includes the `BOOT_*` and `DTBO_*` fields (4 369 bytes);
  the China file already had them (4 486 bytes).

The images (`super.img`, `boot.img`, `dtbo.img`) are byte-for-byte identical
to the v1 zips. The internal `FLASH-INFO.txt` line `VERSION=` stays
`v1-hyperos4-china` (China) and `v1-hyperos4` (Global) because no zip was
rebuilt; `v2-*` is the tag of this corrected publication. The repository
verifiers expect that internal version.

## China release — `v2-hyperos4-china`

Base: Xiaomi 17 China HyperOS 4 **`OS4.0.8.0.XPCCNXM`** (`pudding`, Android
17 / SDK 37). Recommended package.

- **GoFile (direct file, 9.4 GB):** <https://gofile.io/d/NYGyvabR>
- **GitHub release `v2-hyperos4-china`:**
  <https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4-china>
- **Release record:** [`docs/RELEASE-HYPEROS4-CHINA.md`](RELEASE-HYPEROS4-CHINA.md)
- **Build record:** [`docs/BUILD-CHINA.md`](BUILD-CHINA.md)
- **Install guide:** [`docs/INSTALL.md`](INSTALL.md)

| Item | Value |
|---|---:|
| File | `HyperOS4-S20-china.zip` |
| Size | 9 424 530 667 bytes |
| SHA-256 | `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` |
| MD5 | `73eeb22b03db52996ee0b9bce787fc86` |
| Audit | PASS, 36 checks, 0 blocking problems (`tools/audit-zip.sh --deep`) |
| Independent check | PASS (`tools/release/verify-zip.sh`) |
| `FLASH-INFO.txt` | 4 486 bytes (SHA-256 `003d853c6a60af958123b4751a7c56ff936c02777c3fcb407b05503f4ece473d`), inside the zip, `VERSION=v1-hyperos4-china` |
| GoFile page check | upload response HTTP 200, size and MD5 match; download page HTTP 200; link recorded in `reports/release-url-hyperos4-china-v2.txt` |

Included: China base `OS4.0.8.0.XPCCNXM`; GApps = Google Play Store
(`Phonesky.apk`) and Google Play services (`GmsCore`, GSF, ConfigUpdater and
matching permissions/properties); five fixes (BPF-on-4.19 tethering APEX,
QBT2000 fingerprint HAL/FOD, Xiaomi display-feature HAL, Broadcom Wi-Fi SAE
overlays, HyperOS performance HAL/settings/overlays); branding
`for x1s by tt:@flobrg59`; corrected installer chain with real `super`,
`boot` and `dtbo` checks before any write (codes 10–21), one
`/sdcard/HyperOS4-backup` backup of `boot`/`dtbo`, source SHA-256 checks and
one-pass `super.img` write with readback.

Excluded: SetupWizard and the 18 excluded GApps packages / 26 APKs from the
China plan and 29 Google mainline APEX modules; root patches; `vbmeta`,
`metadata`, `userdata`, bootloader, recovery, modem, EFS and Samsung stock
firmware; MIVI camera adapter, AIDL graphics V2 / legacy gralloc, HIDL 6.0
audio and VNDK 30; fixes for IMS VoLTE/VoWiFi, eSIM data, Play Integrity,
Widevine L1, Wi-Fi Display, NFC payments, Android Auto or full Xiaomi camera
processing. No physical phone validation; the ROM has never booted on a
Galaxy S20. Details and hashes: [`docs/RELEASE-HYPEROS4-CHINA.md`](RELEASE-HYPEROS4-CHINA.md).

Verify the download on a computer before flashing:

```sh
sha256sum HyperOS4-S20-china.zip
md5sum HyperOS4-S20-china.zip
```

Short TWRP procedure: verify the hashes; copy the zip to a microSD card;
boot TWRP; run **Wipe > Format Data** for a clean start (this erases
`/sdcard`, including the backup folder); choose **Install**,
`HyperOS4-S20-china.zip`, confirm; boot **System** after `done: super, boot
and dtbo are written and read back`. Full steps, error codes and recovery
paths: [`docs/RELEASE-HYPEROS4-CHINA.md`](RELEASE-HYPEROS4-CHINA.md) and
[`docs/INSTALL.md`](INSTALL.md).

## Global release — `v2-hyperos4`

Base: Xiaomi 17 Global HyperOS 4 **`OS4.0.1.0.XPCMIXM`** (`pudding_global`,
Android 17 / SDK 37). Secondary to the China base.

- **GoFile (direct file, 9.4 GB):** <https://gofile.io/d/mIOZANBm>
- **GitHub release `v2-hyperos4`:**
  <https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4>
- **Release record and installation guide:**
  [`docs/RELEASE-HYPEROS4.md`](RELEASE-HYPEROS4.md),
  [`docs/INSTALL.md`](INSTALL.md)
- **First-boot diagnostic plan:**
  [`docs/BOOT-DIAGNOSTIC.md`](BOOT-DIAGNOSTIC.md)

GitHub release assets are limited to 2 GiB, so the 9.4 GB zip is hosted on
GoFile. The GitHub release carries the same size, hashes and link.

### File identity

| Item | Value |
|---|---:|
| File | `HyperOS4-S20-global.zip` |
| Size | 9 437 113 435 bytes |
| SHA-256 | `1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3` |
| MD5 | `069d9ae447e1261d4521f6b3c45263d0` |
| Audit | PASS, 36 checks, 0 blocking problems (`tools/audit-zip.sh --deep`) |
| Independent check | PASS (`tools/release/verify-zip.sh`) |
| `FLASH-INFO.txt` | 4 369 bytes (SHA-256 `745bbca8c141c48c234069f5f0cebd47ac7f1e10a1a7a3d14e9b1688f9d9873e`), inside the zip, `VERSION=v1-hyperos4`; adds `BOOT_*`/`DTBO_*` fields |
| GoFile page check | upload response HTTP 200, size and MD5 match; download page HTTP 200; link recorded in `reports/release-url-hyperos4-v2.txt` |

This v2 zip is the rebuilt zip with the fixed installer entries described
above; the Global images are unchanged from the v1 build (`super.img` SHA-256
`2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e`,
`boot.img` SHA-256 `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56`,
`dtbo.img` SHA-256 `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf`).
See [`docs/RELEASE-HYPEROS4.md`](RELEASE-HYPEROS4.md) for contents, exclusions
and the full TWRP procedure.

## Archived v1 releases (old scripts, kept unchanged)

The first publications remain available with their original tags and data,
but they are **not** the fixed zips:

- **China `v1-hyperos4-china`:** GoFile <https://gofile.io/d/JBdFtiqH>,
  release <https://github.com/camzzz67/hyperos4-s20/releases/tag/v1-hyperos4-china>,
  `HyperOS4-S20.zip`, 9 424 529 990 bytes, SHA-256
  `7bedebef3552f70aee73e877f5996d21d8f9c048dab3a0947e16e12e47795a0e`,
  MD5 `5f24ad243b11db7a2d5fc28c78637241`.
- **Global `v1-hyperos4`:** GoFile <https://gofile.io/d/TjKWW67I>,
  release <https://github.com/camzzz67/hyperos4-s20/releases/tag/v1-hyperos4>,
  `HyperOS4-S20.zip`, 9 437 111 920 bytes, SHA-256
  `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7`,
  MD5 `bdd0963c15e17ffd1e2d6d8279bc72c3`.

Both v1 zips used the old 32-bit shell comparison on `product` and can stop
with `super size check: FLASH-INFO PARTITION product is zero` (code 13, then
code 47). Use the v2 zips instead.

## Still to prove on a real Galaxy S20

Nothing below has been observed on a phone; publication does not claim it:

- TWRP installation with the corrected scripts, the backup/restore round
  trip and the `boot`/`dtbo` readback.
- First-stage creation and mount of all six logical partitions (`system`,
  `system_ext`, `product`, `mi_ext`, `vendor`, `odm`) from the real `super`.
- First boot to Android with the Android 17 `init` from this `boot.img`.
- Display, touch, radio/calls/SMS/data, audio, cameras, fingerprint, Wi-Fi,
  Bluetooth, sensors and reboot stability.

Keep a backup and a way back to stock firmware before any flash. No flash is
requested by this publication.
