# HyperOS 4 China build for Galaxy S20 (x1s)

Date: 16 December 2026. Device: Samsung Galaxy S20 5G `x1s` (`SM-G981B`,
Exynos 990). Base: China OTA `OS4.0.8.0.XPCCNXM` (`pudding`, Android 17,
SDK 37). Branch: `build/china` in `camzzz67/hyperos4-s20`.

No phone was used, nothing was flashed, and nothing was published. This
document records offline measurements only; phone confirmation is expected on
a physical `x1s`. There is no boot promise.

## 1. Repository inputs and branch

- `base/china` `b172389dc837873d6b2b2b192a6bdb7a8196f33c`: China base
  measurement (`docs/BASE-CHINA-MANIFEST.md`, `docs/BASE-DECISION.md`).
- `gapps/china` `01ed3c3093f48e3cd9129627c022fa06b7c92ab2`: contains
  `base/china` plus the GApps plan and staging tool
  (`docs/GAPPS-CHINA.md`, `assets/gapps-china.manifest.tsv`,
  `tools/device/stage-gapps-china.sh`). `build/china` is based on this tip.
- `fixes/refusals` `9dc3e5241e42143d710f76053acffd98ddf34e53`: reference
  for the five Global fixes and the China reconstruction section
  (`docs/FIXES.md` on that branch and `main`; this branch records the
  China-specific results in this document).
- `tools/super/make-super.sh` on this branch takes `SUPER_GROUP` and packs
  the six logical partitions (`system`, `system_ext`, `product`, `mi_ext`,
  `vendor`, `odm`).
- The branch does not change `main`, `base/china`, `gapps/china` or
  `fixes/refusals`.

Stock China OTA images (from `docs/BASE-CHINA-MANIFEST.md`; OTA zip and
payload were verified, used and deleted):

| Stock image | Bytes | SHA-256 |
|---|---:|---|
| `system.img` (`OS4.0.8.0.XPCCNXM`) | 977,903,616 | `5fb004472674e139e77626ec790697aa273a6dcf82c8328488df32e429860aa5` |
| `system_ext.img` | 816,267,264 | `d8bb9355630f2305ff4242bc9df1babd98c96d2f1053a5092b90277a169ae383` |
| `product.img` | 4,409,479,168 | `fb6ec8f1500347226b432da3a97676696c5109c42f031c42930a72dc749389c0` |
| `mi_ext.img` | 175,931,392 | `7b7ad24b4725685be23fc983d5c08ae8cda974d0db7f3f9d6a99271d4e73e3a7` |

China OTA `vendor`, `odm` and `boot` are not used. The vendor, odm and kernel
come from the same LineageOS 24.0 `x1s` port inputs as the Global build
(`work/los/dtbo.img` unchanged).

## 2. Application of the Global fixes to the China base

Every target was checked against the extracted China trees before editing.
What did not exist or does not apply is listed explicitly.

### 2.1 BPF locks on kernel 4.19

- Global removal of `/system/apex/com.google.android.tethering_compressed.apex`
  **does not apply**: China ships
  `/system/apex/com.android.tethering.capex` (17,273,386 bytes). China's
  `capex` was removed instead.
- The six stale dexpreopt files
  `/system/framework/oat/arm64/apex@com.android.tethering@javalib@service-connectivity.jar@classes.{odex,odex.fsv_meta,vdex,vdex.fsv_meta,art,art.fsv_meta}`
  existed in China and were removed.
- Added `/system/apex/com.android.tethering.apex`: 39,432,845 bytes, SHA-256
  `ac1b27278ac8c267762c68b420ea91cc47d353208d98dfdd382c60546708a3dc`.
  The China APEX was built with the HyOS 4.19 BPF recipe; the patch offsets
  are specific to the China `OS4.0.8.0` APEX contents and were measured
  again rather than copied from the Global APEX. The container was re-signed
  with the AOSP platform certificate
  `c8a2e9bccf597c2fb6dc66bee293fc13f2fc47ec77bc6b2b0d52c11f51192ab8` (v3),
  passed `apksigner` v3 verification, `zipalign -c 4096`, `e2fsck -fn`
  (rc 0; 93 files, 8834/9479 blocks) and AVB verification (rc 0; signed with
  the public AOSP test key).

