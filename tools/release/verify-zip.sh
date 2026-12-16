#!/usr/bin/env bash
# verify-zip.sh - refuse a HyperOS 4 China zip that does not match the
# repository scripts and documentation.
#
# It reads the zip and the repository docs. It never writes to a device and
# writes only the file given by --env-out (default reports/verify.env).
#
# Usage:
#   tools/release/verify-zip.sh work/HyperOS4-S20.zip
#   tools/release/verify-zip.sh work/HyperOS4-S20.zip --announced-size N --announced-sha256 <hex>
#   tools/release/verify-zip.sh work/HyperOS4-S20.zip --env-out /tmp/verify.env
#
# Announcement defaults: docs/ZIP-CHINA.txt (size, sha256, md5), written with
# the release docs. The zip and docs/RELEASE-HYPEROS4-CHINA.md must agree with
# those numbers.
#
# Exit code: 0 PASS, 1 REFUS, 2 bad usage.

set -uo pipefail

ZIP=""
ASIZE=""
ASHA=""
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
ENV_OUT="$ROOT/reports/verify.env"
WANT_VERSION="${EXPECTED_VERSION:-v1-hyperos4-china}"

usage() { sed -n '2,20p' "$0"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --announced-size)   ASIZE=${2:-}; shift 2 ;;
    --announced-sha256) ASHA=${2:-}; shift 2 ;;
    --env-out)          ENV_OUT=${2:-}; shift 2 ;;
    --root)             ROOT=${2:-}; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) if [ -z "$ZIP" ]; then ZIP=$1; shift; else
         echo "verify-zip.sh: unexpected argument: $1"; usage; exit 2
       fi ;;
  esac
done

[ -n "$ZIP" ] || { usage; exit 2; }
[ -f "$ZIP" ] || { echo "verify-zip.sh: no such file: $ZIP"; exit 2; }
for t in unzip sha256sum stat awk sed grep md5sum; do
  command -v "$t" >/dev/null 2>&1 || { echo "verify-zip.sh: $t is required"; exit 2; }
done

INSTALL="$ROOT/docs/INSTALL.md"
ZIPTXT="$ROOT/docs/ZIP-CHINA.txt"
RELDOC="$ROOT/docs/RELEASE-HYPEROS4-CHINA.md"
DLDOC="$ROOT/docs/DOWNLOAD.md"
for f in "$INSTALL" "$ZIPTXT" "$RELDOC" "$DLDOC"; do
  [ -f "$f" ] || { echo "verify-zip.sh: no file: $f"; exit 2; }
done

TMP=$(mktemp -d) || exit 2
trap 'rm -rf "$TMP"' EXIT

SUMMARY=${GITHUB_STEP_SUMMARY:-}
note() { [ -n "$SUMMARY" ] && printf '%s\n' "$*" >> "$SUMMARY"; return 0; }
ok()   { printf '  [ OK ]  %s\n' "$*"; }
warn() { printf '  [WARN]  %s\n' "$*"; }
bad()  { FAIL=$((FAIL + 1)); printf '  [REFUS] %s\n' "$*"; }
FAIL=0

zsize() {
  unzip -l "$ZIP" 2>/dev/null | awk -v n="$1" '
    $1 ~ /^[0-9]+$/ && $NF == n { print $1; exit }'
}
zcount() {
  unzip -Z1 "$ZIP" 2>/dev/null | awk -v n="$1" '
    $0 == n { c++ } END { print c + 0 }'
}
sha_file() { sha256sum "$1" | awk '{print $1}'; }

echo
echo "VERIFY OF $ZIP"
echo

# ------------------------------------------------------------- 1. entries
echo "1. Required entries and installer shape"
NEED="super.img boot.img dtbo.img images.sha256 check-super.sh install-logical.sh FLASH-INFO.txt META-INF/com/google/android/update-binary META-INF/com/google/android/updater-script"
for f in $NEED; do
  c=$(zcount "$f")
  if [ "$c" = 0 ]; then
    bad "missing $f"
    continue
  fi
  [ "$c" -gt 1 ] && bad "$f appears $c times in the zip"
  zs=$(zsize "$f")
  if [ -n "$zs" ] && [ "$zs" -gt 0 ]; then
    ok "$f present ($zs bytes)"
  else
    bad "$f is empty"
  fi
done

