# HyperOS 4 settings, branding and flagship defaults (x1s)

Date: 15 December 2026. Target: Galaxy S20 `x1s` (SM-G980F / SM-G981B,
Exynos 990).

This document describes the settings and branding changes in the HyperOS 4
build for the S20, with the code and image evidence for each claim. The
logical images, `super.img`, the boot image and the TWRP zip were rebuilt and
the static audit passed. Nothing was flashed or booted on a phone in this
workspace.

## 1. Summary of changes

| Item | Value | Where it is applied |
|---|---|---|
| OS version in Settings > About phone | `for x1s by tt:@flobrg59` | `ro.mi.os.version.incremental` in `mi_ext.img` entry `/etc/build.prop`, read at `/mnt/vendor/mi_ext/etc/build.prop` |
| Window and transition animation scale defaults | `0.85` (85%) | Static RRO `HyperOS4SettingsProviderOverlay.apk` in `/product/overlay/` |
| Animator duration scale default | `0.85` | First-boot script `/product/etc/hyperos4_defaults.sh` |
| Window blurs | Enabled (`disable_window_blurs=0`) | First-boot script; native framework blur flags |
| Refresh rate defaults | Peak 120 Hz, minimum 120 Hz | Static RRO `HyperOS4FrameworkOverlay.apk` and first-boot script |
| Boot fstab | Mount `odm` and `mi_ext` in first stage | `boot-hyos990-x1s.img` ramdisk `/system/etc/fstab.exynos990` |
| Google apps and Play Store | Kept from the base, no package removed | `product` and `system_ext` |
| Root | Separate; no root patch in the zip | `boot-hyos990-x1s.img` (4.19, non-GKI) |

No property key was wrong, so the branding property and its value were not
changed. The final images include these settings/branding changes together
with the fixes in `docs/FIXES.md` (BPF APEX, HALs, Wi-Fi overlay, kernel and
ramdisk fstab).

## 2. OS version in Settings > About phone

### 2.1 APK, activity and exact property read

The About phone screen is in `Settings.apk`, stored in `system_ext.img` at
`/priv-app/Settings/Settings.apk` (`package com.android.settings`,
`versionName 17`). `work/tmp/settings_manifest.txt` lines 3146-3166 declare
the activity and fragment:

```
3146: A: ...:name(0x01010003)="com.android.settings.Settings$MyDeviceInfoActivity"
3151: A: ...:name(0x01010003)="android.settings.DEVICE_INFO_SETTINGS"
3166: A: ...:value(0x01010024)="com.android.settings.device.MiuiMyDeviceSettings"
```

Decompiled bytecode (`dexdump`) of `com.android.settings.device.MiuiMyDeviceSettings`:

- `work/tmp/classes3_dexdump.txt` lines 389205-389224,
  `MiuiMyDeviceSettings.handleUpdateXms`: calls
  `MiuiVersionController.setVersionCode` (line 389218) and
  `MiuiVersionNameCard.setVersionCode` (line 389223).
- Both `MiuiVersionNameCard.setVersionCode`
  (`work/tmp/classes3_dexdump.txt` lines 393968-393982) and
  `MiuiVersionController.setVersionCode` (lines 402478-402488) call, in
  order, `MiuiAboutPhoneUtils.getOsVersionCode()`,
  `addVersionSuffix(Context, String)` and `addPatchSuffix(Context, String)`,
  then set the preference summary/text (line 393983, `setText`).

The exact property is read in
`work/tmp/MiuiAboutPhoneUtils_dexdump.txt` lines 1625-1652,
`MiuiAboutPhoneUtils.getOsVersionCode()`:

```
1634: 21581c: const-string v0, "ro.mi.os.version.incremental" // string@dc9a
...
1641: invoke-static {v0, v1}, Landroid/os/SystemProperties;.get:(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;
```

`getOsVersionCode()` removes only an optional leading `OS` when the value is
longer than 2 characters. The value in `work/tmp/miext_tree/etc/build.prop`
line 42 (image `mi_ext.img` entry `/etc/build.prop`, mode 0644, xattr
`u:object_r:system_file:s0`) is:

