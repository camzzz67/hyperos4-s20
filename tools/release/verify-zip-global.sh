#!/usr/bin/env bash
# verify-zip-global.sh - refuse a HyperOS 4 Global zip that does not match its announcement.
#
# Adapted from tools/release/verify-zip.sh of camzzz67/originos7-s20
# (GPL-3.0-or-later, author camzzz) for the single-super HyperOS 4 package.
# It reads the zip and the published docs. It never writes to a device.
#
# Usage (normally reached through tools/release/verify-zip.sh, which selects
# this verifier for VERSION=v1-hyperos4):
#   tools/release/verify-zip-global.sh HyperOS4-S20.zip
#   tools/release/verify-zip-global.sh HyperOS4-S20.zip --announced-size 9437111920 --announced-sha256 <hex>
#   tools/release/verify-zip-global.sh HyperOS4-S20.zip --env-out out/verify.env
#
# The announcement is --announced-size / --announced-sha256 when given, else
# the numbers in the Global section of docs/DOWNLOAD.md.
# Exit code: 0 PASS, 1 REFUS, 2 bad usage.

set -uo pipefail

ZIP=""
ASIZE=""
ASHA=""
ENV_OUT="out/verify.env"
ROOT=$(cd "$(dirname "$0")/../.." && pwd)

usage() { sed -n '2,19p' "$0"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --announced-size)   ASIZE=${2:-}; shift 2 ;;
    --announced-sha256) ASHA=${2:-};  shift 2 ;;
    --env-out)          ENV_OUT=${2:-}; shift 2 ;;
    --root)             ROOT=${2:-};   shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) if [ -z "$ZIP" ]; then ZIP=$1; shift; else
         echo "verify-zip.sh: unexpected argument: $1"; usage; exit 2
       fi ;;
  esac
done

[ -n "$ZIP" ] || { usage; exit 2; }
[ -f "$ZIP" ] || { echo "verify-zip.sh: no such file: $ZIP"; exit 2; }
command -v unzip >/dev/null 2>&1 || { echo "verify-zip.sh: unzip is required"; exit 2; }
command -v sha256sum >/dev/null 2>&1 || { echo "verify-zip.sh: sha256sum is required"; exit 2; }
DOWNLOAD=$ROOT/docs/DOWNLOAD.md
[ -f "$DOWNLOAD" ] || { echo "verify-zip.sh: no file: $DOWNLOAD"; exit 2; }

TMP=$(mktemp -d) || exit 2
trap 'rm -rf "$TMP"' EXIT

SUMMARY=${GITHUB_STEP_SUMMARY:-}
note() { [ -n "$SUMMARY" ] && printf '%s\n' "$*" >> "$SUMMARY"; }
ok()   { printf '  [ OK ]  %s\n' "$*"; }
warn() { printf '  [WARN]  %s\n' "$*"; }
bad()  { FAIL=$((FAIL + 1)); printf '  [REFUS] %s\n' "$*"; }
FAIL=0

zsize() {
  unzip -l "$ZIP" 2>/dev/null | awk -v n="$1" '
    $1 ~ /^[0-9]+$/ && $NF == n { print $1; exit }'
}
zcount() {
  unzip -l "$ZIP" 2>/dev/null | awk -v n="$1" '
    $1 ~ /^[0-9]+$/ && $NF == n { c++ } END { print c + 0 }'
}

echo
echo "VERIFY OF $ZIP"
echo

# ------------------------------------------------------------- 1. metadata
echo "1. Metadata that must be in the zip"
NEED="images.sha256 FLASH-INFO.txt check-super.sh install-logical.sh super.img boot.img dtbo.img META-INF/com/google/android/updater-script META-INF/com/google/android/update-binary"
for f in $NEED; do
  c=$(zcount "$f")
  if [ "$c" = 0 ]; then
    bad "missing $f"
    continue
  fi
  [ "$c" -gt 1 ] && bad "$f appears $c times in the zip"
  if [ -n "$(zsize "$f")" ]; then
    ok "$f present ($(zsize "$f") bytes)"
  else
    bad "$f is empty"
  fi
done
[ "$(zcount super.img)" = 1 ] || bad "the package must hold exactly one super.img"

UBTXT=$TMP/update-binary.txt
unzip -p "$ZIP" META-INF/com/google/android/update-binary > "$UBTXT" 2>/dev/null || : > "$UBTXT"
UB_SZ=$(stat -c%s "$UBTXT" 2>/dev/null || echo 0)
if [ ! -s "$UBTXT" ]; then
  bad "update-binary is missing or empty"
else
  [ "$(head -n 1 "$UBTXT")" = '#!/sbin/sh' ] \
    && ok "update-binary starts with #!/sbin/sh" \
    || bad "update-binary does not start with #!/sbin/sh"
  grep -qF 'install-logical.sh' "$UBTXT" \
    && ok "update-binary calls install-logical.sh" \
    || bad "update-binary does not call install-logical.sh"
  [ "$UB_SZ" -lt 10000 ] \
    && ok "update-binary is $UB_SZ bytes, under 10 000" \
    || bad "update-binary is $UB_SZ bytes, not the shell installer"
