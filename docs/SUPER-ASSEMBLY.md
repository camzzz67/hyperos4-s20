# super.img assembly for Galaxy S20 (x1s)

Date: 15 December 2026. Target: Galaxy S20 5G (`x1s`, SM-G981B, Exynos 990).

Scope: assemble one raw `super.img` for the five rebuilt images in `work/out/`
(`system`, `system_ext`, `product`, `mi_ext`, `vendor`) plus the required
`odm` partition, using `lpmake` from Rprop/aosp15_partition_tools. No TWRP zip
was created, nothing was flashed, no phone was used, and the five input images
were kept untouched in `work/out/`.

## 1. Result

| Item | Value |
|---|---:|
| `work/out/super.img` size | 9 382 658 048 bytes (8 948 MiB) |
| `work/out/super.img` SHA-256 | `3272cdd3d684a5a78efd869dcf88ace23a386abcabd4c0d7f4602837564b0a22` |
| `super` partition on the phone | 9 437 184 000 bytes (9 000 MiB) |
| Remaining device margin | 54 525 952 bytes (52 MiB) |
| Logical group `main` maximum | 9 432 989 696 bytes (8 996 MiB) |
| Space used in group `main` | 6 787 432 448 bytes (6 473 MiB) |
| Free space left in group `main` | 2 645 557 248 bytes (2 523 MiB) |
| Last extent end | 6 788 481 024 bytes |
| Zero padding after last extent | 2 594 177 024 bytes (2 474 MiB) |
| Metadata format | liblp 10.0, header 128 bytes, tables 616 bytes, max 65 536 bytes, 2 slots |
| Alignment / logical block size | optimal alignment 1 048 576 bytes (1 MiB), logical block size 4096 bytes |

The image passes all checks: size below 9 437 184 000 bytes, `lpdumps` reads
the table, `tools/super/lp-read.py` reports `TABLE OK: 6 partition(s) at the
expected sizes`, and `lpunpack` extracts all six partitions with SHA-256 equal
to the input images (see section 5).

## 2. Logical partitions and why `odm` exists

The final table has six logical partitions in one group `main`:
`system`, `system_ext`, `product`, `mi_ext`, `vendor` and `odm`.

The five rebuilt HyperOS images supply `system`, `system_ext`, `product`,
`mi_ext` and `vendor`. `mi_ext` is the HyperOS overlay partition (about
1.15 GiB of app overlays) and must stay in the table. `odm` must also exist:

- The S20 dynamic table and the project installer expect it. The repository
  tools list six partitions: `assets/install-logical.sh` has
  `PARTITIONS="system system_ext product mi_ext vendor odm"`,
  `tools/super/make-super.sh` defaults to those six parts, and
  `tools/boot/rebuild-boot.py` declares six logical partitions with `/odm`
  in `LOGICAL_ROWS`.
- HyperOS keeps the ODM identification properties in a real `/odm` partition.
  The LineageOS 24.0 `x1s` vendor already carries those files in its `odm/`
  subtree: `/odm/etc/build.prop` with `ro.product.odm.*` and `ro.odm.*`
  properties, plus the `odm/etc/selinux` placeholder contexts. Without an
  `odm` logical partition, `/odm` cannot be mounted and those ODM properties
  and contexts are absent.
- The Xiaomi `odm` (3 541 372 928 bytes) is Qualcomm `pudding` content for
  another SoC and does not fit the Exynos 990 port; the old Samsung Android 11
  `odm` belongs to the abandoned factory-vendor path. Neither is used.

Because no `odm.img` existed in `work/out/`, a small EROFS `odm.img` was
built from the `/odm` subtree of the already verified vendor image
(`work/out/vendor.img`), without touching the vendor image or the five final
images. Its metadata and permissions were read from `/odm` in the vendor
image and the same EROFS legacy recipe was used:

| Item | Value |
|---|---:|
| `work/out/odm.img` size | 8 192 bytes |
| `work/out/odm.img` SHA-256 | `6b97896e6a9f6906317f05ec6a4ea0bc5ffd495da1006f9291a68db623bc3a9b` |
| UUID | `279f297e-5a3a-584a-9003-fae66731c0ec` |
| Entries | 13 (root, `etc`, `etc/selinux` and 10 files) |
| Format | EROFS legacy, layout 0/2, `feature_incompat = 0x0`, block size 4096 |
| Verification | `fsck.erofs` rc 0, extraction rc 0, metadata/content diffs 0, xattrs missing 0 |

```
work/sysroot/usr/bin/mkfs.erofs --tar=f -zlz4hc -E legacy-compress -T 1230768000 -U 279f297e-5a3a-584a-9003-fae66731c0ec --workers=4 work/out/odm.img work/tmp/odm.tar
```

The source tree for that tar was `work/los/vendor_tree/odm`; the metadata
tar used uid/gid/mode and `security.selinux` values from the `/odm` inodes in
`work/out/vendor.img` (root label `u:object_r:vendor_file:s0`, files under
`etc` with `vendor_configs_file` and the specific SELinux context labels).

