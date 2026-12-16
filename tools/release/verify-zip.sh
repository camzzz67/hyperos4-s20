#!/usr/bin/env bash
# verify-zip.sh - refuse a HyperOS 4 zip that does not match its announcement.
#
# Two packages share this repository:
#   VERSION=v1-hyperos4        Global release
#   VERSION=v1-hyperos4-china  China release
# This dispatcher reads VERSION from FLASH-INFO.txt inside the zip and runs
# the matching strict verifier, keeping every check of both sides:
#   tools/release/verify-zip-global.sh
#   tools/release/verify-zip-china.sh
# It reads the zip and the published docs. It never writes to a device.
#
# Usage:
#   tools/release/verify-zip.sh HyperOS4-S20.zip
#   tools/release/verify-zip.sh HyperOS4-S20.zip --announced-size N --announced-sha256 <hex>
#   tools/release/verify-zip.sh HyperOS4-S20.zip --env-out FILE
# Exit code: 0 PASS, 1 REFUS or unknown VERSION, 2 bad usage.

set -uo pipefail

ORIG=("$@")
SELF=$(cd "$(dirname "$0")" && pwd)
ZIP=""

usage() { sed -n '2,18p' "$0"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --announced-size|--announced-sha256|--env-out|--root)
      [ $# -ge 2 ] || { echo "verify-zip.sh: $1 needs a value"; usage; exit 2; }
      shift 2 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "verify-zip.sh: unknown option: $1"; usage; exit 2 ;;
    *)
      if [ -z "$ZIP" ]; then ZIP=$1; shift; else
        echo "verify-zip.sh: unexpected argument: $1"; usage; exit 2
      fi ;;
  esac
done

[ -n "$ZIP" ] || { usage; exit 2; }
[ -f "$ZIP" ] || { echo "verify-zip.sh: no such file: $ZIP"; exit 2; }
command -v unzip >/dev/null 2>&1 || { echo "verify-zip.sh: unzip is required"; exit 2; }

VERSION=$(unzip -p "$ZIP" FLASH-INFO.txt 2>/dev/null | tr -d '\r' | sed -n 's/^VERSION=//p' | head -n 1)
case "$VERSION" in
  v1-hyperos4-china)
    exec bash "$SELF/verify-zip-china.sh" "${ORIG[@]}" ;;
  v1-hyperos4)
    exec bash "$SELF/verify-zip-global.sh" "${ORIG[@]}" ;;
  *)
    echo "VERIFY: REFUS - FLASH-INFO VERSION is '${VERSION:-absent}', want v1-hyperos4 or v1-hyperos4-china"
    exit 1 ;;
esac
