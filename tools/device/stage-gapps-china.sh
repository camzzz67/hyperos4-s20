#!/usr/bin/env bash
# Stage the Google files listed in assets/gapps-china.manifest.tsv into a tree.
#
# Usage:
#   bash tools/device/stage-gapps-china.sh \
#       --source-root <extracted Global partitions> \
#       --dest-root <China staging tree> \
#       [--manifest assets/gapps-china.manifest.tsv] \
#       [--report <tsv-file>]
#
# Manifest paths use "<partition>:<image-path>" (for example
# "product:/priv-app/Phonesky/Phonesky.apk" or
# "mi_ext:/product/priv-app/GoogleDialer_arm64/GoogleDialer_arm64.apk").
# They resolve to <root>/<partition>/<image-path without leading slash>.
#
# Exit codes:
#   0  all rows staged or already identical (idempotent)
#   1  size or SHA-256 mismatch, or a different file already exists at a destination
#   2  usage, manifest format, missing source, or I/O error
#   3  duplicate destination in the manifest
#
# The script validates every row before writing anything. Re-running on the same
# tree leaves identical destination files untouched.
set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_MANIFEST="$SCRIPT_DIR/../../assets/gapps-china.manifest.tsv"
MANIFEST="$DEFAULT_MANIFEST"
SOURCE_ROOT=""
DEST_ROOT=""
REPORT="-"

usage() {
    cat <<'EOF' >&2
Usage: stage-gapps-china.sh --source-root DIR --dest-root DIR
       [--manifest FILE] [--report FILE]
Exit codes: 0 ok, 1 integrity/divergence, 2 usage/IO/format, 3 duplicate destination
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --manifest)
            [ $# -ge 2 ] || { usage; exit 2; }
            MANIFEST="$2"; shift 2 ;;
        --source-root)
            [ $# -ge 2 ] || { usage; exit 2; }
            SOURCE_ROOT="$2"; shift 2 ;;
        --dest-root)
            [ $# -ge 2 ] || { usage; exit 2; }
            DEST_ROOT="$2"; shift 2 ;;
        --report)
            [ $# -ge 2 ] || { usage; exit 2; }
            REPORT="$2"; shift 2 ;;
        -h|--help)
            usage; exit 0 ;;
        *)
            echo "stage-gapps-china: unknown argument: $1" >&2
            usage; exit 2 ;;
    esac
done

if [ -z "$SOURCE_ROOT" ] || [ -z "$DEST_ROOT" ]; then
    echo "stage-gapps-china: --source-root and --dest-root are required" >&2
    usage
    exit 2
fi
if [ ! -f "$MANIFEST" ]; then
    echo "stage-gapps-china: manifest not found: $MANIFEST" >&2
    exit 2
fi
if ! command -v sha256sum >/dev/null 2>&1; then
    echo "stage-gapps-china: sha256sum is required" >&2
    exit 2
fi

SOURCE_ROOT="${SOURCE_ROOT%/}"
DEST_ROOT="${DEST_ROOT%/}"
[ -n "$SOURCE_ROOT" ] || SOURCE_ROOT="/"
[ -n "$DEST_ROOT" ] || DEST_ROOT="/"

declare -a R_PKG=() R_SRC=() R_DST=() R_SIZE=() R_SHA=() R_PERM=() R_STATUS=() R_MSG=()
declare -A SEEN_DST=()
PARSE_ERROR=0
DUP_ERROR=0
INTEGRITY_ERROR=0
IO_ERROR=0

