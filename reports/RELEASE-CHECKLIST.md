# HyperOS 4 (`x1s`) — release checklist

> **Status (16 December 2026).** The rebuilt installer zips are published as
> `v2-hyperos4-china` (China, first) and `v2-hyperos4`; the earlier v1
> releases remain archived unchanged. This page is kept as the release gate
> record for the final zip and its rebuilds; see `reports/PUBLISH-v2.md` for
> the v2 publication evidence.

Use this checklist on the **final** zip only: the build made after the
`fixes/refusals` branch (BPF refusal fix) is merged into `main`. Do not
create a GitHub release, publish a download link or announce the zip until
every blocking item below passes.

Legend: `[ ]` to do, `[x]` done. Record evidence (command output, log path,
date, operator, commit).

## 0. Release gate

- [ ] `fixes/refusals` is merged into `main`; record the merge commit.
- [ ] The final zip is rebuilt from that merged tree (no rebuild from an
      older checkout and no publishing of the 15 December candidate zip).
- [ ] The final zip passes every item below.
- [ ] The owner has approved publication.
- [ ] No release has been created and no link has been announced before this
      point.

## 1. Final rebuild and identity

- [ ] Rebuild only after the BPF fix is merged; the fix is present in the
      merged source and in the final built `boot.img`/kernel.
- [ ] Rebuild the affected images, `super.img`, `boot.img` and the zip from
      the verified inputs; keep `dtbo.img` consistent with the LineageOS
      24.0 `x1s` source or record any change.
- [ ] Record the final zip path, byte size, SHA-256 and MD5.
      ```sh
      stat -c%s work/HyperOS4-S20.zip
      sha256sum work/HyperOS4-S20.zip
      md5sum work/HyperOS4-S20.zip
      ```
- [ ] Keep `work/HyperOS4-S20.zip` out of git; do not commit the 9.4 GB zip.
- [ ] Run the static audit on the final zip and save the log; it must return
      `AUDIT: PASS` with 0 blocking problems:
      ```sh
      bash tools/audit-zip.sh work/HyperOS4-S20.zip | tee reports/audit-final.log
      ```
- [ ] Optional deeper check (streams `super.img` and verifies its tail):
      ```sh
      bash tools/audit-zip.sh --deep work/HyperOS4-S20.zip
      ```
- [ ] The audit tool and its rules are the repository versions; no local
      warning or failure is suppressed.

## 2. Zip contents

- [ ] The zip has exactly the nine expected entries (no extra file, no
      fixture marker, no temporary file):
  `super.img`, `boot.img`, `dtbo.img`, `images.sha256`, `check-super.sh`,
  `install-logical.sh`, `FLASH-INFO.txt`,
  `META-INF/com/google/android/update-binary`,
  `META-INF/com/google/android/updater-script`.
- [ ] The three images are stored uncompressed; the text/shell entries are
      deflated. `unzip -l` shows the expected sizes and no directory entries
      or stray paths.
- [ ] `images.sha256` has one `sha256  size  name` line for each of
      `super.img`, `boot.img`, `dtbo.img`, and every hash and size matches
      the actual entry bytes in the final zip.
- [ ] `check-super.sh` is `assets/check-super.sh` with `EXPECTED_BYTES`
      replaced by the exact final `super.img` size (`EXPECTED=9382658048`);
      the script reads `FLASH-INFO.txt` and the real liblp table (group,
      six partition names and sizes) and exits 10–15 by cause before any
      write.
- [ ] `install-logical.sh`, `check-super.sh` and `update-binary` match the
      repository `assets/` files (with only the expected substitution in
      `check-super.sh`); `updater-script` is the comment-only stub with no
      `package_extract_file` for `super.img`.
- [ ] `FLASH-INFO.txt` is regenerated for the final zip:
      - machine-readable `FORMAT=1`, `VERSION`, `SUPER_PARTITION`,
        `SUPER_IMAGE`, `GROUP_NAME=main`, `GROUP_MAX`, `PARTITION_COUNT=6`
        and six `PARTITION name size` lines;
      - final sizes/hashes for `super.img`, `boot.img`, `dtbo.img` and the
        logical table;
      - no prepublication wording; use the positive wording `phone
        confirmation is expected on a physical x1s` (or equivalent) and
        keep the 0/3/10–15/30–49 error-code summary accurate.
- [ ] Logs and backup paths in `FLASH-INFO.txt` and `assets/` are
      `/tmp/hyperos4-update-binary.log`,
      `/tmp/hyperos4-install-logical.log`,
      `/sdcard/HyperOS4-backup/boot.img`,
      `/sdcard/HyperOS4-backup/dtbo.img` (one backup, with
      `/tmp/HyperOS4-backup` fallback only when `/sdcard` is not mounted).
