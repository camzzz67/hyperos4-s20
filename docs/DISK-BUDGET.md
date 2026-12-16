# Disk budget

Date: 15 December 2026. Workspace:
`/workspace/chats/4dd79cb5837b734a83cebad6`.

Target: keep at least **20 GB free** on the shared workspace, and never keep
more than **10 GB of intermediates per chat**. This page records what was
removed, what remains, and how to rebuild the removed inputs.

No image was rebuilt, no phone was used, nothing was flashed and nothing was
published for this cleanup. (The 16 December 2026 zip rebuild used the same
images and is recorded in `docs/RELEASE-HYPEROS4.md`.)

## 1. Result

| Measure | Before cleanup | After cleanup |
|---|---:|---:|
| `df -BG .` total / used / available | 99G / 35G / **65G** | 99G / 19G / **81G** |
| `du -xhd1 .` | 34G | 18G |
| `du -xhd1 work` | 34G | 18G |

The removed files total **19 771 262 475 bytes (18.41 GiB)**. `df` reports
16 GB more free because it rounds to whole GiB and the workspace is shared
with other chats that may write at the same time. The 20 GB target is met:
**81 GB free**.

## 2. Removed files and provenance

All paths below were inside this chat's workspace. No other chat's folder,
no Git repository and no `docs/` file was removed.

| Path | Bytes | Provenance | Why it is safe to remove |
|---|---:|---|---|
| `work/out/super.img` | 9 382 658 048 | Assembled from the six final images in `work/out/` | Exact duplicate of `super.img` in `work/HyperOS4-S20.zip`: the zip entry and `images.sha256` both give SHA-256 `2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e` and size 9 382 658 048. Rebuild with `tools/super/make-super.sh`. |
| `work/tmp/product_tree` | 5 604 741 870 | Extracted from the final `work/out/product.img` | Rebuild with `fsck.erofs --extract`; the final image is kept. |
| `work/tmp/miext_tree` | 1 648 822 618 | Extracted from the final `work/out/mi_ext.img` | Same; final image kept. |
| `work/tmp/sysext_tree` | 1 239 451 225 | Extracted from the final `work/out/system_ext.img` | Same; final image kept. |
| `work/tmp/system_tree` | 1 111 999 424 | Extracted from the final `work/out/system.img` | Same; final image kept. |
| `work/los/vendor_tree` | 468 271 018 | Extracted from the LineageOS 24.0 `x1s` `vendor.img` | Re-download the LineageOS ZIP and extract the vendor again; URL and hashes below. |
| `work/los/vendor.img` | 253 452 288 | Raw LineageOS 24.0 `x1s` vendor image, SHA-256 `6c2103a13647cba3166ba19744908745ea0db5bb876f116261b48d653195246a` | Already converted to the final `work/out/vendor.img`; the raw image can be re-downloaded or rebuilt from the LineageOS ZIP. |
| `work/los/boot.img` | 61 865 984 | Raw LineageOS 24.0 `x1s` boot image, SHA-256 `8045bc8bd48a51164222496d44275f012d858b50b5d696d254a01fbd278282bf` | The final `work/out/boot-hyos990-x1s.img` is kept; the raw boot can be re-downloaded from the URL below. |

No Xiaomi OTA zip, `payload.bin`, ColorOS 16 archive or LineageOS/HyOS990
archive remained in this workspace at the start of this cleanup. Earlier
pieces had already deleted them after recording their URLs and hashes in
`docs/SOURCES.md`, `reports/source-extract.md` and
`reports/lineage-hyos990-inputs.md`.

## 3. Large files kept and why