### 2.2 QBT2000 fingerprint HAL and FOD geometry

- The target LineageOS vendor files existed and were replaced:
  `/vendor/bin/hw/android.hardware.biometrics.fingerprint-service.samsung`,
  its `.rc` and its VINTF manifest. The `.rc` SHA-256 is
  `abfe4cf40b5e693a5a0d27ac53ea60b98ebc43f2a37ca52293fd52a5349fc8f7`
  and the manifest SHA-256 is
  `73a4e361b016d86bbdc7b618c59c544c9db87b316e773750bfa10895eba7766d64`,
  both matching the HyOS module.
- Rebuilt stripped binary: 78,224 bytes, SHA-256
  `fe8600c921ab0be8fa93bbacf36b65f4c82428f6994998c576a615926bf42643`
  (mode 0755, `0:2000`, label `hal_fingerprint_default_exec`). See section 9
  for its difference from the Global FIXES reference hash.
- `/vendor/etc/hyos-fingerprint/{ORIGIN.txt,NOTICE,SHA256SUMS}` were added
  from the build result (label `vendor_configs_file`).
- The eight `vendor/build.prop` lines were appended:
  `persist.vendor.sys.fp.vendor=qbt2000`,
  `ro.hardware.fp.fod.c=true`, `ro.hardware.fp.fod=true`,
  `persist.vendor.sys.fp.fod.location.X_Y=627,2407`,
  `persist.vendor.sys.fp.fod.size.width_height=186,186`,
  `ro.vendor.mi_sf.disable_mifod_flag=true`,
  `ro.vendor.fingerprint.tsp_fod_rect=566,2346,874,2655`,
  `ro.vendor.fingerprint.force_calibrate=true`.
- SELinux: added the `HYOS990-FPHAL` block, the
  `IXiaomiFingerprint/default` service context and the five fingerprint
  property contexts (`HYOS990-FPPROP`); the fingerprint binary file context
  was already present in `vendor_file_contexts`.

### 2.3 Xiaomi display feature HAL

- The China OTA has no display-feature files, so all three display-feature
  entries are new additions (the Global build also adds them):
  binary `/vendor/bin/hw/vendor.xiaomi.hardware.displayfeature-service.hyos990`
  (291,456 bytes, SHA-256
  `56dc831dca0808c3b06e10904fc7dcb2b6130dcb9d6a77d113a16e742430e756`),
  `/vendor/etc/init/hyos990-displayfeature.rc`,
  `/vendor/etc/vintf/manifest/vendor.xiaomi.hardware.displayfeature-hyos990.xml`.
- Added the `HYOS990-DISPLAYFEATURE` SELinux block, the
  `IDisplayFeature/default` service context and the binary file context.
  The `HYOS990-DFPROP` block and its 163 property contexts were already in
  the pre-fixes vendor tree and were kept unchanged; the donor-HAL refusal
  comment from the pre-fixes tree remains historical in the older block but
  the new block grants `hyos_displayfeature`.

### 2.4 Broadcom Wi-Fi SAE overlays

- Present in China product and replaced:
  `/product/overlay/AospWifiResOverlay.apk` and
  `/product/overlay/AospWifiResOverlay_mainline.apk`, decoded, changed from
  `config_wifiSaeUpgradeOffloadEnabled=true` to `false`, rebuilt and signed
  with the AOSP platform key (v3 only, 8,339 bytes each). Final SHA-256:
  `1ea6f69c3dda469b8d0d3430f9f34d6bb20a25e9945972b80019bf5285eb9566`
  and `912356fc465fa8fec36ec377a22dbf107bda34a844c6e609c8bbd2d245c9bd20`.
  Packages `com.android.wifi.resources.xiaomi` /
  `com.google.android.wifi.resources.xiaomi`, targets
  `com.android.wifi.resources` / `com.google.android.wifi.resources`,
  priority 1024 and `false` values were verified with `apksigner` and
  `aapt2`.

