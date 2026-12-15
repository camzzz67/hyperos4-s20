# China base manifest and measurements

Date: 15 December 2026. Branch: `base/china` of `camzzz67/hyperos4-s20`.
Candidate base: Xiaomi 17 (`pudding`, China edition), HyperOS 4
`OS4.0.8.0.XPCCNXM`, Android 17 (SDK 37). This branch only records the source
manifest and the measurements. It does not replace the final images or the
final zip, which remain built from the Global `OS4.0.1.0.XPCMIXM` base.

No phone was used, nothing was flashed and nothing was published.

## 1. Source manifest

The latest China stable build for `pudding` found on 15 December 2026 is
`OS4.0.8.0.XPCCNXM` (release date 8 December 2026, OTA published
11 December 2026 on XM Firmware Updater). Sources checked: XiaomiHive,
XM Firmware Updater, UpMIUI, mirom.ezbox.idv.tw and HyperOSUpdate. The
`bigota` and `hugeota` hosts answered HTTP 403 to this client; the
`cdnorg.d.miui.com` host answered HTTP 200 with the same file name and
the published MD5 `bcf7cb3405d4e71641cd1638d499df11`.

### 1.1 OTA archive and payload

| Name | Size (bytes) | SHA-256 | MD5 | URL |
|---|---:|---|---|---|
| `pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip` | 8 525 115 530 | `8dcf05147c5a9776d55bc8eb401a462e442298d3d59e01226fd08e2b0ad20fd7` | `bcf7cb3405d4e71641cd1638d499df11` | <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> |
| `payload.bin` (stored entry of the zip above, offset 5 173) | 8 525 106 685 | `c48dcaab5d53e95a1ec5177cede3ff66d5cc245950e37eb21df45a8c5761e48f` | not published; `FILE_HASH` in `payload_properties.txt` is base64 `xI3Kq11T6VoexRd87eP/ZtXMJFlQ436yHfRajFdh5I8=` = the SHA-256 above | inside the OTA zip above: <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> |

OTA metadata (`META-INF/com/android/metadata` and `payload_properties.txt`):

| Item | Value |
|---|---|
| Device / region | `pudding`, China (`pudding`) |
| Version | `OS4.0.8.0.XPCCNXM` |
| Android / SDK | 17 / 37 |
| Build id | `CP2A.260605.016` |
| Post-build | `Xiaomi/pudding/pudding:17/CP2A.260605.016/17OS4.0.261202.150443953.QCPECN.S:user/release-keys` |
| Security patch | 2026-11-01 |
| Post-timestamp | 1796200307 = 2026-12-02T08:31:47Z |
| OTA type / size | A/B, 8 525 115 530 bytes on disk |
| HTTP Last-Modified | Tue, 08 Dec 2026 03:10:03 GMT |
| Zip entries | 7; `payload.bin` is stored (method 0) at zip offset 5 173, size 8 525 106 685 |
| Payload header | `CrAU`, version 2, manifest 317 353 bytes, signature 267 bytes, payload data at relative offset 317 644 |
| Partitions / data blobs | 59 partitions, 5 495 data operations |
| `FILE_SIZE` / `FILE_HASH` | 8 525 106 685 / `c48dcaab5d53e95a1ec5177cede3ff66d5cc245950e37eb21df45a8c5761e48f` |

### 1.2 Extracted images verified against the payload manifest

Each image was rebuilt from the stored `payload.bin`, its SHA-256 matched
the manifest hash, and the image was inspected. The URL of each image is the
OTA zip above, payload entry `payload.bin`, partition listed in the last
column.

