# Publication of the rebuilt HyperOS 4 zips — v2 (16 December 2026)

No phone was used, nothing was flashed, no flash is requested from Matt, and
no zip was rebuilt for this publication. The two zips were already built with
the corrected 64-bit installer entries; this publication uploads them as v2,
creates the new tags/releases and records the evidence.

## 1. Published zips

China is published first and is the recommended base.

| Version | File | Size (bytes) | SHA-256 | MD5 | GoFile |
|---|---|---:|---|---|---|
| China `v2-hyperos4-china` | `HyperOS4-S20-china.zip` | 9 424 530 667 | `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` | `73eeb22b03db52996ee0b9bce787fc86` | <https://gofile.io/d/NYGyvabR> |
| Global `v2-hyperos4` | `HyperOS4-S20-global.zip` | 9 437 113 435 | `1e4cbf3cc867085ba1f27a97bea85148688c596dab912c94d4d40a51318ea2a3` | `069d9ae447e1261d4521f6b3c45263d0` | <https://gofile.io/d/mIOZANBm> |

Local source zips: `work/rebuilt/HyperOS4-S20-china.zip` and
`work/rebuilt/HyperOS4-S20-global.zip` (not committed to git).

**Internal version label.** No zip was rebuilt again for v2. Each
`FLASH-INFO.txt` inside the zip keeps `VERSION=v1-hyperos4-china` (China) or
`VERSION=v1-hyperos4` (Global); `v2-*` is the publication tag of the corrected
zip. The repository verifier expects those internal values.

## 2. GoFile upload and link verification

Commands used (from `work/piece2/repo`, run in the background because each
upload takes about three minutes):

```sh
bash tools/publish/upload-gofile.sh --out reports/release-url-hyperos4-china-v2.txt \
  /workspace/chats/c4e8be1b267d4a30caaa48d7/work/rebuilt/HyperOS4-S20-china.zip
bash tools/publish/upload-gofile.sh --out reports/release-url-hyperos4-v2.txt \
  /workspace/chats/c4e8be1b267d4a30caaa48d7/work/rebuilt/HyperOS4-S20-global.zip
```

| Item | China | Global |
|---|---|---|
| Endpoint | `https://upload.gofile.io/uploadfile` | `https://upload.gofile.io/uploadfile` |
| Upload HTTP status / JSON status | 200 / `ok` | 200 / `ok` |
| GoFile file name | `HyperOS4-S20-china.zip` | `HyperOS4-S20-global.zip` |
| Returned size | 9 424 530 667 bytes (matches local) | 9 437 113 435 bytes (matches local) |
| Returned MD5 | `73eeb22b03db52996ee0b9bce787fc86` (matches local) | `069d9ae447e1261d4521f6b3c45263d0` (matches local) |
| Download page HTTP status | 200 | 200 |
| Published link | <https://gofile.io/d/NYGyvabR> | <https://gofile.io/d/mIOZANBm> |
| Link file in repository | `reports/release-url-hyperos4-china-v2.txt` | `reports/release-url-hyperos4-v2.txt` |
| Upload log | `work/piece2/logs/upload-china-v2.log` | `work/piece2/logs/upload-global-v2.log` |

The upload script writes the output file only after the HTTP 200, JSON status,
size, MD5 and page checks pass. The old v1 link files
`reports/release-url-hyperos4-china.txt` and `reports/release-url-hyperos4.txt`
are kept unchanged.

**Second full download in stream.** The upload response itself confirms the
exact local size and MD5 for both files, and the download page returns HTTP
200. A second full stream from GoFile was attempted but could not be completed
from this VM at publication time: the GoFile contents API returned HTTP 429
`error-rateLimit` and later timed out, and the storage path without an
API-generated link answered HTTP 302 redirecting to `gofile.io` (including for
the new Global file id/server returned by the upload). No full second download
was written to disk; no hash claim from a second download is made. The local
zips were hashed and checked by `tools/release/verify-zip.sh` as recorded
below. If the GoFile stream becomes reachable, re-download and check against
the SHA-256 and MD5 in section 1 and in `docs/DOWNLOAD.md`.

