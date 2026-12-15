# Google Play and Google services on the China base (OS4.0.8.0.XPCCNXM)

Date: 15 December 2026. Branch `gapps/china` from `base/china` of
`camzzz67/hyperos4-s20`. No phone was used, nothing was flashed, nothing was
published. Target port: Galaxy S20 `x1s` (SM-G981B, Exynos 990), porting Xiaomi
17 `pudding` images; no boot evidence exists for `x1s`.

Measured from EROFS metadata and files of `system`, `system_ext`, `product` and
`mi_ext` in both bases (China images rebuilt from the signed OTA payload,
verified by SHA-256, then deleted); all `etc/permissions`, `etc/sysconfig`,
`etc/default-permissions` XML and `build.prop`; and every missing Global APK
extracted one at a time and checked with `apksigner verify --verbose --print-certs`
(build-tools `android-15`) and `androguard` (SDK levels, shared UID,
`uses-library`, `uses-native-library`).

## 1. Reference inventory

### 1.1 Counts

Inventory scope: Global APK package IDs starting with `com.google.` or equal to
`com.android.vending`, plus Google-branded `com.android.chrome`,
`com.android.hotwordenrollment.okgoogle`, `com.android.hotwordenrollment.xgoogle`.

- Global Google APK packages: **75**; present in China with the same ID: **15**.
- Absent or stubbed in China: **60 packages, 68 APK files, 2,355,340,475 bytes**.
  This includes `com.android.vending`: China ships only the 25,247-byte headless
  `GooglePlayServicesUpdater.apk`, not Global's 100,207,145-byte `Phonesky.apk`.
- This plan stages **42 APKs, 2,331,163,171 bytes**, plus **30 companion XML/JAR
  files, 75,175 bytes** (manifest total **2,331,238,346 bytes**); excludes **18
  packages, 26 APKs, 24,177,304 bytes**.

| Partition | Missing packages | APK files | Bytes |
|---|---|---|---|
| system | 3 | 11 | 7,626,074 |
| system_ext | 2 | 2 | 20,156,168 |
| product | 43 | 43 | 1,870,312,181 |
| mi_ext | 12 | 12 | 457,246,052 |
| **Total** | **60** | **68** | **2,355,340,475** |

Split packages: `captiveportallogin` has 1 base + 7 density configs (8 files,
1,935,880 B); `networkstack` has 1 base + 1 arm64 config (2 files, 1,713,906 B).
Other packages are one APK.

### 1.2 Present in both bases (15, kept untouched)

`com.google.android.accessibility.switchaccess` (product, 12,206,757 B),
`com.google.android.cellbroadcastreceiver.overlay.miui` (product, 8,542 B),
`com.google.android.cellbroadcastservice.overlay.miui` (product, 8,542 B),
`com.google.android.documentsui` (system, 77,346 B),
`com.google.android.gms.location.history` (product, 2,700,122 B),
`com.google.android.gms.policy_sidecar_aps` (product, 29,543,426 B),
`com.google.android.marvin.talkback` (product, 44,435,283 B),
`com.google.android.printservice.recommendation` (G system / C product, 201,324 B),
`com.google.android.uwb.resources.overlay.common` (product, 8,542 B),
`com.google.android.webview` (product, 263,128,038 B),
`com.google.android.wifi.resources.overlay.common` (product, 12,638 B): these 11
are byte-identical. Differences left alone:
`com.google.android.gsf` (system_ext, 1,128,492 B; Global `17-16114068` / China
`17-16233046`, same size, different SHA); `com.google.android.configupdater`
(product; Global `36.0.6`, 3,778,530 B / China `36.0.7`, 3,704,799 B);
`com.google.android.ext.shared` (16,854 B; G system / C product); and
`com.google.android.wifi.resources.xiaomi` (product, 12,638 B).

GMS core is not an APK in either index: the GMS APEX
`/apex/com.google.android.gmssystem.prodvic.apex` is byte-identical in both
(155,066,368 B, SHA-256 `fdf44ee609c5290e749f8cf1ed81b144155fe0530be90eca4c2a806ff51873fd`),
as is `/priv-app/GmsCore/m/independent/AndroidPlatformServices.apk` (29,543,426 B,
SHA-256 `5cca33a384bcfc2e1a966309e7096d47a8ebbd0af9b6db350943c66ef0d683c3`).