```
42: ro.mi.os.version.incremental=for x1s by tt:@flobrg59
```

It has no `OS` prefix, so the method returns `for x1s by tt:@flobrg59`
unchanged. The key read by the screen and the key written in the image are
the same: **no key correction was needed**.

Note on paths: `/mi_ext/etc/build.prop` in earlier notes is the
`mi_ext.img` entry `/etc/build.prop`. HyperOS init reads that file at
`/mnt/vendor/mi_ext/etc/build.prop` (see 2.3), so the partition must be
mounted at `/mnt/vendor/mi_ext`.

### 2.2 Suffix and derived-property checks

The value is not modified by the suffix helpers:

| Key | Value in images / code | Reader and evidence | Effect on our value |
|---|---|---|---|
| `ro.mi.os.version.incremental` | `for x1s by tt:@flobrg59` (mi_ext line 42) | `MiuiAboutPhoneUtils.getOsVersionCode`, `MiuiAboutPhoneUtils_dexdump.txt:1625-1652` | Base string; only a leading `OS` is stripped, so unchanged |
| `persist.sys.xms.version` | absent from the ROM | `getXmsVersion()`, `MiuiAboutPhoneUtils_dexdump.txt:2258-2280`; property context line 128 | Empty, `isValid()` returns false |
| `ro.mi.xms.version.incremental` | empty (mi_ext line 2: `ro.mi.xms.version.incremental=`) | `getRoXmsVersion()`, `MiuiAboutPhoneUtils_dexdump.txt:1919-1935` | Empty, `isValid()` returns false |
| `ro.build.patch_version` | absent from all partition build.prop files | `getPatchVersion()`, `MiuiAboutPhoneUtils_dexdump.txt:1683-1701` | Empty; `addPatchSuffix()` returns the input unchanged |
| `ro.miui.cust_incremental` | absent from all partition build.prop files | `getMiuiVersionInCard()`, `MiuiAboutPhoneUtils_dexdump.txt:1240-1310` (string at line 1256) | Empty; the method returns `getOsVersionCode()` directly |

The validation pattern is `^[a-zA-Z][0-9]{1,3}$`
(`MiuiAboutPhoneUtils_dexdump.txt` lines 51-64, `<clinit>`).
`addVersionSuffix` (`MiuiAboutPhoneUtils_dexdump.txt` lines 141-174, offset
`214a10`) tests `isValid(getXmsVersion())` and
`isValid(getRoXmsVersion())`; when both are false, its branch
`0010 if-nez v2,0015; 0012 if-nez v3,0015; 0014 return v5` returns the
original string with no suffix. `addPatchSuffix` (lines 113-130, offset
`213d0c`) returns the original string when `getPatchVersion()` is empty.
Therefore the row shows `for x1s by tt:@flobrg59` with no `.D01` or patch
suffix.

No other partition defines either version key. A scan of the extracted
`/system/build.prop`, `/system_ext/etc/build.prop`, `/product/etc/build.prop`,
`/vendor/build.prop`, `/odm/etc/build.prop` and
`/mnt/vendor/mi_ext/etc/build.prop` finds only the two `mi_ext` lines above.
No init `.rc` file or script writes these properties; `cust_features.xml`
line 226 only lists `ro.mi.os.version.incremental` as a feature.
`system_ext_property_contexts` line 29 assigns the `ro.mi.os.` prefix to
`u:object_r:exported_system_prop:s0`; line 128 assigns
`persist.sys.xms.version` to `xms_prop`; line 448 assigns
`ro.build.patch_version` to `mipatch_prop`.

### 2.3 Boot mount fix and real init load order

The previous boot ramdisk fstab (`/system/etc/fstab.exynos990`) mounted only
`system`, `system_ext`, `vendor` and `product`, so neither `odm` nor
`mi_ext` was mounted before HyperOS init read its build.prop. HyperOS init
actually reads `/mnt/vendor/mi_ext/etc/build.prop` and
`/mnt/vendor/mi_ext/etc/private/build.prop`:

- `system.img` `/system/bin/init`, string offset `0x25212`:
  `/mnt/vendor/mi_ext/etc/build.prop` (code references at `0x1004bc` and
  `0x1004d4`);
- string offset `0x1dac4`: `/mnt/vendor/mi_ext/etc/private/build.prop`
  (references at `0x100510`, `0x100524`);
- there is no literal `/mi_ext/` path in this init binary.

`tools/boot/rebuild-boot.py` was corrected to rebuild an LZ4-legacy ramdisk
and boot header v2 correctly, and two entries were added to the ramdisk
`/system/etc/fstab.exynos990`:

```
system     /system         erofs    ro            wait,logical,first_stage_mount
system_ext /system_ext     erofs    ro            wait,logical,first_stage_mount
vendor     /vendor         erofs    ro            wait,logical,first_stage_mount
product    /product        erofs    ro            wait,logical,first_stage_mount
odm        /odm            erofs    ro            wait,logical,first_stage_mount
mi_ext     /mnt/vendor/mi_ext erofs ro          wait,logical,first_stage_mount,nofail
```

The diff is recorded in `docs/FIXES.md` section 7 and was rechecked from the final boot image. Only
`system/etc/fstab.exynos990` among the 16 ramdisk cpio entries changed, and
the kernel, second stage, recovery_dtbo and dtb sections are byte-identical
to the previous 4.19 boot image. This mount fix is required for the
property written in `mi_ext` to be loaded at all.

Real load order decoded from `system/bin/init` (`system/core/init/property_service.cpp`
strings and ADRP+ADD references in `PropertyLoadBootDefaults`):

1. `/system/build.prop` (`0x251d9`, ref `0x100168`)
2. `/system_ext/etc/build.prop` (partition string `system_ext` at `0x21da2`,
   ref `0x1001c0`, helper format `/etc/build.prop`)
3. `/system_dlkm/etc/build.prop` (`0x2b474`, ref `0x1001f4`)
4. `/vendor/default.prop` (`0x13e73`, ref `0x10022c`)
5. `/vendor/build.prop` (`0x2c2ed`, ref `0x100264`)
6. `/vendor_dlkm/etc/build.prop` (`0x2b490`, ref `0x10029c`)
7. `/odm_dlkm/etc/build.prop` (`0x1b308`, ref `0x1002d4`)
8. `/mnt/vendor/mi_product/etc/build.prop` (`0x251ec`, refs `0x10036c`,
   `0x100380`)
9. `/mnt/vendor/mi_ext/etc/build.prop` (`0x25212`, refs `0x1004bc`,
   `0x1004d4`)
10. `/mnt/vendor/mi_ext/etc/private/build.prop` (`0x1dac4`, refs `0x100510`,
    `0x100524`)

Standard second-stage partition loading also covers `product` and `odm`.
Because only `mi_ext` defines `ro.mi.os.version.incremental` and
`ro.mi.xms.version.incremental`, no earlier or later file competes with
them. `ro.*` properties are read-only and write-once after load; init aborts
on a conflicting `ro.*` assignment, and no other writer exists in the
images.

New boot image fingerprint:

| Item | Value |
|---|---|
| Image | `work/out/boot-hyos990-x1s.img` |
| Size | 46 051 328 bytes |
| SHA-256 | `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56` |
| Previous boot | 45 688 832 bytes, SHA-256 `a0dc569af2a6fbc15a806b4652c76c07f4e96af19c3d114ffcc5c8c9bb3f3213` |
| Ramdisk | LZ4 legacy, 2 195 608 bytes (was 1 834 424 bytes) |
| Header ID | `6cc5d706665724633c51d212f3f83dd916d471bc000000000000000000000000` |
| Kernel / dtb | kernel `work/out/Image` (`126f1526cdd48e8f6ccf54cfabc9f1cf12ec78ac3f62ea55dfd1f727f4355d08`, 43 507 728 bytes); dtb byte-identical to previous boot |

