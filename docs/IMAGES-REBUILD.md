# HyperOS image rebuild for Galaxy S20 (x1s)

> **Historical stage record — initial EROFS rebuild.** The rebuilt hashes and
> sizes below are the stage-1 images before the settings/branding and
> `fixes/refusals` changes. The final images in the zip are listed in
> [`docs/FIXES.md`](FIXES.md) section 8 and [`docs/SUPER-ASSEMBLY.md`](SUPER-ASSEMBLY.md):
> `system.img` 744 517 632 (`b4e339…`), `system_ext.img` 719 745 024 (`b5c6a7…`),
> `product.img` 3 873 394 688 (`3a04ea…`), `mi_ext.img` 1 202 286 592 (`8f52…`),
> `vendor.img` 249 774 080 (`1a2a9a…`).

Date: 15 December 2026. Target: Galaxy S20 5G (`x1s`, SM-G981B, Exynos 990).

Scope: the four HyperOS 4 stock images extracted from the OTA
(`system.img`, `system_ext.img`, `mi_ext.img` and `product.img`). Each image
was read, rebuilt as a 4.19-compatible EROFS image with the same recipe used
for `vendor.img`, verified, and then its extracted tree and stock original
were deleted. The rebuilt images are in `work/out/` and `work/stock/` is now
empty. The vendor image was not touched (see `docs/VENDOR-BUILD.md`).

No `super.img` was assembled, no ZIP was created, nothing was flashed and no
phone was used. The images were processed one at a time in the order
`system`, `system_ext`, `mi_ext`, `product`. `df -BG .` showed 42 GB free
before each image (41 GB, 40 GB, 40 GB and 36 GB after the temporary
extraction of each image, all above the 20 GB minimum). The final free space
is 42 GB.

## 1. Summary

| Image | Original bytes | Rebuilt bytes | Delta bytes | Delta % | Entries before | Entries after |
|---|---:|---:|---:|---:|---:|---:|
| `system.img` | 751 710 208 | 739 262 464 | -12 447 744 | -1.66 | 3661 | 3661 |
| `system_ext.img` | 731 672 576 | 719 810 560 | -11 862 016 | -1.62 | 3174 | 3174 |
| `mi_ext.img` | 1 219 289 088 | 1 202 462 720 | -16 826 368 | -1.38 | 351 | 351 |
| `product.img` | 3 939 082 240 | 3 873 394 688 | -65 687 552 | -1.67 | 2212 | 2212 |
| **Total** | **6 641 754 112** | **6 534 930 432** | **-106 823 680** | **-1.61** | **9398** | **9398** |

Checksums and preserved UUIDs:

| Image | Original SHA-256 | Rebuilt SHA-256 | UUID (preserved) |
|---|---|---|---|
| `system.img` | `6fdb6f200a37e28d02cc3d557ddf36c95461f30a66602b925f44ab128e0bea34` | `a62757a16446f3849f41185ec0d3d874fc6d587215435d015393e6a25a509fcd` | `c11a7c13-3e67-540b-b464-d10f5256acbe` |
| `system_ext.img` | `05923f69adf4ae46e6f8e7566a0c320d1d917f6424b97db736b6040928543419` | `6cd8b0a130c920c849b021cacce7cfe2bf0df0692ed459ff51e23ec45c50502f` | `7ed19b50-4d8e-5572-a783-6ca35f56fa4f` |
| `mi_ext.img` | `38c1e29f5f6746de9424274757bba0ee69e1dd066e45fb75eb5cf9b7ccced273` | `134087b175526bec3884c5de238aa0a51a4de79bca3e4ddcfd57b331402e95e5` | `9e3d169a-6b13-5ec3-b3f6-4be8afde2f3c` |
| `product.img` | `feb25d053a0cfc2009660b21cf3a581aba236032518b7338d7c450a5dc82169a` | `196020acd0c86577334dbd7063866ddf489847d6ea989767cb3e083d558225dc` | `e095760e-2968-533c-9aac-0c0338e504fe` |