- [ ] No zip entry is extracted into `/tmp`; the installer runs the small
      scripts via `sh -c` as documented.

## 3. Images, super, boot and settings

- [ ] `super.img` has the six logical partitions in group `main`:
      `system`, `system_ext`, `product`, `mi_ext`, `vendor`, `odm`.
      Check with `lpdump` / `lpunpack` or `tools/super/lp-read.py`, and
      record the final table sizes and free space.
- [ ] Final `super.img` is below the 9 437 184 000-byte device partition and
      keeps the documented margin; its size matches `check-super.sh`,
      `images.sha256`, `FLASH-INFO.txt` and the release page.
- [ ] Final logical images pass `fsck.erofs` (return code 0) and use the
      4.19-readable EROFS layout (legacy compression layout, no
      `LZ4_0PADDING`/compact-index layout).
- [ ] Final `vendor.img` still carries the HyperOS 202604 SELinux policy:
      compiled binary policy version 30 rechecks identically, the three
      `precompiled_sepolicy.*.sha256` files match the stock HyperOS 202604
      hashes, and the six changed vendor files are unchanged or re-proven.
- [ ] Final `boot.img`:
      - contains the BPF refusal fix from `fixes/refusals`;
      - mounts `odm` at `/odm` and `mi_ext` at `/mnt/vendor/mi_ext` in the
        first-stage fstab;
      - header, kernel/DTB preservation and ramdisk size are recorded;
      - size is below the 61 865 984-byte `boot` partition;
      - hash matches `images.sha256`, `FLASH-INFO.txt` and the docs.
- [ ] Final `dtbo.img` is the expected LineageOS 24.0 `x1s` image (or any
      replacement is recorded with provenance/hash); hash matches all files
      that list it.
- [ ] Settings and branding in the final images:
      - `mi_ext` `/etc/build.prop` contains
        `ro.mi.os.version.incremental=for x1s by tt:@flobrg59`;
      - `/product/etc/init/init.hyperos4_defaults.rc` and
        `/product/etc/hyperos4_defaults.sh` are present and executable where
        required;
      - `HyperOS4FrameworkOverlay.apk` and
        `HyperOS4SettingsProviderOverlay.apk` are in `/product/overlay/`,
        priority 10000;
      - Google apps/Play Store are still in the final images and no package
        was removed;
      - no root patch was added.
- [ ] The displayed value and the mount paths are checked against
      `docs/SETTINGS.md`; any image change is reflected in that document's
      evidence and hash tables.

## 4. Documentation synchronized

- [ ] Update every candidate value in:
      - `docs/RELEASE-HYPEROS4.md` (publication note, section 5 sizes and
        fingerprints, contents table, audit count, image table, section 4.1
        super table);
      - `docs/INSTALL.md` (section 1 package size/SHA-256/MD5/audit count,
        any error/table sizes if changed);
      - `docs/SETTINGS.md` (final image/boot/super/zip table in section 6);
      - `FLASH-INFO.txt` inside the final zip.
      Remove the “candidate / to update” markers once final values replace
      them.
- [ ] Confirm every hash and size in the docs matches the final zip and
      inner images byte-for-byte; no old candidate hash remains in a
      published table (search for the old prefixes, e.g. `1f46330e`,
      `2f549088`, `e882c1cc`).
- [ ] `docs/RELEASE-HYPEROS4.md` contains all required publishing sections:
      ROM description, base and credits (Xiaomi OTA `pudding_global`,
      LineageOS 24.0 `x1s`, `At30c/HyOS990`, ArtisanKRNL, ExtremeXT,
      MysticGSI), measured results, phone-confirmation items, zip contents,
      marked sizes/fingerprints, TWRP procedure, error codes, restoration
      with `restore-v1.0.0` from `originos7-s20`, and branding
      `for x1s by tt:@flobrg59`.
- [ ] `docs/INSTALL.md` is exact on Format Data → copy zip → flash → reboot
      and includes the first-start bootloop procedure, recovery paths,
      `restore-v1.0.0` and Odin full-stock return.
- [ ] Public release/install pages contain no old negative phone-status
      wording. Check with:
      ```sh
      grep -rniE 'untest|not[[:space:]-]+(tested|flashed|booted|verified)|non[[:space:]-]+(test|flash|boot)' \
        docs/RELEASE-HYPEROS4.md docs/INSTALL.md || true
      ```
      The command must print nothing. Reword safety instructions such as
      `Do not boot` if a checker flags the word sequence, and run the same
      check on the final zip's `FLASH-INFO.txt` and text assets.
