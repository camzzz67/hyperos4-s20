# First real obstacles

These points come from reading the retained HyperOS 4 OTA and from the S20
facts in `docs/DEVICE.md`. Nothing here states that the port boots or does not
boot; a boot on a phone is not established by the files in this repository.

## 1. EROFS format: HyperOS images target a 5.4+ kernel, the S20 kernel is 4.19

Measured on the stock images: `feature_incompat = 0x1` (`LZ4_0PADDING`) and
compressed inodes in data layout 3 (system: 2 009 of 3 661 inodes). The
ArtisanKRNL 4.19 kernel that `originos7-s20` builds enables EROFS, xattr,
security and LZ4 decompression, but its driver only knows layouts 0/1/2 and
returns `-EIO` for layout 3. The EROFS guard refuses the stock HyperOS
`system.img` with exactly that message (`docs/SOURCES.md` section 4).

Required: rebuild `system`, `system_ext`, `product` (and `mi_ext` if kept)
from their trees with `mkfs.erofs -zlz4hc -E legacy-compress --mount-point=…
--file-contexts=…`, clear `feature_incompat` bit 0x1, then run the EROFS guard
against the boot image shipped in the same zip. This is the same step
`originos7-s20` applied to the vivo images.

## 2. SELinux: vendor policy 30.0, no 30.0 mapping in HyperOS

The S20 `vendor` declares `<sepolicy><version>30.0</version>` and
`plat_sepolicy_vers.txt` = `30.0`. HyperOS 4 `system` ships mappings from
`31.0` to `34.0` and `202404`/`202504`/`202604` only; `30.0.cil` is absent,
and so is `30.0.cil` in `product/etc/selinux/mapping`. Android `init` then
stops with "Unable to open SELinux policy" before the framework starts.

`originos7-s20` proved that the `30.0.cil` (123 876 bytes) and
`30.0.compat.cil` (2 759 bytes) taken from its `y2s` reference compile against
the vivo Android 17 policy. The same mapping is the only concrete lead for
HyperOS 4, but it has to be compiled with `secilc` against the HyperOS
`plat_sepolicy.cil` + `product_sepolicy.cil`, with and without the
`compat` file. If compilation fails, the alternative is a mapping generated
from the HyperOS policy for API 30, not an invented file.

`odm/etc/selinux/precompiled_sepolicy` (from the Samsung ODM) is refused by
`init` because its platform hash differs; the recipe of `originos7-s20`
removes `precompiled_sepolicy` and its `.sha256` files so that `init` compiles
the policy. Runtime denials from the 2021 Samsung vendor policy against 2026
HyperOS services must then be collected and fixed.

## 3. VNDK: vendor needs VNDK 30, HyperOS ships only VNDK 34

The S20 `vendor` matrix declares `<vendor-ndk><version>30</version></vendor-ndk>`
and its 48 HIDL HALs are built against VNDK 30. HyperOS `system/apex` contains
no `com.android.vndk.*`; `system_ext/apex` contains only
`com.android.vndk.v34.apex` (25 006 080 bytes). Without
`com.android.vndk.v30.apex`, HIDL clients do not bind and hardware services
fail even if the framework starts.

Lead: the five VNDK APEX files of the `y2s` reference (v30 to v34, including
`com.android.vndk.v30.apex`, 114 761 728 bytes) used by `originos7-s20`. An
APEX is signed and version-checked by `init`; acceptance on HyperOS 4 has to
be verified, not assumed.

## 4. Xiaomi services and framework split across three partitions

HyperOS 4 is not a single `system` image:

- `system_ext` (698 MiB) carries `Settings`, `MiuiSystemUI`, `HyperPhone`,
  `HyperComm`, `SetupWizard`, `QtiTelephony`, `ims`, `CarrierConfig`,
  `MiuiWifiDialog`, `AuthManager`, `MiIntentResolver`, `PowerKeeper`, and
  Qualcomm packages (`qcrilmsgtunnel`, `qti`, `com.qualcomm.*`).
- `product` (3.67 GiB) carries `MiuiHome` (launcher), `MiuiCamera`,
  `MIServiceGlobal`, `MISettings`, `MIUICloudServiceGlobal`,
  `MIUIGalleryGlobal`, `MIUISecurityCenterGlobal`, `MIUIThemeManagerGlobal`,
  `MIUISystemAppUpdater`, `Updater`, `XiaomiServiceFrameworkGlobal`, `XMSFKeeperAll`,
  plus the Global Google apps (`Phonesky`, `GmsCore`, `Chrome64`, `Maps`,
  `YouTube`, `Gmail2`, `VelvetCtS`, `WebViewGoogle64`, …), and Qualcomm
  telephony jars under `product/framework` (`qti-telephony-*`, `uim*`,
  `com.qti.snapdragon.sdk.display.jar`).
- `mi_ext` (1.14 GiB) is an overlay for HyperOS apps: `Dialer`, `Contacts`,
  `InCallUI`, `messaging`, `Calendar`, `GoogleContacts`, `GameCenterGlobal`,
  `XiaomiInCallUI`, `MiuiMmsGlobal`, `MIBrowserGlobal`, MTK telephony apps.