All four rebuilt images have:

- EROFS magic `0xE0F5E1E2`, 4096-byte blocks, `feature_compat = 0x7`
  (`sb_csum mtime xattr_filter`), `feature_incompat = 0x0`;
- UUID and build time `1230768000` (1 January 2009) from the original;
- compressed inodes only in layout 1 (`FLAT_COMPRESSION_LEGACY`), no layout
  3 compact-index inodes, so the 4.19 EROFS driver can read them;
- 0 `fsck.erofs -d2` errors (exit status 0) and exit status 0 for
  `fsck.erofs --extract`;
- the same entry count as the original, with 0 metadata differences (type,
  mode, uid, gid, xattrs) and 0 content differences (file SHA-256 and symlink
  targets);
- every entry has its original `security.selinux` xattr (0 missing).

## 2. What the stock images contained

All four stock images used the newer EROFS format: `feature_compat = 0x7`,
`feature_incompat = 0x1` (`LZ4_0PADDING`), 128-byte superblock and
compressed files using layout 3 (compact indexes) with 4 KiB LZ4 compressed
clusters. The exact LZ4 compression level is not stored in the superblock.
The 4.19 driver ignores `feature_incompat` and only knows layouts 0, 1 and 2,
so layout 3 and the 0padding format had to be replaced by the legacy layout.

| Image | Original layouts (0 / 2 / 3) | Compressed files | Sandbox labels | Other xattrs | `build.prop` | `ro.vndk.version` | `ro.board.api_level` |
|---|---|---:|---:|---|---|---|---|
| `system.img` | 9 / 1643 / 2009 | 2009 | 153 | `security.capability` on 2 files | `/system/build.prop` | absent | absent |
| `system_ext.img` | 5 / 1379 / 1790 | 1790 | 59 | none | `/etc/build.prop` | absent | absent |
| `mi_ext.img` | 6 / 289 / 56 | 56 | 2 | none | `/etc/build.prop` | absent | absent |
| `product.img` | 23 / 1234 / 955 | 955 | 16 | none | `/etc/build.prop` | absent | absent |

`ro.vndk.version` and `ro.board.api_level` are absent from `build.prop` in
all four images. The `build.prop` files in `system` and `product` contain
`ro.build.version.release=17` and `ro.product.cpu.abi=arm64-v8a`; the
`system_ext` and `mi_ext` files contain neither targeted property. The
`security.capability` xattrs in `system` are on `/system/bin/run-as` and
`/system/bin/simpleperf_app_runner`.

## 3. Per-image rebuild

Common settings for every image:

- tool: `work/sysroot/usr/bin/mkfs.erofs` (erofs-utils 1.8.1), with
  `LD_LIBRARY_PATH` set to the sysroot libraries;
- options: `--tar=f -zlz4hc -E legacy-compress -T 1230768000 -U <uuid> --workers=4`;
- output: `work/out/<image>.img`;
- entry tree: extracted from the stock image with
  `fsck.erofs -d2 --extract=work/tmp/<image>_tree work/stock/<image>.img`;
- original size, SHA-256 and that of the rebuilt output are listed in section 1.

### 3.1 `system.img`

Original: 751 710 208 bytes, 180 065 blocks, 3 661 inodes, root nid 57,
UUID `c11a7c13-3e67-540b-b464-d10f5256acbe`, `feature_incompat = 0x1`,
layouts 0 / 2 / 3 = 9 / 1643 / 2009.

```
work/sysroot/usr/bin/mkfs.erofs --tar=f -zlz4hc -E legacy-compress -T 1230768000 -U c11a7c13-3e67-540b-b464-d10f5256acbe --workers=4 work/out/system.img work/tmp/system.tar
```

Rebuilt: 739 262 464 bytes, 180 484 blocks, 3 661 inodes, root nid 36,
UUID preserved, `feature_incompat = 0x0`, layouts 0 / 1 / 2 =
10 / 2009 / 1642. Verification: `fsck.erofs` rc 0, extraction rc 0,
metadata diffs 0, content diffs 0, xattrs missing 0 (including both
`security.capability` values).