fi
unzip -p "$ZIP" META-INF/com/google/android/updater-script 2>/dev/null \
  | grep -Eq 'package_extract_file[[:space:]]*\([^)]*super\.img' \
  && bad "updater-script has package_extract_file for super.img" \
  || ok "updater-script has no package_extract_file for super.img"

# ------------------------------------------- 2. sizes and hashes in images.sha256
echo
echo "2. images.sha256 against the files in the zip"
SUM=$TMP/images.sha256
if unzip -p "$ZIP" images.sha256 > "$SUM" 2>/dev/null && [ -s "$SUM" ]; then
  n_lines=0
  while read -r sha sz name; do
    [ -n "${name:-}" ] || continue
    zs=$(zsize "$name")
    if [ -z "$zs" ]; then
      bad "images.sha256 lists $name, the zip has no such file"
      continue
    fi
    n_lines=$((n_lines + 1))
    [ "$sz" = "$zs" ] && ok "images.sha256 size matches $name ($sz bytes)" \
      || bad "images.sha256 says $name is $sz bytes, the zip holds $zs bytes"
    real=$(unzip -p "$ZIP" "$name" | sha256sum | cut -d' ' -f1)
    [ "$real" = "$sha" ] && ok "sha256 of $name matches images.sha256" \
      || bad "sha256 of $name is $real, images.sha256 says $sha"
  done < "$SUM"
  [ "$n_lines" -gt 0 ] || bad "images.sha256 names no file that is in the zip"
else
  bad "cannot read images.sha256"
fi

# ------------------------------------------------------- 3. FLASH-INFO.txt
echo
echo "3. FLASH-INFO.txt against the zip"
FI=$TMP/flash-info.txt
if unzip -p "$ZIP" FLASH-INFO.txt > "$FI" 2>/dev/null && [ -s "$FI" ]; then
  grep -qx 'FORMAT=1' "$FI" && ok "FLASH-INFO.txt: FORMAT=1" \
    || bad "FLASH-INFO.txt: FORMAT is not 1"
  grep -qx 'VERSION=v1-hyperos4' "$FI" && ok "FLASH-INFO.txt: VERSION=v1-hyperos4" \
    || bad "FLASH-INFO.txt: VERSION is not v1-hyperos4"
  grep -qx 'GROUP_NAME=main' "$FI" && ok "FLASH-INFO.txt: GROUP_NAME=main" \
    || bad "FLASH-INFO.txt: GROUP_NAME is not main"
  grep -qx 'PARTITION_COUNT=6' "$FI" && ok "FLASH-INFO.txt: PARTITION_COUNT=6" \
    || bad "FLASH-INFO.txt: PARTITION_COUNT is not 6"
  grep -qx 'SUPER_PARTITION=9437184000' "$FI" && ok "FLASH-INFO.txt: SUPER_PARTITION=9437184000" \
    || bad "FLASH-INFO.txt: SUPER_PARTITION is not 9437184000"
  grep -qx 'SUPER_IMAGE=9382658048' "$FI" && ok "FLASH-INFO.txt: SUPER_IMAGE=9382658048" \
    || bad "FLASH-INFO.txt: SUPER_IMAGE is not 9382658048"
  grep -qx 'GROUP_MAX=9435086848' "$FI" && ok "FLASH-INFO.txt: GROUP_MAX=9435086848" \
    || bad "FLASH-INFO.txt: GROUP_MAX is not 9435086848"

  n_part=$(grep -c '^PARTITION ' "$FI")
  [ "$n_part" = 6 ] && ok "FLASH-INFO.txt: six PARTITION lines" \
    || bad "FLASH-INFO.txt: $n_part PARTITION lines, want 6"
  names=$(awk '$1 == "PARTITION" { print $2 }' "$FI" | sort | tr '\n' ' ')
  want_names='mi_ext odm product system system_ext vendor '
  [ "$names" = "$want_names" ] && ok "FLASH-INFO.txt: six partition names match the super table" \
    || bad "FLASH-INFO.txt: partition names are '$names', want '$want_names'"
  awk '$1 == "PARTITION" { if ($3 !~ /^[0-9]+$/ || $3 == 0) bad=1; s += $3 }
       END { if (bad) exit 1; if (s > 9435086848) exit 1; print s }' "$FI" > "$TMP/psum"
  if [ "$(cat "$TMP/psum")" = 6793723904 ]; then
    ok "FLASH-INFO.txt: partition sizes sum to 6793723904 bytes, below GROUP_MAX"
  else
    bad "FLASH-INFO.txt: partition sizes sum to $(cat "$TMP/psum"), want 6793723904"
  fi
  for n in super boot dtbo; do
    line=$(awk -v n="$n.img" '$1 == n && $3 == "bytes" { print $2, $5; exit }' "$FI")
    fsz=${line%% *}; fsha=${line##* }
    zs=$(zsize "$n.img")
    zsha=$(unzip -p "$ZIP" "$n.img" | sha256sum | cut -d' ' -f1)
    if [ "$fsz" = "$zs" ] && [ "$fsha" = "$zsha" ]; then
      ok "FLASH-INFO.txt: $n.img size and SHA-256 match the zip"
    else
      bad "FLASH-INFO.txt: $n.img does not match the zip ($zs bytes, $zsha)"
    fi
  done
  if grep -Eiq 'before publication|pre[ -]?publication|prépublication' "$FI"; then
    bad "FLASH-INFO.txt carries prepublication wording"
  else
    ok "FLASH-INFO.txt has no prepublication wording"
  fi
else
  bad "cannot read FLASH-INFO.txt"
fi

# ------------------------------------------- 4. the recorded numbers of the build
echo
echo "4. Numbers recorded by the published docs (docs/DOWNLOAD.md)"
# docs/DOWNLOAD.md documents both releases. Read the Global table under its
# own heading so the China section cannot supply these numbers.
GLOBAL_DOC=$(awk '/^## Global release/{f=1} f' "$DOWNLOAD")
if [ -z "$GLOBAL_DOC" ]; then GLOBAL_DOC=$(cat "$DOWNLOAD"); fi
doc_size=$(printf '%s\n' "$GLOBAL_DOC" | sed -n 's/^| Size | \([0-9][0-9 ]*\) bytes |$/\1/p' | head -1 | tr -d ' ')
doc_sha=$(printf '%s\n' "$GLOBAL_DOC" | sed -n 's/^| SHA-256 | `\([0-9a-f]\{64\}\)` |$/\1/p' | head -1)
[ -n "$doc_size" ] && ok "docs/DOWNLOAD.md records $doc_size bytes" \
  || warn "docs/DOWNLOAD.md records no size"
[ -n "$doc_sha" ] && ok "docs/DOWNLOAD.md records sha256 $doc_sha" \
  || warn "docs/DOWNLOAD.md records no sha256"

SIZE=$(stat -c%s "$ZIP" 2>/dev/null || echo 0)
SHA=$(sha256sum "$ZIP" | cut -d' ' -f1)
printf '  zip %s bytes, sha256 %s\n' "$SIZE" "$SHA"

if [ -n "$ASIZE" ]; then SRC_SIZE="--announced-size"; WANT_SIZE=$ASIZE; else SRC_SIZE="docs/DOWNLOAD.md"; WANT_SIZE=$doc_size; fi
if [ -n "$ASHA" ]; then SRC_SHA="--announced-sha256"; WANT_SHA=$ASHA; else SRC_SHA="docs/DOWNLOAD.md"; WANT_SHA=$doc_sha; fi
case "$WANT_SIZE" in
  ''|*[!0-9]*) bad "no announced size to compare with"; WANT_SIZE="" ;;
