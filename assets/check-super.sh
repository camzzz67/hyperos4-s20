#!/sbin/sh
# check-super.sh - read FLASH-INFO.txt from the zip and compare it with the
# real super partition and with the liblp table inside super.img. This runs
# before any write. It also checks the real boot and dtbo partitions and their
# image sizes before any write. The packaging script replaces EXPECTED_BYTES
# with the exact size of the super.img it built.
#
# Usage: ZIPFILE=/path/to/HyperOS4-S20.zip sh check-super.sh
#        (an argument also names the zip when ZIPFILE is not set)
# Environment: SUPER_DEV, BOOT_DEV and DTBO_DEV override the by-name paths for
# a bench.
#
# Exit codes:
#   0  FLASH-INFO is valid and matches super, boot, dtbo, the zip and the table
#   10 the super partition is smaller than super.img
#   11 no super partition
#   12 the size of the super partition cannot be read
#   13 FLASH-INFO.txt is absent, invalid, unreadable, has an unsupported
#      FORMAT or VERSION, or has missing/duplicate fields
#   14 a size in FLASH-INFO.txt differs from the real super partition, from
#      EXPECTED, from the zip entry, or the partition sizes exceed GROUP_MAX
#   15 the liblp table of super.img cannot be read or does not match
#      FLASH-INFO.txt (device, group, count, partition names or sizes)
#   16 no boot partition
#   17 the size of the boot partition cannot be read
#   18 a boot size differs (FLASH-INFO BOOT_PARTITION vs real boot, BOOT_IMAGE
#      vs the boot.img entry), or boot.img is bigger than the boot partition
#   19 no dtbo partition
#   20 the size of the dtbo partition cannot be read
#   21 a dtbo size differs (FLASH-INFO DTBO_PARTITION vs real dtbo, DTBO_IMAGE
#      vs the dtbo.img entry), or dtbo.img is bigger than the dtbo partition
DEV="${SUPER_DEV:-/dev/block/by-name/super}"
BOOT_DEV="${BOOT_DEV:-/dev/block/by-name/boot}"
DTBO_DEV="${DTBO_DEV:-/dev/block/by-name/dtbo}"
EXPECTED=EXPECTED_BYTES
Z="${ZIPFILE:-${1:-}}"

# TWRP's sh compares with 32-bit signed integers: a byte size above 2^31
# becomes negative in a shell test against 0. Byte comparisons use awk (64-bit).
is_num() {
  case "$1" in ''|*[!0-9]*) return 1 ;; esac
  return 0
}
num_gt() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 > b + 0) }'; }
num_le() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 <= b + 0) }'; }
num_lt() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 < b + 0) }'; }

echo "super size check: device $DEV, image $EXPECTED bytes"

if [ ! -e "$DEV" ]; then
  echo "super size check: no $DEV on this phone"
  exit 11
fi

REAL=""
if command -v blockdev >/dev/null 2>&1; then
  REAL=$(blockdev --getsize64 "$DEV" 2>/dev/null)