### 3.2 `system_ext.img`

Original: 731 672 576 bytes, 175 265 blocks, 3 174 inodes, root nid 43,
UUID `7ed19b50-4d8e-5572-a783-6ca35f56fa4f`, `feature_incompat = 0x1`,
layouts 0 / 2 / 3 = 5 / 1379 / 1790.

```
work/sysroot/usr/bin/mkfs.erofs --tar=f -zlz4hc -E legacy-compress -T 1230768000 -U 7ed19b50-4d8e-5572-a783-6ca35f56fa4f --workers=4 work/out/system_ext.img work/tmp/system_ext.tar
```

Rebuilt: 719 810 560 bytes, 175 735 blocks, 3 174 inodes, root nid 36,
UUID preserved, `feature_incompat = 0x0`, layouts 0 / 1 / 2 =
5 / 1790 / 1379. Verification: `fsck.erofs` rc 0, extraction rc 0,
metadata diffs 0, content diffs 0, xattrs missing 0.

### 3.3 `mi_ext.img`

Original: 1 219 289 088 bytes, 293 031 blocks, 351 inodes, root nid 38,
UUID `9e3d169a-6b13-5ec3-b3f6-4be8afde2f3c`, `feature_incompat = 0x1`,
layouts 0 / 2 / 3 = 6 / 289 / 56.

```
work/sysroot/usr/bin/mkfs.erofs --tar=f -zlz4hc -E legacy-compress -T 1230768000 -U 9e3d169a-6b13-5ec3-b3f6-4be8afde2f3c --workers=4 work/out/mi_ext.img work/tmp/mi_ext.tar
```

Rebuilt: 1 202 462 720 bytes, 293 570 blocks, 351 inodes, root nid 36,
UUID preserved, `feature_incompat = 0x0`, layouts 0 / 1 / 2 =
6 / 56 / 289. Verification: `fsck.erofs` rc 0, extraction rc 0,
metadata diffs 0, content diffs 0, xattrs missing 0.

### 3.4 `product.img`

Original: 3 939 082 240 bytes, 943 663 blocks, 2 212 inodes, root nid 40,
UUID `e095760e-2968-533c-9aac-0c0338e504fe`, `feature_incompat = 0x1`,
layouts 0 / 2 / 3 = 23 / 1234 / 955.

```
work/sysroot/usr/bin/mkfs.erofs --tar=f -zlz4hc -E legacy-compress -T 1230768000 -U e095760e-2968-533c-9aac-0c0338e504fe --workers=4 work/out/product.img work/tmp/product.tar
```

Rebuilt: 3 873 394 688 bytes, 945 653 blocks, 2 212 inodes, root nid 36,
UUID preserved, `feature_incompat = 0x0`, layouts 0 / 1 / 2 =
26 / 955 / 1231. Verification: `fsck.erofs` rc 0, extraction rc 0,
metadata diffs 0, content diffs 0, xattrs missing 0.

## 4. Exact rebuild recipe

The original images were deleted after verification, so rebuilding again
requires re-extracting the four stock images from the HyperOS OTA into
`work/stock/`. Then, for each image in the order `system`, `system_ext`,
`mi_ext`, `product`:

1. Check free space with `df -BG .` and require at least 20 GB free. Set the
   tool library path:
   `export LD_LIBRARY_PATH=$PWD/work/sysroot/usr/lib/x86_64-linux-gnu:$PWD/work/sysroot/lib/x86_64-linux-gnu`.
2. Extract the original tree:
   `work/sysroot/usr/bin/fsck.erofs -d2 --extract=work/tmp/<image>_tree work/stock/<image>.img`.
   Read the properties in the tree's `build.prop` files before proceeding.