# Convert "<part>:/path" to "<part>/path". Prints nothing and returns 1 if invalid.
resolve_spec() {
    local spec="$1" part rel
    case "$spec" in
        *:*) part="${spec%%:*}"; rel="${spec#*:}" ;;
        *) return 1 ;;
    esac
    [[ "$part" =~ ^[a-z0-9_]+$ ]] || return 1
    [[ "$rel" == /* ]] || return 1
    rel="${rel#/}"
    [ -n "$rel" ] || return 1
    case "/$rel/" in
        *"/../"*|*"/./"*) return 1 ;;
    esac
    case "$rel" in
        *//*) return 1 ;;
    esac
    printf '%s/%s' "$part" "$rel"
}

add_row_error() {
    local idx="$1" msg="$2"
    R_STATUS[$idx]="error"
    R_MSG[$idx]="$msg"
}

write_report() {
    local out="$1" i
    local tmp=""
    if [ "$out" = "-" ]; then
        printf 'status\tpackage\tsource\tdestination\tsize\tsha256\tmessage\n'
        for i in "${!R_PKG[@]}"; do
            printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
                "${R_STATUS[$i]}" "${R_PKG[$i]}" "${R_SRC[$i]}" "${R_DST[$i]}" \
                "${R_SIZE[$i]}" "${R_SHA[$i]}" "${R_MSG[$i]}"
        done
        return 0
    fi
    mkdir -p "$(dirname "$out")" 2>/dev/null || return 1
    tmp="${out}.tmp.$$"
    {
        printf 'status\tpackage\tsource\tdestination\tsize\tsha256\tmessage\n'
        for i in "${!R_PKG[@]}"; do
            printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
                "${R_STATUS[$i]}" "${R_PKG[$i]}" "${R_SRC[$i]}" "${R_DST[$i]}" \
                "${R_SIZE[$i]}" "${R_SHA[$i]}" "${R_MSG[$i]}"
        done
    } > "$tmp" || { rm -f "$tmp"; return 1; }
    mv -f -- "$tmp" "$out" || { rm -f "$tmp"; return 1; }
    return 0
}

finish() {
    local code="$1" i staged=0 unchanged=0 errors=0
    for i in "${!R_STATUS[@]}"; do
        case "${R_STATUS[$i]}" in
            staged) staged=$((staged + 1)) ;;
            unchanged) unchanged=$((unchanged + 1)) ;;
            error) errors=$((errors + 1)) ;;
        esac
    done
    if ! write_report "$REPORT"; then
        echo "stage-gapps-china: cannot write report: $REPORT" >&2
        exit 2
    fi
    echo "stage-gapps-china: rows=${#R_PKG[@]} staged=$staged unchanged=$unchanged errors=$errors exit=$code" >&2
    exit "$code"
}

# Read and parse the manifest.
lineno=0
while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    lineno=$((lineno + 1))
    [ -z "$line" ] && continue
    case "$line" in
        \#*) continue ;;
    esac
    if [ "$lineno" -eq 1 ]; then
        if [ "$line" != $'package\tsource\tsize\tsha256\tdestination\tpermissions_required' ]; then
            echo "stage-gapps-china: bad header in $MANIFEST" >&2
            exit 2
        fi
        continue
    fi
    IFS=$'\t' read -r -a f <<< "$line"
    idx=${#R_PKG[@]}
    if [ "${#f[@]}" -ne 6 ] || [ -z "${f[0]:-}" ] || [ -z "${f[1]:-}" ] || \
       [ -z "${f[2]:-}" ] || [ -z "${f[3]:-}" ] || [ -z "${f[4]:-}" ] || [ -z "${f[5]:-}" ]; then
        R_PKG[$idx]=""; R_SRC[$idx]="${line//$'\t'/ }"; R_DST[$idx]="-"
        R_SIZE[$idx]="-"; R_SHA[$idx]="-"; R_PERM[$idx]="-"
        PARSE_ERROR=1
        add_row_error "$idx" "malformed manifest row on line $lineno"
        continue
    fi
    pkg="${f[0]}"; src="${f[1]}"; size="${f[2]}"; sha="${f[3]}"; dst="${f[4]}"; perm="${f[5]}"
    R_PKG[$idx]="$pkg"; R_SRC[$idx]="$src"; R_DST[$idx]="$dst"
    R_SIZE[$idx]="$size"; R_SHA[$idx]="$sha"; R_PERM[$idx]="$perm"
    R_STATUS[$idx]="pending"; R_MSG[$idx]=""
    if ! [[ "$size" =~ ^[0-9]+$ ]]; then
        PARSE_ERROR=1; add_row_error "$idx" "invalid size: $size"; continue
    fi
    if ! [[ "$sha" =~ ^[0-9a-fA-F]{64}$ ]]; then
        PARSE_ERROR=1; add_row_error "$idx" "invalid sha256: $sha"; continue
    fi
    sha="${sha,,}"
    R_SHA[$idx]="$sha"
    src_rel="$(resolve_spec "$src")" || { PARSE_ERROR=1; add_row_error "$idx" "invalid source path: $src"; continue; }
    dst_rel="$(resolve_spec "$dst")" || { PARSE_ERROR=1; add_row_error "$idx" "invalid destination path: $dst"; continue; }
    if [ -n "${SEEN_DST[$dst_rel]:-}" ]; then
        DUP_ERROR=1
        add_row_error "$idx" "duplicate destination: $dst"
        add_row_error "${SEEN_DST[$dst_rel]}" "duplicate destination: $dst"
    else
        SEEN_DST[$dst_rel]=$idx
    fi
done < "$MANIFEST"

if [ "${#R_PKG[@]}" -eq 0 ] && [ "$PARSE_ERROR" -eq 0 ]; then
    echo "stage-gapps-china: manifest has no data rows" >&2
    exit 2
fi
if [ "$PARSE_ERROR" -ne 0 ]; then
    for i in "${!R_PKG[@]}"; do
        [ "${R_STATUS[$i]}" = "pending" ] && { R_STATUS[$i]="not-staged"; R_MSG[$i]="manifest errors"; }
    done
    finish 2
fi
if [ "$DUP_ERROR" -ne 0 ]; then
    for i in "${!R_PKG[@]}"; do
        [ "${R_STATUS[$i]}" = "pending" ] && { R_STATUS[$i]="not-staged"; R_MSG[$i]="duplicate destination in manifest"; }
    done
    finish 3
fi

# Preflight: verify every source and every existing destination before any write.
for i in "${!R_PKG[@]}"; do
    src_rel="$(resolve_spec "${R_SRC[$i]}")"
    dst_rel="$(resolve_spec "${R_DST[$i]}")"
    src_path="$SOURCE_ROOT/$src_rel"
    dst_path="$DEST_ROOT/$dst_rel"
    want_size="${R_SIZE[$i]}"
    want_sha="${R_SHA[$i]}"
    if [ ! -f "$src_path" ]; then
        IO_ERROR=1; add_row_error "$i" "source missing: $src_path"; continue
    fi
    got_size="$(stat -c %s -- "$src_path" 2>/dev/null)"
    if [ -z "$got_size" ]; then
        IO_ERROR=1; add_row_error "$i" "cannot stat source: $src_path"; continue
    fi
    if [ "$got_size" != "$want_size" ]; then
        INTEGRITY_ERROR=1
        add_row_error "$i" "source size mismatch: expected $want_size, got $got_size"
        continue
    fi
    got_sha="$(sha256sum -- "$src_path" 2>/dev/null | awk '{print $1}')"
    if [ -z "$got_sha" ]; then
        IO_ERROR=1; add_row_error "$i" "cannot hash source: $src_path"; continue
    fi
    if [ "${got_sha,,}" != "$want_sha" ]; then
        INTEGRITY_ERROR=1
        add_row_error "$i" "source sha256 mismatch: expected $want_sha, got ${got_sha,,}"
        continue
    fi
    if [ -e "$dst_path" ]; then
        if [ ! -f "$dst_path" ]; then
            IO_ERROR=1; add_row_error "$i" "destination is not a regular file: $dst_path"; continue
        fi
        d_size="$(stat -c %s -- "$dst_path" 2>/dev/null)"
        d_sha="$(sha256sum -- "$dst_path" 2>/dev/null | awk '{print $1}')"
        if [ "$d_size" = "$want_size" ] && [ "${d_sha,,}" = "$want_sha" ]; then
            R_STATUS[$i]="unchanged"
            R_MSG[$i]="identical file already present"
        else
            INTEGRITY_ERROR=1
            add_row_error "$i" "destination divergence: existing file differs (size=$d_size sha256=${d_sha,,})"
        fi
    else
        R_STATUS[$i]="pending"
        R_MSG[$i]="ready to stage"
    fi
done

if [ "$IO_ERROR" -ne 0 ] || [ "$INTEGRITY_ERROR" -ne 0 ]; then
    for i in "${!R_PKG[@]}"; do
        [ "${R_STATUS[$i]}" = "pending" ] && { R_STATUS[$i]="not-staged"; R_MSG[$i]="preflight failed"; }
    done
    if [ "$IO_ERROR" -ne 0 ]; then finish 2; else finish 1; fi
fi

# Stage pending rows. Identical existing files stay untouched.
for i in "${!R_PKG[@]}"; do
    [ "${R_STATUS[$i]}" = "pending" ] || continue
    src_rel="$(resolve_spec "${R_SRC[$i]}")"
    dst_rel="$(resolve_spec "${R_DST[$i]}")"
    src_path="$SOURCE_ROOT/$src_rel"
    dst_path="$DEST_ROOT/$dst_rel"
    dst_dir="$(dirname "$dst_path")"
    if ! mkdir -p -- "$dst_dir" 2>/dev/null; then
        IO_ERROR=1; add_row_error "$i" "cannot create destination directory: $dst_dir"; break
    fi
    tmp_path="$(mkemtemp "$dst_dir/.stage.XXXXXX" 2>/dev/null)"
    if [ -z "$tmp_path" ]; then
        IO_ERROR=1; add_row_error "$i" "cannot create temporary file in $dst_dir"; break
    fi
    if ! cp -- "$src_path" "$tmp_path" 2>/dev/null; then
        rm -f -- "$tmp_path"
        IO_ERROR=1; add_row_error "$i" "copy failed: $src_path"; break
    fi
    t_size="$(stat -c %s -- "$tmp_path" 2>/dev/null)"
    t_sha="$(sha256sum -- "$tmp_path" 2>/dev/null | awk '{print $1}')"
    if [ "$t_size" != "${R_SIZE[$i]}" ] || [ "${t_sha,,}" != "${R_SHA[$i]}" ]; then
        rm -f -- "$tmp_path"
        INTEGRITY_ERROR=1
        add_row_error "$i" "copied file failed verification (size=$t_size sha256=${t_sha,,})"
        break
    fi
    chmod 0644 -- "$tmp_path" 2>/dev/null || true
    if ! mv -f -- "$tmp_path" "$dst_path" 2>/dev/null; then
        rm -f -- "$tmp_path"
        IO_ERROR=1; add_row_error "$i" "cannot install destination: $dst_path"; break
    fi
    R_STATUS[$i]="staged"
    R_MSG[$i]="copied and verified"
done

if [ "$IO_ERROR" -ne 0 ] || [ "$INTEGRITY_ERROR" -ne 0 ]; then
    for i in "${!R_PKG[@]}"; do
        [ "${R_STATUS[$i]}" = "pending" ] && { R_STATUS[$i]="not-staged"; R_MSG[$i]="staging aborted"; }
    done
    if [ "$IO_ERROR" -ne 0 ]; then finish 2; else finish 1; fi
fi

finish 0