### 1.3 Absent from China: inventory and per-package compatibility (60)

Every missing APK and split was checked individually. **67 of 68 APKs verify**
with Google certificates (schemes v1/v2/v3, rotated keys use v3.1); the only
failure is unsigned `com.google.android.overlay.aicoreconfig`. `minSdk` is 23-37
(never above SDK 37), `targetSdk` is 34-37. Every APK is pure Java or contains
`arm64-v8a`; only Wellbeing also has x86/x86_64, and Chrome, Wellbeing,
Euicc, TrichromeLibrary and GoogleQuickSearchBox also have `armeabi-v7a`. None
is x86-only or 32-bit-only. Required `uses-library` exists only for Dialer
(`com.google.android.dialer.support`, supplied by staged XML + 946 B JAR) and
excluded Hotword APKs (`com.android.hotwordenrollment.common.util`); all other
`uses-library`/`uses-native-library` entries are optional (`required=false`),
e.g. `androidx.window.*`, `org.apache.http.legacy`, `android.ext.adservices`,
`libOpenCL*.so`, `libedgetpu_*.so`, `libopenxr.google.so`.

| Package | Part | Bytes | min/target | ABI | Required lib | Decision |
|---|---|---|---|---|---|---|
| com.android.chrome | product | 57,209,832 | 29/36 | arm64,armeabi-v7a | - | STAGE |
| com.android.hotwordenrollment.okgoogle | product | 353,587 | 37/36 | Java | hotword common util | EXCLUDE |
| com.android.hotwordenrollment.xgoogle | product | 312,534 | 37/36 | Java | hotword common util | EXCLUDE |
| com.android.vending | product | 100,207,145 | 34/37 | arm64-v8a | - | STAGE |
| com.google.ambient.streaming | mi_ext | 33,307 | 34/37 | Java | - | STAGE |
| com.google.android.aicore | product | 21,019 | 33/37 | Java | - | STAGE |
| com.google.android.apps.bard | mi_ext | 5,658,595 | 28/37 | arm64-v8a | - | STAGE |
| com.google.android.apps.docs | product | 64,867,013 | 26/37 | arm64-v8a | - | STAGE |
| com.google.android.apps.maps | product | 164,965,630 | 28/37 | arm64-v8a | - | STAGE |
| com.google.android.apps.messaging | mi_ext | 189,342,673 | 26/37 | arm64-v8a | - | STAGE |
| com.google.android.apps.photos | product | 160,953,251 | 24/37 | arm64-v8a | - | STAGE |
| com.google.android.apps.restore | product | 31,194,150 | 28/36 | Java | - | STAGE |
| com.google.android.apps.safetyhub | product | 26,058,991 | 31/36 | arm64-v8a | - | STAGE |
| com.google.android.apps.subscriptions.red | mi_ext | 28,289,333 | 28/36 | arm64-v8a | - | STAGE |
| com.google.android.apps.tachyon | product | 114,741,318 | 24/37 | arm64-v8a | - | STAGE |
| com.google.android.apps.wellbeing | product | 30,550,057 | 28/37 | arm64,armeabi,x86,x86_64 | - | STAGE |
| com.google.android.apps.youtube.music | product | 69,066,976 | 26/36 | arm64-v8a | - | STAGE |
| com.google.android.as | mi_ext | 67,830,697 | 37/37 | arm64-v8a | - | STAGE |
| com.google.android.as.oss | mi_ext | 39,069,261 | 36/36 | arm64-v8a | - | STAGE |
| com.google.android.captiveportallogin | system | 1,935,880 | 31/37 | Java | - | EXCLUDE |
| com.google.android.contacts | mi_ext | 23,196,964 | 29/37 | arm64-v8a | - | STAGE |
| com.google.android.dialer | mi_ext | 87,074,357 | 30/36 | arm64-v8a | dialer.support | STAGE |
| com.google.android.euicc | mi_ext | 16,726,193 | 31/36 | arm64,armeabi-v7a | - | STAGE |
| com.google.android.feedback | system_ext | 548,748 | 24/36 | Java | - | STAGE |
| com.google.android.gm | product | 166,075,746 | 24/37 | arm64-v8a | - | STAGE |
| com.google.android.gms.supervision | product | 31,345,884 | 33/36 | arm64-v8a | - | STAGE |
| com.google.android.googlequicksearchbox | product | 320,264,639 | 30/37 | arm64,armeabi-v7a | - | STAGE |
| com.google.android.inputmethod.latin | product | 79,912,262 | 26/37 | arm64-v8a | - | STAGE |
| com.google.android.modulemetadata | product | 49,703 | 31/37 | Java | - | EXCLUDE |
| com.google.android.networkstack | system | 1,713,906 | 31/37 | arm64-v8a | - | EXCLUDE |
| com.google.android.overlay.aicoreconfig | mi_ext | 3,492 | 34/34 | Java | - | EXCLUDE (unsigned) |
| com.google.android.overlay.devicelockcontroller | product | 8,542 | 37/37 | Java | - | EXCLUDE |
| com.google.android.overlay.gmsconfig.asi | mi_ext | 12,638 | 34/40 | Java | - | STAGE |
| com.google.android.overlay.gmsconfig.common | product | 29,103 | 37/37 | Java | - | STAGE |
| com.google.android.overlay.gmsconfig.comms | mi_ext | 8,542 | 34/40 | Java | - | STAGE |
| com.google.android.overlay.gmsconfig.geotz | product | 8,542 | 37/37 | Java | - | STAGE |
| com.google.android.overlay.gmsconfig.gsa | product | 8,542 | 37/37 | Java | - | STAGE |
| com.google.android.overlay.gmsconfig.personalsafety | product | 8,542 | 37/37 | Java | - | STAGE |
| com.google.android.overlay.gmsconfig.photos | product | 8,542 | 37/37 | Java | - | STAGE |
| com.google.android.overlay.modules.captiveportallogin.forframework | product | 8,542 | 37/37 | Java | - | EXCLUDE |
| com.google.android.overlay.modules.documentsui | product | 8,542 | 37/37 | Java | - | EXCLUDE |
| com.google.android.overlay.modules.ext.services | product | 8,542 | 37/37 | Java | - | EXCLUDE |
| com.google.android.overlay.modules.healthfitness.forframework | product | 8,542 | 37/37 | Java | - | EXCLUDE |
| com.google.android.overlay.modules.modulemetadata.forframework | product | 8,542 | 37/37 | Java | - | EXCLUDE |
| com.google.android.overlay.modules.permissioncontroller | product | 8,542 | 37/37 | Java | - | EXCLUDE |
| com.google.android.overlay.modules.permissioncontroller.forframework | product | 8,542 | 37/37 | Java | - | EXCLUDE |
| com.google.android.overlay.settings.safetycenter | product | 90,462 | 37/37 | Java | - | EXCLUDE |
| com.google.android.packageinstaller | system | 3,976,288 | 36/37 | Java | - | STAGE |
| com.google.android.partnersetup | product | 1,661,605 | 26/36 | Java | - | STAGE |
| com.google.android.projection.gearhead | product | 4,097,016 | 28/37 | Java | - | STAGE |
| com.google.android.setupwizard | system_ext | 19,607,420 | 29/36 | arm64-v8a | - | EXCLUDE |
| com.google.android.syncadapters.calendar | product | 3,117,863 | 30/36 | Java | - | STAGE |
| com.google.android.trichromelibrary | product | 206,116,066 | 29/36 | arm64,armeabi-v7a | - | STAGE |
| com.google.android.tts | product | 74,917,114 | 26/36 | arm64-v8a | - | STAGE |
| com.google.android.verifier | product | 3,105,111 | 23/36 | Java | - | STAGE |
| com.google.android.verifier.overlay | product | 8,542 | 37/37 | Java | - | STAGE |
| com.google.android.videos | product | 29,323,539 | 24/37 | arm64-v8a | - | STAGE |
| com.google.android.youtube | product | 129,551,535 | 29/37 | arm64-v8a | - | STAGE |
| com.google.mainline.adservices | product | 21,026 | 33/37 | Java | - | EXCLUDE |
| com.google.mainline.telemetry | product | 20,958 | 31/37 | Java | - | EXCLUDE |

