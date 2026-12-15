#!/usr/bin/env bash
# upload-gofile.sh - upload the final HyperOS 4 zip to GoFile and verify it.
#
# Default output: reports/release-url-hyperos4.txt, written only after every
# check passes. No release is created and no link is announced by this script.

set -uo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/../.." && pwd)
ZIP="$ROOT/work/HyperOS4-S20.zip"
OUT="$ROOT/reports/release-url-hyperos4.txt"
DRY=0
ZIP_ARG=""
REQUESTED_SERVERS=()
DEFAULT_SERVERS=(
  https://upload.gofile.io/uploadfile
  https://upload-eu-par.gofile.io/uploadfile
  https://upload-na-phx.gofile.io/uploadfile
  https://upload-ap-sgp.gofile.io/uploadfile
  https://upload-ap-hkg.gofile.io/uploadfile
  https://upload-ap-tyo.gofile.io/uploadfile
  https://upload-sa-sao.gofile.io/uploadfile
)

usage() {
  cat <<'EOF'
Usage: tools/publish/upload-gofile.sh [options] [ZIP]

Upload the final HyperOS 4 zip to GoFile and write the verified link to
reports/release-url-hyperos4.txt.

Arguments:
  ZIP              local zip to upload (default: work/HyperOS4-S20.zip)

Options:
  --server URL     upload only to this GoFile upload endpoint; repeatable.
                   A hostname is expanded to https://<host>/uploadfile.
  --out FILE       write the verified link to FILE (default:
                   reports/release-url-hyperos4.txt)
  --dry-run        show the zip, output path and endpoints; no upload
  -h, --help       show this help

Default endpoints: upload.gofile.io/uploadfile, then the regional GoFile
upload endpoints (upload-eu-par, upload-na-phx, upload-ap-sgp, upload-ap-hkg,
upload-ap-tyo, upload-sa-sao). Use tools/publish/upload-gofile-alt.sh to skip
the global endpoint and start with the regional servers.

Checks before the link is written: HTTP 200 from the upload, JSON status
"ok", data.size equal to the local zip size, data.md5 equal to the local MD5
when returned, and HTTP 200 from the download page. On failure the output file
is not written. Exit codes: 0 success, 1 upload or verification failure,
2 bad usage or missing tool.
EOF
}

say() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
fail() { printf 'error: %s\n' "$*" >&2; exit 1; }
usage_error() {
  printf 'error: %s\n' "$*" >&2
  printf 'Try %s --help.\n' "$0" >&2
  exit 2
}

normalize_endpoint() {
  local raw="$1" url host rest path
  case "$raw" in
    *[[:space:]]*)
      printf 'error: server URL contains whitespace: %s\n' "$raw" >&2
      return 2
      ;;
    https://*) url="$raw" ;;
    http://*|*://*)
      printf 'error: server URL must use https: %s\n' "$raw" >&2
      return 2
      ;;
    *) url="https://$raw" ;;
  esac
  rest=${url#https://}
  host=${rest%%/*}
  if [ -z "$host" ]; then
    printf 'error: invalid server URL: %s\n' "$raw" >&2
    return 2
  fi
  if [ "$host" = "$rest" ]; then
    printf 'https://%s/uploadfile\n' "$host"
    return 0
  fi
  path="/${rest#*/}"
  if [ "$path" = "/" ]; then
    printf 'https://%s/uploadfile\n' "$host"
  else
    printf 'https://%s%s\n' "$host" "$path"
  fi
}

while [ $# -gt 0 ]; do
  case "$1" in
    --server)
      [ $# -ge 2 ] || usage_error "--server needs a URL"
      [ -n "$2" ] || usage_error "--server needs a non-empty URL"
      REQUESTED_SERVERS+=("$2")
      shift 2
      ;;
    --out)
      [ $# -ge 2 ] || usage_error "--out needs a file"
      [ -n "$2" ] || usage_error "--out needs a non-empty file"
      OUT="$2"
      shift 2
      ;;
    --dry-run)
      DRY=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      while [ $# -gt 0 ]; do
        [ -z "$ZIP_ARG" ] || usage_error "only one ZIP path is accepted"
        ZIP_ARG="$1"
        shift
      done
      ;;
    -*)
      usage_error "unknown option: $1"
      ;;
    *)
      [ -z "$ZIP_ARG" ] || usage_error "only one ZIP path is accepted"
      ZIP_ARG="$1"
      shift
      ;;
  esac
