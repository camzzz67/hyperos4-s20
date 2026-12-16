#!/usr/bin/env bash
# audit-zip.sh - release audit for the HyperOS 4 TWRP zip of the Galaxy S20 x1s.
#
# Usage:
#   bash tools/audit-zip.sh work/HyperOS4-S20.zip
#   bash tools/audit-zip.sh work/HyperOS4-S20.zip --deep
#
# --deep is accepted for compatibility with the legacy invocation; the
# semantic checks always read the needed partitions from the zip.
#
# The audit never touches a phone and never writes a partition. It reads the zip,
# checks the shell installer, the required entries, the image hashes, and the
# super size limit. It also refuses a zip whose update-binary decompresses an
# entry into /tmp, and one whose update-binary is not the copy from assets/.
# Section 6 reads the zip alone, without images.sha256, with
# tools/audit/semantic-audit.py: tethering APEX signature and certificate, BPF
# patch offsets, vendor ELF NEEDED resolution, SELinux rules for the five HAL
# interfaces, mi_ext branding, boot first-stage fstab, and the six-partition
# super table.
#
# Exit codes: 0 PASS, 1 REFUS, 2 bad usage or unreadable zip.

set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
ZIP=""
DEEP=0
SUPER_MAX=9437184000
BOOT_MAX=61865984
DTBO_MAX=8388608

while [ $# -gt 0 ]; do
  case "$1" in
    --deep) DEEP=1; shift ;;
    -h|--help) echo "usage: $(basename "$0") [--deep] <zip>"; exit 0 ;;
    -*) echo "audit-zip.sh: unknown option: $1"; echo "usage: $(basename "$0") [--deep] <zip>"; exit 2 ;;
    *) if [ -z "$ZIP" ]; then ZIP=$1; shift; else
         echo "audit-zip.sh: unexpected argument: $1"; echo "usage: $(basename "$0") [--deep] <zip>"; exit 2
       fi ;;
  esac
done
if [ -z "$ZIP" ]; then
  echo "usage: $(basename "$0") [--deep] <zip>"
  exit 2
fi
[ -f "$ZIP" ] || { echo "audit-zip.sh: no such file: $ZIP"; exit 2; }
for t in unzip sha256sum stat awk od head python3; do
  command -v "$t" >/dev/null 2>&1 || { echo "audit-zip.sh: $t is required"; exit 2; }
done

# The semantic checks unpack the needed partitions (about 4 GiB). Put the
# temporary directory on the file system of the zip, or use AUDIT_TMPDIR.
TMPBASE=${AUDIT_TMPDIR:-$(cd "$(dirname "$ZIP")" && pwd)}
TMP=$(mktemp -d "$TMPBASE/.audit-zip.XXXXXX" 2>/dev/null) || TMP=$(mktemp -d) || exit 2
trap 'rm -rf "$TMP"' EXIT

OK=0
FAIL=0
ok()  { OK=$((OK + 1));   printf '  [ OK ]  %s\n' "$*"; }
bad() { FAIL=$((FAIL + 1)); printf '  [REFUS] %s\n' "$*"; }

zcount() {
  unzip -Z1 "$ZIP" 2>/dev/null | awk -v n="$1" '$0 == n { c++ } END { print c + 0 }'
}
zsize() {
  unzip -l "$ZIP" 2>/dev/null | awk -v n="$1" '$1 ~ /^[0-9]+$/ && $NF == n { print $1; exit }'
}

echo
echo "AUDIT OF $ZIP"
echo "zip: $(stat -c%s "$ZIP") bytes"
echo

# ----------------------------------------------------------- 1. required files
echo "1. Required entries"
REQ="super.img boot.img dtbo.img images.sha256 check-super.sh install-logical.sh FLASH-INFO.txt META-INF/com/google/android/update-binary META-INF/com/google/android/updater-script"
for f in $REQ; do
  c=$(zcount "$f")
  if [ "$c" = 0 ]; then
    bad "missing $f"
  elif [ "$c" -gt 1 ]; then
    bad "$f appears $c times in the zip"
  else
    sz=$(zsize "$f")
    if [ -z "$sz" ] || [ "$sz" -le 0 ]; then
      bad "$f is empty"
    else
      ok "$f present ($sz bytes)"
    fi
  fi
