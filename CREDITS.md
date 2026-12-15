# Credits

| Contribution | Source |
|---|---|
| Device facts of the Galaxy S20 `x1s`, proven tooling (payload reader, `super` builder, liblp reader, TWRP installer scripts, zip audit), factory vendor/odm release `base-v1.0.0`, kernel reference | [`camzzz67/originos7-s20`](https://github.com/camzzz67/originos7-s20), read at commit `70d0f0550b611b9d7389474c8889d0d423f4c6e6` (15 December 2026) |
| HyperOS 4 source OTA (Xiaomi 17 Global, `OS4.0.1.0.XPCMIXM`) | Xiaomi official update servers, `cdnorg.d.miui.com`; not redistributed here |
| Factory Samsung `vendor`, `odm`, `dtbo` of the `x1s` | ArtisanROM Aether 4.0.2 pack, via the `base-v1.0.0` release of `originos7-s20`; not redistributed here |
| ArtisanKRNL kernel tree reference (Linux 4.19.325, non-GKI) | [Android-Artisan/android_kernel_samsung_exynos990](https://github.com/Android-Artisan/android_kernel_samsung_exynos990), branch `bpf111` |
| Exynos 990 kernel and TWRP device-tree upstream work | [ExtremeXT](https://github.com/ExtremeXT) — `ExtremeXT/android_kernel_samsung_exynos990` and `ExtremeXT/android_device_samsung_exynos990` |
| Stock-firmware / GSI build tooling | [MysticGSI/mysticgsi](https://github.com/MysticGSI/mysticgsi) (Apache-2.0) |
| `payload-dumper-go` | [ssut/payload-dumper-go](https://github.com/ssut/payload-dumper-go) 2.1.0 |
| `lpmake`, `lpunpack` | [Rprop/aosp15_partition_tools](https://github.com/Rprop/aosp15_partition_tools) (AOSP android-15.0.0_r25) |
| `mkfs.erofs`, `fsck.erofs`, `dump.erofs` | erofs-utils 1.7.1 |
| Earlier HyperOS port notes for the S20 Exynos series | [Android-Artisan/HyperOS-S20x](https://github.com/Android-Artisan/HyperOS-S20x) (context only; no file reused) |
| HyperOS 4 on Exynos 990 base work (LineageOS 24.0 vendor and kernel, kernel patches, SELinux 30.0, VNDK 30, graphics, camera, audio) | [At30c/HyOS990](https://github.com/At30c/HyOS990) and `At30c/HyOS990-kernel`, GPL-3.0-or-later (kernel patches GPL-2.0); credit `At30c`; see [`docs/BASE-DECISION.md`](docs/BASE-DECISION.md) |

Author of this port: Matt (camzzz), TikTok `@flobrg59`.