Paths: destination equals Global source path in the manifest. Full paths, sizes
and SHA-256 for staged files are in `assets/gapps-china.manifest.tsv`.

### 1.4 Global-only Google mainline APEX (29, not APK-staged)

29 `system` APEX modules, `system:/system/apex/com.google.android.*`,
141,091,073 B total: `adbd`, `adservices`, `appsearch`, `art`, `cellbroadcast`,
`configinfrastructure`, `conscrypt`, `crashrecovery`, `devicelock`,
`extservices_tplus`, `healthfitness`, `ipsec`, `media`, `media.swcodec`,
`mediaprovider`, `neuralnetworks`, `ondevicepersonalization`, `os.statsd`,
`permission`, `profiling`, `resolv`, `rkpd`, `scheduling`, `sdkext`,
`tethering`, `tzdata6`, `uprobestats`, `uwb`, `wifi` (`_compressed` where
applicable). China keeps AOSP-signed `com.android.*` APEX equivalents (`adbd`,
`adservices`, `art`, `mediaprovider`, `permission`, `tethering`, `wifi`, ...);
APEX payloads need signature/version handling and platform rebuild, so not staged.

Adjacent Global-only packages outside the 75 IDs (not staged): Play Auto Install
stub `android.autoinstalls.config.Xiaomi.model` (12,897 B), `com.android.angle`
(9,307,020 B), `com.android.bookmarkprovider` (25,328 B),
`com.android.dreams.phototable` (518,522 B),
`com.android.overlay.circletosearch` (8,542 B),
`com.android.provision.esim.transfer.overlay` (17,006 B), two `com.hyperos4.*`
overlays (8,538 B each).