UB="$TMP/update-binary"
unzip -p "$ZIP" META-INF/com/google/android/update-binary > "$UB" 2>/dev/null || : > "$UB"
UB_SZ=$(stat -c%s "$UB" 2>/dev/null || echo 0)
UB_LINE=$(head -n 1 "$UB" 2>/dev/null | tr -d '\r')
if [ ! -s "$UB" ]; then
  bad "META-INF/com/google/android/update-binary is missing or empty"
else
  [ "$UB_LINE" = '#!/sbin/sh' ] \
    && ok "update-binary starts with #!/sbin/sh" \
    || bad "update-binary starts with '$UB_LINE', not '#!/sbin/sh'"
  grep -qF 'install-logical.sh' "$UB" \
    && ok "update-binary calls install-logical.sh" \
    || bad "update-binary does not call install-logical.sh"
  if [ "$UB_SZ" -lt 10000 ]; then
    ok "update-binary is $UB_SZ bytes, under 10 000"
  else
    bad "update-binary is $UB_SZ bytes, 10 000 or more: it is not the shell installer"
  fi
fi

US="$TMP/updater-script"
unzip -p "$ZIP" META-INF/com/google/android/updater-script > "$US" 2>/dev/null || : > "$US"
if grep -Eq 'package_extract_file[^;]*(super\.img)|super\.img[^;]*package_extract_file' "$US" "$UB"; then
  bad "package_extract_file is used for super.img: TWRP would extract it in /tmp"
else
  ok "no package_extract_file for super.img in update-binary or updater-script"
fi

# --------------------------------------------------- 2. images.sha256
echo
echo "2. images.sha256 against the files in the zip"
SUM="$TMP/images.sha256"
if unzip -p "$ZIP" images.sha256 > "$SUM" 2>/dev/null && [ -s "$SUM" ]; then
  seen=""
  bad_sum=0
  while read -r sha sz name extra; do
    case "${sha:-}" in ''|'#'*) continue ;; esac
    if [ -n "${extra:-}" ] || [ -z "${name:-}" ]; then
      bad "images.sha256 has a malformed line: $sha ${sz:-} ${name:-} ${extra:-}"
      bad_sum=1
      continue
    fi
    case "$sha" in *[!0-9a-f]*) bad "images.sha256 has a non-hex digest: $sha"; bad_sum=1; continue ;; esac
    [ "${#sha}" -eq 64 ] || { bad "images.sha256 has a digest that is not 64 characters for $name"; bad_sum=1; continue; }
    case "$sz" in ''|*[!0-9]*) bad "images.sha256 has a non-numeric size for $name: $sz"; bad_sum=1; continue ;; esac
    seen="$seen $name"
    zs=$(zsize "$name")
    if [ -z "$zs" ]; then
      bad "images.sha256 lists $name, the zip has no such entry"
      bad_sum=1
      continue
    fi
    if [ "$sz" != "$zs" ]; then
      bad "images.sha256 says $name is $sz bytes, the zip holds $zs bytes"
      bad_sum=1
    fi
    got=$(unzip -p "$ZIP" "$name" 2>/dev/null | sha256sum | awk '{print $1}')
    if [ "$got" = "$sha" ]; then
      ok "sha256 of $name matches images.sha256 ($got)"
    else
      bad "sha256 of $name is $got, images.sha256 says $sha"
      bad_sum=1
    fi
  done < "$SUM"
  for img in super.img boot.img dtbo.img; do
    case " $seen " in
      *" $img "*) ;;
      *) bad "images.sha256 has no line for $img"; bad_sum=1 ;;
    esac
  done
  [ "$bad_sum" = 0 ] && ok "images.sha256 has a valid digest and size for super, boot and dtbo"
else
  bad "cannot read images.sha256"
fi

# -------------------------------------------------------- 3. FLASH-INFO
echo
echo "3. FLASH-INFO.txt against the files in the zip"
FI="$TMP/flash-info.txt"
unzip -p "$ZIP" FLASH-INFO.txt > "$FI" 2>/dev/null || : > "$FI"
SUPER_SZ=$(zsize super.img)
BOOT_SZ=$(zsize boot.img)
DTBO_SZ=$(zsize dtbo.img)
fi_get() {
  awk -F= -v k="$1" '
    $1 == k { n++; v = substr($0, length(k) + 2) }
    END { if (n != 1) exit 1; print v }' "$FI"
}
fi_num() {
  case "${1:-}" in ''|*[!0-9]*) return 1 ;; esac
  return 0
}
if [ ! -s "$FI" ]; then
  bad "cannot read FLASH-INFO.txt"