fi
if [ -z "$REAL" ]; then
  N=$(readlink -f "$DEV" 2>/dev/null)
  N=${N##*/}
  if [ -n "$N" ] && [ -r "/sys/class/block/$N/size" ]; then
    REAL=$(awk -v s="$(cat "/sys/class/block/$N/size" 2>/dev/null)" \
      'BEGIN { printf "%.0f\n", (s + 0) * 512 }')
  fi
fi
if [ -z "$REAL" ] && [ -f "$DEV" ]; then
  REAL=$(stat -c%s "$DEV" 2>/dev/null)
fi

if [ -z "$REAL" ] || ! is_num "$REAL" || ! num_gt "$REAL" 0; then
  echo "super size check: cannot read the size of $DEV"
  exit 12
fi

if [ ! -e "$BOOT_DEV" ]; then
  echo "boot size check: no $BOOT_DEV on this phone"
  exit 16
fi
if [ ! -e "$DTBO_DEV" ]; then
  echo "dtbo size check: no $DTBO_DEV on this phone"
  exit 19
fi

dev_size() {
  _dsz=""
  if command -v blockdev >/dev/null 2>&1; then
    _dsz=$(blockdev --getsize64 "$1" 2>/dev/null)
  fi
  if [ -z "$_dsz" ]; then
    _n=$(readlink -f "$1" 2>/dev/null)
    _n=${_n##*/}
    if [ -n "$_n" ] && [ -r "/sys/class/block/$_n/size" ]; then
      _dsz=$(awk -v s="$(cat "/sys/class/block/$_n/size" 2>/dev/null)" \
        'BEGIN { printf "%.0f\n", (s + 0) * 512 }')
    fi
  fi
  if [ -z "$_dsz" ] && [ -f "$1" ]; then
    _dsz=$(stat -c%s "$1" 2>/dev/null)
  fi
  printf '%s\n' "${_dsz:-}"
}

B_REAL=$(dev_size "$BOOT_DEV")
case "$B_REAL" in ''|*[!0-9]*) B_REAL="" ;; esac
if [ -z "$B_REAL" ] || ! is_num "$B_REAL" || ! num_gt "$B_REAL" 0; then
  echo "boot size check: cannot read the size of $BOOT_DEV"
  exit 17
fi
D_REAL=$(dev_size "$DTBO_DEV")
case "$D_REAL" in ''|*[!0-9]*) D_REAL="" ;; esac
if [ -z "$D_REAL" ] || ! is_num "$D_REAL" || ! num_gt "$D_REAL" 0; then
  echo "dtbo size check: cannot read the size of $DTBO_DEV"
  exit 20
fi

# Print group, device and partition sizes from the liblp metadata of super.img.
lp_table() {
  unzip -p "$1" super.img 2>/dev/null \
    | dd bs=4096 count=20 2>/dev/null \
    | od -An -tu1 -v \
    | awk '
      { for (i = 1; i <= NF; i++) b[++n] = $i + 0 }
      function u16(p) { return b[p+1] + 256 * b[p+2] }
      function u32(p) { return b[p+1] + 256 * b[p+2] + 65536 * b[p+3] + 16777216 * b[p+4] }
      function u64(p) { return u32(p) + (2 ^ 32) * u32(p+4) }
      function str(p, len,   s, i, c) {
        s = ""
        for (i = 0; i < len; i++) {
          c = b[p+1+i]
          if (c == 0) break
          s = s sprintf("%c", c)
        }
        return s
      }
      END {
        if (n < 77824) { print "ERROR short liblp metadata"; exit 3 }
        if (b[4097] != 103 || b[4098] != 68 || b[4099] != 108 || b[4100] != 97) {
          print "ERROR no liblp geometry"; exit 3
        }
        if (u32(4100) != 52) { print "ERROR bad liblp geometry size"; exit 3 }
        base = 12288
        if (b[base+1] != 48 || b[base+2] != 80 || b[base+3] != 76 || b[base+4] != 65) {
          print "ERROR no liblp header"; exit 3
        }
        if (u16(base+4) != 10) { print "ERROR unsupported liblp metadata major"; exit 3 }
        hs = u32(base+8); ts = u32(base+44)
        if (hs < 128 || ts <= 0 || base + hs + ts > n) {
          print "ERROR bad liblp metadata size"; exit 3
        }
        po = u32(base+80); pn = u32(base+84); ps = u32(base+88)
        eo = u32(base+92); en = u32(base+96); es = u32(base+100)
        go = u32(base+104); gn = u32(base+108); gs = u32(base+112)
        bo = u32(base+116); bn = u32(base+120); bs = u32(base+124)
        tbl = base + hs
        if (ps < 52 || es < 24 || gs < 48 || bs < 64) { print "ERROR bad entry size"; exit 3 }
        if (tbl + po + pn * ps > base + hs + ts || tbl + eo + en * es > base + hs + ts ||
            tbl + go + gn * gs > base + hs + ts || tbl + bo + bn * bs > base + hs + ts) {
          print "ERROR table outside metadata"; exit 3
        }
        for (i = 0; i < gn; i++) {
          p = tbl + go + i * gs
          nm = str(p, 36)
          if (nm != "") printf "group %s %.0f\n", nm, u64(p+40)
        }
        for (i = 0; i < bn; i++) {
          p = tbl + bo + i * bs
          nm = str(p+24, 36)
          if (nm != "") printf "device %s %.0f\n", nm, u64(p+16)
        }
        for (i = 0; i < pn; i++) {
          p = tbl + po + i * ps
          nm = str(p, 36)
          fe = u32(p+40)
          ne = u32(p+44)
          tot = 0
          for (j = 0; j < ne; j++) {
            idx = fe + j
            if (idx >= en) { print "ERROR extent index"; exit 3 }
            ep = tbl + eo + idx * es
            tot += u64(ep) * 512
          }
          if (nm != "") printf "partition %s %.0f\n", nm, tot
        }
        if (pn == 0) { print "ERROR no partitions"; exit 3 }
        exit 0
      }
    '
}