### 1.5 Permissions, sysconfig and priv-app differences

Config tree: **231 XML files in Global**, **193 in China** under
`etc/permissions`, `etc/sysconfig`, `etc/default-permissions` (56 Global-only,
7 same-path different, 18 China-only).

Kept untouched: same-path `privapp-permissions-product.xml` (16,229 B G /
25,506 B C), `privapp-permissions-platform.xml` (52,455/52,640 B),
`google-hiddenapi-package-allowlist.xml` (4,261/4,193 B; only extra Global
package `com.google.android.mosey`, installed nowhere), mi_ext permissions and
`power_greeze_config.xml`; identical Global files in China
`product:/etc/sysconfig/google.xml` (6,425 B),
`allowed_apex_com.google.android.gmssystem.xml`, `split-permissions-google.xml`,
`system_ext:/etc/permissions/com.android.provision.xml`; China-only
`privapp-permissions-gms-cn-product.xml`, `privapp-permissions-gms-cn-system-ext.xml`,
`default-permissions-google-cn.xml`, `cn.google.services.xml`.

Global-only Google-related config files **not staged** (16):
`mi_ext:/product/etc/sysconfig/aer.xml`, `carrier_apps_state.xml`,
`mi_ext:/product/etc/permissions/privapp-permissions-miext.xml`,
`mi_ext:/system/etc/permissions/signature-permission-miext.xml`,
`mi_ext:/product/etc/permissions/permissions.xml`,
`product:/etc/permissions/android.software.angle.xml`,
`privapp-permissions-deviceintegrationservice.xml`,
`privapp-permissions-linktowindows.xml`,
`privapp-permissions-google-audio-system.xml`,
`product:/etc/sysconfig/GoogleCellBroadcast_config.xml`, `google_aicore.xml`,
`remove_aer_feature_devices.xml`,
`system:/system/etc/permissions/GoogleDocumentsUI_permissions.xml`,
`GoogleNetworkStack_permissions.xml`,
`system:/system/etc/sysconfig/preinstalled-packages-com.google.android.providers.media.module.xml`,
`system_ext:/etc/permissions/com.android.hotwordenrollment.common.util.xml`
(AER/Xiaomi/Microsoft/ANGLE, excluded Hotword/NetworkStack/mainline media,
CellBroadcast/AICore not applicable to Exynos 990).

