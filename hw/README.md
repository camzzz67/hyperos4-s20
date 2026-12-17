# Piece 6 — next-build corrections for the five remaining static points

Date: 17 December 2026. Scope: static closure of the five open points from
`docs/STATE.md` section 15 (pièce 5) on the published China v2 zip
(`HyperOS4-S20-china.zip`, SHA-256
`6b6e457abc7ed61b6348947c1865561508439a9114ce7ff6076bb8db8a2f5e14`).
No phone, no flash, no image/zip rebuild, no release change. The patches in
this folder are **for the next build only**; they are **not** applied to the
published v2 images or zip. Detailed evidence is in
`reports/VERDICT-FIRST-BOOT.md` section 12 and `docs/STATE.md` section 17.

## Verdicts

| # | Point | Verdict | Minimal text correction prepared here |
|---|---|---|---|
| 1 | `mi_ext` paths `/mnt/vendor/mi_ext` vs `/mi_ext/...` contexts | **No boot effect / cosmetic mismatch** (runtime untested) | Optional: `mi_ext_file_contexts.patch` adds `/mnt/vendor/mi_ext` aliases to `system_ext_file_contexts` |
| 2 | Missing `ro.vndk.version` | **No effect / not fatal statically** (runtime dlopen untested) | None needed; do not add `ro.vndk.version=34` without runtime evidence |
| 3 | Missing `android.hardware.light` HAL | **Degrading, not blocking statically** (LEDs; brightness path not fully verified) | None possible in text; requires a real AIDL `ILights/default` service + manifest fragment |
| 4 | `vendor.TEEGRIS.loaded` without SELinux context | **No effect** (dead property, no consumer) | Optional: `teegris_property_contexts.patch` maps it to `vendor_default_prop` (or remove the dead `setprop` line) |
| 5 | `hyper_bpfloader` vs missing kprobe/BTF | **Degrading / secondary risk, not blocking statically** (runtime untested) | Recommended for next build: `hyper_bpfloader.rc.patch` removes `reboot_on_failure` |

The published China v2 zip remains a **conditional GO** after the read-only
vbmeta check `00 00 00 03` at offset 120 (`docs/VBMETA-CHECK.md`). The
complete-boot estimate stays **about 25-35 %** (conservative): no new proven
hard blocker, but no runtime boot proof either.

## 1. `mi_ext` labels (no boot effect statically)

- Ramdisk `/system/etc/fstab.exynos990:15` mounts `mi_ext` at
  `/mnt/vendor/mi_ext` with `nofail`. `system_ext_file_contexts:101-105`
  expects `/mi_ext(/.*)?` (`system_file`, `su_exec`, `remount_exec`,
  `system_lib_file`, `vendor_configs_file`), and
  `plat_file_contexts:755` maps `/mnt/vendor(/.*)?` to `mnt_vendor_file`.
- The EROFS `mi_ext` image carries embedded `security.selinux` xattrs
  (`system_file` on the root, `/product`, `/etc`, `/etc/build.prop`; xattr
  metadata is present on `/etc/init`, `/etc/init/init.miui.mi_ext.rc` and
  `/product/usr`). SELinux uses these inode labels; the mount-point path
  mapping only matters for relabeling or newly created files.
- Real use at boot through the Xiaomi-patched `/system/bin/init` (strings:
  `/mnt/vendor/mi_ext/etc/init`, `/mnt/vendor/mi_ext/etc/build.prop`,
  overlay lowerdirs `/mnt/vendor/mi_ext/product/...`) and
  `/etc/init/init.miui.mi_ext.rc` inside `mi_ext`: its only action is `on boot`
  with two overlay mounts of `product/usr` and `product/etc/precust_theme`
  from `/mnt/vendor/mi_ext/product/...`. Those read `system_file` inodes; a
  mount failure is logged by init, not fatal.
- `init.rc:329` `restorecon_recursive /mnt`: `builtins.cpp:1045-1049` adds
  only `--recursive` (no `--cross-filesystems`); `util.cpp:565-605` and
  libselinux set `FTS_XDEV`, so it does not relabel the mounted `mi_ext`.
  `mi_ext` is read-only, and a failed relabel attempt would only log an init
  command error.