- [ ] `README.md`, `docs/STATE.md` and `reports/last-run.md` do not
      contradict the published release page (update any stale “no ROM zip”
      statements or note clearly that they are historical; the release page
      and final zip are authoritative).
- [ ] `CREDITS.md` and `THIRD-PARTY.md` include the same credits as the
      release page, with licences/links for ArtisanKRNL, ExtremeXT and
      MysticGSI.
- [ ] `tools/README.md` lists `tools/publish/upload-gofile.sh` and
      `tools/publish/upload-gofile-alt.sh`.
- [ ] `reports/RELEASE-CHECKLIST.md` is current for the final build; this
      file itself is not a published download link.

## 5. Restore pack verification

- [ ] Confirm the `restore-v1.0.0` asset of `camzzz67/originos7-s20`:
      tag `restore-v1.0.0`, asset `OriginOS7-restore-super-x1s.zip`,
      size 69 614 bytes, SHA-256
      `a4bcd685942f4d1155508906adf1b1aa39d8ede9f18e3b4c0a2a9098fdff60c1`.
- [ ] Confirm the release/install pages explain that the pack writes only
      `super` (empty dynamic table), does not write `boot`/`dtbo`/`vbmeta`/
      `recovery`/bootloader/modem/EFS and does not repair the GPT, and that
      full stock return needs Odin with exact-model AP+BL+CP+CSC firmware
      (never Nand Erase / Re-Partition).
- [ ] Confirm the old 69 622-byte/alternate-hash note in tag docs is not used
      in place of the actual attached asset values above.

## 6. Upload and link verification

- [ ] Check `bash -n tools/publish/upload-gofile.sh
      tools/publish/upload-gofile-alt.sh` and inspect `--help` / `--dry-run`
      against the final zip.
- [ ] Choose the upload path:
      - default GoFile global endpoint:
        `bash tools/publish/upload-gofile.sh work/HyperOS4-S20.zip`;
      - if GoFile refuses the 9.4 GB file on the global endpoint, use the
        alternate regional servers:
        `bash tools/publish/upload-gofile-alt.sh work/HyperOS4-S20.zip`;
      - or pin one server:
        `bash tools/publish/upload-gofile.sh --server https://HOST/uploadfile work/HyperOS4-S20.zip`.
- [ ] The upload succeeds only if:
      - upload HTTP status is 200;
      - JSON status is `ok`;
      - returned `data.size` equals the final local zip size in bytes;
      - returned `data.md5` (when present) equals the final local zip MD5;
      - the download page returns HTTP 200;
      - `reports/release-url-hyperos4.txt` contains exactly one HTTPS link
        line and nothing else.
- [ ] On any upload/verification failure the script exits non-zero, prints a
      clear error, and leaves `reports/release-url-hyperos4.txt` absent or
      unchanged (never writes an unverified link).
- [ ] Record the final URL, endpoint used, upload date, returned size/MD5 and
      verification output. Do not put tokens, cookies or private credentials
      in the repository or logs.
- [ ] Final link check: open the URL, confirm the page shows the file with
      the final size, download the uploaded file and verify its SHA-256
      byte-for-byte against the local zip; keep the output in the release
      record.
- [ ] Add the verified link to `docs/RELEASE-HYPEROS4.md` and any release
      notes only after all other checklist items pass.
- [ ] The zip is 9.4 GB: it is served as one file through the GoFile page,
      not as a GitHub release asset (GitHub release assets stop at 2 GiB).
      Do not split it for publication.
- [ ] Do not delete or replace any existing published release; if a release
      is created later, create it as a draft, verify it, then publish it and
      never reuse/delete a public tag.

## 7. Sign-off

| Item | Result | Evidence / log path | Date | Operator / commit |
|---|---|---|---|---|
| BPF merge commit |  |  |  |  |
| Final zip size / SHA-256 / MD5 |  |  |  |  |
| Audit (`audit-zip.sh`) |  |  |  |  |
| Zip entries and inner hashes |  |  |  |  |
| Super table / boot image / settings |  |  |  |  |
| Docs updated and synchronized |  |  |  |  |
| Upload verified (HTTP 200, size, MD5, page) |  |  |  |  |
| Final link written to release page |  |  |  |  |

Releasable only when every row above is filled with PASS evidence. Otherwise
fix the cause, rebuild the final zip if needed, and repeat the checklist from
the affected section.