Priv-app top-level dirs: Global system 42, system_ext 40, product 41, mi_ext 21
(**144**); China 41/37/38/2 (**118**). The 19 Google-related Global-only dirs:
`mi_ext` `EuiccGoogle_arm64`, `GoogleDialer_arm64`; `product` `AiCore`,
`AndroidAutoStub`, `AndroidDeveloperVerifier`, `FamilyLinkParentalControls`,
`GooglePartnerSetup`, `GoogleRestore`,
`HotwordEnrollmentX/YGoogleHEXAGON_WIDEBAND`, `PersonalSafety`, `VelvetCtS`,
`Wellbeing`; `system` `DocumentsUIGoogle`, `GooglePackageInstaller`,
`NetworkStackGoogle`; `system_ext` `EmergencyInfoGms`, `GoogleFeedback`,
`SetupWizard`. Equivalences: `DocumentsUIGoogle`/`DocumentsUIGoogleMiuiCn` ->
`com.google.android.documentsui`; `EmergencyInfoGms`/`EmergencyInfo` ->
`com.android.emergency`; `Phonesky`/`GooglePlayServicesUpdater` ->
`com.android.vending`; China keeps `NetworkStack`, `PackageInstaller`,
`MIUIPackageInstaller`, `Provision`, `MIUIPersonalAssistantPhoneOS4`.

## 2. Source choice and exclusions

Global is the source for all staged APKs and companion files: both bases are
Android 17 / SDK 37 and Global files carry Google signatures. Signing schemes,
signer chains and source-stamp certificates were checked for every APK; 67 of 68
verify, all certificates are Google (`CN=Android, ... O=Google Inc.` or Google
app-specific), and the single unsigned APK is excluded. Required `uses-library`
and ABI findings per package are in section 1.3.

### 2.1 Packages that cannot come from Global (18 packages, 26 APKs, 24,177,304 bytes)

| Package | Part | APKs | Bytes | Reason |
|---|---|---|---|---|
| com.google.android.setupwizard | system_ext | 1 | 19,607,420 | China uses Provision; keep first-boot path. |
| com.google.android.networkstack | system | 2 | 1,713,906 | `sharedUserId` collides with China `com.android.networkstack` (different key); boot risk. |
| com.google.android.captiveportallogin | system | 8 | 1,935,880 | China uses AOSP captive portal + NetworkStack; duplicate handler risk. |
| com.android.hotwordenrollment.okgoogle | product | 1 | 353,587 | Qualcomm Hexagon Wideband; x1s is Exynos 990; absent common-util lib. |
| com.android.hotwordenrollment.xgoogle | product | 1 | 312,534 | Same as above. |
| com.google.android.overlay.aicoreconfig | mi_ext | 1 | 3,492 | Unsigned APK (`apksigner` fails; no META-INF/MANIFEST.MF). |
| com.google.android.modulemetadata | product | 1 | 49,703 | Companion of Google mainline APEX absent in China. |
| com.google.mainline.adservices | product | 1 | 21,026 | Stub for Google adservices APEX absent in China. |
| com.google.mainline.telemetry | product | 1 | 20,958 | Stub for Google mainline APEX absent in China. |
| com.google.android.overlay.devicelockcontroller | product | 1 | 8,542 | Targets Google DeviceLockController absent in China (AOSP APEX). |
| com.google.android.overlay.modules.captiveportallogin.forframework | product | 1 | 8,542 | Tied to Google captive portal/NetworkStack; China uses AOSP path. |
| com.google.android.overlay.modules.documentsui | product | 1 | 8,542 | Targets DocumentsUI; China uses DocumentsUIGoogleMiuiCn; resource match unverified. |
| com.google.android.overlay.modules.ext.services | product | 1 | 8,542 | For Google ExtServices APEX; China uses AOSP APEX. |
| com.google.android.overlay.modules.healthfitness.forframework | product | 1 | 8,542 | For Google HealthFitness APEX; China uses AOSP APEX. |
| com.google.android.overlay.modules.modulemetadata.forframework | product | 1 | 8,542 | For Google ModuleMetadata APEX; China uses AOSP metadata. |
| com.google.android.overlay.modules.permissioncontroller | product | 1 | 8,542 | Targets Google PermissionController absent in China (AOSP APEX). |
| com.google.android.overlay.modules.permissioncontroller.forframework | product | 1 | 8,542 | For Google PermissionController APEX; China uses AOSP. |
| com.google.android.overlay.settings.safetycenter | product | 1 | 90,462 | Targets MIUI Settings (differs from Global); resource match unverified. |

The seven included `com.google.android.overlay.gmsconfig.*` overlays and
`com.google.android.verifier.overlay` target framework package `android`, are
signed with the Google overlay certificate and are staged with residual risk
(section 4). The 29 Google APEX modules in section 1.4 cannot be drop-in files;
China's AOSP counterparts are kept.