## 3. Exact lpmake command

Before `lpmake`, each image was copied to a temporary file and extended with
zeros to its 1 MiB-aligned partition size. `lpmake` reads exactly the
partition size from each image, so the padded copies are required when an
image is not already 1 MiB aligned. All temporary copies were in
`work/tmp/superwork/super/` and were removed after the run. Their sizes were:

| Partition | Input image bytes | Aligned partition bytes | Rounded MiB |
|---|---:|---:|---:|
| `system` | 739 262 464 | 740 294 656 | 706 |
| `system_ext` | 719 810 560 | 720 371 712 | 687 |
| `product` | 3 873 394 688 | 3 873 439 744 | 3 694 |
| `mi_ext` | 1 202 462 720 | 1 202 716 672 | 1 147 |
| `vendor` | 249 479 168 | 249 561 088 | 238 |
| `odm` | 8 192 | 1 048 576 | 1 |
| **Total** | | **6 787 432 448** | **6 473** |

The exact `lpmake` invocation (one lpmake pass):

```
.dl/bin/lpmake --device super:9437184000 --metadata-size 65536 --super-name super --metadata-slots 2 --group main:9432989696 --partition system:readonly:740294656:main --image system=work/tmp/superwork/super/system.img --partition system_ext:readonly:720371712:main --image system_ext=work/tmp/superwork/super/system_ext.img --partition product:readonly:3873439744:main --image product=work/tmp/superwork/super/product.img --partition mi_ext:readonly:1202716672:main --image mi_ext=work/tmp/superwork/super/mi_ext.img --partition vendor:readonly:249561088:main --image vendor=work/tmp/superwork/super/vendor.img --partition odm:readonly:1048576:main --image odm=work/tmp/superwork/super/odm.img --output work/out/super.img
```

`lpmake` wrote a 9 437 184 000-byte raw image. The repository script then cut
it to the project `super.img` cut limit of 9 382 658 048 bytes (device size
less 52 MiB), removing only zero padding after the last extent; this was
checked (all 2 594 177 024 bytes after the last extent are zero). No second
`lpmake` pass was made. `lpmake` printed its usual six
`Invalid sparse file format at header magic` probe lines for the raw padded
inputs; it returned 0.

The wrapper command used, with the same arguments as above, was:

```
OUT=$PWD/work/out WORK=$PWD/work/tmp/superwork REPORT=$PWD/work/tmp/super-report.md LPM=$PWD/.dl/bin/lpmake LPD=$PWD/.dl/bin/lpdumps PARTS='system system_ext product mi_ext vendor odm' bash tools/super/make-super.sh
```

The script also checks the liblp geometry magic at offset 4096, checks that
the image is raw and not Android sparse, runs `lpdumps`, and checks the table
with `tools/super/lp-read.py`. In this build the script wrote its report to
`work/tmp/super-report.md`; that temporary report was deleted after
verification.

## 4. Table obtained (`lpdump`)

`lpdumps` from the same Rprop/aosp15_partition_tools source (the binary is
named `lpdumps`) reports:

```
Slot 0:
Metadata version: 10.0
Metadata size: 744 bytes
Metadata max size: 65536 bytes
Metadata slot count: 2
Header flags: none
```

Partition table summary:

| Partition | Partition bytes | Start sector | Extent sectors | End sector (exclusive) | Group | Attributes |
|---|---:|---:|---:|---:|---|---|
| `system` | 740 294 656 | 2048 | 1 445 888 | 1 447 936 | `main` | readonly |
| `system_ext` | 720 371 712 | 1 447 936 | 1 406 976 | 2 854 912 | `main` | readonly |
| `product` | 3 873 439 744 | 2 854 912 | 7 565 312 | 10 420 224 | `main` | readonly |
| `mi_ext` | 1 202 716 672 | 10 420 224 | 2 349 056 | 12 769 280 | `main` | readonly |
| `vendor` | 249 561 088 | 12 769 280 | 487 424 | 13 256 704 | `main` | readonly |
| `odm` | 1 048 576 | 13 256 704 | 2 048 | 13 258 752 | `main` | readonly |

Every partition has one linear extent on block device `super`.

Block device and group table:

```
Partition name: super
First sector: 2048
Size: 9437184000 bytes
Flags: none

Group default: maximum size 0 bytes, flags none
Group main: maximum size 9432989696 bytes, flags none
```

`lpdumps` reports 744 bytes of metadata, 616 bytes of tables, 65 536 bytes
maximum metadata size and two metadata slots. Alignment is 1 048 576 bytes,
logical block size is 4096 bytes, and the image starts its logical area at
sector 2048 (1 MiB offset).

## 5. Verification

1. **`lpdumps work/out/super.img`**: Slot 0 metadata 10.0, six partitions,
   all in group `main`, extents as in section 4, block device `super`
   9 437 184 000 bytes and alignment 1 048 576 bytes.
