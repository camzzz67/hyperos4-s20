#!/usr/bin/env bash
# upload-gofile-alt.sh - alternate GoFile upload servers for the 9.4 GB zip.
#
# The global endpoint upload.gofile.io/uploadfile is left out: this variant
# tries the official GoFile regional upload endpoints in turn, with the same
# HTTP 200, size, MD5 and download-page checks and the same output file as
# upload-gofile.sh. Use it when GoFile refuses the 9.4 GB file on the global
# server, or choose one endpoint by calling upload-gofile.sh --server URL.
#
# Usage: tools/publish/upload-gofile-alt.sh [--out FILE] [--dry-run] [ZIP]

set -euo pipefail

HERE=$(cd -- "$(dirname -- "$0")" && pwd)

exec bash "$HERE/upload-gofile.sh" \
  --server https://upload-eu-par.gofile.io/uploadfile \
  --server https://upload-na-phx.gofile.io/uploadfile \
  --server https://upload-ap-sgp.gofile.io/uploadfile \
  --server https://upload-ap-hkg.gofile.io/uploadfile \
  --server https://upload-ap-tyo.gofile.io/uploadfile \
  --server https://upload-sa-sao.gofile.io/uploadfile \
  "$@"
