#!/usr/bin/env bash
# selftest.sh - prove that the audit tools say PASS and REFUS at the right time.
#
# Builds two small fake zips for the TEST device of devices.conf:
#   good.zip  writes super, boot and dtbo, with a size check before the write
#   bad.zip   calls update_dynamic_partitions and writes vbmeta
# Then it runs the analyzer. No phone, no 9 GiB file.

set -uo pipefail

DIR=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$DIR/../.." && pwd)
CONF=$DIR/devices.conf
TMP=$(mktemp -d) || exit 2
trap 'rm -rf "$TMP"' EXIT

FAILS=0
say() { printf '%s\n' "$*"; }
pass() { say "  [ OK ]  $*"; }
fail() { FAILS=$((FAILS + 1)); say "  [FAIL]  $*"; }

getval() {
  awk -v d=TEST -v k="$1" '
    $1 == d { for (i = 2; i <= NF; i++) {
                split($i, p, "="); if (p[1] == k) { print p[2]; exit } } }
  ' "$CONF"
}
SUPER=$(getval super)
BOOT=$(getval boot)
DTBO=$(getval dtbo)
MINFREE=$(getval min_free)
IMG=$(( SUPER - MINFREE ))

# ---------------------------------------------------------------- fake images
make_super() { # path size
  truncate -s "$2" "$1"
  # liblp geometry at 4096: magic gDla, then a metadata header magic nearby.
  printf '\x67\x44\x6c\x61' | dd of="$1" bs=1 seek=4096 conv=notrunc status=none
  printf '\x30\x50\x4c\x41' | dd of="$1" bs=1 seek=8192 conv=notrunc status=none
}
sha() { sha256sum "$1" | cut -d' ' -f1; }

build_zip() { # dir, script, destzip
  local d=$1 script=$2 out=$3
  rm -rf "$d"; mkdir -p "$d/META-INF/com/google/android"
  make_super "$d/super.img" "$IMG"
  truncate -s "$BOOT" "$d/boot.img"
  truncate -s "$DTBO" "$d/dtbo.img"
  printf 'fake update-binary\n' > "$d/META-INF/com/google/android/update-binary"
  printf '%s\n' "$script" > "$d/META-INF/com/google/android/updater-script"
  cat > "$d/check-super.sh" <<EOF
#!/sbin/sh
DEV=/dev/block/by-name/super
EXPECTED=$IMG
REAL=\$(blockdev --getsize64 "\$DEV")
if [ "\$REAL" -lt "\$EXPECTED" ]; then exit 10; fi
exit 0
EOF
  {
    printf '%s  %s  super.img\n' "$(sha "$d/super.img")" "$(stat -c%s "$d/super.img")"
    printf '%s  %s  boot.img\n'  "$(sha "$d/boot.img")"  "$(stat -c%s "$d/boot.img")"
    printf '%s  %s  dtbo.img\n'  "$(sha "$d/dtbo.img")"  "$(stat -c%s "$d/dtbo.img")"
  } > "$d/images.sha256"
  printf 'super (whole image, metadata inside)  %s bytes\nboot  %s bytes\ndtbo  %s bytes\n' \
    "$IMG" "$BOOT" "$DTBO" > "$d/FLASH-INFO.txt"
  ( cd "$d" && zip -rq "$out" . )
}

GOOD_SCRIPT='assert(run_program("/sbin/dd", "if=/dev/block/by-name/boot", "of=/sdcard/boot.img") == "0", "E5001");
if (run_program("/sbin/sh", package_extract_file("check-super.sh")) != "0") then
  abort("E1002: super check failed");
endif;
assert(package_extract_file("super.img", "/dev/block/by-name/super"), "E1001: super write failed");
package_extract_file("boot.img", "/dev/block/by-name/boot") || abort("E1001: boot failed");
package_extract_file("dtbo.img", "/dev/block/by-name/dtbo") || abort("E1001: dtbo failed");'

BAD_SCRIPT='assert(update_dynamic_partitions(package_extract_file("dynamic_partitions_op_list"), package_extract_file("unsparse_super_empty.img")));
assert(package_extract_file("super.img", "/dev/block/by-name/super"), "E1001");
package_extract_file("vbmeta.img", "/dev/block/by-name/vbmeta");'

