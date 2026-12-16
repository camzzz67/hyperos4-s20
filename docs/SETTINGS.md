# Settings, branding and first-boot defaults — HyperOS 4 (`x1s`)

Current release summary for `v1-hyperos4` (16 December 2026). The full
build-time measurements and evidence tables up to 15 December 2026 remain in
git history at commit `a5bf38246f4fadbf435773567548cd8acf1b6936`
(`docs/SETTINGS.md` at that commit); the images are unchanged in the rebuilt
zip.

## Current zip identity

- Size: **9 437 111 920 bytes**
- SHA-256: `4340add8de227fb645f3843c4cb20014dfed88cef8929a2e7b28be31a0706be7`
- MD5: `bdd0963c15e17ffd1e2d6d8279bc72c3`
- GoFile: <https://gofile.io/d/TjKWW67I>
- Audit: **PASS — 36 checks, 0 blocking problems**
- `FLASH-INFO.txt`: 3 791 bytes, machine-readable format/version/super/table
  fields and human summary; attached to release `v1-hyperos4`.

## Settings and branding in the images

| Item | Value / proof |
|---|---|
| OS version row | `ro.mi.os.version.incremental=for x1s by tt:@flobrg59` in `mi_ext` `/etc/build.prop`; read by Settings > About phone with no suffix |
| Window and transition animation scales | `0.85` |
| Animator duration scale | `0.85` (first-boot service) |
| Window blurs | enabled (`disable_window_blurs=0`) |
| Refresh rate | peak and minimum defaults `120` |
| First-stage fstab | `odm` at `/odm`, `mi_ext` at `/mnt/vendor/mi_ext` |
| Overlays | `HyperOS4FrameworkOverlay.apk` and `HyperOS4SettingsProviderOverlay.apk` in `/product/overlay/`, priority 10000 |
| First-boot service | `/product/etc/init/init.hyperos4_defaults.rc` and `/product/etc/hyperos4_defaults.sh`; applies defaults once on a fresh settings database |
| Google apps | Google Mobile Services and Play Store remain in the images; no package was removed |
| Root | not included; separate step |

## Static verification recorded for this release

- `system`, `system_ext`, `product`, `mi_ext` use the legacy EROFS layout
  readable by Linux 4.19; `vendor` and `super` pass `fsck.erofs`/table checks.
- The semantic audit from the zip alone verifies the six-partition `super`
  table, tethering APEX signature and certificate, BPF patch offsets, vendor
  ELF `DT_NEEDED`, SELinux rules for the five HAL interfaces, `mi_ext`
  branding and the boot first-stage `fstab` (7 semantic checks, 36 total).
- Final image hashes: `super.img` `2c7e72af…eca1e` (9 382 658 048 bytes),
  `boot.img` `f8e23cd9…ba56` (46 051 328 bytes), `dtbo.img` `a3c084c0…a2bf`
  (8 388 608 bytes).
- `super.img` keeps 54 525 952 bytes (52 MiB) below the 9 437 184 000-byte
  `super` partition.

## Phone confirmation still required

The settings, branding, mounts, refresh rate, blur, animation scales and
first-boot service have not been observed on a physical phone. The ROM has
never booted on a Galaxy S20; see `docs/INSTALL.md` section 7 for the
commands to run after a first start and `docs/BOOT-DIAGNOSTIC.md` for
bootloop captures.