# FLASH-INFO.txt is the source of the expected sizes, format and version.
if [ -z "$Z" ] || [ ! -r "$Z" ]; then
  echo "super size check: no readable zip (ZIPFILE) for FLASH-INFO.txt"
  exit 13
fi
command -v unzip >/dev/null 2>&1 || { echo "super size check: unzip is missing"; exit 13; }
INFO=$(unzip -p "$Z" FLASH-INFO.txt 2>/dev/null) || {
  echo "super size check: cannot read FLASH-INFO.txt from $Z"
  exit 13
}
[ -n "$INFO" ] || { echo "super size check: FLASH-INFO.txt is empty"; exit 13; }

fi_get() {
  printf '%s\n' "$INFO" | awk -F= -v k="$1" \
    '$1 == k { n++; v = substr($0, length(k) + 2) } END { if (n != 1) exit 1; print v }'
}
fi_part_size() {
  printf '%s\n' "$FI_PARTS" | awk -F= -v p="$1" '$1 == p { print $2; exit }'
}

FI_FORMAT=$(fi_get FORMAT) || { echo "super size check: FLASH-INFO has no single FORMAT"; exit 13; }
[ "$FI_FORMAT" = 1 ] || {
  echo "super size check: unsupported FLASH-INFO FORMAT '$FI_FORMAT' (want 1)"
  exit 13
}
FI_VERSION=$(fi_get VERSION) || { echo "super size check: FLASH-INFO has no single VERSION"; exit 13; }
case "$FI_VERSION" in
  ""|*[!A-Za-z0-9._/-]*) echo "super size check: FLASH-INFO VERSION is invalid"; exit 13 ;;
esac
FI_SUPER_PARTITION=$(fi_get SUPER_PARTITION) || { echo "super size check: FLASH-INFO has no SUPER_PARTITION"; exit 13; }
FI_SUPER_IMAGE=$(fi_get SUPER_IMAGE) || { echo "super size check: FLASH-INFO has no SUPER_IMAGE"; exit 13; }
FI_GROUP=$(fi_get GROUP_NAME) || { echo "super size check: FLASH-INFO has no GROUP_NAME"; exit 13; }
FI_GROUP_MAX=$(fi_get GROUP_MAX) || { echo "super size check: FLASH-INFO has no GROUP_MAX"; exit 13; }
FI_COUNT=$(fi_get PARTITION_COUNT) || { echo "super size check: FLASH-INFO has no PARTITION_COUNT"; exit 13; }
FI_BOOT_PARTITION=$(fi_get BOOT_PARTITION) || { echo "super size check: FLASH-INFO has no BOOT_PARTITION"; exit 13; }
FI_BOOT_IMAGE=$(fi_get BOOT_IMAGE) || { echo "super size check: FLASH-INFO has no BOOT_IMAGE"; exit 13; }
FI_DTBO_PARTITION=$(fi_get DTBO_PARTITION) || { echo "super size check: FLASH-INFO has no DTBO_PARTITION"; exit 13; }
FI_DTBO_IMAGE=$(fi_get DTBO_IMAGE) || { echo "super size check: FLASH-INFO has no DTBO_IMAGE"; exit 13; }

