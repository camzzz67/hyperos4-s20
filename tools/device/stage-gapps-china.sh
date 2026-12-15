#!/usr/bin/env bash
# Stage Google Play/GMS files on the China base from a verified manifest.
#
# Usage:
#   stage-gapps-china.sh --source-root DIR --dest-root DIR [--report FILE] [--manifest FILE]
#
# Exit codes:
#   0  all rows staged or already identical (idempotent)
#   1  integrity failure: size/SHA-256 mismatch or destination divergence
#   2  usage, manifest format, missing source or I/O error
#   3  duplicate destination in the manifest

set -u

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)
MANIFEST="$REPO_ROOT/assets/gapps-china.manifest.tsv"
SOURCE_ROOT=""
DEST_ROOT=""
REPORT=""

usage() {
  cat <<'EOF'
Usage: stage-gapps-china.sh --source-root DIR --dest-root DIR [--manifest FILE] [--report FILE]

Copies files listed in assets/gapps-china.manifest.tsv from the extracted Global
source tree to the extracted China destination tree. The manifest is validated
as a whole before any destination is written. Existing destination files with
the same size and SHA-256 are left untouched; different existing files are
refused. The optional TSV report has columns:
status  package  source  destination  size  sha256  message
Exit codes: 0 success/unchanged, 1 size/SHA-256 mismatch or destination
divergence, 2 usage/format/missing source/I/O error, 3 duplicate destination.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --source-root)
      [ "$#" -ge 2 ] || { echo "error: --source-root needs a value" >&2; exit 2; }
      SOURCE_ROOT=$2; shift 2 ;;
    --dest-root)
      [ "$#" -ge 2 ] || { echo "error: --dest-root needs a value" >&2; exit 2; }
      DEST_ROOT=$2; shift 2 ;;
    --report)
      [ "$#" -ge 2 ] || { echo "error: --report needs a value" >&2; exit 2; }
      REPORT=$2; shift 2 ;;
    --manifest)
      [ "$#" -ge 2 ] || { echo "error: --manifest needs a value" >&2; exit 2; }
      MANIFEST=$2; shift 2 ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "error: unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[ -n "$SOURCE_ROOT" ] || { echo "error: --source-root is required" >&2; exit 2; }
[ -n "$DEST_ROOT" ] || { echo "error: --dest-root is required" >&2; exit 2; }
[ -d "$SOURCE_ROOT" ] || { echo "error: source root not found: $SOURCE_ROOT" >&2; exit 2; }
[ -d "$DEST_ROOT" ] || { echo "error: destination root not found: $DEST_ROOT" >&2; exit 2; }
[ -f "$MANIFEST" ] || { echo "error: manifest not found: $MANIFEST" >&2; exit 2; }
[ -r "$MANIFEST" ] || { echo "error: manifest not readable: $MANIFEST" >&2; exit 2; }

if ! command -v sha256sum >/dev/null 2>&1; then
  echo "error: sha256sum is required" >&2
  exit 2
fi

# Map a manifest source (<partition>:<path>) to a file under an extracted tree.
root_for_partition() {
  case "$1" in
    system)     echo "$2/system" ;;
    system_ext) echo "$2/system_ext" ;;
    product)    echo "$2/product" ;;
    mi_ext)     echo "$2/mi_ext" ;;
    *)          return 1 ;;
  esac
}

# Validate the manifest path and return the local path under a root.
manifest_path_to_local() {
  local part=$1 path=$2 root=$3
  local base
  case "$part" in
    system)
      [ -z "${path#/system/}" ] && [ "$path" != "/system/" ] && return 1
      root_for_partition system "$root" || return 1
      printf '%s%s\n' "$(root_for_partition system "$root")" "$path"
      ;;
    system_ext)
      [ "${path#/}" != "$path" ] || return 1
      root_for_partition system_ext "$root" || return 1
      printf '%s%s\n' "$(root_for_partition system_ext "$root")" "$path"
      ;;
    product)
      [ "${path#/}" != "$path" ] || return 1
      root_for_partition product "$root" || return 1
      printf '%s%s\n' "$(root_for_partition product "$root")" "$path"
      ;;
    mi_ext)
      [ "${path#/}" != "$path" ] || return 1
      root_for_partition mi_ext "$root" || return 1
      printf '%s%s\n' "$(root_for_partition mi_ext "$root")" "$path"
      ;;
    *)
      return 1 ;;
  esac
}

