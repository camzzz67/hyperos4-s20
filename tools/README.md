# Tools

Scripts reused from `camzzz67/originos7-s20` and adapted for the HyperOS 4 port
of the Galaxy S20 (`x1s`, SM-G981B). See `docs/PORT.md` for each change.

| Path | Role |
|---|---|
| `tools/ota/fetch-ota.sh` | Download the Xiaomi 17 OTA, check size and SHA256, extract and check `payload.bin`, optionally rebuild one partition. |
| `tools/ota/extract-ota.py` | Pure-Python reader for the AOSP `payload.bin` (list, rebuild one partition, check operation hashes). Adapted from `hw/vivo/extract-ota.py` of `originos7-s20`. |
| `tools/super/make-super.sh` | Build one raw `super.img` for the S20 with `lpmake`: device 9 437 184 000 bytes, 52 MiB margin, five logical partitions rounded to 1 MiB, table read back. Adapted from `ci/make-super.sh` of `originos7-s20`. |
| `tools/super/lp-read.py` | liblp metadata reader and checker. Taken unchanged from `originos7-s20`. |
| `tools/audit-zip.sh` | Root release audit of a TWRP zip: required entries, installer checks, image hashes and sizes, super shape, then section 6 calls `tools/audit/semantic-audit.py` for seven semantic checks read from the zip alone (36 checks total). Adapted from `originos7-s20`. |
| `tools/audit/semantic-audit.py` | Semantic audit of the zip alone, without `images.sha256`: six-partition `super` table names/sizes/labels, tethering APEX v2+v3 signature and AOSP certificate, BPF patch bytes at the documented offsets, vendor ELF `DT_NEEDED` resolution, SELinux rules/contexts for the five HAL interfaces, `mi_ext` branding property, and boot first-stage `fstab`. |
| `tools/audit/devices.conf` | Partition sizes of the S20 (`x1s`) used by the audit, and the `TEST` fake device. |
| `tools/audit/selftest.sh` | Builds a safe and an unsafe fake zip and checks that the audit passes the first and refuses the second. |
| `tools/audit/deep-scan.py` | Helper for `audit-zip.sh --deep`: size, SHA256 and last non-zero byte of a streamed `super.img`. |

Installer scripts of the TWRP zip are in `assets/`:

| File | Role |
|---|---|
| `assets/update-binary` | Shell installer run by TWRP: model check, pre-write `boot`/`dtbo` entry/bound/fingerprint/source-SHA checks, runs `check-super.sh` (propagates codes 10–15) and `install-logical.sh`, writes `boot`/`dtbo` and reads them back. |
| `assets/install-logical.sh` | Validates `FLASH-INFO.txt`, real `super` partition, liblp table and source SHA-256 before any write; backs up `boot`/`dtbo` once to `/sdcard/HyperOS4-backup` (fallback `/tmp/HyperOS4-backup` only when `/sdcard` is not mounted); writes the whole `super.img` in one pass and reads it back (or, as a fallback, the six images into the existing table). |
| `assets/check-super.sh` | Reads `FLASH-INFO.txt` and compares its format/version/sizes with the real `super` partition, the zip entry and the real liblp table (group, six partition names and sizes) before any write; distinct codes 10–15. |
| `assets/updater-script` | Stub required by recoveries; TWRP runs the shell `update-binary`. |

Publication tools (new for this repository):

| File | Role |
|---|---|
| `tools/publish/upload-gofile.sh` | Upload the final zip to GoFile, verify HTTP 200, returned size, returned MD5 and download page HTTP 200, then write the link to `reports/release-url-hyperos4.txt`. Falls back across GoFile regional upload endpoints if the global endpoint fails. |
| `tools/publish/upload-gofile-alt.sh` | Same checks and output, skipping the global endpoint and using only the GoFile regional upload servers (for a refusal of the 9.4 GB file on the global server). |

Example checks:

```sh
bash tools/audit/selftest.sh
bash tools/audit-zip.sh work/HyperOS4-S20.zip
PATH="$PWD/work/bin:$PATH" bash tools/super/make-super.sh
python3 tools/ota/extract-ota.py --payload work/ota/payload.bin --list
bash -n tools/publish/upload-gofile.sh tools/publish/upload-gofile-alt.sh
```
