# Source OTA extraction report

Date: 15 December 2026.
Source: Xiaomi 17 Global (`pudding`), HyperOS 4 `OS4.0.1.0.XPCMIXM`.

## OTA zip

| Item | Value |
|---|---|
| URL | `https://cdnorg.d.miui.com/OS4.0.1.0.XPCMIXM/pudding_global-ota_full-OS4.0.1.0.XPCMIXM-user-17.0-e181e77a99.zip` |
| Size checked | 8 525 148 629 bytes (matches expected) |
| SHA256 checked | `4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866` (matches expected) |
| After check | OTA zip deleted after `payload.bin` was extracted and verified |

## payload.bin

| Item | Value |
|---|---|
| Size checked | 8 525 139 704 bytes (matches expected) |
| SHA256 checked | `68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f` (matches expected) |
| Header | `CrAU` v2, manifest 323 080 bytes, signature 267 bytes, data at 323 371 |
| After check | `payload.bin` and `work/ota/` deleted after the four partitions were extracted and verified |

## Extracted partitions

Method: `payload-dumper-go` 2.1.0, four partitions selected. Each image was
hashed again with `sha256sum` and compared with the partition hash in the
payload manifest (read with `tools/ota/extract-ota.py --list`).

| Partition | Size (bytes) | Manifest SHA256 | Computed SHA256 | Result |
|---|---:|---|---|---|
| `system` | 751 710 208 | `6fdb6f200a37e28d02cc3d557ddf36c95461f30a66602b925f44ab128e0bea34` | `6fdb6f200a37e28d02cc3d557ddf36c95461f30a66602b925f44ab128e0bea34` | match |
| `system_ext` | 731 672 576 | `05923f69adf4ae46e6f8e7566a0c320d1d917f6424b97db736b6040928543419` | `05923f69adf4ae46e6f8e7566a0c320d1d917f6424b97db736b6040928543419` | match |
| `product` | 3 939 082 240 | `feb25d053a0cfc2009660b21cf3a581aba236032518b7338d7c450a5dc82169a` | `feb25d053a0cfc2009660b21cf3a581aba236032518b7338d7c450a5dc82169a` | match |
| `mi_ext` | 1 219 289 088 | `38c1e29f5f6746de9424274757bba0ee69e1dd066e45fb75eb5cf9b7ccced273` | `38c1e29f5f6746de9424274757bba0ee69e1dd066e45fb75eb5cf9b7ccced273` | match |

Output files: `work/stock/system.img`, `work/stock/system_ext.img`,
`work/stock/product.img`, `work/stock/mi_ext.img`.

## Disk space

All heavy steps started with at least 20 GB free (`df -BG .`):

| Moment | Free before step |
|---|---:|
| Start (before OTA download) | 50 GB |
| Before `payload.bin` extraction | 46 GB |
| Before partition extraction | 42 GB |
| Final (after deleting OTA zip, `payload.bin` and work archives) | 44 GB |

Total size of the four images: 6 641 754 112 bytes (6.19 GiB).
No EROFS image was rebuilt, no `super.img` was assembled, no kernel was
compiled, and no LineageOS vendor or kernel was downloaded in this step.
