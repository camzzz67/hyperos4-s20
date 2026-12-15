# Sources and measurements

## 1. HyperOS 4 OTA retained

HyperOS 4 is public for the Xiaomi 17. The retained file is the official full
OTA zip (recovery ROM) of the Global Xiaomi 17 (`pudding`), hosted on Xiaomi's
CDN.

| Item | Value |
|---|---|
| Phone | Xiaomi 17, codename `pudding`, Global (`pudding_global`, model `25113PN0EG`) |
| ROM version | `OS4.0.1.0.XPCMIXM` |
| OS | HyperOS 4, Android 17 (SDK 37) |
| Build id | `CP2A.260605.016` |
| System incremental | `17OS4.0.261019.214551971.QCPEGL.S` |
| Security patch | 2026-10-01 |
| Build date | 2026-10-19 (payload timestamp 1792422785 = 15:13:05 UTC; product `ro.build.date` 21:56:16 CST = 13:56:16 UTC) |
| OTA URL | <https://cdnorg.d.miui.com/OS4.0.1.0.XPCMIXM/pudding_global-ota_full-OS4.0.1.0.XPCMIXM-user-17.0-e181e77a99.zip> |
| OTA size | 8 525 148 629 bytes (7.94 GiB) |
| OTA SHA256 | `4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866` |
| OTA Last-Modified (HTTP) | Tue, 03 Nov 2026 09:17:22 GMT |
| Zip content | 7 stored/deflated entries: `META-INF/com/android/metadata`, `metadata.pb`, `apex_info.pb`, `care_map.pb`, `payload.bin`, `payload_properties.txt`, `otacert`; `payload.bin` is stored (method 0) |
| `payload.bin` size | 8 525 139 704 bytes |
| `payload.bin` SHA256 | `68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f` |
| Payload header | `CrAU`, version 2, manifest 323 080 bytes, signature 267 bytes, data at 323 371 |
| `payload_properties.txt` | `ota-type=AB`, `pre-device=pudding`, `post-sdk-level=37`, `post-security-patch-level=2026-10-01`, `FILE_SIZE=8525139704`, `FILE_HASH=aOX+S+FsUZGBokoXW0sOw0+Gv24Erk/Wxbf3EtMi+g8=` (matches the payload SHA256) |

The file is not stored in this repository; `tools/ota/fetch-ota.sh` downloads
and checks it.

### Verification performed on 15 December 2026

- Full OTA downloaded from `cdnorg.d.miui.com` (the `bigota` and `hugeota`
  hosts answered HTTP 403 to this client). Size and SHA256 match the table.
- `unzip -lv` read the central directory: `payload.bin` is stored,
  8 525 139 704 bytes.
- `payload.bin` extracted and its SHA256 computed:
  `68e5fe4b…22fa0f`.
- `payload-dumper-go` 2.1.0 (`-l`) and `tools/ota/extract-ota.py --list` both
  read the manifest: same 59 partitions, same sizes and operation counts.
- `tools/ota/extract-ota.py` rebuilt `mi_product` (348 160 bytes, 1
  operation): SHA256 `cded19641cd2be30c55f4a060ce5c2bd5f394fb0a1c427c8b8112861b2802b0a`,
  equal to the manifest hash and to the output of `payload-dumper-go`.
- `payload-dumper-go` extracted 13 partitions used for inspection:
  `system`, `system_ext`, `product`, `mi_ext`, `mi_product`, `odm`, `vendor`,
  `boot`, `vendor_boot`, `init_boot`, `dtbo`, `system_dlkm`, `vendor_dlkm`.
  Sizes match the manifest byte for byte.

## 2. What the source contains

### Base Android and HyperOS version properties