### 2.5 HyperOS performance HAL, settings, branding and boot

- New entries in vendor: `/vendor/bin/hw/vendor.hyos990.perf-service`
  (296,136 bytes, SHA-256
  `cdfc51dc2038c2ca3dcb62c7633205ac61c47a516ffb31fe735cd5ea0eb1bb81`),
  `/vendor/etc/init/hyos990-perf.rc`,
  `/vendor/etc/vintf/manifest/vendor.qti.hardware.perf2-hyos990.xml` and
  `/vendor/etc/vintf/manifest/vendor.xiaomi.hardware.uniperf-hyos990.xml`.
- `/vendor/etc/ueventd.rc` got `/dev/hyperos_perf 0660 system system`.
  SELinux got the `HYOS990-PERF` block, `/dev/hyperos_perf` and the
  `hyos_perf_exec` file context, and the `IPerf/default` and
  `IUniperf/default` service contexts.
- New product entries signed with the same AOSP platform key (static,
  priority 10000, v3-only, 8,339 bytes each): `HyperOS4FrameworkOverlay.apk`
  (`config_defaultPeakRefreshRate=120`, `config_defaultRefreshRate=60`,
  SHA-256 `2372a32ba35f0348493969ae513216b076baf44b90f4e4976f8d439de1d07bda`)
  and `HyperOS4SettingsProviderOverlay.apk` (85% animation/transition
  fractions, SHA-256
  `dfb146e18d84bfe4172e246fffcde7439693edb9553897cd405aff8ae74a1c55`).
  Added `/product/etc/hyperos4_defaults.sh` (0755) and
  `/product/etc/init/init.hyperos4_defaults.rc`.
- China `/etc/build.prop` in `mi_ext` has the branding line at line 43
  (Global had it at line 42):
  `ro.mi.os.version.incremental=for x1s by tt:@flobrg59`.
- Boot replaces the kernel with the built 4.19.325 `x1s` Image
  (`work/out/Image`, 43,507,728 bytes, SHA-256
  `2581a35f72b5499a6d99624344d95b5d1004d48cee47078b43f16cba84ff93f4`) and
  keeps the second, recovery_dtbo and dtb sections byte-for-byte. The
  LZ4-legacy ramdisk has 16 entries and 2,195,608 bytes; only
  `system/etc/fstab.exynos990` differs and contains the six erofs logical
  rows including `odm /odm` and `mi_ext /mnt/vendor/mi_ext` with `nofail`.
  The kernel config includes `CONFIG_HYOS_PERF=y`, `CONFIG_BPF_SYSCALL=y`,
  `CONFIG_CGROUP_BPF=y`, `CONFIG_BPF_JIT=y`, `CONFIG_BPF_JIT_ALWAYS_ON=y`,
  `CONFIG_EROFS_FS=y`, `CONFIG_KSU=y`, `CONFIG_MILLET=y` and
  `CONFIG_VSOCKETS=y`.

### 2.6 Vendor SELinux policy

`precompiled_sepolicy` was compiled with `secilc`/`libsepol` 3.12 from the
China stock `plat_sepolicy.cil`,
`system_ext_sepolicy.cil`, `product_sepolicy.cil`, the 202604 mappings,
`plat_policy_genfs_202604.cil`, vendor `plat_pub_versioned.cil` and the
modified `vendor_sepolicy.cil`. Output: 1,220,851 bytes, SHA-256
`77ff4cd4f61bac35f806cc1c81986a199f8d98456632945a93eb814059f50e74`;
the policy contains the `hyos_displayfeature`, `hyos_perf` and
`hyos_fingerprint_ext_service` symbols. The three
`precompiled_sepolicy.*.sha256` files were replaced with the China stock
policy hashes (`f12c5223…`, `7317f8cb…`, `26b1f582…`). The policy was not
loaded on a phone.