| Name | Partition | Size (bytes) | SHA-256 | URL (OTA zip + payload entry) |
|---|---|---:|---|---|
| `system.img` | `system` | 977 903 616 | `5fb004472674e139e77626ec790697aa273a6dcf82c8328488df32e429860aa5` | <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> `!payload.bin:system` |
| `system_ext.img` | `system_ext` | 816 267 264 | `d8bb9355630f2305ff4242bc9df1babd98c96d2f1053a5092b90277a169ae383` | <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> `!payload.bin:system_ext` |
| `product.img` | `product` | 4 409 479 168 | `fb6ec8f1500347226b432da3a97676696c5109c42f031c42930a72dc749389c0` | <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> `!payload.bin:product` |
| `mi_ext.img` | `mi_ext` | 175 931 392 | `7b7ad24b4725685be23fc983d5c08ae8cda974d0db7f3f9d6a99271d4e73e3a7` | <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> `!payload.bin:mi_ext` |
| `mi_product.img` | `mi_product` | 348 160 | `4e5a2b86eeb5afc790cb5187ea081611c16dde1e3df3f5f0bb80aff65dbca002` | <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> `!payload.bin:mi_product` |
| `vendor.img` | `vendor` | 590 016 512 | `74b88828d7afc2849561145b8a0c6d75e6f89903a4dc61068fc05b6c6dca74cc` | <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> `!payload.bin:vendor` |
| `odm.img` | `odm` | 3 538 735 104 | `9decb50d2400f22b9e2dafdbdd4fa7cc7c720c01d7cf7c864549dc0f8523d62c` | <https://cdnorg.d.miui.com/OS4.0.8.0.XPCCNXM/pudding-ota_full-OS4.0.8.0.XPCCNXM-user-17.0-bcf7cb3405.zip> `!payload.bin:odm` |

The extracted trees and images were deleted after measurement. The OTA zip
and payload were not stored in the repository. Peak `work/ota-china/` size
was 9.4 GB (`du -sh` while the 1.4 GB `system` tree existed), under the 10 GB
intermediate limit. At the end of the measurement no OTA archive, payload or
source image remained in `work/ota-china/`.

## 2. Comparison with the Global base `OS4.0.1.0.XPCMIXM`

### 2.1 Partitions

Both OTAs contain the same 59 partition names. Only three partitions keep an
identical manifest SHA-256 (`multiimgqti`, `tme_seq_patch`, `vm-bootsys`).
Ten partitions differ in size or operation count:

| Partition | Global bytes | China bytes | Delta bytes | Global ops | China ops |
|---|---:|---:|---:|---:|---:|
| `system` | 751 710 208 | 977 903 616 | +226 193 408 (+30.1%) | 359 | 467 |
| `system_ext` | 731 672 576 | 816 267 264 | +84 594 688 (+11.6%) | 349 | 390 |
| `product` | 3 939 082 240 | 4 409 479 168 | +470 396 928 (+11.9%) | 1 879 | 2 103 |
| `mi_ext` | 1 219 289 088 | 175 931 392 | -1 043 357 696 (-85.6%) | 582 | 84 |
| `vendor` | 538 628 096 | 590 016 512 | +51 388 416 | 257 | 282 |
| `odm` | 3 541 372 928 | 3 538 735 104 | -2 637 824 | 1 689 | 1 688 |
| `modemfirmware` | 176 582 656 | 176 336 896 | -245 760 | 85 | 85 |
| `system_dlkm` | 17 215 488 | 17 281 024 | +65 536 | 9 | 9 |
| `vendor_dlkm` | 59 670 528 | 59 666 432 | -4 096 | 29 | 29 |
| `xbl` | 1 187 840 | 1 191 936 | +4 096 | 1 | 1 |

The other 49 partitions have the same size and operation count (`boot`,
`init_boot`, `vendor_boot` and `dtbo` included), with different manifest hashes.

The four installed dynamic images total 6 379 581 440 bytes (China) against
6 641 754 112 bytes (Global), 262 172 672 bytes (-3.9%) smaller. With the
Samsung factory `vendor` (1 023 MiB rounded) and `odm` (1 MiB rounded):

| Partition set | Rounded to 1 MiB | Free of 8 948 MiB image limit |
|---|---:|---:|
| Global `system` + `system_ext` + `product` + `mi_ext` + Samsung `vendor` + `odm` | 7 359 MiB | 1 589 MiB |
| China `system` + `system_ext` + `product` + `mi_ext` + Samsung `vendor` + `odm` | 7 110 MiB | **1 838 MiB** |

So the China base has a 249 MiB larger margin in `super` despite larger
`system`, `system_ext` and `product`, because `mi_ext` is much smaller. These
are stock sizes before the 4.19 EROFS rebuild.

### 2.2 `build.prop` differences

Global values were read from the kept final images (`work/out/*.img`), whose
file content equals the stock Global images; for `mi_ext`, the kept image
already has the port patch `ro.mi.os.version.incremental=for x1s by tt:@flobrg59`
in place of the stock Global `OS4.0.1.0.XPCMIXM`.