esac
case "$WANT_SHA" in
  ''|*[!0-9a-f]*) bad "no announced SHA256 to compare with"; WANT_SHA="" ;;
  *) [ ${#WANT_SHA} = 64 ] || { bad "the announced SHA256 is not 64 hex characters"; WANT_SHA=""; } ;;
esac

echo
echo "5. The zip against the announcement"
if [ -n "$WANT_SIZE" ]; then
  if [ "$SIZE" = "$WANT_SIZE" ]; then
    ok "size: $SIZE bytes, as announced by $SRC_SIZE"
  else
    if [ "$SIZE" -gt "$WANT_SIZE" ]; then d=$((SIZE - WANT_SIZE)); else d=$((WANT_SIZE - SIZE)); fi
    bad "size: $SRC_SIZE announces $WANT_SIZE bytes, the zip is $SIZE bytes ($d bytes differ)"
  fi
fi
if [ -n "$WANT_SHA" ]; then
  if [ "$SHA" = "$WANT_SHA" ]; then
    ok "sha256: $SHA, as announced by $SRC_SHA"
  else
    bad "sha256: $SRC_SHA announces $WANT_SHA, the file is $SHA"
  fi
fi
if [ -n "$ASIZE" ] && [ -n "$doc_size" ] && [ "$ASIZE" != "$doc_size" ]; then
  bad "docs/DOWNLOAD.md size $doc_size differs from --announced-size $ASIZE"
fi
if [ -n "$ASHA" ] && [ -n "$doc_sha" ] && [ "$ASHA" != "$doc_sha" ]; then
  bad "docs/DOWNLOAD.md sha256 $doc_sha differs from --announced-sha256 $ASHA"
fi

echo
if [ "$FAIL" -gt 0 ]; then
  echo "VERIFY: REFUS - $FAIL blocking problem(s). Do not publish this zip."
  note ""
  note "VERIFY: REFUS - $FAIL blocking problem(s)."
  exit 1
fi
echo "VERIFY: PASS - the zip, its metadata and the announcement agree"
note ""
note "VERIFY: PASS - metadata, size and SHA256 agree with the announcement."
mkdir -p "$(dirname "$ENV_OUT")"
printf 'SIZE=%s\nSHA256=%s\n' "$SIZE" "$SHA" > "$ENV_OUT"
exit 0