## 3. GApps layer without SetupWizard

- `stage-gapps-china.sh` was run on the real combined tree with
  `work/gapps-global` after removing China's
  `/product/priv-app/GooglePlayServicesUpdater/` directory (its APK and
  `oat/arm64` files). All 72 manifest rows were staged: 42 APKs and 30
  companion files (29 XML, 1 JAR), total 2,331,238,346 bytes; report is
  `work/china/meta/gapps-stage.tsv`. Destinations: 40 files in `product`,
  26 in `mi_ext`, 4 in `system_ext`, 2 in `system`.
- Final checks on the extracted final images: all 72 destinations exist with
  the manifest size and SHA-256, including **42/42 APKs**; Google Play Store
  is at `/product/priv-app/Phonesky/Phonesky.apk`.
- Properties added: `product/etc/build.prop`
  `ro.com.google.gmsversion=17_202608`; a new
  `/system/etc/build.prop` with
  `ro.com.google.lens.oem_camera_package=com.android.camera` and
  `ro.com.google.lens.oem_image_package=com.miui.gallery` (absent from China
  stock). No `ro.setupwizard.*` or `setupwizard.*` property and no
  SetupWizard package were added.
- Kept unchanged: China `Provision`, `ManagedProvisioning`, GSF
  (`system_ext/priv-app/GoogleServicesFramework/GoogleServicesFramework.apk`,
  1,128,492 bytes), ConfigUpdater
  (`product/priv-app/ConfigUpdater/ConfigUpdater.apk`, 3,704,799 bytes), the
  CN policy files (`privapp-permissions-gms-cn-*`,
  `default-permissions-google-cn.xml`, `cn.google.services.xml`,
  `GmsCnConfigOverlay`, `google.xml`, etc.), network stack and captive
  portal. `GooglePlayServicesUpdater` is absent from the final product.
- Not staged by design (from `docs/GAPPS-CHINA.md`): 18 packages / 26 APKs /
  24,177,304 bytes (SetupWizard 19,607,420 B, NetworkStack, CaptivePortalLogin,
  HotwordEnrollment, unsigned AiCore config overlay, mainline stubs,
  Settings safety-center overlay, etc.) and 29 Google mainline APEX modules
  (141,091,073 bytes). China keeps its AOSP `com.android.*` APEX equivalents.

## 4. Final EROFS images

All six images were rebuilt one at a time from stock metadata with
`erofs-utils 1.8.1` (`--tar=f -zlz4hc -E legacy-compress -T 1230768000 -U
<stock uuid> --workers=4`), preserving the stock UUID and build time. Each
passed `fsck.erofs -d2`, extraction, and full metadata/content verification
against the expected modified tree (0 metadata diffs, 0 content diffs vs the
tree; every entry has `security.selinux`; legacy layouts 0/1/2 only,
`feature_incompat=0`).

