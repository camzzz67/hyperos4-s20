# Device: Galaxy S20 (x1s, SM-G981B)

Facts reused from `camzzz67/originos7-s20` (reference read on 15 December 2026,
commit `70d0f0550b611b9d7389474c8889d0d423f4c6e6`). They describe the same phone:
SM-G981B, device `x1s`, Exynos 990, bootloader `G981BXXSNHYB1` (Android 13),
CSC `BOG`, `RP SWREV: B:23 K:23 S:23`, TWRP ArtisanROM 3.7.1_12 installed.

## Physical partitions

| Partition | Bytes | MiB | Source |
|---|---:|---:|---|
| `boot` | 61 865 984 | 59 | `blockdev --getsize64 /dev/block/by-name/boot` on the phone; `BOARD_BOOTIMAGE_PARTITION_SIZE` in the LineageOS tree of `x1s` |
| `dtbo` | 8 388 608 | 8 | LineageOS `BOARD_DTBOIMG_PARTITION_SIZE` |
| `recovery` | 69 009 408 | 66 | LineageOS `BOARD_RECOVERYIMAGE_PARTITION_SIZE` |
| `super` | 9 437 184 000 | 9 000 | measured on the phone; LineageOS `BOARD_SUPER_PARTITION_SIZE`; ExtremeROM `TARGET_SUPER_PARTITION_SIZE` |
| logical group maximum | 9 432 989 696 | 8 996 | LineageOS `BOARD_SAMSUNG_DYNAMIC_PARTITIONS_SIZE`; 4 MiB under `super` |
| `super.img` written by the port | 9 382 658 048 | 8 948 | `super` minus a 52 MiB margin, cut after the last extent |

A larger `boot.img` is not written at all: a 67 108 864-byte image stops at
`59+0 records out` with `No space left on device`. The kernel image pinned by
`originos7-s20` is 44 994 560 bytes (`3521f615624f182a12c5104c6711f33352ea6ee9857286aca359e75dd9013652`),
16 871 424 bytes under the partition.

## Factory vendor and odm (Android 11)

The hardware layer of the S20 comes from the `base-v1.0.0` release of
`camzzz67/originos7-s20`:
<https://github.com/camzzz67/originos7-s20/releases/download/base-v1.0.0/OriginOS7-base-x1s.zip>
(HTTP 200, 938 658 370 bytes, checked 15 December 2026).

| Entry | Bytes | SHA256 |
|---|---:|---|
| `vendor.img` | 1 072 431 104 | `1c08aef3b437d3b0356b958285d6960f85aa331015ad7a425d754dea48c321a2` |
| `odm.img` | 540 672 | `3036ebe2d5265e24296e4b05bdcd043ae3372d85490efe3be1755d3263c8fdad` |
| `dtbo.img` | 8 388 608 | `fe86294dc505eacafa5d5a8d372f7c68853c965ab91a48896e7da2b4f3ac4699` |

Base zip SHA256: `6e8dd54c7eb9ad2e8906f0b5829e42f892f9a88b6303f0485e917f305b249f22`.
The images are not redistributed in this repository.

## Vendor interface (Android 11)

| Item | Value |
|---|---|
| Vendor build | `G981BXXSNHYB1`, SDK 30, Android 11, security patch 2025-03-01 |
| Vendor VINTF | `manifest.xml` target-level 4, 48 HAL (84 with fragments), `<sepolicy><version>30.0</version>` |
| Vendor matrix | `compatibility_matrix.xml`, 12 HAL all optional, `<vendor-ndk><version>30</version></vendor-ndk>`, `<system-sdk>29</system-sdk>` |
| Vendor SELinux | policy version `30.0` (`vendor/etc/selinux/plat_sepolicy_vers.txt`), no `precompiled_sepolicy` in vendor |
| ODM SELinux | `odm/etc/selinux/precompiled_sepolicy` (994 310 bytes) plus three `.sha256`; the platform hash does not match, so `init` refuses it and compiles |
| `odm/etc/build.prop` | SDK 30, release 11, `G981BXXSNHYB1` |

`init` of a recent Android system reads the vendor interface of the same
`vendor`. For the S20 that means a level-30 policy: the system must carry
`etc/selinux/mapping/30.0.cil` and the VNDK 30 APEX.

## Kernel

`originos7-s20` builds its own kernel from
`Android-Artisan/android_kernel_samsung_exynos990`, branch `bpf111`, Linux
4.19.325 non-GKI (ArtisanKRNL). Its configuration enables `CONFIG_EROFS_FS`,
`CONFIG_EROFS_FS_XATTR`, `CONFIG_EROFS_FS_SECURITY`, `CONFIG_EROFS_FS_ZIP` and
`CONFIG_LZ4_DECOMPRESS`. That 4.19 EROFS driver reads data layouts 0, 1 and 2
only; layout 3 (compacted indexes) returns `-EIO` ("unknown data mapping
mode"). The EROFS guard of `originos7-s20` applies the same rule.

## Legacy logical table (information only)

The `super.img` of the `rom-v1` release of `originos7-s20` carried five
logical partitions: `system` 7 258 865 664, `system_ext` 357 175 296,
`product` 391 098 368, `vendor` 1 072 431 104, `odm` 540 672 (sum
9 080 111 104 bytes). The port replaces that table with its own `super.img`
built by `tools/super/make-super.sh`; those five sizes do not limit the
HyperOS build.
