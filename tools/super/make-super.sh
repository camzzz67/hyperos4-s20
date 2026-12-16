#!/usr/bin/env bash
# Build ONE raw super.img for the Galaxy S20 (x1s) from the images of out/.
#
# HyperOS 4 port: the six logical partitions are system, system_ext, product,
# mi_ext (Xiaomi base) and vendor, odm (Samsung factory images of the x1s).
# The table is rebuilt with sizes taken from the images, so the old table of the
# phone is replaced in one write by the installer (assets/install-logical.sh).
#
# The numbers, all written out here:
#   device   9 437 184 000 bytes  the super partition of the S20 (x1s)
#   margin      52 MiB            kept free at the end of the image
#   partition   each image size, rounded up to 1 MiB
#   group     main                one group, maximum = 9 432 989 696 bytes
#   metadata  65 536 bytes, 2 slots
#
# lpmake reads exactly partition_size bytes from each image, so a padded copy is
# made in work/super/ when the image is smaller than its rounded size. The
# copies are removed after the run; the image in out/ is never modified.
#
# Usage: bash tools/super/make-super.sh
# Environment: SUPER_DEVICE, SUPER_GROUP, SUPER_MARGIN, PARTS, OUT, WORK,
#              REPORT, LPM.
#
# Exit: 0 image written, table read back, six partitions at the expected sizes
#       3  no lpmake on PATH
#       4  an image is missing or empty
#       5  lpmake failed
#       6  the table does not list the six partitions at the expected sizes
#       7  the partitions plus the margin do not fit the super partition
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
O="${OUT:-$PWD/out}"
W="${WORK:-$PWD/work}"
R="${REPORT:-$PWD/reports/last-run.md}"
DEVICE="${SUPER_DEVICE:-9437184000}"
GROUP="${SUPER_GROUP:-9432989696}"
MARGIN="${SUPER_MARGIN:-$(( 52 * 1024 * 1024 ))}"
LIMIT=$(( DEVICE - MARGIN ))
ROUND=$(( 1024 * 1024 ))
LPM="${LPM:-lpmake}"
LPD="${LPD:-lpdumps}"
PARTS="${PARTS:-system system_ext product mi_ext vendor odm}"

say() { echo "$*"; }
note() { [ "$R" = "-" ] || echo "$*" >> "$R"; }
die() { echo "ERROR: $2"; note "- ECHEC: $2"; exit "$1"; }

command -v "$LPM" >/dev/null 2>&1 \
  || die 3 "no $LPM on PATH. Install lpmake from Rprop/aosp15_partition_tools."
[ -d "$O" ] || die 4 "no out/ folder: nothing to pack"
mkdir -p "$W/super" || die 4 "cannot create $W/super"

note ""
note "## One super image, sizes taken from the images (HyperOS 4, x1s)"
note ""

ARGS=""
EXPECT=""
SUM=0
for p in $PARTS; do
  f="$O/$p.img"
  [ -s "$f" ] || die 4 "$p.img is missing or empty in $O"
  sz=$(stat -c%s "$f")
  part=$(( (sz + ROUND - 1) / ROUND * ROUND ))
  SUM=$(( SUM + part ))
  if [ "$sz" -lt "$part" ]; then
    cp -f "$f" "$W/super/$p.img" || die 4 "cannot copy $p.img to $W/super"
    truncate -s "$part" "$W/super/$p.img" || die 4 "cannot pad $p.img to $part bytes"
    src="$W/super/$p.img"
  else
    src="$f"
  fi
  ARGS="$ARGS --partition $p:readonly:$part:main --image $p=$src"
  EXPECT="$EXPECT $p=$part"
  note "- $p: image $sz bytes, partition $part bytes (rounded up to 1 MiB)"
done

note "- sum of the partitions: $SUM bytes"
if [ "$SUM" -gt "$LIMIT" ]; then
  die 7 "the partitions need $SUM bytes, the image limit is $LIMIT bytes ($(( SUM - LIMIT )) too many)"
fi
note "- image limit: $LIMIT bytes (device $DEVICE less margin $MARGIN), $(( LIMIT - SUM )) bytes stay free"

rm -f "$O/super.img"
say "lpmake: device $DEVICE, $(set -- $PARTS; echo $#) partitions, $SUM bytes of data"
# shellcheck disable=SC2086
"$LPM" --device "super:$DEVICE" --metadata-size 65536 --super-name super \
  --metadata-slots 2 --group "main:$GROUP" \
  $ARGS --output "$O/super.img" >>"$R" 2>&1 \
  || die 5 "$LPM failed, see $R"

[ -s "$O/super.img" ] || die 5 "lpmake wrote no super.img"
FULL=$(stat -c%s "$O/super.img")
note "- lpmake wrote $FULL bytes (the whole device)"
# A raw image of the whole device would fill the partition to its last byte and
# leave nothing for a bad block. The image is cut to LIMIT; the cut removes only
# zero padding after the last extent.
if [ "$FULL" -gt "$LIMIT" ]; then
  truncate -s "$LIMIT" "$O/super.img" || die 5 "cannot cut super.img to $LIMIT bytes"
  note "- super.img cut from $FULL to $LIMIT bytes, $MARGIN bytes stay free"
fi
SSZ=$(stat -c%s "$O/super.img")
[ "$SSZ" -le "$DEVICE" ] || die 7 "super.img is $SSZ bytes, the super partition is $DEVICE bytes"

MAGIC=$(od -An -tx1 -j 4096 -N4 "$O/super.img" | tr -d ' \n')
[ "$MAGIC" = "67446c61" ] || die 6 "no liblp geometry at offset 4096 (magic $MAGIC)"
SPARSE=$(od -An -tx1 -N4 "$O/super.img" | tr -d ' \n')
[ "$SPARSE" != "3aff26ed" ] || die 6 "super.img is sparse, it must be raw to be written with dd"

# The table, read back with the repository's own reader.
: > "$W/super/table.txt"
if command -v "$LPD" >/dev/null 2>&1; then
  "$LPD" "$O/super.img" >> "$W/super/table.txt" 2>&1 \
    || die 6 "$LPD cannot read the table of super.img"
  say "table read with $LPD"
fi
python3 "$HERE/lp-read.py" "$O/super.img" $EXPECT > "$W/super/sizes.txt" 2>&1 \
  || { cat "$W/super/sizes.txt" >&2; die 6 "the table does not list the partitions at the expected sizes"; }
say "table checked with tools/super/lp-read.py"
cat "$W/super/sizes.txt" >> "$W/super/table.txt"
for p in $PARTS; do
  want=""
  for e in $EXPECT; do [ "${e%%=*}" = "$p" ] && want=${e#*=}; done
  got=$(awk -v n="$p" '$1 == "partition" && $2 == n { print $3 }' "$W/super/sizes.txt")
  [ "$got" = "$want" ] || die 6 "$p is '${got:-absent}' in the table, lpmake was asked for $want bytes"
  note "- in the table: $p $got bytes"
done
{ echo ""; sed 's/^/  /' "$W/super/table.txt"; echo ""; } >> "$R"

rm -rf "$W/super"
SHA=$(sha256sum "$O/super.img" | cut -d' ' -f1)
note "- super.img: $SSZ bytes, sha256 $SHA, device $DEVICE, margin $(( DEVICE - SSZ )) bytes"
say "SUPER $SSZ $SHA"
say "device $DEVICE bytes, group $GROUP bytes, image $SSZ bytes, $(( (DEVICE - SSZ) / 1048576 )) MiB free"
exit 0