**Recheck on 16 December 2026.** A new stream download of the China zip was
attempted from `https://gofile.io/d/NYGyvabR`. DNS returned
`23.237.53.186` and `160.202.167.55`, but TCP port 443 timed out for
`gofile.io`, `api.gofile.io` and `upload.gofile.io` (curl exit 28, HTTP code
000); `store10.gofile.io` IPv6 was unreachable from the VM. No HTTP response
was received, so no stream was written and no second SHA-256 was computed;
this is recorded as a network limit, not as a hash mismatch. The upload
response and the GitHub release body still carry the published values.

**Release page check.** `GITHUB_GET_A_RELEASE` for `v2-hyperos4-china` (release
id `485121404`) returned a body containing
`https://gofile.io/d/NYGyvabR`, `HyperOS4-S20-china.zip`, size
`9 424 530 667` bytes, SHA-256
`6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14` and MD5
`73eeb22b03db52996ee0b9bce787fc86`. The release and link were not changed
because no zip changed.

## 3. Offline checks on the published zips

- `bash tools/audit-zip.sh <zip> --deep`: **PASS — 36 checks passed, 0 blocking
  problems** for both zips. Logs: `work/piece2/logs/audit-china.log` (China)
  and `work/piece2/logs/audit-global.log` (Global).
- `bash tools/release/verify-zip.sh <zip>` against the updated docs:
  **VERIFY: PASS**, exit code 0 for both. Logs:
  `work/piece2/logs/verify-v2-china.out` (China, 52 `[ OK ]` lines) and
  `work/piece2/logs/verify-v2-global.out` (Global).
- `docs/ZIP-CHINA.txt` records the China v2 size, SHA-256 and MD5;
  `docs/DOWNLOAD.md` records the Global v2 size and SHA-256 in the first table
  under `## Global release`.
- Script entries checked against `assets/`: China `check-super.sh` 14 723 bytes
  `9724d0b5…` (`EXPECTED=9370075136`), Global `check-super.sh` 14 723 bytes
  `a9784330…` (`EXPECTED=9382658048`); both `install-logical.sh` 16 508 bytes
  `ace07282…`, `update-binary` 7 286 bytes `4595cd28…`, `updater-script`
  276 bytes `976460cf…`. Images are byte-identical to the v1 zips.

## 4. What the v2 zips correct, and what remains unproven

Corrected in both v2 zips:

- 64-bit `awk` size checks in `check-super.sh` and `install-logical.sh`
  (fixes the 32-bit `product` overflow and codes 13 / 47 on that check).
- `check-super.sh` checks the real `boot` and `dtbo` partitions and image sizes
  before any write (codes 16–21); `install-logical.sh` uses codes 40–49.
- `update-binary` is the shell installer without `OUTFD`, `ui_print`,
  `/proc/self/fd` or `>&35`; logs use `echo | tee -a`; `updater-script` is a
  comment stub.
- Complete `FLASH-INFO.txt`: machine-readable fields and human summary; Global
  gains `BOOT_*`/`DTBO_*` (4 369 bytes, SHA-256 `745bbca8…`); China has
  4 486 bytes, SHA-256 `003d853c…`.

Still not proven on a real Galaxy S20 (nothing was flashed or booted):

- installation in TWRP, backup/restore round trip and readback;
- first-stage creation and mounting of all six logical partitions (`system`,
  `system_ext`, `product`, `mi_ext`, `vendor`, `odm`);
- first boot to Android with the Android 17 `init` from this `boot.img`;
- display, touch, radio/calls, audio, cameras, fingerprint, Wi-Fi, Bluetooth,
  sensors and reboot stability.

## 5. GitHub releases, tags, docs and commits

### Created releases

| Base | Release/tag | Release id | URL | Published (UTC) | Latest |
|---|---|---:|---|---|---|
| China (recommended) | `v2-hyperos4-china` | 485121404 | <https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4-china> | 2026-12-16T16:35:49Z | yes |
| Global | `v2-hyperos4` | 485121668 | <https://github.com/camzzz67/hyperos4-s20/releases/tag/v2-hyperos4> | 2026-12-16T16:36:02Z | no |

Both were created with target `main`, no GitHub release assets (the zip is on
GoFile), and the complete hashes, sizes, GoFile links, corrections, internal
`VERSION` note and limits in the release body. China was created first with
`make_latest=true`; Global was created with `make_latest=false`, so China is
the latest release.

### Tags

Verified with `GITHUB_LIST_REPOSITORY_TAGS` after both releases were created:

- `v2-hyperos4-china` -> `d7dc4ab4d7e1753f19ffb6de2e509cd141de1b77`
- `v2-hyperos4` -> `d7dc4ab4d7e1753f19ffb6de2e509cd141de1b77`
- `v1-hyperos4-china` unchanged -> `896007983d9ef69a805838bb33b206b7e9f7a8c8`
- `v1-hyperos4` unchanged -> `c0db7c4c6bd3676d68da782eaea82c7817d8d7f6`

The existing releases `v1-hyperos4-china` (id 484138941, with its
`FLASH-INFO.txt` asset) and `v1-hyperos4` (id 484060939) were not modified or
deleted.

### Commits on `main`

| Commit | Files |
|---|---|
| `2df0481e198ed99be9ad46b96c5e43e81e334a07` | `README.md` |
| `8a341193e4f681f2403821b2cece1dacd9945e2a` | `docs/STATE.md`, `docs/FLASH-PLAN.md` |
| `ed3279904ac2e5f4f6ca6ec8d776477b03eca4b0` | `docs/INSTALL.md`, `reports/RELEASE-CHECKLIST.md`, `docs/ZIP-CHINA.txt`, `reports/release-url-hyperos4-china-v2.txt`, `reports/release-url-hyperos4-v2.txt`, `reports/PUBLISH-v2.md` |
| `a36c2c3991bb9d45652ba71364f6fe6c0ef6f8f4` | `docs/DOWNLOAD.md`, `docs/RELEASE-HYPEROS4-CHINA.md` |
| `d7dc4ab4d7e1753f19ffb6de2e509cd141de1b77` | `docs/RELEASE-HYPEROS4.md` (also the commit tagged by both v2 tags) |
| final report commit | this report update (`reports/PUBLISH-v2.md`) |

- Updated docs: `docs/STATE.md`, `docs/FLASH-PLAN.md`, `docs/DOWNLOAD.md`,
  `docs/INSTALL.md`, `docs/ZIP-CHINA.txt`,
  `docs/RELEASE-HYPEROS4-CHINA.md`, `docs/RELEASE-HYPEROS4.md`, `README.md`,
  `reports/RELEASE-CHECKLIST.md`, plus the two new URL files and this report.
- No zip is committed to git; the 9.4 GB files remain on GoFile.

## 6. Post-publication static boot checks (16 December 2026)

No phone was used, nothing was flashed, and no zip, image, tag or release was
changed. The full proof is in `docs/STATE.md` section 10.

- **Fstab:** AOSP Android 17 `FirstStageMount::Create()` calls
  `ReadDefaultFstab()` -> `GetFstabPath()`, which checks
  `/odm/etc/fstab.`, `/vendor/etc/fstab.`, then `/system/etc/fstab.`. The boot
  ramdisk contains only `system/etc/fstab.exynos990` (3 168 bytes, SHA-256
  `d0a034c30ff85b59226885a4fa8c362eb1c4f602bffac28b38c25c85bd4c1ee6`) and
  the DTB sets `androidboot.hardware=exynos990`, so first stage reads the
  six-row ramdisk fstab and mounts all six logical partitions. Vendor init
  runs `mount_all /vendor/etc/fstab.exynos990`, but
  `fs_mgr_mount_all()` skips every `first_stage_mount` row, so the four-row
  vendor fstab (SHA-256
  `369d8a6bff4463644836bb5202248aa97ffa28ed278ae2a09ae7fd999464398c`,
  identical in both vendor images) does not remove `odm` or `mi_ext`.
- **Drivers:** the China kernel config (extracted with
  `scripts/extract-ikconfig`, SHA-256
  `c3708f78c7e4a82aa081390849e24b9200f5aef0a5ed35597e148bf28d7fb51d`, same
  as Global) has 2 109 `=y`, 0 `=m`, 3 360 not set. No `.ko` file exists in
  the ramdisk or vendor trees, and no init script calls `insmod`/`modprobe`.
  The boot build does not expect external modules; probe and hardware
  behaviour of the built-in drivers remain to be verified on a phone.
- **GoFile and release:** retry of the China stream hit TCP 443 timeouts, so
  no second download hash was obtained; the release `v2-hyperos4-china` body
  still matches the published GoFile link, size, SHA-256 and MD5.