say "1. Build the fake zips"
build_zip "$TMP/good" "$GOOD_SCRIPT" "$TMP/good.zip"
build_zip "$TMP/bad"  "$BAD_SCRIPT"  "$TMP/bad.zip"
pass "good.zip $(( $(stat -c%s "$TMP/good.zip") / 1024 )) KiB, image $IMG bytes"
say ""

say "2. The analyzer must PASS the safe zip"
if bash "$DIR/audit-zip.sh" "$TMP/good.zip" --device TEST --conf "$CONF" > "$TMP/good.log" 2>&1; then
  pass "good.zip: PASS"
else
  fail "good.zip was refused"
  sed 's/^/    /' "$TMP/good.log"
fi
grep -q 'VERDICT: PASS' "$TMP/good.log" && pass "the verdict line says PASS" \
  || fail "no PASS verdict"

say ""
say "3. The analyzer must REFUSE the unsafe zip"
if bash "$DIR/audit-zip.sh" "$TMP/bad.zip" --device TEST --conf "$CONF" > "$TMP/bad.log" 2>&1; then
  fail "bad.zip was accepted"
else
  pass "bad.zip: REFUS"
fi
for want in "update_dynamic_partitions" "vbmeta"; do
  if grep -q "$want" "$TMP/bad.log"; then
    pass "the refusal names $want"
  else
    fail "the refusal does not name $want"
  fi
done

say ""
say "4. The size check must refuse an oversized image"
cp -r "$TMP/good" "$TMP/big"
truncate -s $(( SUPER + 4096 )) "$TMP/big/super.img"
( cd "$TMP/big" && zip -rq "$TMP/big.zip" . )
if bash "$DIR/audit-zip.sh" "$TMP/big.zip" --device TEST --conf "$CONF" > "$TMP/big.log" 2>&1; then
  fail "an oversized super.img was accepted"
else
  pass "oversized super.img: REFUS"
  grep -q 'past the end' "$TMP/big.log" && pass "the refusal says the write goes past the end" \
    || fail "the refusal does not say why"
fi

say ""
say "5. Byte sizes use awk, not 32-bit shell arithmetic"
left=""
for f in assets/check-super.sh assets/install-logical.sh assets/update-binary; do
  code=$(sed 's/#.*//' "$ROOT/$f" 2>/dev/null)
  if printf '%s\n' "$code" | grep -qE '\$\(\(|(\[|test)[^]]*-(gt|ge|lt|le)([^A-Za-z_]|$)'; then
    left="$left $f"
  fi
done
if [ -z "$left" ]; then
  pass "no shell arithmetic comparison on byte sizes in the three installer scripts"
else
  fail "shell arithmetic comparison remains in:$left"
fi

say ""
say "6. check-super.sh must pass a partition size above 2^31 (product=5522849792)"
CS="$TMP/check-super-case"
mkdir -p "$CS/bin" "$CS/dev"
cat > "$CS/FLASH-INFO.txt" <<'FI'
FORMAT=1
VERSION=v1-hyperos4-china
SUPER_PARTITION=9437184000
SUPER_IMAGE=9370075136
GROUP_NAME=main
GROUP_MAX=9370075136
PARTITION_COUNT=6
PARTITION system 970981376
PARTITION system_ext 804257792
PARTITION product 5522849792
PARTITION mi_ext 458227712
PARTITION vendor 250609664
PARTITION odm 1048576
BOOT_PARTITION=61865984
BOOT_IMAGE=46051328
DTBO_PARTITION=8388608
DTBO_IMAGE=8388608
FI
python3 - "$CS/super.img" <<'PY'
import struct, sys
parts = [("system", 970981376), ("system_ext", 804257792),
         ("product", 5522849792), ("mi_ext", 458227712),
         ("vendor", 250609664), ("odm", 1048576)]