## 3. Animation scale defaults and first-boot service

The window and transition animation scale defaults are set by the static RRO
`/product/overlay/HyperOS4SettingsProviderOverlay.apk`
(`work/tmp/overlays/settings/AndroidManifest.xml` lines 6-10):

| Item | Value |
|---|---|
| Package | `com.hyperos4.settings.overlay` |
| Target package | `com.android.providers.settings` |
| Type | Static RRO, `priority="10000"`, `hasCode="false"` |
| `def_window_animation_scale` | `85%` in source (`fractions.xml:3`), compiled `0.850000%` |
| `def_window_transition_scale` | `85%` in source (`fractions.xml:4`), compiled `0.850000%` |
| APK | `/product/overlay/HyperOS4SettingsProviderOverlay.apk`, SHA-256 `df7855a22d60c173064ae269f6b98d4d40aec4753233d1d4bdeac9a9993b2b61` |

`SettingsProvider` reads these resource defaults in
`DatabaseHelper.loadDefaultAnimationSettings`
(`work/tmp/sp_dex.txt` lines 1-15): it calls
`loadFractionSetting` with `R$fraction.def_window_animation_scale` and
`R$fraction.def_window_transition_scale`, and `loadFractionSetting` calls
`Resources.getFraction` (lines 9-15 and 670). The stock target resource is
`1.000000%`; our overlay priority 10000 beats stock overlays with
priorities 999, 200 and 0.

The rest of the defaults are written by the one-time service. Declaration in
`product.img` `/etc/init/init.hyperos4_defaults.rc` (mode 0644, xattr
`u:object_r:system_file:s0`):

```
1: # HyperOS 4 for Galaxy S20 (x1s): apply the flagship defaults once.
2: service hyperos4_settings_defaults /system/bin/sh /product/etc/hyperos4_defaults.sh
3:     user shell
4:     group shell
5:     seclabel u:r:shell:s0
6:     oneshot
7:     disabled
9: on property:sys.boot_completed=1
10:     start hyperos4_settings_defaults
```

Script `product.img` `/etc/hyperos4_defaults.sh` (mode 0755, xattr
`u:object_r:system_file:s0`), lines 7-16:

```
7:  val=$(settings get global animator_duration_scale 2>/dev/null)
8:  [ "$val" = "null" ] || [ -z "$val" ] || exit 0
10: settings put global window_animation_scale 0.85
11: settings put global transition_animation_scale 0.85
12: settings put global animator_duration_scale 0.85
13: settings put global disable_window_blurs 0
14: settings put system peak_refresh_rate 120.0
15: settings put system min_refresh_rate 120.0
```

The script runs once after `sys.boot_completed=1`; after the first run,
existing user values make it exit without changing anything.

### SELinux and permission proof for `settings put`

`/system/bin/settings` is a shell wrapper `cmd settings "$@"`; the command
talks to the `settings` service in `system_server`. The service runs as
`u:r:shell:s0` (user `shell`, group `shell`), which is allowed:

- init runs `/system/bin/sh` and enters `shell`:
  `plat_file_contexts:224` `/system/bin/sh -> shell_exec`;
  `plat_sepolicy.cil:42975` `(allow init shell_exec (file (read getattr map execute open)))`;
  `plat_sepolicy.cil:42980` `(allow init shell (process (transition)))`;
  `plat_sepolicy.cil:42991` `(allow init shell (process (siginh rlimitinh)))`.
- shell reads and executes the script and binaries:
  `plat_sepolicy.cil:10855` and `42985` `shell shell_exec ... entrypoint`;
  `62035` `(allow shell system_file (file (ioctl read getattr lock map open ...)))`;
  `62041` `(allow shell system_file (file (getattr map execute execute_no_trans)))`.
  `plat_file_contexts:194` labels `/system(/.*)?` as `system_file` and
  line 443 labels `/(product|system/product)(/.*)?` as `system_file`; the
  script and rc xattrs in `work/tmp/product_meta_now.json` are
  `u:object_r:system_file:s0`.