done

# ------------------------------------------------------- 2. update-binary
echo
echo "2. Installer update-binary"
UB=$TMP/update-binary
unzip -p "$ZIP" META-INF/com/google/android/update-binary > "$UB" 2>/dev/null || true
if [ ! -s "$UB" ]; then
  bad "cannot read META-INF/com/google/android/update-binary"
else
  usize=$(stat -c%s "$UB")
  if [ "$usize" -lt 10000 ]; then
    ok "update-binary is $usize bytes (less than 10 000)"
  else
    bad "update-binary is $usize bytes (must be less than 10 000)"
  fi
  first=$(head -n 1 "$UB" | tr -d '\r')
  if [ "$first" = '#!/sbin/sh' ]; then
    ok "first line is #!/sbin/sh"
  else
    bad "first line is not #!/sbin/sh: '$first'"
  fi
  sed 's/#.*$//' "$UB" > "$TMP/ub.code"
  if grep -q 'install-logical.sh' "$TMP/ub.code"; then
    if grep -Eq '(^|[^A-Za-z0-9_])sh([[:space:]]+-c|[[:space:]]+[^[:space:]]+\.sh)|(^|[^0-9])>[^>]*\|[[:space:]]*sh' "$TMP/ub.code"; then
      ok "update-binary calls install-logical.sh"
    else
      bad "update-binary names install-logical.sh but does not run it with sh"
    fi
  else
    bad "update-binary does not call install-logical.sh"
  fi
  if [ -f "$ROOT/assets/update-binary" ]; then
    ours=$(sha256sum "$ROOT/assets/update-binary" | awk '{print $1}')
    theirs=$(sha256sum "$UB" | awk '{print $1}')
    if [ "$ours" = "$theirs" ]; then
      ok "update-binary is the repository copy from assets/update-binary"
    else
      bad "update-binary is not the repository copy from assets/update-binary (sha256 $theirs, want $ours)"
    fi
  else
    bad "repository asset assets/update-binary is missing; cannot check the installer copy"
  fi

  # Refuse any update-binary that decompresses a zip entry into /tmp.
  BADTMP=0
  if grep -nE '^[[:space:]]*(cd|pushd)[[:space:]]+/tmp(/|[[:space:]]|$)' "$TMP/ub.code" >/dev/null; then
    bad "update-binary changes directory to /tmp"
    BADTMP=1
  fi
  while IFS= read -r line; do
    ln=${line%%:*}
    text=${line#*:}
    if printf '%s\n' "$text" | grep -Eq '(^|[^A-Za-z0-9_])(unzip|gunzip|tar|7z|bsdtar)([[:space:]]|$)'; then
      if printf '%s\n' "$text" | grep -Eq '/tmp(/|[[:space:]]|["'"'"']|$)|-d[[:space:]]*/tmp|(>|>>)[[:space:]]*/tmp'; then
        bad "update-binary line $ln decompresses into /tmp: $text"
        BADTMP=1
      fi
    fi
  done < <(grep -n . "$TMP/ub.code")
  if [ "$BADTMP" = 0 ]; then
    ok "update-binary does not decompress any entry into /tmp"
  fi
fi

# ------------------------------------------------- 3. updater-script and no
# package_extract_file for super.img
echo
echo "3. updater-script stub and package_extract_file"
US=$TMP/updater-script
unzip -p "$ZIP" META-INF/com/google/android/updater-script > "$US" 2>/dev/null || true
if [ ! -s "$US" ]; then
  bad "cannot read META-INF/com/google/android/updater-script"
else
  sed 's/#.*$//' "$US" > "$TMP/us.code"
  sed 's/#.*$//' "$UB" > "$TMP/ub.code" 2>/dev/null || true
  if grep -Eq 'package_extract_file[^;]*(super\.img)|super\.img[^;]*package_extract_file' "$TMP/us.code" "$TMP/ub.code"; then
    bad "package_extract_file is used for super.img"
  else
    ok "no package_extract_file for super.img"
  fi
fi

# ----------------------------------------------------------- 4. image hashes
echo
echo "4. Image hashes and sizes"
MAN=$TMP/images.sha256
if ! unzip -p "$ZIP" images.sha256 > "$MAN" 2>/dev/null || [ ! -s "$MAN" ]; then
  bad "cannot read images.sha256"
else
  seen=""
  badman=0
  while read -r sha b c d; do
    case "${sha:-}" in ''|'#'*) continue ;; esac
    # Accept both "sha256  size  name" and "sha256  name".
    if [ -n "${d:-}" ]; then name=$d; sz=$b
    elif [ -n "${c:-}" ]; then name=$c; sz=$b
    else name=$b; sz=""
    fi
    case "$sha" in
      *[!0-9a-f]*) bad "images.sha256 has a non-hex digest: $sha"; badman=1; continue ;;
    esac
    [ "${#sha}" -eq 64 ] || { bad "images.sha256 has a digest that is not 64 characters for $name"; badman=1; continue; }
    if [ -z "${name:-}" ]; then
      bad "images.sha256 has a malformed line"
      badman=1
      continue
    fi
    seen="$seen $name"
    zs=$(zsize "$name")
    if [ -z "$zs" ]; then
      bad "images.sha256 lists $name, but the zip has no such entry"
      badman=1
      continue
    fi
    if [ -n "$sz" ] && [ "$sz" != "$zs" ]; then
      bad "images.sha256 says $name is $sz bytes, the zip holds $zs bytes"
      badman=1
    fi
    got=$(unzip -p "$ZIP" "$name" 2>/dev/null | sha256sum | awk '{print $1}')
    if [ "$got" = "$sha" ]; then
      ok "sha256 of $name matches images.sha256 ($got)"
    else
      bad "sha256 of $name is $got, images.sha256 says $sha"
      badman=1
    fi
  done < "$MAN"
  for img in super.img boot.img dtbo.img; do
    case " $seen " in
      *" $img "*) ;;
      *) bad "images.sha256 has no line for $img"; badman=1 ;;
    esac
  done
  [ "$badman" = 0 ] && ok "images.sha256 has a valid digest and size for super, boot and dtbo"
