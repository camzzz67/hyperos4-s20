# Read-only vbmeta flags check (TWRP)

Purpose: read the AVB `flags` field of the phone's `vbmeta` partition before
flashing the published China v2 zip. This is a **read-only** check: it writes
nothing, flashes nothing and does not modify `vbmeta`. The installer never
writes `vbmeta`; do not flash or patch `vbmeta` for this check.

The AVB header stores `flags` as a 4-byte big-endian value at byte offset 120.
The expected value is `00 00 00 03` (flags 3 =
`AVB_VBMETA_IMAGE_FLAGS_HASHTREE_DISABLED | AVB_VBMETA_IMAGE_FLAGS_VERIFICATION_DISABLED`).

## Exact command (TWRP terminal)

In TWRP: **Advanced > Terminal** (or `adb shell` while in TWRP), run exactly:

```sh
od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta
```

If `od` is unavailable or the command fails, use this read-only fallback:

```sh
dd if=/dev/block/by-name/vbmeta bs=1 skip=120 count=4 2>/dev/null | od -An -tx1
```

From a PC with ADB while the phone is in TWRP:

```sh
adb shell 'od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta'
```

## What to conclude

| Output (4 bytes) | Meaning | Conclusion |
|---|---|---|
| `00 00 00 03` | flags 3: hashtree disabled and verification disabled | **OK** — continue only if the other conditions in `reports/VERDICT-FIRST-BOOT.md` section 5 are met |
| `00 00 00 00` | flags 0: verification and hashtree enabled | **NO-GO** — stop, do not flash |
| `00 00 00 01` | flags 1: hashtree disabled, verification still enabled | **NO-GO** — stop, do not flash |
| `00 00 00 02` | flags 2: verification disabled, hashtree still enabled | **NO-GO** — stop, do not flash |
| any other value | unexpected flags | **NO-GO** — stop, do not flash |
| empty output, permission error or command failure | value not read | **NO-GO until resolved** — do not flash |

Only `00 00 00 03` is accepted. The boot image has no AVB footer; with
verification or hashtree still enabled the bootloader can refuse the boot
before init. Do not flash to "try anyway".

## Notes

- This check is read-only. Do not run `dd of=...`, `avbtool`, or any command
  that writes `vbmeta`.
- The same command is referenced in `reports/VERDICT-FIRST-BOOT.md` section 5
  and `docs/STATE.md` section 11.2.
- If the result is not `00 00 00 03`, stop and report the exact four bytes;
  no flash, no zip change and no release change is requested by this check.