The boot path of HyperOS expects Xiaomi system services and their init `.rc`
files. The first real work is to list the `.rc` services, permission XML and
overlay entries that refer to Xiaomi-only providers, and neutralise the ones
that cannot exist on an Exynos S20 (as `originos7-s20` did for vivo: rename
`.rc` files and move packages, never delete a shared `.so`). The debloat list
must be built from measured package names in these trees, not guessed.

`mi_ext` also creates a structural question: keep it as a sixth logical
partition (the budget allows it, see `docs/SOURCES.md` section 3) and add
`/mi_ext` to the first-stage fstab in the boot ramdisk, or merge its content
into `product`/`system_ext` and adapt the overlay configuration. `mi_product`
(348 KiB, only `etc/build.prop`) is tiny and has no obvious role for the S20;
its props can be folded into the system/product props if nothing reads the
partition.

## 5. Qualcomm `odm` and vendor cannot be used on Exynos 990

The Xiaomi `odm` is 3.30 GiB, mostly `lib64` (2.49 GiB) and `etc` (1.78 GiB)
for Qualcomm `pudding` hardware, with `ro.odm.mm.vibrator.sys_path=/sys/class/qcom-haptics`
and Qualcomm firmware/configs. The Xiaomi `vendor` (514 MiB) is Qualcomm HAL
and firmware too. None of it runs on the Exynos 990 S20; the port keeps the
Samsung factory Android 11 `vendor` (1 022.7 MiB) and `odm` (528 KiB).

Consequences to measure in the next phase:

- HyperOS product/system_ext components that load libraries or configs from
  `/odm` or `/vendor` (audio policy, camera, display, telephony) will not find
  the Xiaomi ones. The S20 HALs are HIDL (display composer 2.3, camera
  provider 2.6, audio 6.0/7.x, sensors 2.1, gatekeeper/keymaster) under an
  Android 11 vendor interface (target-level 4). The same cross-vendor gaps
  documented in `originos7-s20` apply.
- Telephony: the product carries Qualcomm telephony jars and HyperPhone/HyperComm
  from Xiaomi; the S20 uses Samsung RIL/IMS on Exynos. Calls/data/VoLTE need
  adapter work; no claim is made here.
- Fingerprint and TEE: the Samsung HAL ends in the Exynos TEE; the Xiaomi
  stack ends in Qualcomm TEE (`mitee` is in the Xiaomi `odm`). A direct port
  of the Xiaomi fingerprint chain is not possible.
- Adding the Xiaomi `odm` while keeping Samsung `vendor` would exceed the
  `super` budget by about 1.75 GiB (10 737 MiB needed against 8 948 MiB
  available, before trimming).

## 6. Kernel 4.19 and Android 17 userspace

The S20 kernel is Linux 4.19 non-GKI (ArtisanKRNL in `originos7-s20`). It
provides EROFS (legacy format only, see section 1), binder, SELinux and the
Samsung HAL set. Android 17 userspace on a 4.19 kernel is the configuration
`originos7-s20` targets; HyperOS 4 adds its own constraints to check:

- `product/etc/build.prop` sets `ro.product.cpu.pagesize.max=16384` and
  `ro.product.build.no_bionic_page_size_macro=true`; the S20 kernel runs 4 KiB
  pages. Binaries built for 16 KiB pages would fail to load on 4 KiB; this
  must be measured on the HyperOS system/product binaries before trimming.
- HyperOS boot flow uses `init_boot` and `vendor_boot` (header v4, Qualcomm)
  in addition to `boot`. The S20 uses a single `boot` image with its ramdisk
  (header v2, 2048-byte pages, dtb inside). The ramdisk must be rebuilt with
  the S20 fstab (including `system_ext`/`product`/`vendor`/`odm`, and `mi_ext`
  if kept) and the pinned kernel. `vendor_boot`, `init_boot`, `system_dlkm`
  and `vendor_dlkm` of the Xiaomi 17 have no counterpart on the S20.
- SELinux policy version compiled by `init`: the S20 kernel accepts a
  version up to its own maximum; `originos7-s20` compiled with `-c 33`. The
  value to use for HyperOS 4 has to be read from the actual `init` binary.

## 7. Size and image count

With the Samsung factory `vendor` and `odm`, the HyperOS `system`,
`system_ext` and `product` need 6 196 MiB of the 8 948 MiB image limit; adding
`mi_ext` brings it to 7 359 MiB (1 589 MiB free). These are stock EROFS sizes
before any rebuild or trim: a rebuild with `legacy-compress` may change them,
and any extra Xiaomi partition would consume the remaining margin. The
budget must be recomputed with the real rebuilt images.

## 8. The required "About phone" version string

Target: in Settings > About phone, the OS version must show
`for x1s by tt:@flobrg59`. HyperOS exposes its version through properties
(`ro.build.version.incremental=OS4.0.1.0.XPCMIXM` and `ro.miui.ui.version.name=V816`
in `product`, `17OS4.0.261019.214551971.QCPEGL.S` in `system`) and the
Settings app (`system_ext/priv-app/Settings/Settings.apk`, with its OAT
`arm64/arm64/Settings.vdex`/`.odex`). The next step is to find the exact
resource/string or property the HyperOS 4 Settings "OS version" row reads,
then change only that value (overlay or framework resource) without breaking
the rest of the version display.