| Path | Size | Reason to keep |
|---|---:|---|
| `work/HyperOS4-S20.zip` | 9 437 111 920 bytes | Final zip; contains `super.img`, `boot.img`, `dtbo.img`, `images.sha256` and the installer. |
| `work/out/product.img` | 3 873 394 688 bytes | Final 4.19-compatible EROFS image; input to `super.img`. |
| `work/out/mi_ext.img` | 1 202 286 592 bytes | Final EROFS image; input to `super.img`. |
| `work/out/system.img` | 744 517 632 bytes | Final EROFS image; input to `super.img`. |
| `work/out/system_ext.img` | 719 745 024 bytes | Final EROFS image; input to `super.img`. |
| `work/out/vendor.img` | 249 774 080 bytes | Final rebuilt vendor image; input to `super.img`. |
| `work/src/kernel-x1s` | about 1.3 GB | Patched LineageOS kernel source needed for the BPF fix and a later kernel rebuild. Not an intermediate. |
| `.dl` | 582 MB | Local build tools (`lpmake`, `lpdumps`, SDK, JRE, Python packages); needed to rebuild `super.img` and the zip. |
| `work/tmp` | 593 MB | Settings APK evidence (`settings_apk`, 138 MB), dex dumps and small helper scripts used by the reports. Under the 10 GB intermediate limit. |
| `work/los` | 8.4 MB | Final `dtbo.img` (8 388 608 bytes) and `build-manifest.xml`; both are inputs to the final zip. |
| `work/src/HyOS990` | 11 MB | HyOS990 reference source used by the vendor and kernel work. |
| `.ref-originos7` | 6.8 MB | Reference Git clone; kept as a repository, not as a build intermediate. |
| `work/out/boot-hyos990-x1s.img` | 46 051 328 bytes | Final boot image in the zip. |
| `work/out/Image` | 43 507 728 bytes | Final kernel image used to build the boot image. |
| `work/out/odm.img` | 8 192 bytes | Final small ODM image; input to `super.img`. |

The final zip is the retained copy of `super.img`; the standalone
`work/out/super.img` is not needed.

## 4. Reconstructible inputs: URLs and hashes

| Input | URL | Size (bytes) | SHA-256 |
|---|---|---:|---|
| Xiaomi 17 Global HyperOS 4 OTA, `OS4.0.1.0.XPCMIXM` | <https://cdnorg.d.miui.com/OS4.0.1.0.XPCMIXM/pudding_global-ota_full-OS4.0.1.0.XPCMIXM-user-17.0-e181e77a99.zip> | 8 525 148 629 | `4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866` |
| `payload.bin` inside that OTA | entry of the zip above | 8 525 139 704 | `68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f` |
| vivo OriginOS 7 OTA (reference only; not stored here) | <https://sysupdxdl.vivo.com.cn/upgrade/oem/files/20260919214152e4ba49adf9db36886a6d44311a581940.zip> | 13 180 678 179 | not recorded for the zip; `payload.bin` is 12 971 539 606 bytes, SHA-256 `f45eab6e4d5cde6cc899faa0f1febcc0b3d7e06c1296d0c36cdd8dc87c223ca1` (`.ref-originos7/THIRD-PARTY.md`) |
| LineageOS 24.0 `x1s` signed ZIP, 20261211 | <https://mirrorbits.lineageos.org/full/x1s/20261211/lineage-24.0-20261211-nightly-x1s-signed.zip> | 1 222 111 228 | `e2ad35f2f789182b351649c0c3b017ef1c65eb2a5d485fd66f16749b02465480` |
| LineageOS `x1s` `boot.img` | <https://mirrorbits.lineageos.org/full/x1s/20261211/boot.img> | 61 865 984 | `8045bc8bd48a51164222496d44275f012d858b50b5d696d254a01fbd278282bf` |
| LineageOS `x1s` `dtbo.img` | <https://mirrorbits.lineageos.org/full/x1s/20261211/dtbo.img> | 8 388 608 | `a3c084c0d544939c6df306ea33d484498dcdc480bce5539df9b05192bfb6a2bf` |
| LineageOS `x1s` `vendor.img` (derived from the ZIP) | `vendor.new.dat.br` + `vendor.transfer.list` in the ZIP above | 253 452 288 | `6c2103a13647cba3166ba19744908745ea0db5bb876f116261b48d653195246a` |
| HyOS990 source archive | <https://codeload.github.com/At30c/HyOS990/tar.gz/ff2d7bb687b948f8404b62bcdb786b9bf3176b21> | 2 068 420 | `1a847cc6eaceeb774a60016d6f4df2541e4e40137276bf7ba74cedb59470018b` |
| HyOS990 kernel archive | <https://codeload.github.com/At30c/HyOS990-kernel/tar.gz/f3dcfeec57aa66ad35cd3c661cd87fa2c8f1cef2> | 210 043 511 | `ba4cb327756dfbb695b335195144114b1c285e2fbabcc27fb3e7a603c5fe1d07` |
| LineageOS kernel source | <https://codeload.github.com/LineageOS/android_kernel_samsung_universal9830/tar.gz/1a781d0331ae4bf4dea6d99be05af1df8c333310> | 209 837 528 | `90b74273d5244243d357793644ca2de72eddfd6de9362dc08a2d2645d88117fa` |
| Android Clang `r450784d` | <https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-13.0.0_r13/clang-r450784d.tar.gz> | 561 417 694 | `bbcb27b25284ed440904f0325453ed809ea41662df7b93ebcdcd2868c70fac2d` |