| Property (file) | Value |
|---|---|
| `ro.build.version.release` / `sdk` (system, product) | `17` / `37` |
| `ro.build.version.incremental` (system) | `17OS4.0.261019.214551971.QCPEGL.S` |
| `ro.build.version.incremental` (product) | `OS4.0.1.0.XPCMIXM` |
| `ro.build.description` (product) | `pudding-user 17 CP2A.260605.016 OS4.0.1.0.XPCMIXM release-keys` |
| `ro.product.build.fingerprint` (product) | `Xiaomi/pudding/miproduct:17/CP2A.260605.016/OS4.0.1.0.XPCMIXM:user/release-keys` |
| `ro.system.build.fingerprint` (system) | `Xiaomi/missi/missi:17/CP2A.260605.016/17OS4.0.261019.214551971.QCPEGL.S:user/release-keys` |
| `ro.product.system.device/model` (system) | `missi` |
| `ro.product.product.device` (product) | `miproduct` |
| `ro.miui.ui.version.name` / `code` (product) | `V816` / `816` |
| `ro.product.odm.marketname` / `model` (odm) | `Xiaomi 17` / `25113PN0EG` |
| `ro.odm.build.version.release` / `sdk` (odm) | `16` / `36` (`OS4.0.1.0.XPCMI` in its fingerprint; differs from system/product 17/37) |
| `ro.product.system.brand` / `manufacturer` | `Xiaomi` |

The image names use three different device names: `missi` (system),
`miproduct` (product) and `pudding`/`pudding_global` (odm, metadata). The S20
vendor props keep `x1s` / `SM-G981B`; property resolution order in the source
is `odm,vendor,product,system_ext,system`.

### Partitions in the payload (59)