TMPDIR_STAGE=$(mktemp -d "${TMPDIR:-/tmp}/stage-gapps-china.XXXXXX") || { echo "error: cannot create temporary directory" >&2; exit 2; }
trap 'rm -rf "$TMPDIR_STAGE"' EXIT HUP INT TERM

# Parse and validate all rows before touching destinations.
# Arrays for validated rows:
ROW_PACKAGE=()
ROW_SOURCE_PART=()
ROW_SOURCE_PATH=()
ROW_SIZE=()
ROW_SHA=()
ROW_DEST_PART=()
ROW_DEST_PATH=()
ROW_PERMS=()
DECLARED_DEST=()

line_no=0
while IFS= read -r line || [ -n "$line" ]; do
  line_no=$((line_no + 1))
  if [ "$line_no" -eq 1 ]; then
    # Strip a UTF-8 BOM if present and require the exact header.
    line=${line#$'\xef\xbb\xbf'}
    expected=$'package\tsource\tsize\tsha256\tdestination\tpermissions_required'
    if [ "$line" != "$expected" ]; then
      echo "error: manifest header mismatch at line 1" >&2
      exit 2
    fi
    continue
  fi
  [ -n "$line" ] || continue
  # Split with tab as the only delimiter, preserving empty fields.
  IFS=$'\t' read -r -a f <<< "$line"
  if [ "${#f[@]}" -ne 6 ]; then
    echo "error: manifest line $line_no: expected 6 tab-separated fields, got ${#f[@]}" >&2
    exit 2
  fi
  pkg=${f[0]}; src=${f[1]}; size=${f[2]}; sha=${f[3]}; dst=${f[4]}; perms=${f[5]}
  if [ -z "$pkg" ] || [ -z "$src" ] || [ -z "$size" ] || [ -z "$sha" ] || [ -z "$dst" ] || [ -z "$perms" ]; then
    echo "error: manifest line $line_no: empty required field" >&2
    exit 2
  fi
  case "$size" in (*[!0-9]*|'') echo "error: manifest line $line_no: invalid size" >&2; exit 2 ;; esac
  if ! printf '%s\n' "$sha" | grep -Eq '^[0-9a-f]{64}$'; then
    echo "error: manifest line $line_no: invalid sha256" >&2
    exit 2
  fi
  case "$src" in
    *:/*) ;;
    *) echo "error: manifest line $line_no: invalid source syntax" >&2; exit 2 ;;
  esac
  case "$dst" in
    *:/*) ;;
    *) echo "error: manifest line $line_no: invalid destination syntax" >&2; exit 2 ;;
  esac
  sp=${src%%:*}; spath=${src#*:}
  dp=${dst%%:*}; dpath=${dst#*:}
  case "$sp" in system|system_ext|product|mi_ext) ;; *) echo "error: manifest line $line_no: unknown source partition: $sp" >&2; exit 2 ;; esac
  case "$dp" in system|system_ext|product|mi_ext) ;; *) echo "error: manifest line $line_no: unknown destination partition: $dp" >&2; exit 2 ;; esac
  if ! [[ "$spath" =~ ^/[A-Za-z0-9._+@/=-]+$ ]] || [[ "$spath" == *//* ]] || [[ "$spath" == *'/../'* ]] || [[ "$spath" == */.. ]] || [[ "$spath" == *'/./'* ]] || [[ "$spath" == */. ]]; then
    echo "error: manifest line $line_no: unsafe source path" >&2
    exit 2
  fi
  if ! [[ "$dpath" =~ ^/[A-Za-z0-9._+@/=-]+$ ]] || [[ "$dpath" == *//* ]] || [[ "$dpath" == *'/../'* ]] || [[ "$dpath" == */.. ]] || [[ "$dpath" == *'/./'* ]] || [[ "$dpath" == */. ]]; then
    echo "error: manifest line $line_no: unsafe destination path" >&2
    exit 2
  fi
  src_local=$(manifest_path_to_local "$sp" "$spath" "$SOURCE_ROOT") || { echo "error: manifest line $line_no: invalid source path mapping" >&2; exit 2; }
  dst_local=$(manifest_path_to_local "$dp" "$dpath" "$DEST_ROOT") || { echo "error: manifest line $line_no: invalid destination path mapping" >&2; exit 2; }
  if [ ! -f "$src_local" ]; then
    echo "error: manifest line $line_no: source file missing: $sp:$spath" >&2
    exit 2
  fi
  actual_size=$(stat -c '%s' -- "$src_local" 2>/dev/null) || { echo "error: manifest line $line_no: cannot stat source: $src_local" >&2; exit 2; }
  if [ "$actual_size" != "$size" ]; then
    echo "error: integrity: $pkg source $sp:$spath size $actual_size does not match manifest $size" >&2
    exit 1
  fi
  actual_sha=$(sha256sum -- "$src_local" | awk '{print $1}') || { echo "error: cannot hash source: $src_local" >&2; exit 2; }
  if [ "$actual_sha" != "$sha" ]; then
    echo "error: integrity: $pkg source $sp:$spath sha256 $actual_sha does not match manifest $sha" >&2
    exit 1
  fi
  # Duplicate destination check (by canonical partition:path).
  key="$dp:$dpath"
  for seen in "${DECLARED_DEST[@]:-}"; do
    if [ "$seen" = "$key" ]; then
      echo "error: duplicate destination in manifest: $key" >&2
      exit 3
    fi
  done
  DECLARED_DEST+=("$key")
  ROW_PACKAGE+=("$pkg")
  ROW_SOURCE_PART+=("$sp")
  ROW_SOURCE_PATH+=("$spath")
  ROW_SIZE+=("$size")
  ROW_SHA+=("$sha")
  ROW_DEST_PART+=("$dp")
  ROW_DEST_PATH+=("$dpath")
  ROW_PERMS+=("$perms")
  ROW_SRC_LOCAL+=("$src_local")
  ROW_DST_LOCAL+=("$dst_local")
done < "$MANIFEST"

if [ "${#ROW_PACKAGE[@]}" -eq 0 ]; then
  echo "error: manifest has no data rows" >&2
  exit 2
fi

# Preflight destination divergence: compare existing destination files.
for i in "${!ROW_PACKAGE[@]}"; do
  dst_local=${ROW_DST_LOCAL[$i]}
  if [ -e "$dst_local" ]; then
    if [ -d "$dst_local" ]; then
      echo "error: integrity: destination is a directory: ${ROW_DEST_PART[$i]}:${ROW_DEST_PATH[$i]}" >&2
      exit 1
    fi
    if [ -f "$dst_local" ]; then
      ds=$(stat -c '%s' -- "$dst_local" 2>/dev/null) || { echo "error: cannot stat destination: $dst_local" >&2; exit 2; }
      if [ "$ds" != "${ROW_SIZE[$i]}" ]; then
        echo "error: integrity: destination differs: ${ROW_DEST_PART[$i]}:${ROW_DEST_PATH[$i]} (size $ds, expected ${ROW_SIZE[$i]})" >&2
        exit 1
      fi
      dh=$(sha256sum -- "$dst_local" | awk '{print $1}') || { echo "error: cannot hash destination: $dst_local" >&2; exit 2; }
      if [ "$dh" != "${ROW_SHA[$i]}" ]; then
        echo "error: integrity: destination differs: ${ROW_DEST_PART[$i]}:${ROW_DEST_PATH[$i]} (sha256 mismatch)" >&2
        exit 1
      fi
    else
      echo "error: integrity: destination is not a regular file: ${ROW_DEST_PART[$i]}:${ROW_DEST_PATH[$i]}" >&2
      exit 1
    fi
  fi
done

# All preflight checks passed. Write the report and stage files.
if [ -n "$REPORT" ]; then
  report_dir=$(dirname -- "$REPORT")
  [ -d "$report_dir" ] || { echo "error: report directory not found: $report_dir" >&2; exit 2; }
  if ! printf 'status\tpackage\tsource\tdestination\tsize\tsha256\tmessage\n' > "$REPORT"; then
    echo "error: cannot write report: $REPORT" >&2
    exit 2
  fi
fi

report_row() {
  [ -n "$REPORT" ] || return 0
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" "$5" "$6" "$7" >> "$REPORT" || { echo "error: cannot write report: $REPORT" >&2; exit 2; }
}

staged=0
unchanged=0
for i in "${!ROW_PACKAGE[@]}"; do
  pkg=${ROW_PACKAGE[$i]}
  src_label="${ROW_SOURCE_PART[$i]}:${ROW_SOURCE_PATH[$i]}"
  dst_label="${ROW_DEST_PART[$i]}:${ROW_DEST_PATH[$i]}"
  src_local=${ROW_SRC_LOCAL[$i]}
  dst_local=${ROW_DST_LOCAL[$i]}
  if [ -f "$dst_local" ]; then
    unchanged=$((unchanged + 1))
    report_row unchanged "$pkg" "$src_label" "$dst_label" "${ROW_SIZE[$i]}" "${ROW_SHA[$i]}" "already identical"
    continue
  fi
  dst_dir=$(dirname -- "$dst_local")
  if ! mkdir -p -- "$dst_dir"; then
    echo "error: cannot create destination directory: $dst_dir" >&2
    exit 2
  fi
  # Copy to a temporary file in the destination directory, verify, then rename atomically.
  tmp_dst=$(mktemp "$dst_dir/.stage-gapps-china.XXXXXX") || { echo "error: cannot create temporary destination file in $dst_dir" >&2; exit 2; }
  if ! cp -- "$src_local" "$tmp_dst"; then
    rm -f -- "$tmp_dst"
    echo "error: copy failed: $src_label -> $dst_label" >&2
    exit 2
  fi
  ts=$(stat -c '%s' -- "$tmp_dst" 2>/dev/null) || { rm -f -- "$tmp_dst"; echo "error: cannot stat copied file" >&2; exit 2; }
  th=$(sha256sum -- "$tmp_dst" | awk '{print $1}') || { rm -f -- "$tmp_dst"; echo "error: cannot hash copied file" >&2; exit 2; }
  if [ "$ts" != "${ROW_SIZE[$i]}" ] || [ "$th" != "${ROW_SHA[$i]}" ]; then
    rm -f -- "$tmp_dst"
    echo "error: integrity: copied file verification failed for $dst_label" >&2
    exit 1
  fi
  if ! mv -- "$tmp_dst" "$dst_local"; then
    rm -f -- "$tmp_dst"
    echo "error: cannot move copied file into place: $dst_label" >&2
    exit 2
  fi
  staged=$((staged + 1))
  report_row staged "$pkg" "$src_label" "$dst_label" "${ROW_SIZE[$i]}" "${ROW_SHA[$i]}" "verified and staged"
done

if [ -n "$REPORT" ]; then
  printf 'Summary\tstaged=%d\tunchanged=%d\ttotal=%d\n' "$staged" "$unchanged" "${#ROW_PACKAGE[@]}" >> "$REPORT" || { echo "error: cannot write report summary" >&2; exit 2; }
fi

printf 'staged=%d unchanged=%d total=%d\n' "$staged" "$unchanged" "${#ROW_PACKAGE[@]}"
exit 0