| Partition | Property | Global | China |
|---|---|---|---|
| `system` | `ro.build.version.incremental` | `17OS4.0.261019.214551971.QCPEGL.S` | `17OS4.0.261202.150443953.QCPECN.S` |
| `system` | `ro.product.locale` | `en-GB` | `zh-CN` |
| `system` | `ro.build.version.security_patch` | `2026-10-01` | `2026-11-01` |
| `system` | `ro.build.date` | Mon Oct 19 21:51:11 CST 2026 | Wed Dec 2 15:09:21 CST 2026 |
| `system` | Google Lens props | `ro.com.google.lens.oem_camera_package`, `...oem_image_package` present | absent |
| `system` | IME props | absent | `ro.miui.has_security_keyboard=1`, `ro.miui.support_miui_ime_bottom=1` added |
| `system` | `ro.system.product.cpu.abilist` | `arm64-v8a` | `arm64-v8a,armeabi-v7a,armeabi` (32-bit ABIs added) |
| `system_ext` | `ro.system_ext.build.version.incremental` / fingerprint / date | `...QCPEGL.S`, Oct 19 2026 | `...QCPECN.S`, Dec 2 2026 |
| `system_ext` | `persist.sys.timezone` | absent | `Asia/Shanghai` |
| `system_ext` | `ro.rom.zone` | `2` | `1` |
| `system_ext` | `ro.miui.ui.font.version` / `ro.miui.ui.fonttype` / `ro.miui.ui.font.animation` | absent / absent / absent | `3` / `mipro` / `disable` |
| `product` | `ro.build.version.incremental` / `ro.product.build.version.incremental` / description / fingerprint | `OS4.0.1.0.XPCMIXM` | `OS4.0.8.0.XPCCNXM` |
| `product` | `ro.product.locale` | `en-GB` | `zh-CN` |
| `product` | `ro.build.version.security_patch` | `2026-10-01` | `2026-11-01` |
| `product` | `ro.build.date` | Mon Oct 19 21:56:16 CST 2026 | Wed Dec 2 15:13:04 CST 2026 |
| `product` | `ro.com.google.gmsversion` | `17_202608` | absent |
| `product` | `ro.miui.has_gmscore` | absent | `1` |
| `product` | `ro.opa.eligible_device` | `true` | absent |
| `product` | SetupWizard / partner preload props | `ro.setupwizard.*`, `setupwizard.*`, Agoda/Netflix/Spotify/WPS/Zalo props present | absent |
| `mi_ext` | `ro.mi.os.version.incremental` | `for x1s by tt:@flobrg59` (stock `OS4.0.1.0.XPCMIXM`, port patch) | `OS4.0.8.0.XPCCNXM` |
| `mi_ext` | `ro.build.version.incremental` | `OS4.0.1.0.XPCMIXM` | `OS4.0.8.0.XPCCNXM` |
| `mi_ext` | `ro.miui.build.region` | `global` | `cn` |
| `mi_ext` | `ro.product.mod_device` | `pudding_global` | `pudding` |
| `mi_ext` | `ro.com.google.clientidbase` / `.ms` | absent | `android-xiaomi` |
| `mi_ext` | `ro.mi.xms.version.incremental` | empty | `D02` |
| `mi_ext` | Google/IME, PAI, eSIM, SetupWizard helper props | `ro.com.google.ime.system_lm_dir`, `ro.miui.google.csp`, `ro.miui.customized_clientid`, `ro.miui.pai.preinstall.path`, `ro.vendor.miui.support_esim`, setupwizard flow props present | absent |
| `odm` | `ro.product.odm.model` (and attestation/cert) | `25113PN0EG` (Global, `docs/SOURCES.md`) | `25113PN0EC` |
| `odm` | `ro.product.odm.marketname` | `Xiaomi 17` | `Xiaomi 17` |
| `odm` | `ro.odm.build.fingerprint` | `...OS4.0.1.0.XPCMI...` (Global, `docs/SOURCES.md`) | `Xiaomi/pudding/pudding:16/BQ2A.260225.001-BP2A.250705.008/OS4.0.8.0.XPCCN:user/release-keys` |
| `vendor` | `ro.vendor.build.version.incremental` / fingerprint | not recorded in `docs/SOURCES.md` for Global vendor | `OS4.0.8.0.XPCCN`, release 16 / SDK 36 |
| `vendor` | `ro.vendor.radio.build_region` | not recorded | `cn` |
| `mi_product` | `ro.mi.version.mi_product` | not re-read on Global | `empty` |

