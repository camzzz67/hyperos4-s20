#!/usr/bin/env bash
# Capture boot logs from a Galaxy S20 (x1s) in TWRP over ADB.
# Usage: bash tools/device/capture-boot-logs.sh [OUTPUT_DIR]
set -u

ADB="${ADB:-adb}"
OUT="${1:-hyperos-s20-logs-$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$OUT/pstore"

if ! "$ADB" get-state >/dev/null 2>&1; then
  echo "No ADB device. Connect the S20 in TWRP and run 'adb devices' first." >&2
  exit 1
fi

pull_optional() {
  if ! "$ADB" pull "$1" "$2" >/dev/null 2>&1; then
    printf 'not present on phone: %s\n' "$1" > "$2.absent"
  fi
}

DEVICE=$("$ADB" shell getprop ro.product.device 2>/dev/null | tr -d '\r')
echo "Capturing logs from ${DEVICE:-unknown device} into $OUT ..."

# Read pstore first: another failed boot can overwrite it.
"$ADB" shell 'ls -l /sys/fs/pstore 2>&1' > "$OUT/pstore-list.txt" 2>&1
for f in $("$ADB" shell 'ls /sys/fs/pstore 2>/dev/null' | tr -d '\r'); do
  "$ADB" pull "/sys/fs/pstore/$f" "$OUT/pstore/$f" >/dev/null 2>&1 || true
done
if [ -z "$(ls -A "$OUT/pstore" 2>/dev/null)" ]; then
  printf 'no files in /sys/fs/pstore\n' > "$OUT/pstore/EMPTY.txt"
fi

pull_optional /proc/last_kmsg "$OUT/last_kmsg.txt"
pull_optional /proc/cmdline "$OUT/proc-cmdline.txt"
pull_optional /proc/mounts "$OUT/proc-mounts.txt"
pull_optional /tmp/recovery.log "$OUT/recovery.log"
pull_optional /tmp/hyperos4-update-binary.log "$OUT/update-binary.log"
pull_optional /tmp/hyperos4-install-logical.log "$OUT/install-logical.log"

"$ADB" shell 'getprop' > "$OUT/getprop.txt" 2>&1
"$ADB" shell 'getprop | grep -E "ro\.boot\.em\.model|ro\.product\.device|ro\.mi\.os\.version|ro\.boot\.veritymode|ro\.boot\.selinux|sys\.boot_completed"' > "$OUT/props-key.txt" 2>&1
"$ADB" shell 'dmesg' > "$OUT/twrp-dmesg.txt" 2>&1
"$ADB" shell '
  echo "== date"
  date
  echo "== block devices"
  ls -l /dev/block/by-name/super /dev/block/by-name/boot /dev/block/by-name/dtbo /dev/block/by-name/vbmeta 2>&1
  echo "== vbmeta flags (bytes 120..123 of AVB0; 00000003 = verification and verity disabled)"
  od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta 2>&1
  echo "== backups"
  ls -l /sdcard/HyperOS4-backup /tmp/HyperOS4-backup 2>&1
  sha256sum /sdcard/HyperOS4-backup/*.img /tmp/HyperOS4-backup/*.img 2>&1
' > "$OUT/state.txt" 2>&1

echo "Done. Files are in: $OUT"
echo "Send the whole folder (zip it if needed)."