## 3. Injection plan

### 3.1 Manifest and script

`assets/gapps-china.manifest.tsv` columns: `package`, `source`, `size`, `sha256`,
`destination`, `permissions_required`; 72 data rows (42 APKs + 30 companion
files). Destination equals the Global source path,
`<partition>:/image-relative-path`, e.g. `product:/priv-app/Phonesky/Phonesky.apk`,
`system:/system/priv-app/GooglePackageInstaller/GooglePackageInstaller.apk`,
`mi_ext:/product/framework/com.google.android.dialer.support.jar`,
`system_ext:/etc/permissions/privapp-permissions-gms-international-system-ext.xml`;
all 72 destinations are absent in China metadata. `permissions_required` lists
the staged config rows for each package (`-` if none).

Tree layout: `<root>/system/system/...`, `<root>/system_ext/...`,
`<root>/product/...`, `<root>/mi_ext/product/...`; the script maps
`product:/etc/...` -> `<root>/product/etc/...`, `system:/system/...` ->
`<root>/system/system/...`, `mi_ext:/product/...` -> `<root>/mi_ext/product/...`.

```sh
bash tools/device/stage-gapps-china.sh \\
  --source-root /path/to/global-extracted \\
  --dest-root /path/to/china-staged \\
  --report reports/gapps-china-stage.tsv
```

The script validates the whole manifest before writing, checks source size and
SHA-256, rejects malformed rows/paths and duplicate destinations, refuses
different existing destination files and leaves identical files untouched
(idempotent; atomic per file via temp file + rename). Report columns:
`status`, `package`, `source`, `destination`, `size`, `sha256`, `message`
(statuses `staged`, `unchanged`, `not-staged`, `error`). Exit codes: **0**
success/unchanged; **1** size/SHA-256 mismatch or destination divergence; **2**
usage/format/missing source/I/O; **3** duplicate destination.

### 3.2 Required China edit, companion files and properties