The China `odm/etc/` also carries `pudding_eea_build.prop`,
`pudding_in_build.prop`, `pudding_ru_build.prop` and `pudding_tr_build.prop`
with the same `OS4.0.8.0.XPCCN` fingerprint and models `25113PN0EG` (EEA),
`25113PN0EI` (India); the default China `odm` props select `25113PN0EC`.

### 2.3 Apps, Google services, app store, Chinese services and keyboards

App folders compared by path from the China images and the kept Global meta
dumps (`work/tmp/{product,system_ext,mi_ext}_meta.json`):

| Area | China | Global |
|---|---|---|
| Product app folders | 149 | 119 |
| `system_ext` app folders | 63 | 66 |
| `mi_ext` app folders / entries | 3 app folders, 190 entries | 46 app folders, 351 entries |
| `system` app folders | 60 | not re-counted; `docs/SOURCES.md` lists AOSP/Google compressed APEX and TeleService, SettingsProvider, Shell, Telecom, `GoogleExtShared` |
| Play Store (`Phonesky.apk`) | **absent** | `/priv-app/Phonesky/Phonesky.apk`, 100 207 145 bytes (folder 102 389 038) |
| GMS core (`/priv-app/GmsCore/m/independent/AndroidPlatformServices.apk`) | present, 29 543 426 bytes | present, same 29 543 426 bytes |
| Google Services Framework (`system_ext/priv-app/GoogleServicesFramework`) | present, APK 1 128 492 bytes | present, same APK 1 128 492 bytes |
| `WebViewGoogle64.apk` | present, 263 128 038 bytes | present, same 263 128 038 bytes |
| Google Play services updater / GoogleExtShared / GoogleLocationHistory | present (`GooglePlayServicesUpdater` 25 247-byte APK, `GoogleLocationHistory` 2 717 633 bytes) | `GooglePlayServicesUpdater` absent; `GoogleExtShared` in system; `GoogleLocationHistory` same 2 717 633 bytes |
| Google apps | Chrome64, VelvetCtS, Gmail2, Maps, YouTube, Photos, Drive, Meet, YTMusic, Videos, AndroidAutoStub, TrichromeLibrary64 (`206 MB`), SpeechServicesByGoogle (75 MB), LatinImeGoogle (79.9 MB) **absent** | present |
| Google permissions | `default-permissions-google-cn.xml` (439 B), `cn.google.services.xml` (265 B), `split-permissions-google.xml` (288 B) | `default-permissions-google.xml` (4 286 B), Dialer/Lens/CrossDevice permission XMLs, `split-permissions-google.xml` |
| Xiaomi app store | `MIUISuperMarket.apk`, 66 084 378 bytes (`/app/MIUISuperMarket`), plus `MIUIThemeStore` 1 732 542 bytes, `MIUIXiaomiAccount` 21 464 595 bytes, `MIUICloudService` 15 856 066 bytes | `MISTORE_OVERSEA` (51 665 399 bytes) and other global apps in `mi_ext`; Play Store in product |
| Keyboards | `SogouIME` APK 67 033 774 bytes (folder 85 646 786), `BaiduIME` 87 998 042 bytes, `iFlytekIME` 59 451 800 bytes, `MIUISecurityInputMethod` 1 670 921 bytes | `LatinImeGoogle` APK 79 912 262 bytes + `SpeechServicesByGoogle` 75 334 343 bytes |
| Chinese services | `VoiceAssistAndroidT` (XiaoAi voice) 251 966 172 bytes, `MIUIBrowser` 233 909 795 bytes, `SmartHome` 111 762 073 bytes, `MiLinkOS4Cn` 71 394 814 bytes, `MIUIHuanji` 40 619 638 bytes, `MIUIEmail` 30 442 947 bytes, `MIUINotes` 86 259 031 bytes, `MIUIQuickSearchBox` 19 906 549 bytes | Global variants: `MIBrowserGlobal_builtin_before_2021` 218 745 385 bytes, `Messages_arm64_xxhdpi` 189 MB, `GoogleDialer_arm64` 87 MB, `MIUIVideoPlayer` 99 MB, `MIUIMusicGlobal` 107 MB, `GoogleOne_arm64`, `Gemini_arm64`, `PrivateComputeServices_arm64`, `XMRemoteController`, `GameCenterGlobal` etc. in `mi_ext`/product |
| SetupWizard | absent (only `Provision` present) | `system_ext/priv-app/SetupWizard` folder 20 026 879 bytes |