fi

SUPER_SZ=$(zsize super.img)
if [ -n "$SUPER_SZ" ]; then
  if [ "$SUPER_SZ" -le "$SUPER_MAX" ]; then
    ok "super.img is $SUPER_SZ bytes, at most $SUPER_MAX ($(( (SUPER_MAX - SUPER_SZ) / 1048576 )) MiB margin)"
  else
    bad "super.img is $SUPER_SZ bytes, over the $SUPER_MAX-byte super partition"
  fi
  # Shape checks: raw image and liblp geometry at offset 4096.
  unzip -p "$ZIP" super.img 2>/dev/null | head -c 8192 > "$TMP/super.head" || true
  if [ "$(stat -c%s "$TMP/super.head" 2>/dev/null || echo 0)" -lt 8192 ]; then
    bad "cannot read the first 8192 bytes of super.img"
  else
    first=$(od -An -tx1 -v -N 4 "$TMP/super.head" | tr -d ' \n')
    magic=$(od -An -tx1 -v -j 4096 -N 4 "$TMP/super.head" | tr -d ' \n')
    if [ "$first" = "3aff26ed" ]; then
      bad "super.img is sparse, not raw"
    else
      ok "super.img is raw (first bytes $first)"
    fi
    if [ "$magic" = "67446c61" ]; then
      ok "liblp geometry magic gDla at offset 4096"
    else
      bad "no liblp geometry magic at offset 4096 (found '$magic')"
    fi
  fi