- shell can find and call the settings service:
  `plat_sepolicy.cil:62066` `(allow shell base_typeattr_1030 (service_manager (find)))`;
  `base_typeattr_1030` includes `settings_service` (line 83848) as defined
  in `plat_service_contexts:474` `settings -> u:object_r:settings_service:s0`;
  `shell` is in `appdomain` (line 840);
  `appdomain servicemanager binder call transfer` (line 14071) and
  `appdomain binderservicedomain binder call transfer` (line 14081), where
  `binderservicedomain` includes `system_server` (line 859) for the Binder
  transaction.
- `System.img` `/system/priv-app/Shell/Shell.apk` declares
  `android.permission.WRITE_SETTINGS` and
  `android.permission.WRITE_SECURE_SETTINGS`; the shell user uses that
  package's command path.

No SELinux denial is expected, so the policy was not changed. Actual boot,
service start and `settings put` execution still have to be confirmed on the
phone.

## 4. Refresh rate, blur and RRO proof

### 4.1 Overlay manifests, signing and target

Sources are in `work/tmp/overlays/`; the APKs are in `product.img` at
`/overlay/` (mode 0644, xattr `u:object_r:system_file:s0`).

| Item | `HyperOS4FrameworkOverlay.apk` | `HyperOS4SettingsProviderOverlay.apk` |
|---|---|---|
| Manifest | `work/tmp/overlays/framework/AndroidManifest.xml` | `work/tmp/overlays/framework/AndroidManifest.xml` |
| Package | `com.hyperos4.framework.overlay` (line 3) | `com.hyperos4.settings.overlay` (line 3) |
| Target package | `android` (line 7) | `com.android.providers.settings` (line 7) |
| Flags | `isStatic="true"`, `priority="10000"` (lines 8-9), `hasCode="false"` (line 10) | same (lines 8-10) |
| Resources | `config_defaultPeakRefreshRate=120`, `config_defaultRefreshRate=60` (`res/values/integers.xml:3-4`) | `def_window_animation_scale=85%`, `def_window_transition_scale=85%` (`res/values/fractions.xml:3-4`) |
| Compiled resource | `integer/config_defaultPeakRefreshRate=120` | `fraction/def_window_animation_scale=0.850000%`, `fraction/def_window_transition_scale=0.850000%` |
| Signature | APK Signature Scheme v2+v3, AOSP platform test key; cert SHA-256 `c8a2e9bccf597c2fb6dc66bee293fc13f2fc47ec77bc6b2b0d52c11f51192ab8` | same signer/certificate |
| APK SHA-256 | `bf07b292d42c05a0d842eb1d1cc9c2e413d8123530b988bb544960f632a85958` | `df7855a22d60c173064ae269f6b98d4d40aec4753233d1d4bdeac9a9993b2b61` |

The targets `framework-res.apk` and `SettingsProvider.apk` are signed with
the stock Xiaomi v3 certificate `CN=MIUI`, cert SHA-256
`c9009d01...`; our overlay uses the AOSP platform test certificate, which
differs from the target certificate.
`aapt2 dump overlayable` returns 0 overlayable entries for both targets and
both overlays, so the targets define no `<overlayable>` policy.
`IdmapManager.calculateFulfilledPolicies`
(`work/tmp/services2_dexdump.txt:1901150`, offset `4fba3c`) returns
`PUBLIC | PRODUCT_PARTITION` (bit value 8 for a package with
`isProduct()`) for a preinstalled product overlay, and `libidmap2.so`
contains the matching rule that a preinstalled overlay signed differently
is accepted when the target is not protected by an overlayable policy. Both
APKs are on `/product/overlay`, so the default policy accepts them. No
signature or policy change was needed; actual `idmap2` acceptance on the
phone is still to be confirmed.

### 4.2 Priority against existing overlays