Mandatory before build: delete `/product/priv-app/GooglePlayServicesUpdater/`
(China's 25,247-byte stub APK claiming `com.android.vending` and its oat files)
before staging `Phonesky.apk`.

Staged companion files (Global source, absent in China; SHA-256 and sizes in
manifest):
- `system`: `/system/etc/permissions/privapp-permissions-gms-international-system.xml`.
- `system_ext`: `/etc/permissions/com.google.lens.feature.CAMERA_INTEGRATION.xml`,
  `/etc/permissions/com.google.lens.feature.GALLERY_INTEGRATION.xml`,
  `/etc/permissions/privapp-permissions-gms-international-system-ext.xml`.
- `product`: `/etc/permissions/privapp-permissions-gms-international-product.xml`,
  `privapp-permissions-aicore-product.xml`,
  `com.google.android.apps.dialer.call_recording_audio.xml`,
  `/etc/default-permissions/default-permissions-google.xml`,
  `/etc/sysconfig/google-initial-package-stopped-states.xml`,
  `google-staged-installer-whitelist.xml`, `personal_safety.xml`,
  `wellbeing.xml`, `sysconfig_contextual_search.xml`,
  `sysconfig_live_translate.xml`, `d2d_cable_migration_feature.xml`.
- `mi_ext`: `/product/etc/permissions/AndroidSystemIntelligence-privapp-permissions-gms-international-product.xml`,
  `PrivateComputeServices-privapp-permissions-gms-international-product.xml`,
  `GoogleDialer-privapp-permissions-gms-international-product.xml`,
  `Messages-privapp-permissions-gms-international-product.xml`,
  `EuiccGoogle-permissions.xml`, `com.google.android.dialer.support.xml`,
  `privapp-permissions-google-product-CrossDevice.xml`,
  `/product/framework/com.google.android.dialer.support.jar`,
  `/product/etc/default-permissions/EuiccGoogle-default-permissions-google.xml`,
  `/product/etc/sysconfig/android.hardware.telephony.euicc.mep.xml`,
  `android.hardware.telephony.euicc.xml`, `asi_features.xml`,
  `cross_device_services.xml`, `gemini_power.xml`, `qsb_at_bottom.xml`.

Properties: add `product/etc/build.prop`: `ro.com.google.gmsversion=17_202608`.
Add `system/etc/build.prop`: `ro.com.google.lens.oem_camera_package=com.android.camera`
and `ro.com.google.lens.oem_image_package=com.miui.gallery`. Keep China values:
`ro.com.google.clientidbase=android-xiaomi`,
`ro.com.google.clientidbase.ms=android-xiaomi`, `ro.miui.has_gmscore=1`,
locale `zh-CN`, timezone `Asia/Shanghai`. Do **not** add any
`ro.setupwizard.*`/`setupwizard.*` property, and do not add
`ro.com.google.ime.system_lm_dir` (Global `mozc.data`, 9,083,434 B, absent in
China and not staged). Leave OEM values (`ro.miui.google.csp`,
`ro.miui.customized_clientid`, `ro.vendor.miui.support_esim`, etc.) alone.

### 3.3 First boot without a Google account

China has no `SetupWizard`. Keep China's path: `Provision`
(`/priv-app/Provision/Provision.apk`, 14,039,364 B, `com.android.provision`,
`sharedUser android.uid.system`), `com.android.provision.xml` (998 B) and
`ManagedProvisioning`. Do not install SetupWizard or set its properties; first
boot completes without a Google account, and Play sign-in is optional after
boot. Keep China's network stack, captive portal and CN GMS policy files.

## 4. Tests, budget and uncertainties

Tests on a fake tree with two dummy APKs (not a real flashable tree):
- `bash -n tools/device/stage-gapps-china.sh`: exit **0**.
- Fresh fake tree (two dummy APKs, valid size/SHA-256): exit **0**, `staged=2`.
- Idempotent rerun: exit **0**, `unchanged=2`, mtimes unchanged.
- Same-size tampered source (SHA-256 mismatch): exit **1**, nothing staged.
- Duplicate destination row: exit **3**, rejected, nothing staged.
- Existing different destination: exit **1**, destination divergence, nothing staged.
- Real manifest structure: 72 rows (42 APK + 30 config), total 2,331,238,346 B,
  unique destinations, all config references resolve; script not run on the
  2.33 GB real tree.

Budget: peak temporary intermediates ~8.4 GB (China product image 4.41 GB plus
OTA payload and APK/APEX extracts), below 10 GB; temporary extractions and test
tree deleted after measurement.

Uncertainties:
1. No boot/runtime test (no phone, no flash, no publication); first boot on
   `x1s` is unverified.
2. Global OS4.0.1 overlays on China OS4.0.8 (same SDK 37) may hit different
   resource IDs/policies; China `GmsCnConfigOverlay` may co-apply.
3. China has newer GSF (`17-16233046` vs `17-16114068`) and ConfigUpdater
   (`36.0.7` vs `36.0.6`), left untouched; Play sign-in/GMS updates untested.
4. CN and staged international allowlists both name `com.google.android.gms`,
   `.gsf`, `com.google.android.vending`; device merge behavior unchecked.
5. 29 Google APEX modules stay absent (China keeps AOSP equivalents);
   ExtServices/PermissionController/HealthFitness/DeviceLock parity incomplete.
6. AiCore/ASI/PrivateComputeServices/Gemini may need Qualcomm NPU or
   account/region availability; Qualcomm `google_aicore.xml` not staged.
7. `packageinstaller` coexists with China `com.miui.packageinstaller` and AOSP
   installer (roles unverified); eUICC staged but eSIM telephony on Exynos
   untested and `ro.vendor.miui.support_esim` kept as China sets it.
8. `ro.com.google.ime.system_lm_dir`/`mozc.data` not staged; Gboard usable
   without the Global offline model.
9. Keeping China `GooglePlayServicesUpdater` with `Phonesky` duplicates
   `com.android.vending`; stub removal is mandatory.
10. Nothing was flashed, published or pushed outside `gapps/china`.

## 5. Summary

- Missing from China: **60 Google packages, 68 APKs, 2,355,340,475 bytes**, plus
  **29 Google mainline APEX modules** (141,091,073 bytes) not APK-staged.
- Add by this plan: **42 APKs, 2,331,163,171 bytes**, plus **30 companion
  XML/JAR files, 75,175 bytes**; manifest total **2,331,238,346 bytes**.
- Excluded: **18 packages, 26 APKs, 24,177,304 bytes**.
- Tests: syntax 0; fake-tree success 0; rerun 0; hash mismatch 1; duplicate 3;
  destination divergence 1.