- The text references in `system_ext` `init.miui.ext.rc:200-222` to
  `/mnt/vendor/mi_ext/root/...` are gated by `ro.debuggable=1`; the build is
  `ro.build.type=user` and `ro.debuggable=0` (`system/build.prop:47,235`).
  `mi_ext` is `nofail`.

**Verdict:** the path mismatch is a documentation/cosmetic gap, not a proven
boot blocker and not a proven blocking AVC. Runtime AVC/policy load is still
untested on the S20.

**Next-build patch:** `mi_ext_file_contexts.patch` adds the five
`/mnt/vendor/mi_ext` aliases next to the existing `/mi_ext` entries (cosmetic;
not needed to attempt the published v2 zip).

## 2. Missing `ro.vndk.version` (no effect statically)

- `ro.vndk.version` is absent from system, vendor, system_ext and odm
  `build.prop`; only `plat_property_contexts` has its property entry.
  `ro.treble.enabled=true` (`system/build.prop:227`), SDK 37
  (`vendor/build.prop:21`), `ro.product.first_api_level=29` (`:155`) and
  `ro.board.api_level=202604` (`:157`). `com.android.vndk.v34.apex` is in
  `system_ext`.
- AOSP `android17-release` `apexd.cpp:182-185` adds
  `com.android.vndk.v<prop>` to `kBootstrapApexes` only when the prop is
  non-empty; `VerifyVndkVersion` (`:799-828`, called at `:855`) accepts an
  empty `vndkVersion` in the APEX manifest. No apexd blocker.
- `linkerconfig` (`android17-release`): `modules/variables.cc:27-42` returns
  `nullopt` for an empty prop; `modules/environment.cc:35-49`
  `IsVendorVndkVersionDefined()` is false; `generator/variableloader.cc:41-44,
  73-114` skips VNDK library lists and `:116-149` falls back to
  `llndk.libraries.txt`; the VNDK namespaces in
  `contents/namespace/{vendordefault,sphal,rs,system,vendor,apexdefault}.cc`
  and `system_links.cc:64-74` are gated by that false predicate.
- `builtins.cpp:1199-1217` `GenerateLinkerConfiguration()` runs in
  `do_perform_apex_config` (`:1247-1277`, call at `:1264-1266`); a failure is
  logged with `LOG(ERROR)`, not fatal. `system/etc/llndk.libraries.txt` has
  30 libraries (`libc`, `libm`, `libdl`, `liblog`, `libselinux`,
  `libbinder_ndk`, ...). A scan of the 896 vendor-c ELF files found **0
  unresolved `NEEDED`** entries: non-LLNDK dependencies are supplied inside
  vendor (`libbase.so`, `libcutils.so`, `libutils.so`, `libhidlbase.so`,
  `libhardware.so`, `libc++.so`, `libcrypto-v33.so`, ...); keymaster's
  `NEEDED` list resolves to vendor libs plus LLNDK `liblog`, `libc`, `libm`,
  `libdl`.

**Verdict:** no fatal or blocking path statically; linkerconfig uses its
no-VNDK/LLNDK fallback. Runtime `dlopen` calls are not tested on the phone.

**Fix:** none needed. Do not add `ro.vndk.version=34` blindly: it would
activate VNDK namespace/list processing that is not runtime-tested. Add it
only if a future runtime log shows a missing VNDK library.

## 3. Missing `android.hardware.light` HAL (degrading, not blocking)

- `android.hardware.light` is absent from the vendor manifest root
  (`/vendor/etc/vintf/manifest.xml:6`, `version="9.0" type="device"
  target-level="7"`) and from all 34 fragments under
  `/vendor/etc/vintf/manifest/`, and absent from system_ext and odm VINTF.
  There is no light HAL binary or rc in vendor-c (only a sensor permission
  XML and sysfs chown for light/backlight).
- The system compatibility matrix still requires AIDL
  `android.hardware.light` versions 2-3 (`ILights/default`, not optional) at
  `system/etc/vintf/compatibility_matrix.202604.xml:287-294` (also
  `compatibility_matrix.7.xml:363-370`, `8.xml:294-300`,
  `202404.xml:283-289`, `202504.xml:283-289`).
- `VintfObject.cpp:725-731` returns `INCOMPATIBLE`; JNI
  `p6_VintfObject.cpp:146-156` (`verifyBuildAtBoot`) only logs a warning;
  `Build.java:1783-1794` logs `Slog.e("Vendor interface is incompatible,
  error=...")` and returns false. No `system/core/init` fatal check was found.