A scan of the 113 APK overlays finds 41 targeting `android` or
`com.android.providers.settings`. For `config_defaultPeakRefreshRate`:

| Overlay | Priority | Value |
|---|---:|---:|
| `AospFrameworkResOverlay` (stock) | 1000 | 60 |
| `FrameworksResCommon_Sys` (stock) | 100 | 240 |
| `FrameworkResOverlayCommon` (vendor) | 100 | 60 |
| `HyperOS4FrameworkOverlay` (ours) | 10000 | 120 |

Our overlay has the highest priority and applies last. For the
SettingsProvider animation fractions, stock overlays have priorities 999,
200 and 0; ours is 10000 and applies last.

### 4.3 Framework actually reads `config_defaultPeakRefreshRate`

`framework-res.apk` resource `0x010e0084` is
`integer/config_defaultPeakRefreshRate`; its stock value is `0`.
`DisplayModeDirector` reads it through `Resources.getInteger(0x010e0084)`:

- `RefreshRateData.loadDefaultPeakRefreshRate`
  (`work/tmp/services2_dexdump.txt` lines 786638-786660; the resource ID
  constant `#010e0084` is at line 786657);
- `DisplayModeDirector$SettingsObserver.setDefaultPeakRefreshRate`
  (`work/tmp/services2_dexdump.txt` lines 811212-811245; constant
  `#010e0084` at line 811238).

So `config_defaultPeakRefreshRate=120` is the resource key read by this
framework, and our higher-priority static overlay changes that read from 0
to 120. The first-boot script also sets `peak_refresh_rate=120.0` and
`min_refresh_rate=120.0` in system settings.

The framework resources already contain the native blur switches:
`config_enableAppLaunchBlur=true`, `config_enableBlurExpansion=true`,
`config_sf_slowBlur=true` and
`config_supportsSeamlessRefreshRateSwitching=true`.
`ro.surface_flinger.supports_background_blur=1` is present in
`vendor/build.prop` and `system_ext/etc/build.prop`. The first-boot script
sets `disable_window_blurs=0`. The stock `system/build.prop` line
`ro.launcher.blur.appLaunch=0` is unchanged.

## 5. Google apps, debloat and root

Google Mobile Services and the Play Store are already in the base images.
`Phonesky.apk` is in `product/priv-app/Phonesky`, GmsCore is in
`product/priv-app/GmsCore`, and GoogleServicesFramework is in
`system_ext/priv-app`. The matching permission files are in `product/etc` and
`system_ext/etc`, and `product/etc/build.prop` carries
`ro.com.google.gmsversion=17_202608`. No package was removed in this build;
the minimal debloat removal count is 0.

Root is separate from the ROM zip. The included `boot-hyos990-x1s.img` is a
4.19 non-GKI kernel. Magisk can patch this boot image separately, as for the
OriginOS 7 base. KernelSU is not included: it needs a kernel or LKM rebuild.
The zip does not contain Magisk, KernelSU, APatch or another root patch.

## 6. Rebuilt images, super image, zip and audit

The settings/branding changes were later folded into the final images
together with the fixes in `docs/FIXES.md`. The final artifacts are:

| Item | Size (bytes) | SHA-256 |
|---|---:|---|
| `work/out/boot-hyos990-x1s.img` | 46 051 328 | `f8e23cd9e0f8e5cfe6705965f888321f604a25539197a8b40c6fc4163396ba56` |
| `work/out/mi_ext.img` | 1 202 286 592 | `8f5247c48e084a9dbc72c8197a60ca09fb0ac6cd104df13dd876c9a8e768c656` |
| `work/out/product.img` | 3 873 394 688 | `3a04ea4b77e2e5ce3d85a53988340d6e1a5661e3b955774a6c58b701a2d1a418` |
| `work/out/system.img` | 744 517 632 | `b4e339346e8aa65d51fe268532207180e298ef2cabb9a5b6374a95de1d3b1698` |
| `work/out/system_ext.img` | 719 745 024 | `b5c6a7c5a82207402740f194d23f85f80b2c9b67ecae0ecc5c091e86dbf7d8f0` |
| `work/out/vendor.img` | 249 774 080 | `1a2a9a8e9056394da5053208689ef4fc7a5af1094934f74d269a962d44f1aee5` |
| `work/out/odm.img` | 8 192 | `6b97896e6a9f6906317f05ec6a4ea0bc5ffd495da1006f9291a68db623bc3a9b` |
| `work/out/super.img` | 9 382 658 048 | `2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e` |
| `work/HyperOS4-S20.zip` | 9 437 106 850 | `f243579f02cd2c12c6553fd591c7c8f1ba76ad408a2956343d7b511763a046b6` |