Consequences for the port:

- The port still has to add the Play Store and the missing Google apps and
  services, to the same target as the Global base. GMS core
  (`AndroidPlatformServices.apk`), Google Services Framework and
  `WebViewGoogle64` are already present with the same byte sizes as in the
  Global base, but `Phonesky`, the Google apps, Google TTS/IME and the Global
  Google default-permission set are not.
- It brings the China app set: Xiaomi App Store, theme store, Xiaomi account,
  Mi Cloud, Mi Browser, XiaoAi voice, smart home and three Chinese keyboards
  (Sogou, Baidu, iFlytek).
- It loses the Global variants and Google preloads (Play Store, Chrome,
  Search/Velvet, YouTube, Maps, Gmail, Photos, Drive, Meet, Google One,
  Gemini, LatinImeGoogle, SpeechServicesByGoogle, Android Auto stub,
  LinkToWindows, global SetupWizard, partner preload properties).
- Default locale is `zh-CN` instead of `en-GB`; `mi_ext` still carries
  `cust_features` directories for 25 regions (`be`, `bg`, `cn`, `cz`, `de`,
  `es`, `fr`, `gr`, `hk`, `id`, `in`, `it`, `jp`, `kr`, `kz`, `mx`, `pl`,
  `pt`, `ro`, `ru`, `sg`, `tw`, `za`), so region resources are still present,
  but the preloaded IMEs and services are Chinese and the default UI language
  is Chinese.
- The China build is newer than the repository's Global base:
  `OS4.0.8.0.XPCCNXM` (patch 2026-11-01, build 2026-12-02) against
  `OS4.0.1.0.XPCMIXM` (patch 2026-10-01, build 2026-10-19). China receives
  HyperOS stable updates more often (about every two weeks on public
  trackers; the latest Global stable listed on 15 December 2026 was
  `OS4.0.4.0.XPCMIXM`).
- `mi_ext` is 1.04 GB smaller than the Global one; `system`, `system_ext`
  and `product` are 0.23 GB, 0.08 GB and 0.47 GB larger. Total dynamic size
  is 262 MB smaller.

## 3. Feasibility for boot

What was measured supports trying the China base without adding a new boot
stage:

- same device `pudding`, same Android 17 / SDK 37, same build id
  `CP2A.260605.016`, same 59 partition names and same logical partition roles;
- `boot`, `init_boot`, `vendor_boot` and `dtbo` have the same sizes and
  operation counts as in the Global OTA; the Xiaomi `odm`/`vendor` still do
  not run on Exynos 990 and are not used;
- inspected China images have the same EROFS features as Global
  (`feature_compat = 0x7`, `feature_incompat = 0x1` / `LZ4_0PADDING`, data
  layouts 0 / 2 / 3), so the same `mkfs.erofs -zlz4hc -E legacy-compress`
  rebuild is required;
- the SELinux mapping and VNDK gaps are the same: no `30.0.cil` in `system`,
  `system_ext` or `product`, and no `com.android.vndk.v30.apex` (only
  `v34.apex` in `system_ext`);
- the `super` budget is 1 838 MiB free (249 MiB more than Global with the
  same Samsung `vendor`/`odm`).

Points to recheck when the images are actually rebuilt from this base, not
checked now because no image was replaced:

- re-apply the port patch `ro.mi.os.version.incremental=for x1s by tt:@flobrg59`
  in China `mi_ext/etc/build.prop` (stock value is `OS4.0.8.0.XPCCNXM`);
- re-check the boot ramdisk fstab (`system`, `system_ext`, `product`,
  `mi_ext`, `vendor`, `odm`) and the existing SELinux/VNDK work;
- China `system_ext` has no separate `SetupWizard` app (only `Provision`);
  confirm the first-boot setup flow;
- `system` declares 32-bit ABIs (`armeabi-v7a`, `armeabi`) in
  `ro.system.product.cpu.abilist` while the Global base is arm64-only; check
  the port's 64-bit ABI setup;
- Chinese telephony/voice/smart-home services and the missing Global apps
  must be checked for startup services and permissions; the Play Store and
  Google apps must be added as on the Global base.

No phone was used and no boot was tested. This branch does not change the
final images or `work/HyperOS4-S20.zip`.