| Image | Bytes | SHA-256 | Entries | UUID |
|---|---:|---|---:|---|
| `system.img` | 970,051,584 | `66f4e0e43a278784b50f9065296d5959fccef35e0f036a6ce8296da69fec5ea1` | 4,792 | `7972f961-06f0-54bc-b493-18ca6917c908` |
| `system_ext.img` | 803,319,808 | `739a05b1be021511c6124e887c61e13ba83e348e35ce4c62059c60e77c8a081a` | 3,706 | `e4bc4d13-b92c-5b89-84a4-a1ae0e9a1a62` |
| `product.img` | 5,522,792,448 | `cf31616b313bd0d0454df5afe08293def66c51bede1bffb33c0412e4afc9c84a` | 2,366 | `c96f254d-7eb6-5b47-b5cb-9d74e5d6158a` |
| `mi_ext.img` | 457,703,424 | `9c509a1fdcf6b442605af817158041fd95d2c2b4c966cbca3905ecdd04707482` | 226 | `9e3d169a-6b13-5ec3-b3f6-4be8afde2f3c` |
| `vendor.img` | 249,929,728 | `d44f9844817690d11ceb4038962848bdfafc08774d46a22e6a8a3b50e8244d72` | 1,368 | `941cbd8e-ce28-54e0-8a0f-c75e5d9843f0` |
| `odm.img` | 8,192 | `6b97896e6a9f6906317f05ec6a4ea0bc5ffd495da1006f9291a68db623bc3a9b` | 13 | `279f297e-5a3a-584a-9003-fae66731c0ec` |

`odm.img` is the unchanged re-used image built from the LineageOS vendor
`/odm` (13 entries). Exact path changes relative to China stock:

- `system`: 5 added entries (`apex/com.android.tethering.apex`,
  `etc/build.prop`,
  `etc/permissions/privapp-permissions-gms-international-system.xml`,
  `priv-app/GooglePackageInstaller/` and
  `priv-app/GooglePackageInstaller/GooglePackageInstaller.apk`); 7 removed
  entries (`apex/com.android.tethering.capex` and the six stale
  `framework/oat/arm64/apex@com.android.tethering@javalib@service-connectivity.jar@classes.*`
  files).
- `system_ext`: 5 added entries (`etc/permissions/com.google.lens.feature.CAMERA_INTEGRATION.xml`,
  `etc/permissions/com.google.lens.feature.GALLERY_INTEGRATION.xml`,
  `etc/permissions/privapp-permissions-gms-international-system-ext.xml`,
  `priv-app/GoogleFeedback/` and `priv-app/GoogleFeedback/GoogleFeedback.apk`).
- `product`: 67 added entries (40 GApps files, the two HyperOS 4 overlays,
  `etc/hyperos4_defaults.sh`, `etc/init/init.hyperos4_defaults.rc` and
  their directories); 6 removed entries (the
  `priv-app/GooglePlayServicesUpdater` directory, APK, `oat` directories and
  its two oat files); 3 changed entries (both Wi-Fi overlays replaced and
  `etc/build.prop` appended with `ro.com.google.gmsversion=17_202608`).
- `mi_ext`: 36 added entries (26 GApps files and 10 new directories); 1
  modified entry (`/etc/build.prop`).
- `vendor`: 11 added entries (display-feature/perf binaries, rc and VINTF
  files, `etc/hyos-fingerprint/` directory and its three provenance files);
  13 modified entries: the fingerprint binary, `.rc` and VINTF manifest,
  `build.prop`, `ueventd.rc`, `vendor_sepolicy.cil`, `precompiled_sepolicy`,
  the three `precompiled_sepolicy.*.sha256` files,
  `vendor_property_contexts`, `vendor_service_contexts` and
  `vendor_file_contexts`.
- `odm` has no path or content change (re-used image).

## 5. `super.img`

Built with `tools/super/make-super.sh` using
`SUPER_DEVICE=9437184000`, `SUPER_GROUP=9370075136` (device minus 64 MiB)
and `SUPER_MARGIN=67108864` (cut limit = device minus 64 MiB). The sum of
partition sizes is 8,007,974,912 bytes and fits the group maximum
9,370,075,136 bytes with 1,362,100,224 bytes free inside group `main`;
**there is no overflow**. The output is 9,370,075,136 bytes, SHA-256
`fab7b6cacbca8dd4a91913d77c116e2dc96842280f51f969353da59577f21df2`, i.e. cut
at the 64 MiB device margin (9,437,184,000 - 67,108,864 bytes). The table was
read back with `lpdumps` and `tools/super/lp-read.py`:

| Partition | Image bytes | Partition bytes (1 MiB aligned) | Start sector |
|---|---:|---:|---:|
| `system` | 970,051,584 | 970,981,376 | 2,048 |
| `system_ext` | 803,319,808 | 804,257,792 | 1,898,496 |
| `product` | 5,522,792,448 | 5,522,849,792 | 3,469,312 |
| `mi_ext` | 457,703,424 | 458,227,712 | 14,256,128 |
| `vendor` | 249,929,728 | 250,609,664 | 15,151,104 |
| `odm` | 8,192 | 1,048,576 | 15,640,576 |

Group `main` maximum = 9,370,075,136 bytes; group `default` maximum = 0.
Deep scan: SHA-256 `fab7b6ca…`, last non-zero byte at 8,007,979,104,
with 1,298 MiB of zero tail to the end of the image.

## 6. Boot, dtbo and final zip

- `boot-hyos990-x1s.img`: 46,051,328 bytes, SHA-256
  `bdb049403d7acb0749538bf5591b79294b30ad01f07c038856877c24523e00cd`;
  header v2 page 2048, header ID `4f142aadf43df78b3095f92f618c4360b491dbbb`,
  kernel 43,507,728 bytes matching `work/out/Image`, ramdisk 2,195,608 bytes,
  DTB 342,016 bytes, fstab six logical erofs rows plus `odm` and `mi_ext`.
- `dtbo.img`: 8,388,608 bytes, SHA-256
  `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf`
  (unchanged LineageOS 24.0 `x1s` image).
- `work/HyperOS4-S20.zip`: **9,424,524,211 bytes**, SHA-256
  `6fb9a6bec22c0ca11b4aaeb880dad7cc6821fc65ff554420776671f826dcc2e3`,
  MD5 `ee62a8ea702e743fa580a861f1c600f8`.

Nine entries, no directory entries:

| Entry | Bytes | Method |
|---|---:|---|
| `super.img` | 9,370,075,136 | Stored |
| `boot.img` | 46,051,328 | Stored |
| `dtbo.img` | 8,388,608 | Stored |
| `images.sha256` | 257 | Deflated |
| `check-super.sh` | 1,367 | Deflated (`EXPECTED=9370075136`) |
| `install-logical.sh` | 8,300 | Deflated |
| `FLASH-INFO.txt` | 2,843 | Deflated |
| `META-INF/com/google/android/update-binary` | 6,799 | Deflated |
| `META-INF/com/google/android/updater-script` | 276 | Deflated |

`images.sha256` lists the exact sizes and hashes of `super.img`, `boot.img`
and `dtbo.img`; `FLASH-INFO.txt` and `check-super.sh` agree with those sizes.
`update-binary`, `updater-script` and `install-logical.sh` are the repository
assets unchanged; `check-super.sh` is `assets/check-super.sh` with only the
`EXPECTED_BYTES` substitution.

## 7. Audits and semantic checks

Repository audits on `work/HyperOS4-S20.zip` (all exit 0):

- `bash tools/audit/audit-zip.sh work/HyperOS4-S20.zip --deep`:
  **VERDICT: PASS - 27 check(s) passed, 1 warning(s)** (warning:
  `check-super.sh checks super only: boot and dtbo have no size check`).
  Deep line: read 9,370,075,136 bytes, SHA-256 `fab7b6ca…`, last non-zero
  byte 8,007,979,104, 1,298 MiB zero tail.
- `bash tools/audit/audit-zip.sh work/HyperOS4-S20.zip`:
  **VERDICT: PASS - 25 check(s) passed, 1 warning(s)**.
- `bash tools/audit-zip.sh work/HyperOS4-S20.zip`:
  **AUDIT: PASS - 29 check(s) passed, 0 blocking problem(s)**.

Additional offline checks on the final images:

- 72/72 GApps rows match manifest size and SHA-256; **42/42 APKs** verified.
- Vendor `NEEDED`: 708 vendor ELF files, 6,089 DT_NEEDED entries, **0
  unresolved** in vendor or system; the three new HAL binaries have their
  full NEEDED lists resolved.