device = 9437184000
group_max = 9370075136
sector_size = 512
align = 1048576
geom_size = 4096
reserved = 4096
max_meta = 65536
start = align // sector_size
p_tab = b""
e_tab = b""
sector = start
for k, (name, size) in enumerate(parts):
    if size % sector_size:
        raise SystemExit("partition size not sector aligned: " + name)
    p_tab += struct.pack("<36sIIII", name.encode(), 1, k, 1, 1)
    e_tab += struct.pack("<QIQI", size // sector_size, 0, sector, 0)
    sector += size // sector_size
g_tab = (struct.pack("<36sIQ", b"default", 0, 0) +
         struct.pack("<36sIQ", b"main", 0, group_max))
b_tab = struct.pack("<QIIQ36sI", start, align, 0, device, b"super", 0)
tables = p_tab + e_tab + g_tab + b_tab
header = (struct.pack("<IHHI", 0x414c5030, 10, 0, 128) + b"\0" * 32 +
          struct.pack("<I", len(tables)) + b"\0" * 32)
header += struct.pack("<III", 0, len(parts), 52)
header += struct.pack("<III", len(p_tab), len(parts), 24)
header += struct.pack("<III", len(p_tab) + len(e_tab), 2, 48)
header += struct.pack("<III", len(p_tab) + len(e_tab) + len(g_tab), 1, 64)
assert len(header) == 128
geom = (struct.pack("<II", 0x616c4467, 52) + b"\0" * 32 +
        struct.pack("<III", max_meta, 2, 4096))
geom += b"\0" * (geom_size - len(geom))
raw = bytearray(81920)
raw[reserved:reserved + geom_size] = geom
raw[reserved + geom_size:reserved + 2 * geom_size] = geom
at = reserved + 2 * geom_size
raw[at:at + len(header) + len(tables)] = header + tables
with open(sys.argv[1], "wb") as f:
    f.write(raw)
PY
cat > "$CS/bin/unzip" <<'FAKE'
#!/bin/sh
case "${1:-}" in
  -p)
    shift
    case "${2:-}" in
      FLASH-INFO.txt) cat "$CS_FIX/FLASH-INFO.txt" ;;
      super.img) head -c 81920 "$CS_FIX/super.img" ;;
      *) exit 1 ;;
    esac ;;
  -l)
    shift
    name=${2:-}
    printf 'Archive:  %s\n' "$1"
    printf '  Length      Date    Time    Name\n'
    printf '%s\n' '---------  ---------- -----   ----'
    case "$name" in
      ""|super.img) printf '%s  2026-12-16 00:00   super.img\n' 9370075136 ;;
    esac
    case "$name" in
      ""|boot.img) printf '%s  2026-12-16 00:00   boot.img\n' 46051328 ;;
    esac
    case "$name" in
      ""|dtbo.img) printf '%s  2026-12-16 00:00   dtbo.img\n' 8388608 ;;
    esac ;;
  *) exit 1 ;;
esac
FAKE
cat > "$CS/bin/blockdev" <<'FAKE'
#!/bin/sh
[ "${1:-}" = "--getsize64" ] || exit 1
case "${2##*/}" in
  super) printf '%s\n' 9437184000 ;;
  boot) printf '%s\n' 61865984 ;;
  dtbo) printf '%s\n' 8388608 ;;
  *) exit 1 ;;
esac
FAKE
chmod +x "$CS/bin/unzip" "$CS/bin/blockdev"
: > "$CS/dev/super"
: > "$CS/dev/boot"
: > "$CS/dev/dtbo"
: > "$CS/fake.zip"
sed "s/^EXPECTED=EXPECTED_BYTES\$/EXPECTED=9370075136/" "$ROOT/assets/check-super.sh" \
  > "$CS/check-super.sh"
env PATH="$CS/bin:$PATH" CS_FIX="$CS" ZIPFILE="$CS/fake.zip" \
  SUPER_DEV="$CS/dev/super" BOOT_DEV="$CS/dev/boot" DTBO_DEV="$CS/dev/dtbo" \
  sh "$CS/check-super.sh" > "$CS/out.log" 2>&1
CS_RC=$?
if [ "$CS_RC" = 0 ]; then
  pass "check-super > 2^31: exit 0"
else
  fail "check-super > 2^31: exit $CS_RC, want 0"
  sed 's/^/    /' "$CS/out.log"
fi
if grep -Fq 'super size check: ok, FLASH-INFO matches the table; 64 MiB stay free; boot and dtbo sizes match' "$CS/out.log"; then
  pass "check-super > 2^31: table, partition, boot and dtbo checks pass"
else
  fail "check-super > 2^31: missing success line"
  sed 's/^/    /' "$CS/out.log"
fi
if grep -Fq 'FLASH-INFO PARTITION product is zero' "$CS/out.log"; then
  fail "check-super > 2^31: product=5522849792 was declared zero"
else
  pass "check-super > 2^31: product=5522849792 is not declared zero"
fi

say ""
if [ "$FAILS" -gt 0 ]; then
  say "SELFTEST: FAIL - $FAILS problem(s)"
  exit 1
fi
say "SELFTEST: PASS - the audit accepts a safe zip and refuses an unsafe one"
exit 0