fi
BOOT_SZ=$(zsize boot.img)
[ -n "$BOOT_SZ" ] && if [ "$BOOT_SZ" -le "$BOOT_MAX" ]; then
  ok "boot.img is $BOOT_SZ bytes, fits the $BOOT_MAX-byte boot partition"
else
  bad "boot.img is $BOOT_SZ bytes, over the $BOOT_MAX-byte boot partition"
fi
DTBO_SZ=$(zsize dtbo.img)
[ -n "$DTBO_SZ" ] && if [ "$DTBO_SZ" -le "$DTBO_MAX" ]; then
  ok "dtbo.img is $DTBO_SZ bytes, fits the $DTBO_MAX-byte dtbo partition"
else
  bad "dtbo.img is $DTBO_SZ bytes, over the $DTBO_MAX-byte dtbo partition"
fi

# ------------------------------------------- 5. phone-side scripts and table
echo
echo "5. Installer scripts"
IL=$TMP/install-logical.sh
CS=$TMP/check-super.sh
unzip -p "$ZIP" install-logical.sh > "$IL" 2>/dev/null || true
unzip -p "$ZIP" check-super.sh > "$CS" 2>/dev/null || true
if [ -s "$IL" ]; then
  missing=""
  for part in system system_ext product mi_ext vendor odm; do
    grep -q "\b$part\b" "$IL" || missing="$missing $part"
  done
  if [ -z "$missing" ]; then
    ok "install-logical.sh names all six logical partitions"
  else
    bad "install-logical.sh does not name:$missing"
  fi
  if grep -q 'by-name/super' "$IL" && grep -q 'conv=fsync,notrunc' "$IL"; then
    ok "install-logical.sh writes super.img in one pass"
  else
    bad "install-logical.sh has no one-pass super write"
  fi
  if grep -q 'die 40' "$IL" && grep -q 'die 41' "$IL" && grep -q 'die 42' "$IL" \
     && grep -q 'die 43' "$IL" && grep -q 'die 44' "$IL" && grep -q 'die 45' "$IL" \
     && grep -q 'die 46' "$IL"; then
    ok "install-logical.sh carries super refusal codes 40 to 46"
  else
    bad "install-logical.sh misses a super refusal code in 40 to 46"
  fi
  if grep -q 'BK=/sdcard/HyperOS4-backup' "$IL"; then
    ok "install-logical.sh backup path is /sdcard/HyperOS4-backup"
  else
    bad "install-logical.sh does not use backup path /sdcard/HyperOS4-backup"
  fi
else
  bad "cannot read install-logical.sh"
fi
if [ -s "$CS" ]; then
  if grep -q "^EXPECTED=$SUPER_SZ$" "$CS"; then
    ok "check-super.sh expects the real super.img size ($SUPER_SZ bytes)"
  else
    bad "check-super.sh does not carry EXPECTED=$SUPER_SZ"
  fi
else
  bad "cannot read check-super.sh"
fi

# ------------------------------------------------- 6. semantic checks from zip
echo
echo "6. Semantic checks (read from the zip alone)"
SEM=$TMP/semantic.log
python3 "$ROOT/tools/audit/semantic-audit.py" "$ZIP" "$TMP/semantic" > "$SEM" 2> "$TMP/semantic.err" || true
if [ ! -s "$SEM" ]; then
  err=$(tail -n 3 "$TMP/semantic.err" 2>/dev/null | tr '\n' ' ')
  bad "semantic audit produced no result${err:+: $err}"
else
  while IFS=$'\t' read -r status name detail; do
    case "$status" in
      OK)  ok "$name${detail:+: $detail}" ;;
      BAD) bad "$name${detail:+: $detail}" ;;
    esac
  done < "$SEM"
fi

echo
if [ "$FAIL" -gt 0 ]; then
  echo "AUDIT: REFUS - $FAIL blocking problem(s), $OK check(s) passed"
  exit 1
fi
echo "AUDIT: PASS - $OK check(s) passed, 0 blocking problem(s)"
exit 0