for v in "$FI_SUPER_PARTITION" "$FI_SUPER_IMAGE" "$FI_GROUP_MAX" "$FI_COUNT" \
         "$FI_BOOT_PARTITION" "$FI_BOOT_IMAGE" "$FI_DTBO_PARTITION" "$FI_DTBO_IMAGE"; do
  is_num "$v" || { echo "super size check: FLASH-INFO has a non-numeric size/count '$v'"; exit 13; }
done
for v in "$FI_BOOT_PARTITION" "$FI_BOOT_IMAGE" "$FI_DTBO_PARTITION" "$FI_DTBO_IMAGE"; do
  num_gt "$v" 0 || { echo "super size check: FLASH-INFO has a zero boot/dtbo size"; exit 13; }
done
[ "$FI_GROUP" = "main" ] || {
  echo "super size check: FLASH-INFO GROUP_NAME is '$FI_GROUP', want main"
  exit 13
}
[ "$FI_COUNT" = 6 ] || {
  echo "super size check: FLASH-INFO PARTITION_COUNT is $FI_COUNT, want 6"
  exit 13
}

FI_PARTS=$(printf '%s\n' "$INFO" | awk '
  $1 == "PARTITION" {
    if (NF != 3 || seen[$2]++) bad = 1
    else { print $2 "=" $3; n++ }
  }
  END { if (bad || n != 6) exit 1 }
') || { echo "super size check: FLASH-INFO must list six PARTITION name size lines"; exit 13; }

for p in system system_ext product mi_ext vendor odm; do
  v=$(fi_part_size "$p")
  if [ -z "$v" ]; then
    echo "super size check: FLASH-INFO has no PARTITION $p"
    exit 13
  fi
  is_num "$v" || { echo "super size check: FLASH-INFO PARTITION $p is not numeric"; exit 13; }
  num_gt "$v" 0 || { echo "super size check: FLASH-INFO PARTITION $p is zero"; exit 13; }
done

FI_SUM=$(printf '%s\n' "$FI_PARTS" | awk -F= '{ s += $2 } END { printf "%.0f\n", s }')
num_le "$FI_SUM" "$FI_GROUP_MAX" || {
  echo "super size check: FLASH-INFO partitions sum $FI_SUM > group maximum $FI_GROUP_MAX"
  exit 14
}

if [ "$REAL" != "$FI_SUPER_PARTITION" ]; then
  echo "super size check: FLASH-INFO SUPER_PARTITION is $FI_SUPER_PARTITION bytes, the real super partition is $REAL bytes"
  exit 14
fi
if [ "$EXPECTED" != "$FI_SUPER_IMAGE" ]; then
  echo "super size check: built EXPECTED is $EXPECTED bytes, FLASH-INFO SUPER_IMAGE is $FI_SUPER_IMAGE bytes"
  exit 14
fi
ZSZ=$(unzip -l "$Z" super.img 2>/dev/null | awk '$4 == "super.img" { print $1; exit }')
if [ -z "$ZSZ" ] || ! is_num "$ZSZ"; then
  echo "super size check: super.img is not in $Z"
  exit 14
fi
if [ "$ZSZ" != "$FI_SUPER_IMAGE" ]; then
  echo "super size check: FLASH-INFO SUPER_IMAGE is $FI_SUPER_IMAGE bytes, super.img in the zip is $ZSZ bytes"
  exit 14
fi

if [ "$B_REAL" != "$FI_BOOT_PARTITION" ]; then
  echo "boot size check: FLASH-INFO BOOT_PARTITION is $FI_BOOT_PARTITION bytes, the real boot partition is $B_REAL bytes"
  exit 18
fi
if num_gt "$FI_BOOT_IMAGE" "$B_REAL"; then
  echo "boot size check: boot.img needs $FI_BOOT_IMAGE bytes, the boot partition has $B_REAL bytes"
  exit 18
fi
BSZ=$(unzip -l "$Z" boot.img 2>/dev/null | awk '$4 == "boot.img" { print $1; exit }')
if [ -z "$BSZ" ] || ! is_num "$BSZ"; then
  echo "boot size check: boot.img is not in $Z"
  exit 18
fi
if [ "$BSZ" != "$FI_BOOT_IMAGE" ]; then
  echo "boot size check: FLASH-INFO BOOT_IMAGE is $FI_BOOT_IMAGE bytes, boot.img in the zip is $BSZ bytes"
  exit 18
fi
if [ "$D_REAL" != "$FI_DTBO_PARTITION" ]; then
  echo "dtbo size check: FLASH-INFO DTBO_PARTITION is $FI_DTBO_PARTITION bytes, the real dtbo partition is $D_REAL bytes"
  exit 21
fi
if num_gt "$FI_DTBO_IMAGE" "$D_REAL"; then
  echo "dtbo size check: dtbo.img needs $FI_DTBO_IMAGE bytes, the dtbo partition has $D_REAL bytes"
  exit 21
fi
DSZ=$(unzip -l "$Z" dtbo.img 2>/dev/null | awk '$4 == "dtbo.img" { print $1; exit }')
if [ -z "$DSZ" ] || ! is_num "$DSZ"; then
  echo "dtbo size check: dtbo.img is not in $Z"
  exit 21
fi
if [ "$DSZ" != "$FI_DTBO_IMAGE" ]; then
  echo "dtbo size check: FLASH-INFO DTBO_IMAGE is $FI_DTBO_IMAGE bytes, dtbo.img in the zip is $DSZ bytes"
  exit 21
fi

echo "super size check: partition $REAL bytes, image $EXPECTED bytes, FLASH-INFO format $FI_FORMAT version $FI_VERSION"
echo "boot/dtbo size check: boot $B_REAL bytes (image $BSZ), dtbo $D_REAL bytes (image $DSZ)"

if num_lt "$REAL" "$EXPECTED"; then
  echo "super size check: TOO SMALL, the image needs $EXPECTED bytes and the partition has $REAL"
  exit 10
fi

TABLE=$(lp_table "$Z") || {
  echo "super size check: cannot read the liblp table of super.img"
  exit 15
}
T_DEV=$(printf '%s\n' "$TABLE" | awk '$1 == "device" && $2 == "super" { print $3; exit }')
T_GMAX=$(printf '%s\n' "$TABLE" | awk -v g="$FI_GROUP" '$1 == "group" && $2 == g { print $3; exit }')
T_COUNT=$(printf '%s\n' "$TABLE" | awk '$1 == "partition" { n++ } END { print n + 0 }')
[ "$T_DEV" = "$FI_SUPER_PARTITION" ] || {
  echo "super size check: liblp device super is '${T_DEV:-absent}', FLASH-INFO says $FI_SUPER_PARTITION"
  exit 15
}
[ "$T_GMAX" = "$FI_GROUP_MAX" ] || {
  echo "super size check: liblp group $FI_GROUP maximum is '${T_GMAX:-absent}', FLASH-INFO says $FI_GROUP_MAX"
  exit 15
}
[ "$T_COUNT" = 6 ] || {
  echo "super size check: liblp table lists $T_COUNT partitions, FLASH-INFO says 6"
  exit 15
}
for p in system system_ext product mi_ext vendor odm; do
  want=$(fi_part_size "$p")
  got=$(printf '%s\n' "$TABLE" | awk -v p="$p" '$1 == "partition" && $2 == p { print $3; exit }')
  if [ "$got" != "$want" ]; then
    echo "super size check: liblp partition $p is '${got:-absent}' bytes, FLASH-INFO says $want bytes"
    exit 15
  fi
done

FREE_MIB=$(awk -v r="$REAL" -v e="$EXPECTED" 'BEGIN { printf "%.0f\n", (r - e) / 1048576 }')
echo "super size check: ok, FLASH-INFO matches the table; $FREE_MIB MiB stay free; boot and dtbo sizes match"
exit 0