- `LightsService.java:888-907` accepts a null `ILights` service and logs
  `Failed to populate available lights, no ILights HAL service available`;
  `VintfHalCache:965-984` uses `ServiceManager.waitForDeclaredService(...)`;
  `ServiceManager.java:303-318` returns null when the service is not declared
  (so it does **not** block in `waitForService`); `setLightUnchecked
  :774-795` logs `Failed issuing setLightState, no ILights HAL service
  available` and is a no-op; `onStart :930-934` still publishes `LightsManager`.

**Verdict:** degrading, not a proven boot blocker. Notification/charge LEDs,
button/keyboard lights and attention lights driven through the framework
will not work. Screen brightness on Android 17 goes through
`DisplayPowerController`/`DisplayBrightnessController` and
`DisplayDevice`/`SurfaceControl`; the exact composer/backlight path was not
fully verified and must not be claimed to work. Runtime framework/HAL
behavior is untested.

**Fix:** no text-only fix exists. Adding the manifest declaration alone
without a service would make `waitForDeclaredService` call `waitForService`
and block `LightsService`; do **not** do that. A real AIDL
`android.hardware.light.ILights/default` service (adapted lights HAL) plus
its manifest fragment is required at a future build; no rebuild was done.

## 4. `vendor.TEEGRIS.loaded` without context (no effect)

- `vendor_property_contexts:42-44` defines only `vendor.secureos.`,
  `vendor.tzdaemon` and `vendor.tzts_daemon`; `vendor.TEEGRIS.loaded` falls
  to the default context (`property_service.cpp:1317`). Vendor rc actions
  run with `vendor_init` (`subcontext.h:23`); `CheckMacPerms` (`:162-175`)
  and `CheckPermissions` (`:498-537`) reject the set.
- The compiled policy has only
  `(dontaudit vendor_init_202604 default_prop_202604 (property_service (set)))`
  (`vendor_sepolicy.cil:5893`), no allow. Only `tzdaemon` itself has
  `(allow tzdaemon vendor_tzdaemon_prop (property_service (set)))`
  (`:4959`); no `vendor_init` allow for that type. The denial is therefore
  silent (dontaudit) and the property is never set.
- `teegris_v4.rc:1-11`: `on post-fs` starts `tz_service`, waits for
  `vendor.tzdaemon Ready` (line 7), runs `setprop vendor.TEEGRIS.loaded true`
  (line 8), writes `/proc/iccc_ready 1` (line 9) and starts `tzts_service`
  (line 10), then waits for `vendor.tzts_daemon Ready` (line 11).
  `do_setprop` (`builtins.cpp:708-720`) does not handle a failed set and the
  action continues. The two daemons are `class core`, `disabled` in the same
  file; keymaster 4.0 services are `class early_hal`.
- No consumer was found: the string `TEEGRIS.loaded` appears only in
  `teegris_v4.rc:8`, not in any vendor/system/system_ext/odm binary; the
  keymaster HIDL 4.0 rc has no dependency on this property. Keymaster and
  keystore2 are unaffected by this dead property.

**Verdict:** no effect at boot; the denial is a hidden dead property, not a
keymaster/keystore2 failure. Runtime TEEGRIS/keymaster still needs a phone
test for other reasons.

**Next-build fix (optional):**
`teegris_property_contexts.patch` adds
`vendor.TEEGRIS.loaded u:object_r:vendor_default_prop:s0` to
`vendor_property_contexts`; `vendor_init` already has
`(allow vendor_init vendor_default_prop (property_service (set)))`
(`plat_sepolicy.cil:78002`), so the set would succeed. Mapping it to
`vendor_tzdaemon_prop` instead would also require an explicit
`allow vendor_init vendor_tzdaemon_prop (property_service (set))`.
Alternatively remove the unused line 8 from `teegris_v4.rc`. None of this is
needed for the published v2 zip.

## 5. `hyper_bpfloader` with kernel without kprobe/BTF (degrading)