The operation count and hash are those of the payload manifest. Partitions
marked with `*` in the inspection table (section 2, "Dynamic partitions and
inspection") were extracted and inspected for this report.

| Partition | Bytes | Operations | SHA256 (manifest) |
|---|---:|---:|---|
| `abl` | 335 872 | 1 | `38b5a94d2a8542e8e9e3b5c1c3298e20125f657d78a7142092587860c92a1c1a` |
| `aop` | 421 888 | 1 | `f298ca917e5e423a1a4ec757b691ce92097751dbf27d398abfd21538b8ac8635` |
| `aop_config` | 28 672 | 1 | `f3c252c6cbe60b721837b1c906d3a04d5194f94ad4ac24de2b14ba0bef3f2053` |
| `bluetooth` | 8 388 608 | 4 | `9bf546ddaeb860abf9f46d3539e2f4d4243904d9ef745bde61f85110b86263f7` |
| `boot` | 100 663 296 | 48 | `78cfe545e39f92a0ccae2e454352f8960c444afc235ebd276213889325d3ca98` |
| `countrycode` | 1 048 576 | 1 | `420a7ab2dd70b3bd0d63d70d14024081527b158a6205839689068aa0ca161be7` |
| `cpucp` | 454 656 | 1 | `f0d2a695077094f053b34b2b6eee067fd82d6929a394be0f0ea9a21f7453ba47` |
| `cpucp_dtb` | 12 288 | 1 | `42c81136b9e6bfa07446acd701505b48941c21b21caece08958b8ceebbb9b4b0` |
| `dcp` | 8 388 608 | 4 | `5b0eb4bac9f7658b8cebb887dc74a388c7b8a4a731b2f84703bbb1ee121e1b05` |
| `devcfg` | 57 344 | 1 | `42dbef3d362f1e5b866a7eb1b9307464666174df05788d8e76ccaf6024c6d07d` |
| `dsp` | 77 594 624 | 37 | `b69319d42d08638f83c2984cc623a48a96a16b40f119ac57b45ae461ec9b6877` |
| `dtbo` | 23 068 672 | 11 | `3e7a9a5928ac82b4c39a2969df76044821a410809b56b1deba2f9c615199ccf4` |
| `featenabler` | 106 496 | 1 | `1ff437c16281a9a9c7de6ca1eb57932469d13128ad27930e5a505612ead18e90` |
| `hyp` | 1 531 904 | 1 | `8aa669e4124a9dad9aff1bbfc51e019d43f848e9651300d717f21f3888bc896c` |
| `hyp_ac_config` | 77 824 | 1 | `859180a348d7ec89263f92f3bf19bf4d9163ccd662335c7f5d8ad302591cfadf` |
| `idmanager` | 69 632 | 1 | `f7169295298d7d09c95d76050bc997515975c3d9561f3e3d711ed81a68648ba1` |
| `imagefv` | 6 299 648 | 4 | `c11ff308c96b72bddd25fecd3f206f786bfca02ee1871e5092b565e2e6b04013` |
| `init_boot` | 8 388 608 | 4 | `d42b0295d857e6a00f27eb7e2fc8f3cb9148614b54ff58096a7cdc92bdfe0143` |
| `keymaster` | 3 366 912 | 2 | `01fb82e3886b77401f17d6f4e561389741286ba48411eb43aff022d0a4408dd8` |
| `modem` | 167 772 160 | 80 | `a90ca91375f52a5c68aa7ecafd850baf0f8cb782e934584813a9b9ab93f0a5ad` |
| `modemfirmware` | 176 582 656 | 85 | `4d44875f7ed6bea5a3830438cb5c51f1812ec773884b1a4d1cf48739dec87888` |
| `multiimgqti` | 12 288 | 1 | `2217be1cb14e8e4075f3071323909a1c26e58b627b24199586cad1a24d7a8847` |
| `odm` | 3 541 372 928 | 1689 | `5963940e31de70a2d687ad1a3243ff3d5444ae65911ade8ded797920298a33b6` |
| `pdp` | 376 832 | 1 | `8e1538d5f81dc62c40076a0bb6553565e705c7cc32646d1b012b3979ff87b68e` |
| `pdp_cdb` | 12 288 | 1 | `e971b951fd58434e4ca08b586a6b23bce736103a9e9865f07ef48d329a2aa107` |
| `product` | 3 939 082 240 | 1879 | `feb25d053a0cfc2009660b21cf3a581aba236032518b7338d7c450a5dc82169a` |
| `pvmfw` | 1 048 576 | 1 | `8717854e3147e6ff686d5e7a5a9c9b92fb32d3efb1671529be45df1ee57f8f6a` |
| `qtvm_dtbo` | 5 242 880 | 3 | `40316755ffd43c075728709b941833239208e4ad1faccea906bbcd34ffdc0927` |
| `qupfw` | 65 536 | 1 | `477ea85376f5abd89e37d70cc3a1020a4230952bdbdaf451174743c500fc19a7` |
| `recovery` | 104 857 600 | 50 | `59a7f88ce03bd57f70a2d89ff508cbfa1c3dbb7096f643eb54d3cb86c4174ba8` |
| `secretkeeper` | 1 056 768 | 1 | `37c8fd7b1bd59fcd305f209ae707f312ee15f7eb7a77f59ec647139325ccbfd1` |
| `shrm` | 184 320 | 1 | `115f54128d1b35e635f06cb49d9bc0d46915babb97b4609161475772c9bd1a37` |
| `soccp` | 8 388 608 | 4 | `1583fd30141dc10eda5faa744e9dad0ecae8bfb12a23ceeff493501e60f5787c` |
| `soccp_dcd` | 20 480 | 1 | `631ff451cbde63886cf112b231ece06bd927cd4a2ccea36f6f5e2948ef6553f1` |
| `soccp_debug` | 73 728 | 1 | `f684e922d0253935ed7b236c7326fafc33c7b83b17e911a04646baa280b857a0` |
| `spuservice` | 94 208 | 1 | `0302a673fd96d5bafc1b7abbab3878638ceb67865768aa95f542b70ba3f47bdd` |
| `system` | 751 710 208 | 359 | `6fdb6f200a37e28d02cc3d557ddf36c95461f30a66602b925f44ab128e0bea34` |
| `system_dlkm` | 17 215 488 | 9 | `3bdfd1452389f667b84ca743a718cdb1ea040419134b314ec6aa7700497ee732` |
| `system_ext` | 731 672 576 | 349 | `05923f69adf4ae46e6f8e7566a0c320d1d917f6424b97db736b6040928543419` |
| `tme_config` | 45 056 | 1 | `0f1517b02acf0bc0b850ff53c48a25ff17c8d892fad0e07115e55abb1ca5a126` |
| `tme_fw` | 208 896 | 1 | `d820202802d1fd9136376b79009dcab475c94f51c12242574a2445bd6359bdb6` |
| `tme_seq_patch` | 8 192 | 1 | `35d85544a793890932c877a5da14c63a6a539223c9929e00055318fe03063b9b` |
| `tz` | 4 231 168 | 3 | `28f40c661f8d8ff49b9558947410a27e224d28f81a625f3d0b71aea5dd00dc47` |
| `tz_ac_config` | 65 536 | 1 | `c22d4d8b24f98a7f7b1bc3e786082168d7a10e10186721b5e658fd453697ec26` |
| `tz_qti_config` | 139 264 | 1 | `7186ba6d03eef2665f794fd036627ad10aba3f375dd662869d16e7d6a1ff368b` |
| `uefi` | 2 793 472 | 2 | `dd78a4b46fe0d696f898b994ca519e813f6a5f8ffc452d3056c5dde83cf77f33` |
| `uefisecapp` | 204 800 | 1 | `c6cb24275fc259b3f581cdc7d35ff613eca96aa2417bacc8918e023fefffa72e` |
| `vbmeta` | 12 288 | 1 | `63bc6252fb05a068906e79c4a28a80f65504b466cb725a2afa153deec55277a9` |
| `vbmeta_system` | 4 096 | 1 | `a3fb8b20ef6f19e8464b97998da77888769cdecd87fc6a12085ff52b2deea4c8` |
| `vendor` | 538 628 096 | 257 | `d5f57b07946f5804c100e57f6c0c5911dbbb103ba59952e552103ddd70463411` |
| `vendor_boot` | 100 663 296 | 48 | `f1285da358e8cfa49f515b2a6247acaab033a25e6b4c384af3e88a375e464c78` |
| `vendor_dlkm` | 59 670 528 | 29 | `e5d1e35750ae227d2bdf8ff3633b0bca0d5e8b45f044ce5c696cde6a8713fdb4` |
| `vm-bootsys` | 41 943 040 | 20 | `b1bb313f78776a2e79fa33842bc24696244558bb06c9cdfef2fa2429f95ac04e` |
| `xbl` | 1 187 840 | 1 | `ca42479f49a4e8aab8c7e77ef7db24882c5fc499af322d5832907d18db962477` |
| `xbl_ac_config` | 45 056 | 1 | `97d9b45a30d17ce99b89840be9bfe96c7e2ee5e6f79a32e6ff0b2401929d8b6b` |
| `xbl_config` | 397 312 | 1 | `ccdd964aa6f42ffc75acaf5981baec4b49b61a92e308860bdc22c407352856c3` |
| `xbl_ramdump` | 901 120 | 1 | `3588ac13a4ee0171a4962756513cc2dceb9042557039ba690cdd2ca2ace97e0b` |
| `mi_product` | 348 160 | 1 | `cded19641cd2be30c55f4a060ce5c2bd5f394fb0a1c427c8b8112861b2802b0a` |
| `mi_ext` | 1 219 289 088 | 582 | `38c1e29f5f6746de9424274757bba0ee69e1dd066e45fb75eb5cf9b7ccced273` |

### Dynamic partitions and inspection

All inspected dynamic partitions are EROFS with `feature_incompat = 0x1`
(`LZ4_0PADDING`) and `feature_compat = 0x7` (`sb_csum mtime xattr_filter`):

| Image | Bytes | Expanded tree | Content |
|---|---:|---:|---|
| `system` * | 751 710 208 | 1.1 GiB | AOSP platform: `system/framework`, `system/bin`, `system/priv-app` (TeleService, SettingsProvider, Shell, Telecom…), `system/app` (GoogleExtShared, WallpaperBackup…), `system/apex` (AOSP and Google compressed APEX); `etc/selinux`, `etc/vintf` |
| `system_ext` * | 731 672 576 | 1.2 GiB | Settings (`priv-app/Settings/Settings.apk`), `priv-app/MiuiSystemUI`, `MiuiWifiDialog`, `HyperPhone`, `HyperComm`, `QtiTelephony`, `CarrierConfig`, `SetupWizard`, QTI services (`ims`, `qcrilmsgtunnel`, `qti`, …); `apex/com.android.vndk.v34.apex`, `apex/com.android.compos.apex` |
| `product` * | 3 939 082 240 | 5.3 GiB | HyperOS and Google apps: `app` 2 374 MiB, `priv-app` 1 838 MiB, `data-app` 355 MiB, `media` 228 MiB, `apex` 148 MiB; includes `MIUIGalleryGlobal`, `MIUIMusicGlobal`, `MIUISecurityCenterGlobal`, `MIUICloudServiceGlobal`, `MiuiHome`, `MiuiCamera`, `MIServiceGlobal`, `MISettings`, `MIUIThemeManagerGlobal`, `Updater`, `Phonesky`, `GmsCore`, `Chrome64`, `Maps`, `YouTube`, `Gmail2`, `VelvetCtS`, `WebViewGoogle64`; product `framework` holds Qualcomm telephony jars (`qti-telephony-*`, `uim*`, `com.qti.snapdragon.sdk.display.jar`) |
| `mi_ext` * | 1 219 289 088 | 1.6 GiB | Overlay partition for HyperOS apps: `product/app` (`Calendar`, `GameCenterGlobal`, `GoogleContacts`, `GoogleOne`, `MiAONServiceW`, `Joyose`, `XiaomiInCallUI`, `messaging`), `product/priv-app` (`Dialer`, `Contacts`, `InCallUI`, `MIUIYellowPageGlobal`, `MiuiMmsGlobal`, `MIBrowserGlobal`, `MIUIContactsTGlobal`), `system_ext/app` (`MtkCalendar`), `system_ext/priv-app` (`MtkContacts`) |
| `mi_product` * | 348 160 | tiny | only `etc/build.prop` (1 inode block) |
| `odm` (Xiaomi) * | 3 541 372 928 | 4.5 GiB | Qualcomm pudding blobs: `lib64` 2 487 MiB, `etc` 1 780 MiB (audio calibration, models, configs), `firmware_qtvm` 144 MiB, `firmware` 94 MiB, `mitee` 22 MiB, `bin` 19 MiB, `app` 15 MiB (`GFDelmarSetting`, `QfsFactoryTest`). Not usable on Exynos 990 |
| `vendor` (Xiaomi) | 538 628 096 | — | Qualcomm HAL/firmware for `pudding`; not used on the S20 (Samsung factory `vendor` is kept) |
| `boot` * | 100 663 296 | — | `ANDROID!` boot image of the Xiaomi 17 (header v4 family, with `init_boot` separate) |
| `init_boot` * | 8 388 608 | — | generic ramdisk image of the Xiaomi 17 |
| `vendor_boot` * | 100 663 296 | — | `VNDRBOOT` vendor boot image (Qualcomm) |
| `dtbo` * | 23 068 672 | — | device tree overlays for `pudding` (magic `d7b7ab1e`) |
| `system_dlkm` * | 17 215 488 | — | system kernel modules (Qualcomm) |
| `vendor_dlkm` * | 59 670 528 | — | vendor kernel modules (Qualcomm) |

## 3. What fits in the S20 `super`

The S20 `super` partition is 9 437 184 000 bytes; the logical group maximum is
9 432 989 696 bytes; the built `super.img` is cut at 9 382 658 048 bytes
(52 MiB margin). `tools/super/make-super.sh` rounds every partition up to
1 MiB.

Partition sizes from the Xiaomi source and from the S20 factory base:

| Partition | Bytes | Rounded to 1 MiB | Origin |
|---|---:|---:|---|
| `system` | 751 710 208 | 717 MiB | Xiaomi |
| `system_ext` | 731 672 576 | 698 MiB | Xiaomi |
| `product` | 3 939 082 240 | 3 757 MiB | Xiaomi |
| `mi_ext` | 1 219 289 088 | 1 163 MiB | Xiaomi (optional: overlay apps) |
| `vendor` | 1 072 431 104 | 1 023 MiB | Samsung factory (base `base-v1.0.0`) |
| `odm` | 540 672 | 1 MiB | Samsung factory (base `base-v1.0.0`) |
| `odm` (Xiaomi, not used) | 3 541 372 928 | 3 378 MiB | Xiaomi / Qualcomm |
| `vendor` (Xiaomi, not used) | 538 628 096 | 514 MiB | Xiaomi / Qualcomm |

Budget against the 9 382 658 048-byte image limit:

| Set | Sum of rounded partitions | Free |
|---|---:|---:|
| `system` + `system_ext` + `product` + Samsung `vendor` + Samsung `odm` | 6 496 976 896 bytes (6 196 MiB) | 2 885 681 152 bytes (2 752 MiB) |
| same + `mi_ext` | 7 716 470 784 bytes (7 359 MiB) | 1 666 187 264 bytes (1 589 MiB) |
| same + `mi_ext` + Xiaomi `odm` | 11 258 560 512 bytes (10 737 MiB) | **−1 875 902 464 bytes (does not fit)** |

Consequences:

- The HyperOS `system`, `system_ext` and `product` replace the vivo ones and
  fit with the Samsung factory `vendor` and `odm`, without trimming, if the
  stock EROFS image sizes stay close after rebuilding for 4.19.
- Keeping `mi_ext` still fits (about 1.55 GiB free), but it needs a sixth
  logical partition in `super.img` and a `/mi_ext` mount entry in the boot
  ramdisk fstab.
- The Xiaomi `odm` (3.30 GiB, Qualcomm pudding) cannot be added: the budget
  would be over by about 1.75 GiB, and its contents target Qualcomm hardware.
  The Samsung factory `odm` is only 528 KiB; HyperOS components that expect
  Xiaomi `odm` configs/libraries will need to be checked, trimmed or patched.

## 4. EROFS format of the source versus the S20 4.19 kernel

Measured with the EROFS guard of `originos7-s20`
(`tools/erofs-compat/erofs_check_419.py`) on the stock HyperOS `system.img`,
with the S20 kernel options (`CONFIG_EROFS_FS=y`, `_XATTR=y`, `_SECURITY=y`,
`_ZIP=y`, `CONFIG_LZ4_DECOMPRESS=y`):

```
image          : system.img (751710208 bytes, 180065 blocks)
superblock     : magic 0xe0f5e1e2 blkszbits 12 feature_compat 0x7 feature_incompat 0x1
inodes walked  : 3661  (layouts {2: 1643, 3: 2009, 0: 9})
FAIL: feature_incompat = 0x1 (LZ4_0PADDING): 4.19 has no feature_incompat field (reserved2[]) and ignores it; the image is in the >= 5.4 layout
FAIL: 2009 inode(s) use data layout 3 (compacted indexes) ... the 4.19 driver only knows 0/1/2 and returns -EIO 'unknown data mapping mode' (drivers/staging/erofs/inode.c)
RESULT: FAIL - this image will not boot on a 4.19 kernel
```

The same `feature_incompat = 0x1` was read on `system_ext`, `product`,
`mi_ext`, `odm`, `vendor`, `system_dlkm` and `vendor_dlkm`. Every HyperOS
image therefore needs a rebuild with `mkfs.erofs -zlz4hc -E legacy-compress`
(and the `LZ4_0PADDING` bit cleared) before the S20 kernel can mount it. This
is the same measured obstacle as the vivo images in `originos7-s20`.

## 5. SELinux and VNDK files observed in the source

| File / folder | Present in HyperOS 4 source | Needed by S20 vendor (level 30) |
|---|---|---|
| `system/etc/selinux/mapping/30.0.cil` | **absent** | required by `init` (compiles vendor policy 30.0) |
| `system/etc/selinux/mapping/` | `202404`, `202504`, `202604`, `31.0`, `32.0`, `33.0`, `34.0` (+ `.compat.cil`) | — |
| `product/etc/selinux/mapping/` | `31.0`, `32.0`, `33.0`, `34.0`, `202404`, `202504`, `202604` | — |
| `system/etc/vintf/compatibility_matrix.4.xml` | absent (has `7.xml`, `8.xml`, `202404`, `202504`, `202604`, `device.xml`) | not required to mount |
| `system/apex/com.android.vndk.v30.apex` | **absent** | vendor declares `<vendor-ndk><version>30</version></vendor-ndk>` |
| `system_ext/apex/com.android.vndk.v34.apex` | present (25 006 080 bytes) | matches platform, not the S20 vendor |
| `system_ext/apex/com.android.compos.apex` | present (4 952 064 bytes) | — |

## 6. Tools used for the measurements

| Tool | Version / source | Use |
|---|---|---|
| `payload-dumper-go` | 2.1.0, `github.com/ssut/payload-dumper-go` (Apache-2.0) | partition list and extraction |
| `tools/ota/extract-ota.py` | this repository, adapted from `originos7-s20` | payload list and independent rebuild check (`mi_product`) |
| `dump.erofs`, `fsck.erofs` | erofs-utils 1.7.1 (Ubuntu 24.04 package, GPL-2.0) | superblock features, directory listing, tree extraction |
| `lpmake`, `lpunpack` | `Rprop/aosp15_partition_tools` (AOSP android-15.0.0_r25, Apache-2.0) | `make-super.sh` test and super table tests |
| `tools/erofs-compat/erofs_check_419.py` | `originos7-s20` | EROFS 4.19 compatibility verdict |