Zip MD5: `e833e6a03043ef5b538d30d569a87ab0`. The zip has 9 entries;
`boot.img` is 46 051 328 bytes, `images.sha256` lists boot
`f8e23cd9... 46051328`, `check-super.sh` keeps `EXPECTED=9382658048` and
`FLASH-INFO.txt` shows boot size 46051328. The logical table in `super.img`:
`product` is 3 873 439 744 bytes and `mi_ext` is 1 202 716 672 bytes after
rounding up to 1 MiB; the group has 2 641 362 944 bytes free and `super.img`
keeps a 54 525 952-byte margin below the 9 437 184 000-byte device partition.

`super.img` was rebuilt with:

```
OUT=$PWD/work/out WORK=$PWD/work/tmp/superwork REPORT=$PWD/work/tmp/super-report.md \
LPM=$PWD/.dl/bin/lpmake LPD=$PWD/.dl/bin/lpdumps \
PARTS='system system_ext product mi_ext vendor odm' bash tools/super/make-super.sh
```

`bash tools/audit-zip.sh work/HyperOS4-S20.zip` returned
`AUDIT: PASS - 29 check(s) passed, 0 blocking problem(s)` (exit 0; see
`docs/FIXES.md` section 8 for the final independent verification). No
release was published, nothing was flashed and no phone was used.

## 7. Check on the phone

These commands need adb debugging and a booted system.

```
adb shell mount | grep -E 'mi_ext|/odm '
adb shell getprop ro.mi.os.version.incremental
adb shell getprop ro.mi.xms.version.incremental
adb shell settings get global window_animation_scale
adb shell settings get global transition_animation_scale
adb shell settings get global animator_duration_scale
adb shell settings get global disable_window_blurs
adb shell settings get system peak_refresh_rate
adb shell settings get system min_refresh_rate
adb shell cmd overlay list | grep com.hyperos4
```

Expected results:

- `mi_ext` is mounted at `/mnt/vendor/mi_ext` (and `odm` at `/odm`).
- `ro.mi.os.version.incremental` is `for x1s by tt:@flobrg59`.
- `ro.mi.xms.version.incremental` is empty.
- `window_animation_scale`, `transition_animation_scale` and
  `animator_duration_scale` are `0.85`.
- `disable_window_blurs` is `0`.
- `peak_refresh_rate` and `min_refresh_rate` are `120.0`.
- The overlay list shows `[x] com.hyperos4.framework.overlay` and
  `[x] com.hyperos4.settings.overlay`.

Also open Settings > About phone on the phone and check that the OS version
row shows `for x1s by tt:@flobrg59` with no suffix. Open Settings > Display
and check the refresh rate choice; the display should offer 120 Hz. Check
that window blur is visible, then change an animation scale in Settings >
Developer options and reboot: the changed value must stay.

The first-boot defaults depend on a new settings database. If the phone is
updated without formatting data, an existing `animator_duration_scale` value
makes the script exit on purpose and preserves the user settings. For a clean
test of the defaults, format data or set the values manually.

These checks are instructions for a phone test. They were not run on a phone
in this workspace. The mount at boot, the real `settings put` execution, the
idmap acceptance of the custom-signed overlays, the panel 120 Hz mode and
the displayed About phone row are not verified here.