- Call path: `/system/etc/init/hw/init.rc:711` triggers
  `load-bpf-programs` in the `boot` action (after `post-fs-data`, before
  `zygote-start` at `:719`); `/system_ext/etc/init/hyper_bpfloader.rc:17-18`
  runs `exec_start hyper_bpfloader` synchronously. Service
  `/system_ext/etc/init/hyper_bpfloader.rc:27-91` is `oneshot` (`:65`),
  `seclabel u:r:bpfloader:s0` (`:90`), and has
  `reboot_on_failure reboot,hyper-bpfloader-failed` (`:91`).
  `dynbpfloader --monitor-mode` (`:21-22,95-101`) runs only when
  `sys.boot_completed=1 && ro.debuggable=1`; the build is user
  (`system/build.prop:235 ro.debuggable=0`), so the monitor/kprobe dynamic
  path never runs on the China user zip.
- Kernel config (`work/piece2/kconfig-c.txt`): `CONFIG_BPF=y`,
  `CONFIG_BPF_SYSCALL=y` (`:221`), `CONFIG_BPF_JIT=y` (`:1344`),
  `CONFIG_BPF_EVENTS=y` (`:6716`), `CGROUP_BPF`, `UPROBES`, `FTRACE`
  enabled; **`# CONFIG_KPROBES is not set`** (`:647`),
  **`# CONFIG_DEBUG_INFO_BTF is not set`** (`:6571`) and
  `# CONFIG_FUNCTION_TRACER is not set` (`:6701`).
- Only one object has a `critical` section:
  `/vendor/etc/bpf/filterPowerSupplyEvents.o`. Its sections: `critical` =
  `"healthd"`, `bpfloader_min_ver` = `41`, `bpfloader_max_ver` = `65536`
  (`00 00 01 00` little-endian), license `Apache 2.0`, program section
  `skfilter/power_supply`, no maps, `progs` `min_kver=0`,
  `max_kver=0xffffffff`, `optional=0`. The AOSP old vendor loader
  (`Loader.cpp:255-262`) maps `skfilter/` to `BPF_PROG_TYPE_SOCKET_FILTER`;
  it has no BTF handling at all (grep `btf` empty), checks `min_kver/max_kver`
  (`:442-448`), fails a non-optional program only if the load fails
  (`:488-492`), and propagates the failure only when the object has
  `critical` (`:575-579`). A socket filter with no maps does not need BTF or
  kprobes. The hyper binary contains the matching old-loader strings
  (`skfilter/`, `critical for`, `Failed to load programs`,
  `=== CRITICAL FAILURE LOADING BPF PROGRAMS FROM %s ===`) plus libbpf; its
  exact internal load path was not disassembled and runtime load is untested.
- All other objects (e.g. `/system_ext/etc/bpf/miui/MiuiMmStat.o`,
  `/system_ext/etc/bpf/miui/MiuiMmTrace.o`, `/system/etc/bpf/miui/*.o`)
  contain kprobe/tracepoint/libbpf/BTF sections but **no `critical`
  section**. Their failure is ignored by the loader (non-critical), so the
  missing kprobes/BTF degrades Xiaomi performance/observability extras
  only. A missing object (`cameraBpfGpl.o` absent) is also non-critical.
- Residual risk: if the proprietary `hyper_bpfloader` exits non-zero for an
  unexpected reason, `reboot_on_failure` forces a reboot (`init/service.cpp:
  307-311`). It writes `bpf.hyperos_progs_loaded`, not AOSP
  `bpf.progs_loaded`; the already-patched Tethering APEX `netbpfload`
  (section 9.1) is independent.

**Verdict:** degrading/secondary risk, not blocking statically; the single
critical object is an old-style socket filter compatible with 4.19 BPF, and
the missing kprobe/BTF only affects non-critical extras and the debug-only
monitor. Runtime load path and proprietary behavior remain untested.

**Next-build patch (recommended):** `hyper_bpfloader.rc.patch` comments out
`reboot_on_failure reboot,hyper-bpfloader-failed`, so a future failure of
this secondary loader logs/fails without a boot loop. Not applied to the
published v2 zip.

## Applying the patches at a future build

The patches target the image input tree paths (`system_ext/...`,
`vendor/...`) and are **not** applied to the published zip or to the S20:

```sh
# from a root containing system_ext/ and vendor/ (future build only)
patch -p1 < hw/mi_ext_file_contexts.patch
patch -p1 < hw/teegris_property_contexts.patch
patch -p1 < hw/hyper_bpfloader.rc.patch
```

All three dry-run cleanly against the v2 files (`patch -p1 --dry-run`).
No image, zip, release or GoFile file was changed.