2. **`tools/super/lp-read.py work/out/super.img`** with the expected sizes
   returned exit 0 and `TABLE OK: 6 partition(s) at the expected sizes`.
   The expected sizes were the real image sizes rounded up to 1 MiB. The
   superblock values matched: super 9 437 184 000 bytes, group maximum
   9 432 989 696 bytes, alignment 1 048 576 bytes.
3. **`lpunpack work/out/super.img work/tmp/lpunpack`** extracted all six
   partitions. For each partition, the first bytes up to the input image size
   had the same SHA-256 as the input image, and the remaining bytes up to the
   aligned partition size were all zero:

| Image | Input size | Packed size | Input SHA-256 | Prefix SHA match | Padding zero |
|---|---:|---:|---|---|---|
| `system` | 739 262 464 | 740 294 656 | `a62757a16446f3849f41185ec0d3d874fc6d587215435d015393e6a25a509fcd` | yes | yes |
| `system_ext` | 719 810 560 | 720 371 712 | `6cd8b0a130c920c849b021cacce7cfe2bf0df0692ed459ff51e23ec45c50502f` | yes | yes |
| `product` | 3 873 394 688 | 3 873 439 744 | `196020acd0c86577334dbd7063866ddf489847d6ea989767cb3e083d558225dc` | yes | yes |
| `mi_ext` | 1 202 462 720 | 1 202 716 672 | `134087b175526bec3884c5de238aa0a51a4de79bca3e4ddcfd57b331402e95e5` | yes | yes |
| `vendor` | 249 479 168 | 249 561 088 | `d32c3bcdd2decf3a8f4dc1f24f18fb5ae13d9cb979a048fd0022a1d1939a78cd` | yes | yes |
| `odm` | 8 192 | 1 048 576 | `6b97896e6a9f6906317f05ec6a4ea0bc5ffd495da1006f9291a68db623bc3a9b` | yes | yes |

4. **Size and tail check**: `super.img` is 9 382 658 048 bytes, below the
   9 437 184 000-byte device size by 54 525 952 bytes (52 MiB). The last
   extent ends at byte 6 788 481 024; all bytes after it up to the end of the
   image are zero. The image is raw, not sparse.

The `work/tmp/lpunpack/` extraction directory was deleted after the check.
The five input images and `work/out/odm.img` remain in `work/out/` together
with `super.img`.

## 6. How to rebuild

1. Check free space with `df -BG .` (at least 20 GB free). The five input
   images must be in `work/out/` with the sizes and SHA-256 values recorded
   in `docs/IMAGES-REBUILD.md`. `work/out/odm.img` must be present with
   SHA-256 `6b97896e6a9f6906317f05ec6a4ea0bc5ffd495da1006f9291a68db623bc3a9b`;
   if it is missing, rebuild it from the `/odm` subtree of
   `work/out/vendor.img` with the metadata-preserving tar and the `mkfs.erofs`
   command in section 2, then check `fsck.erofs -d2 work/out/odm.img`, extract
   it and verify the 13 entries and SHA-256.
2. Make sure the tools exist: `.dl/bin/lpmake` and `.dl/bin/lpunpack` from
   Rprop/aosp15_partition_tools (AOSP android-15.0.0_r25), and
   `.dl/bin/lpdumps` from the same repository (the `lpdump` tool). The
   repository script `tools/super/make-super.sh` pads every image to 1 MiB in
   temporary copies, calls `lpmake` once, cuts the image to 9 382 658 048
   bytes, reads the table with `lpdumps` and checks it with `lp-read.py`.
3. Run from the workspace root, without touching `work/pack/` or creating a
   TWRP zip:

```
rm -f work/out/super.img work/tmp/super-report.md
rm -rf work/tmp/superwork && mkdir -p work/tmp/superwork
OUT=$PWD/work/out WORK=$PWD/work/tmp/superwork REPORT=$PWD/work/tmp/super-report.md LPM=$PWD/.dl/bin/lpmake LPD=$PWD/.dl/bin/lpdumps PARTS='system system_ext product mi_ext vendor odm' bash tools/super/make-super.sh
```

4. Verify the result with the commands below. `lpdumps` must show the six
   partitions and group `main`; `lp-read.py` must return `TABLE OK`; the
   `lpunpack` extraction must match the input SHA-256 values. Delete the
   extraction directory afterwards.

```
.dl/bin/lpdumps work/out/super.img
python3 tools/super/lp-read.py work/out/super.img system=740294656 system_ext=720371712 product=3873439744 mi_ext=1202716672 vendor=249561088 odm=1048576
rm -rf work/tmp/lpunpack && mkdir -p work/tmp/lpunpack
.dl/bin/lpunpack work/out/super.img work/tmp/lpunpack
sha256sum work/out/super.img
stat -c %s work/out/super.img
```

If `lpmake` fails, the image is larger than 9 437 184 000 bytes, `lpdumps`
cannot read the table, or `lpunpack` does not match, stop on this image and do
not replace the five input images; they were kept intact in this build.