- Branding line present at `mi_ext/etc/build.prop:43`.
- No SetupWizard path or property anywhere; no `GooglePlayServicesUpdater`;
  `Provision` (`system_ext/priv-app/Provision`) and `ManagedProvisioning`
  (`system/priv-app/ManagedProvisioning`) present.
- GSF and ConfigUpdater sizes unchanged from China stock (1,128,492 and
  3,704,799 bytes).
- All four overlays verify with the AOSP platform certificate (v3) and
  `aapt2`: Wi-Fi SAE flags `false`, framework 120/60, settings 0.85/0.85,
  manifests target the expected packages with priority 1024/10000, static
  where required.
- Tethering APEX container verifies with AOSP platform cert `c8a2e9bc…`,
  `zipalign -c 4096` passes, payload `e2fsck -fn` rc 0, AVB verify rc 0
  (signed with public AOSP test key; warning expected).
- `super.img` table read back with `lpdumps` and `lp-read.py`; all six
  partitions at expected sizes; deep scan zero tail present.

Logs are in `work/china/meta/` (`audit-deep.log`, `audit-repo.log`,
`audit-legacy.log`, `gapps-stage.tsv`, `super-report.md`, `super-table.txt`,
`kernel.config`).

## 8. Differences from the Global build

| Point | Global `OS4.0.1.0.XPCMIXM` build | This China `OS4.0.8.0.XPCCNXM` build |
|---|---|---|
| Base images | Global system 751,710,208 B, system_ext 731,672,576 B, product 3,939,082,240 B, mi_ext 1,219,289,088 B | China system 977,903,616 B, system_ext 816,267,264 B, product 4,409,479,168 B, mi_ext 175,931,392 B |
| Stock EROFS entries (system/system_ext/product/mi_ext) | 3,661 / 3,174 / 2,212 / 351 | 4,794 / 3,701 / 2,305 / 190 |
| Tethering BPF fix | Remove `com.google.android.tethering_compressed.apex`, add Global-patched APEX 30,290,472 B `d863990d…` | Remove China `com.android.tethering.capex`, add China-patched APEX 39,432,845 B `ac1b2727…` |
| Final images | system 744,517,632 B `b4e33934…`, system_ext 719,745,024 B `b5c6a7c5…`, product 3,873,394,688 B `3a04ea4b…`, mi_ext 1,202,286,592 B `8f5247c4…`, vendor 249,774,080 B `1a2a9a8e…` | system 970,051,584 B `66f4e0e4…`, system_ext 803,319,808 B `739a05b1…`, product 5,522,792,448 B `cf31616b…`, mi_ext 457,703,424 B `9c509a1f…`, vendor 249,929,728 B `d44f9844…` |
| GApps | Not staged in Global FIXES reference | 72 files, 42 APKs, Phonesky/Play Store, GMS props, SetupWizard excluded |
| Branding line | `mi_ext/etc/build.prop` line 42 | line 43 (`ro.mi.os.version.incremental=for x1s by tt:@flobrg59`) |
| Fingerprint binary | 78,160 B `73207a2d…` | 78,224 B `fe8600c9…` (see section 9) |
| Kernel Image | 43,507,728 B `126f1526…` | 43,507,728 B `2581a35f…` (build timestamp difference) |
| Wi-Fi overlays | `1e201d8f…` / `7e0d1a9f…` | `1ea6f69c…` / `912356fc…` (same 8,339 B, semantics and signer) |
| Framework/Settings overlays | `bf07b292…` / `df7855a2…` | `2372a32b…` / `dfb146e1…` (same 8,339 B, semantics and signer) |
| SELinux policy compile inputs | Global system/system_ext/product 202604 files | China stock 202604 files; compiled policy 1,220,851 B `77ff4cd4…` |
| `super.img` | 9,382,658,048 B, 52 MiB end margin, group max 9,435,086,848 B | 9,370,075,136 B, 64 MiB group/end margin, group max 9,370,075,136 B, no overflow |
| Zip | 9,437,106,850 B `f243579f…` | 9,424,524,211 B `6fb9a6be…` |

