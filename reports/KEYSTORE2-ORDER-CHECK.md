# keystore2 / early_hal ordering check (first boot, China v2)

Date: 17 December 2026. Static proof only: no phone, no flash, no image,
zip or release change. This report closes the former top open risk in
`VERDICT-FIRST-BOOT.md` section 10 (ordering of `keystore2` against `/data`
mount and `/data/misc/keystore` creation).

## Files checked (real China v2 images)

- zip `HyperOS4-S20-china.zip` SHA-256
  `6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14`;
  `system-c.img` `522ba33b9b59c4f3d4ab5a805c6897a01a5ade2e9ccb32f2d5737933117ff2a7`;
  `vendor-c.img` `9348b564d7d9d0a90796b87adab1f9c59a56febbb2bc1c2aec07f9da511e65cc`.
- `/system/etc/init/hw/init.rc` SHA-256
  `4a55170c4d52c0e6b49ad807cdfcb86583e4dd9e2f2bf628f444132ab7b4928f`.
- `/system/etc/init/keystore2.rc` SHA-256
  `8e8688ddc5841d25436100e96cc564715438745623087391f4b4894fc15ce465`.
- `/vendor/etc/init/init.exynos990.rc` SHA-256
  `2f8931f50a51a070df90a9631e0d96e6ed05cb43e18e7950723999c4aba7ff77`;
  `/vendor/etc/fstab.exynos990` SHA-256
  `369d8a6bff4463644836bb5202248aa97ffa28ed278ae2a09ae7fd999464398c`.
- `/system/bin/keystore2` SHA-256
  `a8ef12eefe345565b1683f556650d9d3f801620d12fe3d5b8ffb2c62f5e02e65`.

## 1. Order is certain

- `init.rc:10` imports `/vendor/etc/init/hw/init.${ro.hardware}.rc`. That path
  is absent in vendor v2; `/vendor/etc/init/hw/` does not exist.
  `init.exynos990.rc` is present only in `/vendor/etc/init/`.
- AOSP `android17-release` `init.cpp:347-371` (`LoadBootScripts`) parses the
  system script directory first, then the vendor directory; `parser.cpp:159-184`
  (`ParseConfigDir`) sorts and parses files in each directory. Thus
  `/vendor/etc/init/init.exynos990.rc` is parsed after `/system/etc/init/hw/init.rc`.
- `init.rc:875-886` has `on late-fs` with `class_start early_hal` at line 886
  (comment at line 885: HALs required before storage encryption can unlock FBE).
- `init.exynos990.rc:1521-1523` has its own `on late-fs`:
  `wait_for_prop hwservicemanager.ready true` then
  `mount_all /vendor/etc/fstab.${ro.hardware} --late`.
- `keystore2.rc:9-17` defines `/system/bin/keystore2 /data/misc/keystore`,
  `class early_hal`, `critical window=0`. The comment at lines 2-4 is stale
  (no `chdir` is done).
- Therefore init starts `keystore2` from the system `late-fs` action before
  the vendor `late-fs` action runs `mount_all --late`.
- `/data` is `latemount` (`fstab.exynos990:18`: f2fs,
  `latemount,...,metadata_encryption=aes-256-xts,keydirectory=/metadata/vold/metadata_encryption`).
  `fs_mgr_main.cpp:1499-1503` shows `--early` skips late entries and `--late`
  mounts only late entries (the vdc call at `fs_mgr_main.cpp:1105-1122,1688-1692`).
  So `/data` is mounted after `class_start early_hal`.
- `/data/misc/keystore` is created later in `post-fs-data` by
  `init.rc:984-985` (`mkdir /data/misc 0700 system system` and
  `mkdir /data/misc/keystore 0700 keystore keystore`); `vdc keymaster
  earlyBootEnded` is at `init.rc:999`. Triggers `late-fs` then `post-fs-data`
  are queued by init (`init.rc:676-708`), so `keystore2` is running before
  both the `/data` mount and the directory creation.

## 2. Harmful race is impossible / refuted

- Starting `keystore2` early does not touch `/data` at startup. The real
  binary has no imported `chdir`, `fchdir` or `chroot` symbol; strings
  `Has /data been mounted correctly?` and
  `Failed to open database for Keystore, cannot continue:` are only used by
  the lazy DB open path.
- AOSP A17 `keystore2_main.rs:60-161`: argv is stored in `DB_PATH`
  (lines 88-92), services are registered; no SQLite open.
  `IdRotationState::new` (`id_rotation.rs:34-35,46-50`) stores a path only;
  `LegacyKeystore::init_shelf` (`legacykeystore/lib.rs:414-421`) stores
  path/state only.
- `DB` is a `thread_local!` (`globals.rs:93-99`); its
  `create_thread_local_db()` opens SQLite lazily (`globals.rs:68-91`).
- First DB access is `Maintenance::early_boot_ended` (`maintenance.rs:232-243`,
  `DB.with`), reached via `vdc keymaster earlyBootEnded` at `init.rc:999`
  after the `mkdir /data/misc/keystore` at line 985.
- vold's `MetadataCrypt::read_key` uses the raw metadata key
  (`KeyUtil.cpp:114-122` for `metadata_encryption=aes-256-xts`) and
  `Domain::BLOB` (`Keystore.cpp:130-224`) without keystore2 DB;
  `Maintenance::delete_all_keys` (`maintenance.rs:382-389`),
  `check_send_module_info` (`maintenance.rs:255-269`) and crash-sysprop
  updates (`metrics_store.rs:816-847`) do not open the DB.
- First boot strengthens the ordering requirement: `MetadataCrypt::read_key`
  with `first_key=true` calls `Keystore::deleteAllKeys()`
  (`MetadataCrypt.cpp:130-138`) because `MkdirsSync` creates only parents
  (`Utils.cpp:1432-1456`) and `/key` is missing. Vendor `build.prop:63` sets
  `ro.crypto.metadata_init_delete_all_keys.enabled=true`. `deleteAllKeys`
  waits for `android.security.maintenance` from keystore2
  (`Keystore.cpp:239-250`). Since `mount_all` calls vdc synchronously
  (`fs_mgr_main.cpp:1105-1122`), `class_start early_hal` must run before
  `mount_all --late`; reversing the order would deadlock first boot.

## 3. Verdict and fix

- Chronological order is **certain**; the harmful race is
  **impossible/refuted**. Starting keystore2 before `/data` is mounted and
  before `/data/misc/keystore` exists is deterministic and safe because the
  DB is opened lazily only after `post-fs-data` creates it.
- No fix is required; do not reorder. Moving
  `init.exynos990.rc` to `/vendor/etc/init/hw/` would run `mount_all --late`
  before `class_start early_hal` and deadlock on the first-boot
  `deleteAllKeys` wait; this would be a vendor change, not system-only.
  Delaying `class_start early_hal` in system `init.rc` has the same deadlock
  risk and contradicts `init.rc:885`. No system-only fix is needed.

## 4. Open items and Matt's vbmeta check

- Runtime remain unproven: vbmeta bytes, SELinux/AVC policy load and
  `vendor_init` rules, keymaster/TEEGRIS/keystore2 registration,
  dm-default-key/encryption/fsck, framework/hardware startup, `mi_ext`
  path labels, absent `ro.vndk.version`, absent `light` HAL, vendor
  `hyper_bpfloader` kprobe/BTF behavior. Complete-boot estimate stays
  about 25-35 % (conservative) after the vbmeta check.
- Matt reads only, from TWRP:
  `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta`
  Expected `00 00 00 03`; any other value is NO-GO without flashing.
  See `VBMETA-CHECK.md` in the repository root.
