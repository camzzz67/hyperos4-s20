#!/usr/bin/env bash
# fetch-ota.sh - download and check the HyperOS 4 OTA of the Xiaomi 17 (pudding),
# extract payload.bin, and optionally rebuild one partition with extract-ota.py.
#
# Usage:
#   bash tools/ota/fetch-ota.sh --out work/ota [--zip FILE] [--part system]
#
# Options:
#   --out DIR    output folder. Required.
#   --zip FILE   use an OTA zip already on disk (not copied), else download it.
#   --part NAME  after the payload check, rebuild this partition into
#                DIR/NAME.img with tools/ota/extract-ota.py.
#   --url URL    override the OTA URL (default: measured Xiaomi CDN URL).
#
# Measured facts (15 December 2026):
#   OTA zip       8 525 148 629 bytes
#                 sha256 4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866
#   payload.bin   8 525 139 704 bytes, stored entry (method 0)
#                 sha256 68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f
#   payload head  CrAU, version 2, manifest 323 080 bytes, signature 267 bytes,
#                 data at 323 371
#
# The Xiaomi CDN limit one connection to roughly 250 KiB/s to 1 MiB/s: a plain
# curl of 8.5 GB is long. A multi-connection downloader is faster; the result
# is checked by size and SHA256 here either way.
#
# Exit codes: 0 done, 1 check failed, 2 bad usage, 3 missing tool.

set -euo pipefail

URL="https://cdnorg.d.miui.com/OS4.0.1.0.XPCMIXM/pudding_global-ota_full-OS4.0.1.0.XPCMIXM-user-17.0-e181e77a99.zip"
OUT=""
ZIP=""
PART=""
OTA_SIZE_EXPECT=8525148629
OTA_SHA256_EXPECT=4c456401b1ccf0e330cd29fc6d49f1cdacc8d9cdfb0c7b26f8a5457d0920f866
PAYLOAD_SIZE_EXPECT=8525139704
PAYLOAD_SHA256_EXPECT=68e5fe4be16c519181a24a175b4b0ec34f86bf6e04ae4fd6c5b7f712d322fa0f

say() { printf '%s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --out) OUT=${2:-}; shift 2 ;;
    --zip) ZIP=${2:-}; shift 2 ;;
    --part) PART=${2:-}; shift 2 ;;
    --url) URL=${2:-}; shift 2 ;;
    -h|--help) sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

[ -n "$OUT" ] || die "--out is required"
for tool in curl python3 sha256sum stat unzip; do
  command -v "$tool" >/dev/null 2>&1 || { printf 'ERROR: %s is missing\n' "$tool" >&2; exit 3; }
done

HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT" || die "cannot create $OUT"
ZIP_NAME=pudding_global-ota_full-OS4.0.1.0.XPCMIXM-user-17.0-e181e77a99.zip
if [ -z "$ZIP" ]; then
  ZIP="$OUT/$ZIP_NAME"
  if [ -f "$ZIP" ] && [ "$(stat -c%s "$ZIP")" = "$OTA_SIZE_EXPECT" ]; then
    say "OTA already present: $ZIP"
  else
    say "downloading $URL"
    curl -fL --retry 5 --retry-delay 3 -C - -o "$ZIP" "$URL" || die "download failed"
  fi
fi
[ -f "$ZIP" ] || die "no such zip: $ZIP"

SZ=$(stat -c%s "$ZIP")
[ "$SZ" = "$OTA_SIZE_EXPECT" ] || die "OTA zip is $SZ bytes, expected $OTA_SIZE_EXPECT"
say "OTA size ok: $SZ bytes"
GOT=$(sha256sum "$ZIP" | cut -d' ' -f1)
[ "$GOT" = "$OTA_SHA256_EXPECT" ] || die "OTA sha256 is $GOT, expected $OTA_SHA256_EXPECT"
say "OTA sha256 ok: $GOT"

# The payload must be a stored entry: it is a full payload, already compressed.
METHOD=$(unzip -Z -v "$ZIP" payload.bin 2>/dev/null | awk -F': *' '/compression method/ {print $2; exit}')
[ "$METHOD" = "none (stored)" ] || [ "$METHOD" = "Stored" ] || say "note: payload.bin compression method reported: ${METHOD:-unknown}"
P="$OUT/payload.bin.part"
say "extracting payload.bin from the zip"
unzip -p "$ZIP" payload.bin > "$P" || die "cannot extract payload.bin"
PSZ=$(stat -c%s "$P")
[ "$PSZ" = "$PAYLOAD_SIZE_EXPECT" ] || die "payload.bin is $PSZ bytes, expected $PAYLOAD_SIZE_EXPECT"
PH=$(sha256sum "$P" | cut -d' ' -f1)
[ "$PH" = "$PAYLOAD_SHA256_EXPECT" ] || die "payload.bin sha256 is $PH, expected $PAYLOAD_SHA256_EXPECT"
mv -f "$P" "$OUT/payload.bin"
say "payload.bin ok: $PAYLOAD_SIZE_EXPECT bytes, sha256 $PH"

if [ -n "$PART" ]; then
  say "extracting partition $PART"
  python3 "$HERE/extract-ota.py" --payload "$OUT/payload.bin" --partition "$PART" --out "$OUT/$PART.img"
fi
say "FETCH-OTA: OK"