## 9. Exclusions, uncertainties and unproven items

Definite exclusions: SetupWizard and the 18 excluded packages (section 3),
29 Google mainline APEX modules, the Global-only preloads/overlays listed in
`docs/GAPPS-CHINA.md`, root patches, and China OTA vendor/odm/boot (not used
as base). CN policy files, GSF, ConfigUpdater and China's AOSP APEX
equivalents were left alone.

Unproven or differing items, stated explicitly:

1. **No boot or runtime promise.** No phone was used and nothing was flashed.
   First boot, display/touch/fingerprint/Wi-Fi/performance behavior and
   Play sign-in on a physical `x1s` are unverified. Phone confirmation is
   expected on a physical `x1s`.
2. **Fingerprint HAL hash.** The rebuilt binary is 78,224 bytes
   (`fe8600c9…`), 64 bytes larger than the Global FIXES reference 78,160 B
   (`73207a2d…`) and with a different SHA-256. Source, CMake files, AIDL
   flags and dependency pins match HyOS commit `00ce229`; two rebuilds with
   China vs Global pre-fixes system libraries gave the same size but different
   hashes (`fe8600c9…` vs `1b54c1fd…`), and the exact cause of the 64-byte
   difference was not proven. NEEDED resolution and the AIDL service files are
   verified; runtime fingerprint behavior is unverified.
3. **Kernel and boot hash.** The built kernel is the expected 43,507,728
   bytes with all required config flags, but embeds a later build timestamp
   (`Linux version ... Tue Dec 15 23:59:57 UTC 2026`), so its SHA-256 differs
   from the Global reference `126f1526…`; the boot image hash differs
   accordingly. Functionality is unverified on a phone.
4. **Overlay byte hashes.** The four overlays have the expected size
   (8,339 B), AOSP platform signature (v3 only) and manifest/resource
   semantics, but not the exact Global FIXES byte hashes; the Wi-Fi ones were
   rebuilt from the China stock APKs and the two HyperOS 4 ones from the
   existing overlay sources with apktool/apksigner.
5. **GApps runtime risks** (from `docs/GAPPS-CHINA.md`): Global overlays on
   China OS4.0.8, CN/international allowlist merge, missing Google mainline
   APEX parity, AiCore/ASI/PrivateComputeServices/Gemini NPU/account
   requirements, package-installer roles, eSIM telephony on Exynos and GMS
   updates are not proven on a phone. `ro.com.google.ime.system_lm_dir` and
   `mozc.data` are not staged.
6. **SELinux and SELinux/APEX policy** compiled and structurally checked with
   `secilc` 3.12 and audited, but never loaded by an `x1s` kernel.
7. **BPF patch source** was verified structurally in the rebuilt APEX; the
   final APEX hash differs from Global because the China base APEX contents
   differ. Runtime tethering/BPF behavior is unverified on a phone.

## 10. Disk and cleanup

Intermediate trees and stock China images were deleted as soon as their
image was verified (no extracted `system`, `system_ext`, `product`, `mi_ext`,
`vendor` or verification tree remains). Temporary build outputs (GApps Global
source tree, old kernel build tree, build artifact duplicates) were removed.
Final artifacts kept: `work/HyperOS4-S20.zip` (9,424,524,211 B),
`work/out/*.img`, `work/out/boot-hyos990-x1s.img`, `work/out/Image`,
`work/los/dtbo.img`, and small logs in `work/china/meta/`. Remaining disk
space at the end of the work: **44 GiB free** on the `/workspace` filesystem
(`df -BG .`: 99 GiB total, 55 GiB used, 44 GiB available).