No ColorOS 16 archive is present in this workspace, and no ColorOS 16 URL or
hash is recorded here. Do not invent one; if another chat downloaded it, that
file is outside this folder and was not touched.

The vivo OTA is not stored in this workspace. Its URL and payload hash are
recorded above from the `originos7-s20` reference clone so that the OriginOS
chat can re-download it if needed.

## 5. Rebuild commands

Check space first; stop if less than 20 GB is free:

```
df -BG .
```

### 5.1 HyperOS stock images

```
tools/ota/fetch-ota.sh --out work/ota
python3 tools/ota/extract-ota.py --payload work/ota/payload.bin --partition product --out work/stock/product.img
```

Repeat `extract-ota.py` for `system`, `system_ext`, `mi_ext` and `product`.
Then follow `docs/IMAGES-REBUILD.md` for the EROFS rebuild.

### 5.2 Extracted trees

```
export LD_LIBRARY_PATH=$PWD/work/sysroot/usr/lib/x86_64-linux-gnu:$PWD/work/sysroot/lib/x86_64-linux-gnu
work/sysroot/usr/bin/fsck.erofs -d2 --extract=work/tmp/product_tree work/out/product.img
```

Use the same command with `system_tree`, `system_ext_tree` or `mi_ext_tree`
and the matching final image. Delete the tree after use.

### 5.3 LineageOS vendor and boot

Download the LineageOS ZIP and `boot.img` from the URLs in section 4. Extract
`vendor.new.dat.br` and `vendor.transfer.list`, convert them with
`sdat2img.py` and brotli to `work/los/vendor.img`, then:

```
rm -rf work/los/vendor_tree
work/sysroot/usr/bin/fsck.erofs --extract=work/los/vendor_tree work/los/vendor.img
```

The final `work/out/vendor.img` and `work/out/boot-hyos990-x1s.img` are kept,
so this is only needed for a new vendor or boot rebuild.

### 5.4 `super.img`

The final images in `work/out/` are enough:

```
rm -f work/out/super.img work/tmp/super-report.md
rm -rf work/tmp/superwork && mkdir -p work/tmp/superwork
OUT=$PWD/work/out WORK=$PWD/work/tmp/superwork REPORT=$PWD/work/tmp/super-report.md \
LPM=$PWD/.dl/bin/lpmake LPD=$PWD/.dl/bin/lpdumps \
PARTS='system system_ext product mi_ext vendor odm' bash tools/super/make-super.sh
```

The full `lpmake` table and verification commands are in
`docs/SUPER-ASSEMBLY.md`. The retained copy in `work/HyperOS4-S20.zip` has
SHA-256 `2c7e72af5a5272cebc3c85b3b38c15caf86fbb947d694a79c6c5b44e057eca1e`.

## 6. Hard limit

- **Never keep more than 10 GB of intermediates per chat.**
- Intermediates are: extracted trees, raw base images, duplicate `super.img`,
  temporary tars, verification trees, downloaded ROM archives and build
  directories.
- Final images, the final zip, Git repositories, `docs/` and the kernel source
  needed for a fix are not intermediates, but they still count against the
  20 GB free target.
- Before a build, require `df -BG .` to show at least 20 GB free. After the
  build, delete every tree, tar and verification directory. If the
  intermediates exceed 10 GB, stop and clean before continuing.