3. Read the original EROFS metadata with the local helper
   `work/tmp/erofs_meta.py` (kept in the workspace, not part of the git
   repository):
   `python3 work/tmp/erofs_meta.py meta work/stock/<image>.img work/tmp/<image>_meta.json`.
   It walks directories with `dump.erofs --ls --nid`, reads compact and
   extended inode headers at `meta_blkaddr * 4096 + nid * 32`, and resolves
   inline xattrs and shared xattrs (`xattr_blkaddr * 4096 + shared_id * 4`).
   The resulting JSON stores every path's type, uid, gid, permission mode,
   size and all xattrs. The same parser was validated against
   `work/sepolicy/vendor_meta_full.json` with 0 differences.
4. Build the content manifest (SHA-256 for regular files, link target for
   symlinks, type for directories):
   `python3 work/tmp/erofs_meta.py manifest work/tmp/<image>_tree work/tmp/<image>_meta.json work/tmp/<image>_manifest.json`.
5. Build the PAX tar with the original metadata:
   `python3 work/tmp/erofs_meta.py tar work/tmp/<image>_tree work/tmp/<image>_meta.json work/tmp/<image>.tar 1230768000`.
   The tar has sorted paths (root as `.`), numeric uid/gid/mode, mtime
   `1230768000`, symlink targets from the extracted tree and PAX headers
   `SCHILY.xattr.<name>` with the original xattr bytes. Binary xattrs such as
   `security.capability` are written with the PAX `hdrcharset=BINARY`
   mechanism so their bytes are preserved. The root entry and every other
   entry keep their `security.selinux` header.
6. Run the per-image `mkfs.erofs` command from section 3. On success delete
   `work/tmp/<image>.tar` immediately to free its temporary space.
7. Verify with `fsck.erofs -d2 work/out/<image>.img` (must return 0), then
   extract to a temporary verification tree:
   `work/sysroot/usr/bin/fsck.erofs -d2 --extract=work/tmp/<image>_verify work/out/<image>.img`
   (must return 0). Run
   `python3 work/tmp/erofs_meta.py verify work/out/<image>.img work/tmp/<image>_meta.json work/tmp/<image>_verify work/tmp/<image>_manifest.json`.
   The verify command parses the rebuilt image again, compares the path set,
   type, permission mode, uid, gid, xattrs and regular-file size against the
   original metadata, and compares SHA-256 hashes and symlink targets against
   the original content manifest. It also prints the new superblock and
   layout counts. All comparisons must show 0 differences.
8. Record `stat -c %s`, `sha256sum`, and check `dump.erofs -s` for the UUID,
   build time and features. After verification delete `work/tmp/<image>_tree`,
   `work/tmp/<image>_verify`, the metadata and manifest JSON files, and the
   stock original `work/stock/<image>.img`; keep only `work/out/<image>.img`.
   Do not start the next image until the current one passes.

If any image fails `fsck.erofs`, extraction, metadata/content comparison or
runs out of space, stop on that image and do not delete its original or any
previous verified output. All four images in this build passed.

## 5. What was discarded from the original content

Nothing was removed from the filesystem payload. Every path, file content,
symlink target, uid, gid, permission mode and xattr was preserved; in
particular all 3 661 `security.selinux` labels and the two
`security.capability` xattrs in `system` match the originals, and all four
images have 0 metadata and 0 content differences.

The only items replaced are EROFS format-level features required for the 4.19
kernel:

- the `LZ4_0PADDING` `feature_incompat` bit (`0x1`) was dropped, giving
  `feature_incompat = 0x0`;
- compressed inodes in modern layout 3 (compact indexes) were re-encoded in
  legacy layout 1 (`FLAT_COMPRESSION_LEGACY`) with `lz4hc` and
  `-E legacy-compress`;
- `root_nid` (now 36 in all four images), inode numbering, directory data
  blocks and compression output sizes were regenerated by `mkfs.erofs`.
  Directory inode sizes can therefore differ even though all entries and
  contents are identical; regular-file sizes and contents were verified
  identical.

No file, permission, ownership or xattr was dropped to make an image fit.
Each rebuilt image is 1.38% to 1.67% smaller than its stock original.
