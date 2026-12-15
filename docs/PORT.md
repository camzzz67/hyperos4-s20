# Method: what is reused from `originos7-s20`, and what changes for HyperOS 4

The reference repository `camzzz67/originos7-s20` was read only, never written
(read at commit `70d0f0550b611b9d7389474c8889d0d423f4c6e6`, 15 December 2026,
14:49 UTC). Its device facts and its self-contained tooling are reused here
where they do not depend on vivo. Everything that depends on HyperOS 4 or on
the Xiaomi base is new.

## Reused and adapted

| Piece | `originos7-s20` source | HyperOS 4 file | What changes |
|---|---|---|---|
| Device sizes | `hw/partitions/device-layout.tsv`, `docs/PARTITIONS.md` | `docs/DEVICE.md`, `tools/audit/devices.conf` | Same phone, same numbers. Comments rewritten for this project; the five sizes of the old `rom-v1` table stay as information only. |
| Payload reader | `hw/vivo/extract-ota.py` | `tools/ota/extract-ota.py` | Same AOSP `payload.bin` parser and checks (REPLACE, REPLACE_BZ, ZERO, REPLACE_ZSTD; per-operation SHA256). Messages in English; source extents read from protobuf field 4 (`src_extents`) instead of 7. Verified on the HyperOS payload (`--list` identical to `payload-dumper-go`; `mi_product` rebuilt with the manifest hash). |
| OTA fetch | `hw/vivo/fetch-vivo.sh` | `tools/ota/fetch-ota.sh` | The vivo script fetched only `payload.bin` by ranges with vivo constants. The Xiaomi file is fetched whole, checked by size and SHA256, then `payload.bin` is extracted and checked by size and SHA256. The Xiaomi CDN throttles one connection, so a multi-connection downloader is faster; both paths give the same checked file. |
| Super builder | `ci/make-super.sh` | `tools/super/make-super.sh` | Same `lpmake` table: device 9 437 184 000 bytes, 52 MiB margin, 1 MiB rounding, group `main` = device − 2 MiB, metadata 65 536 bytes, 2 slots, table read back with `lp-read.py`. The vivo-only steps are removed (`system_ext` rebuilt with `sudo mkfs.erofs`, the empty `vendor_dlkm` sixth partition). Default parts: `system system_ext product vendor odm`; `PARTS` adds `mi_ext` when the port keeps it. |
| liblp reader | `tools/super/lp-read.py` | `tools/super/lp-read.py` | Unchanged; provenance line added. |
| TWRP installer | `assets/update-binary`, `assets/install-logical.sh`, `assets/check-super.sh` | `assets/` (same names) | Shell route only: `update-binary` is a `/sbin/sh` script and `updater-script` is a stub (no edify route). Model check accepts only `SM-G981B` and `x1s` (the reference also accepted `SM-G980F`). Backup folder `/sdcard/HyperOS4-backup`; logs `/tmp/hyperos4-update-binary.log` and `/tmp/hyperos4-install-logical.log`; banner and messages say HyperOS 4. All checks and codes 30–46 are unchanged. |
| Zip audit | `tools/audit/audit-zip.sh`, `devices.conf`, `deep-scan.py`, `selftest.sh` | `tools/audit/` (same names) | Same rules and exit style. Usage names changed to `HyperOS4-S20.zip`. The simulator step (`simulate-write.sh`) is not carried: the published zip is a shell zip and the simulator read the edify script. `selftest.sh` passes on the adapted audit. |

## What is not reused yet

These parts of `originos7-s20` are specific to vivo or not needed to measure
the Xiaomi source, and are future work for this repository:

- kernel sources and build scripts (the pinned 4.19 boot image itself is a
  known artifact: 44 994 560 bytes, SHA256 `3521f615…3652`);
- vivo service neutralisation lists, vivo debloat and size-cut lists;
- display (HIDL composer), camera, fingerprint, IMS/telephony patches;
- MindTheGapps injection, Magisk/APatch/KernelSU boot patches;
- install guides FR/EN/ES, release pipeline and CI.

## Target pipeline

1. `tools/ota/fetch-ota.sh --out work/ota` gives the checked `payload.bin`.
2. Rebuild `system`, `system_ext`, `product`, `mi_ext` (and the Xiaomi
   `mi_product` if kept) with `payload-dumper-go` or `extract-ota.py`; extract
   the trees with `fsck.erofs --extract`.
3. Patch the system tree for the S20 vendor: add `etc/selinux/mapping/30.0.cil`
   (compiled and verified against the HyperOS policy), provide or verify
   `com.android.vndk.v30.apex`, drop `odm/etc/selinux/precompiled_sepolicy`.
4. Trim and rebuild the EROFS images with
   `mkfs.erofs -zlz4hc -E legacy-compress --mount-point=… --file-contexts=…`
   and clear `feature_incompat` bit 0x1, so the 4.19 kernel can mount them.
5. Take `vendor.img`, `odm.img` and `dtbo.img` from the factory S20 base and
   the pinned `boot.img` (or rebuild the kernel from `Android-Artisan/android_kernel_samsung_exynos990`).
6. Build `super.img` with `tools/super/make-super.sh` (add `mi_ext` to `PARTS`
   if the port keeps the partition and the ramdisk fstab mounts `/mi_ext`).
7. Pack the TWRP zip with `assets/` and run `tools/audit/audit-zip.sh`.
8. Set the "OS version" line of Settings > About phone to
   `for x1s by tt:@flobrg59` and read it back from the built APK/overlay.

## What changes for HyperOS compared with OriginOS 7

| Point | OriginOS 7 (vivo) | HyperOS 4 (Xiaomi 17) |
|---|---|---|
| Source system | vivo X500 `PD2609`, OriginOS 7, Android 17 | Xiaomi 17 `pudding_global`, HyperOS 4, Android 17 (SDK 37) |
| System base shape | One large `system` (9.8 GB stock), plus `system_ext`, `product`, `odm` | Small `system` (717 MiB), `system_ext` (698 MiB), large `product` (3.67 GiB), `mi_ext` (1.14 GiB), huge `odm` (3.30 GiB, mostly Qualcomm blob) |
| Apps and framework | vivo apps in `system`; debloat vivo | HyperOS apps in `product` and `mi_ext`; Settings in `system_ext`; Google apps already in the Global `product` |
| SELinux mapping gap | missing `30.0.cil`; copy from `y2s` reference | same gap measured: no `30.0.cil`; need to compile the `30.0.cil` mapping against HyperOS policy |
| VNDK 30 | absent from vivo system; copy from `y2s` reference | absent too: only `com.android.vndk.v34.apex` in `system_ext`, none in `system` |
| EROFS | stock images are 5.4 format (layout 3); rebuilt with `legacy-compress` | same measured: `feature_incompat 0x1`, layout 3, guard refuses on 4.19 |
| Vendor / odm | Samsung factory Android 11 | same Samsung factory Android 11; the Xiaomi `odm` (Qualcomm) is not usable on Exynos 990 |
| Extra partition | none (`vendor_dlkm` empty image only) | HyperOS has `mi_ext` (1.14 GiB app overlay) and `mi_product` (348 KiB prop); `mi_ext` must be in `super.img` and in the ramdisk fstab if kept |
| Telephony stack | vivo RIL/IMS | product carries Qualcomm telephony jars and HyperPhone/HyperComm; the S20 uses Samsung RIL/IMS |
| OS version string | vivo props | HyperOS props (`ro.build.version.incremental=OS4.0.1.0.XPCMIXM` in product, `ro.miui.ui.version.name=V816`, system incremental `17OS4.0.261019.214551971.QCPEGL.S`) |
