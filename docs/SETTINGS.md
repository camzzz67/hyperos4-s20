# HyperOS 4 settings, branding and flagship defaults (x1s)

Date: 15 December 2026. Target: Galaxy S20 `x1s` (SM-G980F / SM-G981B,
Exynos 990).

This document describes the settings and branding changes in the HyperOS 4
build for the S20. The images were rebuilt and the TWRP zip passed its static
audit. Nothing was flashed or booted on a phone in this workspace.

## 1. Summary of changes

| Item | Value | Where it is applied |
|---|---|---|
| OS version in Settings > About phone | `for x1s by tt:@flobrg59` | `ro.mi.os.version.incremental` in `/mi_ext/etc/build.prop` |
| Window and transition animation scale defaults | `0.85` (85%) | Static RRO `HyperOS4SettingsProviderOverlay.apk` in `/product/overlay/` |
| Animator duration scale default | `0.85` | First-boot script `/product/etc/hyperos4_defaults.sh` |
| Window blurs | Enabled (`disable_window_blurs=0`) | First-boot script; native framework blur flags |
| Refresh rate defaults | Peak 120 Hz, minimum 120 Hz | Static RRO `HyperOS4FrameworkOverlay.apk` and first-boot script |
| Google apps and Play Store | Kept from the base, no package removed | `product` and `system_ext` |
| Root | Separate; no root patch in the zip | `boot-hyos990-x1s.img` (4.19, non-GKI) |

## 2. OS version in Settings > About phone

One property in `/mi_ext/etc/build.prop` is changed:

```
ro.mi.os.version.incremental=for x1s by tt:@flobrg59
```

`Settings` reads `ro.mi.os.version.incremental` through
`MiuiAboutPhoneUtils.getOsVersionCode()`. That method removes only an optional
`OS` prefix from the property value. The value above has no prefix, so the
Settings > About phone row shows `for x1s by tt:@flobrg59` unchanged.

The same file has a second property, `ro.mi.xms.version.incremental`, that was
set to an empty value:

```
ro.mi.xms.version.incremental=
```

Without this change, `MiuiAboutPhoneUtils.addVersionSuffix()` could read the
base value `D01` (it matches `^[a-zA-Z][0-9]{1,3}$`) and
`MiuiVersionNameCard.setVersionCode()` or
`MiuiMyDeviceDetailSettings.setVersionCode()` could show
`for x1s by tt:@flobrg59.D01`. The empty value suppresses that suffix.
`ro.build.patch_version` is absent. No `ro.build.display.id` value is changed
and there is no duplicate definition of the version property.

Rebuilt image for this change:

| Item | Value |
|---|---|
| Image | `work/out/mi_ext.img` |
| Size | 1 202 462 720 bytes |
| SHA-256 | `f40d7e0e344ee671eaccddb427abe79d6f38285af3cfeb9c7fd6a4ec8891775b` |
| UUID | `9e3d169a-6b13-5ec3-b3f6-4be8afde2f3c` |
| Entry changed | `/etc/build.prop` |

## 3. Animation scale defaults

The window and transition animation scale defaults are set by the static RRO
`/product/overlay/HyperOS4SettingsProviderOverlay.apk`:

| Property | Value |
|---|---|
| Package | `com.hyperos4.settings.overlay` |
| Target package | `com.android.providers.settings` |
| Type | Static RRO, priority 10000 |
| `def_window_animation_scale` | `85%` (compiled fraction `0.85`) |
| `def_window_transition_scale` | `85%` (compiled fraction `0.85`) |

When the settings database is created, `SettingsProvider` reads these values
as the defaults for `window_animation_scale` and `transition_animation_scale`.
The base `SettingsProvider` does not read an overlay default for
`animator_duration_scale`, so a one-time service applies that setting and the
remaining defaults.

The service is declared in `/product/etc/init/init.hyperos4_defaults.rc`:

```
service hyperos4_settings_defaults /system/bin/sh /product/etc/hyperos4_defaults.sh
    user shell
    group shell
    seclabel u:r:shell:s0
    oneshot
    disabled

on property:sys.boot_completed=1
    start hyperos4_settings_defaults
```

The script `/product/etc/hyperos4_defaults.sh` runs once after
`sys.boot_completed=1`. It first reads `settings get global
animator_duration_scale`. If that value is not `null` and not empty, the
script exits without writing anything. Otherwise it writes:

```
settings put global window_animation_scale 0.85
settings put global transition_animation_scale 0.85
settings put global animator_duration_scale 0.85
settings put global disable_window_blurs 0
settings put system peak_refresh_rate 120.0
settings put system min_refresh_rate 120.0
```

The script is one-shot and idempotent. After the first run, later changes by
the user are not overwritten.

## 4. Refresh rate and blur

The static RRO `/product/overlay/HyperOS4FrameworkOverlay.apk` sets the
framework display defaults:

| Property | Value |
|---|---|
| Package | `com.hyperos4.framework.overlay` |
| Target package | `android` |
| Type | Static RRO, priority 10000 |
| `config_defaultPeakRefreshRate` | `120` |
| `config_defaultRefreshRate` | `60` |

The priority 10000 is higher than the stock `AospFrameworkResOverlay`
(priority 1000) and the vendor overlays (priority 100). The first-boot script
also sets `peak_refresh_rate=120.0` and `min_refresh_rate=120.0` in the system
settings.

The framework resources already contain the native blur switches:
`config_enableAppLaunchBlur=true`, `config_enableBlurExpansion=true`,
`config_sf_slowBlur=true` and `config_supportsSeamlessRefreshRateSwitching=true`.
`ro.surface_flinger.supports_background_blur=1` is present in
`vendor/build.prop` and `system_ext/etc/build.prop`. The first-boot script sets
`disable_window_blurs=0`. The stock `system/build.prop` line
`ro.launcher.blur.appLaunch=0` is unchanged.

Rebuilt image for these changes:

| Item | Value |
|---|---|
| Image | `work/out/product.img` |
| Size | 3 873 406 976 bytes |
| SHA-256 | `f0fab67bca7fcfe27a9487dff027ace35392ae247842eb28bffe0ba64a2f407c` |
| UUID | `e095760e-2968-533c-9aac-0c0338e504fe` |
| Entries changed | `/overlay/HyperOS4FrameworkOverlay.apk`, `/overlay/HyperOS4SettingsProviderOverlay.apk`, `/etc/hyperos4_defaults.sh`, `/etc/init/init.hyperos4_defaults.rc` |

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

## 6. Rebuilt images and super image

| Item | Size (bytes) | SHA-256 |
|---|---:|---|
| `work/out/mi_ext.img` | 1 202 462 720 | `f40d7e0e344ee671eaccddb427abe79d6f38285af3cfeb9c7fd6a4ec8891775b` |
| `work/out/product.img` | 3 873 406 976 | `f0fab67bca7fcfe27a9487dff027ace35392ae247842eb28bffe0ba64a2f407c` |
| `work/out/super.img` | 9 382 658 048 | `e882c1cc7c629ed1d40595c9ed46f333e88d6557f73a90070d45b84cf85ad4a2` |

The logical table in `super.img` is unchanged: `product` is 3 873 439 744
bytes and `mi_ext` is 1 202 716 672 bytes after rounding up to 1 MiB. The
other four images (`system`, `system_ext`, `vendor`, `odm`) are unchanged.

## 7. Check on the phone

These commands need adb debugging and a booted system.

```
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

- `ro.mi.os.version.incremental` is `for x1s by tt:@flobrg59`.
- `ro.mi.xms.version.incremental` is empty.
- `window_animation_scale`, `transition_animation_scale` and
  `animator_duration_scale` are `0.85`.
- `disable_window_blurs` is `0`.
- `peak_refresh_rate` and `min_refresh_rate` are `120.0`.
- The overlay list shows `[x] com.hyperos4.framework.overlay` and
  `[x] com.hyperos4.settings.overlay`.

Also open Settings > About phone on the phone and check that the OS version
row shows `for x1s by tt:@flobrg59` with no suffix. Open Settings > Display and
check the refresh rate choice; the display should offer 120 Hz. Check that
window blur is visible, then change an animation scale in Settings > Developer
options and reboot: the changed value must stay.

The first-boot defaults depend on a new settings database. If the phone is
updated without formatting data, an existing `animator_duration_scale` value
makes the script exit on purpose and preserves the user settings. For a clean
test of the defaults, format data or set the values manually.

These checks are instructions for a phone test. They were not run on a phone
in this workspace. The real rendering, the panel 120 Hz mode and the service
start at boot are not verified here.