done

[ -n "$ZIP_ARG" ] && ZIP="$ZIP_ARG"

SERVERS=()
if [ ${#REQUESTED_SERVERS[@]} -gt 0 ]; then
  for raw in "${REQUESTED_SERVERS[@]}"; do
    norm=$(normalize_endpoint "$raw") || exit 2
    SERVERS+=("$norm")
  done
else
  SERVERS=("${DEFAULT_SERVERS[@]}")
fi

[ -f "$ZIP" ] || usage_error "no such zip: $ZIP"
[ -r "$ZIP" ] || usage_error "zip is not readable: $ZIP"

SIZE=$(stat -c%s "$ZIP" 2>/dev/null || stat -f%z "$ZIP" 2>/dev/null) || true
case "$SIZE" in
  ''|*[!0-9]*) usage_error "cannot read the size of $ZIP" ;;
esac
[ "$SIZE" -gt 0 ] || usage_error "zip is empty: $ZIP"

if [ "$DRY" = 1 ]; then
  say "dry run: no upload and no output file written"
  say "zip: $ZIP ($SIZE bytes)"
  say "output: $OUT"
  for endpoint in "${SERVERS[@]}"; do
    say "endpoint: $endpoint"
  done
  exit 0
fi

for c in curl python3; do
  command -v "$c" >/dev/null 2>&1 || usage_error "$c is required"
done

if command -v md5sum >/dev/null 2>&1; then
  LOCAL_MD5=$(md5sum "$ZIP" | awk '{print $1}')
elif command -v md5 >/dev/null 2>&1; then
  LOCAL_MD5=$(md5 -q "$ZIP")
else
  usage_error "md5sum or md5 is required"
fi
[ "${#LOCAL_MD5}" -eq 32 ] || fail "cannot compute the MD5 of $ZIP"

TMP_BODY=$(mktemp "${TMPDIR:-/tmp}/hyperos4-gofile-body.XXXXXX") || fail "mktemp failed"
TMP_OUT=""
cleanup() {
  rm -f "$TMP_BODY" 2>/dev/null || true
  [ -n "${TMP_OUT:-}" ] && rm -f "$TMP_OUT" 2>/dev/null
  return 0
}
trap cleanup EXIT

say "zip: $ZIP ($SIZE bytes, md5 $LOCAL_MD5)"

chosen_url=""
chosen_endpoint=""
chosen_size=""
chosen_md5=""
errors=()

for endpoint in "${SERVERS[@]}"; do
  say "uploading to $endpoint ..."
  : > "$TMP_BODY"
  curl_args=(-sS --connect-timeout 30 -o "$TMP_BODY" -w '%{http_code}' -F "file=@$ZIP" "$endpoint")
  if [ -t 2 ]; then
    curl_args=(--progress-bar --connect-timeout 30 -o "$TMP_BODY" -w '%{http_code}' -F "file=@$ZIP" "$endpoint")
  fi
  http_code=$(curl "${curl_args[@]}")
  curl_rc=$?
  if [ "$curl_rc" -ne 0 ]; then
    msg="upload to $endpoint failed (curl exit $curl_rc)"
    warn "$msg"
    errors+=("$msg")
    continue
  fi
  if [ "$http_code" != "200" ]; then
    hint=$(head -c 300 "$TMP_BODY" 2>/dev/null | tr '\n\r\t' '   ' | sed 's/  */ /g')
    msg="upload to $endpoint returned HTTP ${http_code:-000}"
    [ -n "$hint" ] && msg="$msg ($hint)"
    warn "$msg"
    errors+=("$msg")
    continue
  fi

  fields=()
  mapfile -t fields < <(python3 - "$TMP_BODY" <<'PY'
import json
import sys

def clean(value):
    if value is None:
        return ""
    if isinstance(value, bool):
        return "true" if value else "false"
    return str(value).replace("\t", " ").replace("\r", " ").replace("\n", " ")

status = ""
url = ""
size = ""
md5 = ""
msg = ""
name = ""
try:
    with open(sys.argv[1], "r", encoding="utf-8", errors="replace") as fh:
        obj = json.load(fh)
except Exception as exc:
    msg = "invalid JSON: " + str(exc)
    obj = None

if isinstance(obj, dict):
    status = clean(obj.get("status", ""))
    data = obj.get("data")
    if isinstance(data, dict):
        url = clean(data.get("downloadPage") or data.get("url") or "")
        raw_size = data.get("size")
        if not isinstance(raw_size, bool) and isinstance(raw_size, (int, str)):
            size = clean(raw_size).strip()
        md5 = clean(data.get("md5", "")).strip().lower()
        name = clean(data.get("name", ""))
        msg = clean(data.get("message") or data.get("error") or "")
    if not msg:
        msg = clean(obj.get("message") or obj.get("error") or "")
elif obj is not None:
    msg = "JSON root is not an object"

print(status)
print(url)
print(size)
print(md5)
print(msg)
print(name)
PY
)

  r_status="${fields[0]:-}"
  r_url="${fields[1]:-}"
  r_size="${fields[2]:-}"
  r_md5="${fields[3]:-}"
  r_msg="${fields[4]:-}"
  r_name="${fields[5]:-}"

  if [ -z "$r_status" ] && [ -z "$r_url" ]; then
    msg="upload to $endpoint returned an empty or unreadable response (HTTP $http_code)"
    [ -n "$r_msg" ] && msg="$msg: $r_msg"
    warn "$msg"
    errors+=("$msg")
    continue
  fi
  if [ -n "$r_status" ] && [ "$r_status" != "ok" ]; then
    msg="upload to $endpoint was refused: status=$r_status"
    [ -n "$r_msg" ] && msg="$msg ($r_msg)"
    warn "$msg"
    errors+=("$msg")
    continue
  fi
  if [ -z "$r_url" ]; then
    msg="upload to $endpoint returned HTTP 200 without data.downloadPage"
    warn "$msg"
    errors+=("$msg")
    continue
  fi

  case "$r_url" in
    https://*) ;;
    *) fail "upload response from $endpoint gave a non-HTTPS link: $r_url. Output file not written." ;;
  esac

  case "$r_size" in
    ''|*[!0-9]*)
      fail "upload response from $endpoint has no usable size (data.size='${r_size}'); upload not verified. Output file not written."
      ;;
  esac
  r_size=$((10#$r_size))
  if [ "$r_size" != "$SIZE" ]; then
    fail "GoFile reports $r_size bytes for the upload, local zip is $SIZE bytes; upload not verified. Output file not written."
  fi

  if [ -n "$r_md5" ]; then
    if [ "$r_md5" != "$LOCAL_MD5" ]; then
      fail "GoFile reports md5 $r_md5 for the upload, local zip md5 is $LOCAL_MD5; upload not verified. Output file not written."
    fi
  else
    warn "GoFile response from $endpoint has no md5; the size is verified, md5 is not"
  fi

  page_code=""
  for attempt in 1 2 3; do
    page_code=$(curl -sS -L -o /dev/null -w '%{http_code}' \
      --connect-timeout 15 --max-time 60 \
      -A 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36' \
      "$r_url") || page_code="000"
    [ "$page_code" = "200" ] && break
    [ "$attempt" -lt 3 ] && sleep 5
  done
  if [ "$page_code" != "200" ]; then
    fail "download page $r_url returned HTTP ${page_code:-000}, expected 200; link not written to $OUT"
  fi

  chosen_url="$r_url"
  chosen_endpoint="$endpoint"
  chosen_size="$r_size"
  chosen_md5="$r_md5"
  [ -n "$r_name" ] && say "GoFile name: $r_name"
  break
done

if [ -z "$chosen_url" ]; then
  printf 'error: GoFile upload failed; no link written to %s\n' "$OUT" >&2
  if [ ${#errors[@]} -gt 0 ]; then
    printf '  %s\n' "${errors[@]}" >&2
  fi
  exit 1
fi

out_dir=$(dirname -- "$OUT")
[ -d "$out_dir" ] || mkdir -p "$out_dir" || fail "cannot create output directory: $out_dir"
TMP_OUT=$(mktemp "${OUT}.tmp.XXXXXX") || fail "cannot create a temporary file next to $OUT"
printf '%s\n' "$chosen_url" > "$TMP_OUT" || fail "cannot write $TMP_OUT"
chmod 644 "$TMP_OUT" 2>/dev/null || true
mv -f "$TMP_OUT" "$OUT" || fail "cannot replace $OUT"
TMP_OUT=""

say "GOFILE: PASS - HTTP 200, returned size $chosen_size bytes (matches), download page HTTP 200"
[ -n "$chosen_md5" ] && say "md5: $chosen_md5 (matches)"
say "link: $chosen_url"
say "endpoint: $chosen_endpoint"
say "written: $OUT"
exit 0