else
  if grep -inE 'prepubli|pre-publi|pre publi|not yet published|do not publish|publication draft|draft release' "$FI" >/dev/null; then
    bad "FLASH-INFO.txt contains prepublication wording"
  else
    ok "FLASH-INFO.txt has no prepublication wording"
  fi

  FI_FORMAT=$(fi_get FORMAT) || FI_FORMAT=""
  FI_VERSION=$(fi_get VERSION) || FI_VERSION=""
  FI_SUPER_PARTITION=$(fi_get SUPER_PARTITION) || FI_SUPER_PARTITION=""
  FI_SUPER_IMAGE=$(fi_get SUPER_IMAGE) || FI_SUPER_IMAGE=""
  FI_GROUP=$(fi_get GROUP_NAME) || FI_GROUP=""
  FI_GROUP_MAX=$(fi_get GROUP_MAX) || FI_GROUP_MAX=""
  FI_COUNT=$(fi_get PARTITION_COUNT) || FI_COUNT=""
  FI_BOOT_PARTITION=$(fi_get BOOT_PARTITION) || FI_BOOT_PARTITION=""
  FI_BOOT_IMAGE=$(fi_get BOOT_IMAGE) || FI_BOOT_IMAGE=""
  FI_DTBO_PARTITION=$(fi_get DTBO_PARTITION) || FI_DTBO_PARTITION=""
  FI_DTBO_IMAGE=$(fi_get DTBO_IMAGE) || FI_DTBO_IMAGE=""

  [ "$FI_FORMAT" = 1 ] && ok "FLASH-INFO FORMAT=1" || bad "FLASH-INFO FORMAT is '${FI_FORMAT:-absent}', want 1"
  [ "$FI_VERSION" = "$WANT_VERSION" ] && ok "FLASH-INFO VERSION=$FI_VERSION" \
    || bad "FLASH-INFO VERSION is '${FI_VERSION:-absent}', want $WANT_VERSION"
  [ "$FI_GROUP" = main ] && ok "FLASH-INFO GROUP_NAME=main" || bad "FLASH-INFO GROUP_NAME is '${FI_GROUP:-absent}', want main"
  [ "$FI_COUNT" = 6 ] && ok "FLASH-INFO PARTITION_COUNT=6" || bad "FLASH-INFO PARTITION_COUNT is '${FI_COUNT:-absent}', want 6"

  if [ "$FI_SUPER_PARTITION" = 9437184000 ]; then
    ok "FLASH-INFO SUPER_PARTITION=9437184000 (x1s super)"
  else
    bad "FLASH-INFO SUPER_PARTITION is '${FI_SUPER_PARTITION:-absent}', want 9437184000"
  fi
  if [ -n "$SUPER_SZ" ] && [ "$FI_SUPER_IMAGE" = "$SUPER_SZ" ]; then
    ok "FLASH-INFO SUPER_IMAGE=$SUPER_SZ matches super.img"
  else
    bad "FLASH-INFO SUPER_IMAGE is '${FI_SUPER_IMAGE:-absent}', super.img is '${SUPER_SZ:-absent}'"
  fi
  if [ "$FI_GROUP_MAX" = 9370075136 ]; then
    ok "FLASH-INFO GROUP_MAX=9370075136 (China super group)"
  else
    bad "FLASH-INFO GROUP_MAX is '${FI_GROUP_MAX:-absent}', want 9370075136"
  fi

  if [ "$FI_BOOT_PARTITION" = 61865984 ]; then
    ok "FLASH-INFO BOOT_PARTITION=61865984 (x1s boot)"
  else
    bad "FLASH-INFO BOOT_PARTITION is '${FI_BOOT_PARTITION:-absent}', want 61865984"
  fi
  if [ -n "$BOOT_SZ" ] && [ "$FI_BOOT_IMAGE" = "$BOOT_SZ" ]; then
    ok "FLASH-INFO BOOT_IMAGE=$BOOT_SZ matches boot.img"
  else
    bad "FLASH-INFO BOOT_IMAGE is '${FI_BOOT_IMAGE:-absent}', boot.img is '${BOOT_SZ:-absent}'"
  fi
  if [ "$FI_DTBO_PARTITION" = 8388608 ]; then
    ok "FLASH-INFO DTBO_PARTITION=8388608 (x1s dtbo)"
  else
    bad "FLASH-INFO DTBO_PARTITION is '${FI_DTBO_PARTITION:-absent}', want 8388608"
  fi
  if [ -n "$DTBO_SZ" ] && [ "$FI_DTBO_IMAGE" = "$DTBO_SZ" ]; then
    ok "FLASH-INFO DTBO_IMAGE=$DTBO_SZ matches dtbo.img"
  else
    bad "FLASH-INFO DTBO_IMAGE is '${FI_DTBO_IMAGE:-absent}', dtbo.img is '${DTBO_SZ:-absent}'"
  fi

  for pair in "boot:$FI_BOOT_IMAGE:$FI_BOOT_PARTITION" "dtbo:$FI_DTBO_IMAGE:$FI_DTBO_PARTITION"; do
    pname=${pair%%:*}; rest=${pair#*:}; img=${rest%%:*}; part=${rest#*:}
    if fi_num "$img" && fi_num "$part" && [ "$img" -le "$part" ]; then
      ok "FLASH-INFO $pname image ($img bytes) fits its partition ($part bytes)"
    else
      bad "FLASH-INFO $pname image '$img' / partition '$part' are invalid or the image is too large"
    fi
  done

  FI_PARTS=$(awk '$1 == "PARTITION" { if (NF != 3 || seen[$2]++) bad = 1; else { print $2 "=" $3; n++ } } END { if (bad || n != 6) exit 1 }' "$FI") || {
    FI_PARTS=""
    bad "FLASH-INFO must list exactly six PARTITION name size lines"
  }
  if [ -n "$FI_PARTS" ]; then
    sum=0
    bad_parts=0
    for want in "system:970981376" "system_ext:804257792" "product:5522849792" "mi_ext:458227712" "vendor:250609664" "odm:1048576"; do
      pname=${want%%:*}; expect=${want#*:}
      got=$(printf '%s\n' "$FI_PARTS" | awk -F= -v p="$pname" '$1 == p { print $2; exit }')
      if ! fi_num "$got"; then
        bad "FLASH-INFO PARTITION $pname is missing or non-numeric"
        bad_parts=1
      elif [ "$got" != "$expect" ]; then
        bad "FLASH-INFO PARTITION $pname is $got bytes, want $expect (China table)"
        bad_parts=1
      else
        sum=$((sum + got))
      fi
    done
    if [ "$bad_parts" = 0 ] && fi_num "$FI_GROUP_MAX" && [ "$sum" -le "$FI_GROUP_MAX" ]; then
      ok "FLASH-INFO six China partition sizes sum to $sum bytes (<= GROUP_MAX $FI_GROUP_MAX)"
    elif [ "$bad_parts" = 0 ]; then
      bad "FLASH-INFO partition sizes sum to $sum bytes, over GROUP_MAX $FI_GROUP_MAX"
    fi
  fi

  # Human image lines must also agree with the zip and images.sha256.
  for n in super.img boot.img dtbo.img; do
    hsz=$(awk -v n="$n" '$1 == n && $3 == "bytes" { print $2; exit }' "$FI")
    hsha=$(awk -v n="$n" '$1 == n && $3 == "bytes" && $4 == "SHA-256" { print $5; exit }' "$FI")
    zs=$(zsize "$n")
    msha=$(awk -v n="$n" '$3 == n { print $1; exit }' "$SUM" 2>/dev/null)
    if [ -n "$hsz" ] && [ "$hsz" = "$zs" ] && [ -n "$hsha" ] && [ "$hsha" = "$msha" ]; then
      ok "FLASH-INFO human line for $n matches the zip and images.sha256"
    else
      bad "FLASH-INFO human line for $n differs from the zip or images.sha256 (size '$hsz' vs '$zs', sha '$hsha' vs '$msha')"
    fi
  done
fi

# ------------------------------------------------- 4. repository scripts
echo
echo "4. Installer scripts against the repository assets (size and SHA-256)"
check_exact_asset() {
  entry=$1 asset=$2 tag=$3
  if [ ! -f "$asset" ]; then
    bad "repository asset missing: $asset"
    return
  fi
  local tmp="$TMP/asset.$$.tmp" got_sz got_sha ref_sz ref_sha
  unzip -p "$ZIP" "$entry" > "$tmp" 2>/dev/null || : > "$tmp"
  if [ ! -s "$tmp" ]; then
    bad "$entry is missing or empty in the zip (cannot compare with $asset)"
    return
  fi
  got_sz=$(stat -c%s "$tmp"); got_sha=$(sha_file "$tmp")
  ref_sz=$(stat -c%s "$asset"); ref_sha=$(sha_file "$asset")
  if [ "$got_sz" = "$ref_sz" ] && [ "$got_sha" = "$ref_sha" ]; then
    ok "$tag $entry matches $asset: size $got_sz, sha256 $got_sha"
  else
    bad "$tag $entry differs from $asset: zip size $got_sz sha256 $got_sha, repo size $ref_sz sha256 $ref_sha"
  fi
}
check_exact_asset install-logical.sh "$ROOT/assets/install-logical.sh" "script 1/3"
check_exact_asset META-INF/com/google/android/update-binary "$ROOT/assets/update-binary" "script 2/3"
check_exact_asset META-INF/com/google/android/updater-script "$ROOT/assets/updater-script" "script 3/3"

CS_ASSET="$ROOT/assets/check-super.sh"
CS_ZIP="$TMP/check-super.sh"
unzip -p "$ZIP" check-super.sh > "$CS_ZIP" 2>/dev/null || : > "$CS_ZIP"
if [ -s "$CS_ZIP" ] && [ -f "$CS_ASSET" ] && [ -n "$SUPER_SZ" ]; then
  sed "s/^EXPECTED=EXPECTED_BYTES\$/EXPECTED=$SUPER_SZ/" "$CS_ASSET" > "$TMP/check-super.rendered.sh"
  if ! grep -q "^EXPECTED=$SUPER_SZ\$" "$TMP/check-super.rendered.sh"; then
    bad "cannot render $CS_ASSET with EXPECTED=$SUPER_SZ"
  else
    got_sz=$(stat -c%s "$CS_ZIP"); got_sha=$(sha_file "$CS_ZIP")
    ref_sz=$(stat -c%s "$TMP/check-super.rendered.sh"); ref_sha=$(sha_file "$TMP/check-super.rendered.sh")
    if grep -q "^EXPECTED=$SUPER_SZ\$" "$CS_ZIP" && [ "$got_sz" = "$ref_sz" ] && [ "$got_sha" = "$ref_sha" ]; then
      ok "check-super.sh matches rendered assets/check-super.sh: size $got_sz, sha256 $got_sha"
    else
      bad "check-super.sh differs from rendered assets/check-super.sh: zip size $got_sz sha256 $got_sha, repo size $ref_sz sha256 $ref_sha"
    fi
  fi
  if grep -q 'by-name/boot' "$CS_ZIP" && grep -q 'by-name/dtbo' "$CS_ZIP" \
     && grep -q 'BOOT_PARTITION' "$CS_ZIP" && grep -q 'DTBO_PARTITION' "$CS_ZIP"; then
    ok "check-super.sh checks the real boot and dtbo partitions and FLASH-INFO sizes before writing"
  else
    bad "check-super.sh does not check both boot and dtbo partitions and sizes"
  fi
  missing_codes=""
  for code in 16 17 18 19 20 21; do
    grep -q "exit $code" "$CS_ZIP" || missing_codes="$missing_codes $code"
  done
  if [ -z "$missing_codes" ]; then
    ok "check-super.sh carries boot/dtbo refusal codes 16 to 21"
  else
    bad "check-super.sh misses boot/dtbo refusal code(s):$missing_codes"
  fi
else
  bad "cannot compare check-super.sh with assets/check-super.sh"
fi

# ------------------------------------------ 5. docs and announcement record
echo
echo "5. Recorded numbers and documentation"
doc_size=""; doc_sha=""; doc_md5=""
if [ -f "$ZIPTXT" ]; then
  doc_size=$(sed -n 's/^size: *\([0-9]\{1,\}\)$/\1/p' "$ZIPTXT" | head -1)
  doc_sha=$(sed -n 's/^sha256: *\([0-9a-f]\{64\}\)$/\1/p' "$ZIPTXT" | head -1)
  doc_md5=$(sed -n 's/^md5: *\([0-9a-f]\{32\}\)$/\1/p' "$ZIPTXT" | head -1)
fi
[ -n "$doc_size" ] && ok "docs/ZIP-CHINA.txt records $doc_size bytes" || bad "docs/ZIP-CHINA.txt records no size"
[ -n "$doc_sha" ] && ok "docs/ZIP-CHINA.txt records sha256 $doc_sha" || bad "docs/ZIP-CHINA.txt records no sha256"
[ -n "$doc_md5" ] && ok "docs/ZIP-CHINA.txt records md5 $doc_md5" || bad "docs/ZIP-CHINA.txt records no md5"

SIZE=$(stat -c%s "$ZIP" 2>/dev/null || echo 0)
SHA=$(sha256sum "$ZIP" | cut -d' ' -f1)
MD5=$(md5sum "$ZIP" | cut -d' ' -f1)
printf '  zip %s bytes, sha256 %s, md5 %s\n' "$SIZE" "$SHA" "$MD5"
if [ -n "$doc_md5" ] && [ "$doc_md5" != "$MD5" ]; then
  bad "docs/ZIP-CHINA.txt md5 is $doc_md5, the zip is $MD5"
fi

if [ -f "$RELDOC" ]; then
  grep -q 'v1-hyperos4-china' "$RELDOC" && ok "docs/RELEASE-HYPEROS4-CHINA.md names tag v1-hyperos4-china" \
    || bad "docs/RELEASE-HYPEROS4-CHINA.md does not name tag v1-hyperos4-china"
  grep -qi 'never booted' "$RELDOC" && ok "docs/RELEASE-HYPEROS4-CHINA.md states the ROM never booted on a phone" \
    || bad "docs/RELEASE-HYPEROS4-CHINA.md lacks the never-booted warning"
  grep -q 'OS4.0.8.0.XPCCNXM' "$RELDOC" && ok "docs/RELEASE-HYPEROS4-CHINA.md names the China base OS4.0.8.0.XPCCNXM" \
    || bad "docs/RELEASE-HYPEROS4-CHINA.md does not name the China base OS4.0.8.0.XPCCNXM"
  if grep -q "$SHA" "$RELDOC" && tr -d ' ' < "$RELDOC" | grep -q "${SIZE}bytes"; then
    ok "docs/RELEASE-HYPEROS4-CHINA.md carries the zip size and SHA-256"
  else
    bad "docs/RELEASE-HYPEROS4-CHINA.md does not carry the zip size and SHA-256"
  fi
  if grep -Eq 'https://gofile\.io/d/[A-Za-z0-9]+' "$RELDOC"; then
    ok "docs/RELEASE-HYPEROS4-CHINA.md carries a GoFile link"
  else
    bad "docs/RELEASE-HYPEROS4-CHINA.md has no GoFile link"
  fi
else
  bad "docs/RELEASE-HYPEROS4-CHINA.md is missing"
fi
if [ -f "$DLDOC" ]; then
  if grep -q 'v1-hyperos4-china' "$DLDOC" && grep -q "$SHA" "$DLDOC"; then
    ok "docs/DOWNLOAD.md lists v1-hyperos4-china with the zip SHA-256"
  else
    bad "docs/DOWNLOAD.md does not list v1-hyperos4-china with the zip SHA-256"
  fi
else
  bad "docs/DOWNLOAD.md is missing"
fi

if [ -n "$ASIZE" ]; then SRC_SIZE="--announced-size"; WANT_SIZE=$ASIZE; else SRC_SIZE="docs/ZIP-CHINA.txt"; WANT_SIZE=$doc_size; fi
if [ -n "$ASHA" ]; then SRC_SHA="--announced-sha256"; WANT_SHA=$ASHA; else SRC_SHA="docs/ZIP-CHINA.txt"; WANT_SHA=$doc_sha; fi

case "$WANT_SIZE" in
  ''|*[!0-9]*) bad "no announced size to compare with"; WANT_SIZE="" ;;
esac
case "$WANT_SHA" in
  ''|*[!0-9a-f]*) bad "no announced SHA256 to compare with"; WANT_SHA="" ;;
  *) [ "${#WANT_SHA}" = 64 ] || { bad "the announced SHA256 is not 64 hex characters"; WANT_SHA=""; } ;;
esac

echo
echo "6. The zip against the announcement"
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

echo
if [ "$FAIL" -gt 0 ]; then
  echo "VERIFY: REFUS - $FAIL blocking problem(s). Do not publish this zip."
  note ""
  note "VERIFY: REFUS - $FAIL blocking problem(s). Nothing is published."
  exit 1
fi
echo "VERIFY: PASS - the zip, its scripts and the announcement agree"
note ""
note "VERIFY: PASS - metadata, scripts, size and SHA256 agree with the announcement."
if [ -n "$ENV_OUT" ]; then
  mkdir -p "$(dirname "$ENV_OUT")" || true
  printf 'SIZE=%s\nSHA256=%s\nMD5=%s\n' "$SIZE" "$SHA" "$MD5" > "$ENV_OUT"
fi
exit 0
