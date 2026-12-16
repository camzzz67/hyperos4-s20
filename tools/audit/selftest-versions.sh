#!/usr/bin/env bash
# selftest-versions.sh - prove that semantic-audit.py selects its constants
# from the zip FLASH-INFO VERSION, refuses an unknown VERSION, and refuses a
# wrong super size with both the Global and China data sets.
#
# Runs without a real zip: it builds a tiny bench zip for the unknown-version
# case and JSON bench metadata files for the size checks.

set -uo pipefail

DIR=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$DIR/../.." && pwd)
TMP=$(mktemp -d) || exit 2
trap 'rm -rf "$TMP"' EXIT

FAILS=0
pass() { printf '  [ OK ]  %s\n' "$*"; }
fail() { FAILS=$((FAILS + 1)); printf '  [FAIL]  %s\n' "$*"; }

say() { printf '%s\n' "$*"; }

say "1. Unknown FLASH-INFO VERSION must be refused before any check"
python3 - "$TMP/unknown.zip" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w") as zf:
    zf.writestr("FLASH-INFO.txt", "FORMAT=1\nVERSION=v9-unknown-bench\n")
PY
python3 "$ROOT/tools/audit/semantic-audit.py" "$TMP/unknown.zip" "$TMP/unknown-work" \
    > "$TMP/unknown.out" 2> "$TMP/unknown.err"
rc=$?
if [ "$rc" -ne 0 ]; then
  pass "unknown VERSION: refused with exit code $rc"
else
  fail "unknown VERSION was accepted (exit code 0)"
fi
if grep -q "unknown FLASH-INFO VERSION 'v9-unknown-bench'" "$TMP/unknown.err"; then
  pass "the refusal names the unknown VERSION explicitly"
else
  fail "the refusal does not name the unknown VERSION"
  sed 's/^/    /' "$TMP/unknown.err"
fi
if [ ! -s "$TMP/unknown.out" ]; then
  pass "no semantic check ran with random constants"
else
  fail "a semantic check ran despite the unknown VERSION"
  sed 's/^/    /' "$TMP/unknown.out"
fi

say ""
say "2. Each version data set must pass its own bench table and refuse a wrong size"
if python3 - "$ROOT" "$TMP" > "$TMP/bench.out" 2>&1 <<'PY'
import copy
import importlib.util
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
tmp = Path(sys.argv[2])
spec = importlib.util.spec_from_file_location(
    "semantic_audit", root / "tools/audit/semantic-audit.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

configs = mod.load_version_configs()
want_versions = {"v1-hyperos4", "v1-hyperos4-china"}
if set(configs) != want_versions:
    print("FAIL: version data files are %s, want %s" % (
        sorted(configs), sorted(want_versions)))
    sys.exit(1)

for version in sorted(configs):
    cfg = configs[version]
    table = cfg["super_table"]
    labels = cfg["partition_labels"]
    meta = {
        "major": 10,
        "minor": 0,
        "max_size": table["device_size"],
        "slots": 2,
        "groups": [[table["group"], 0, table["group_max"]]],
        "partitions": [
            {
                "name": name,
                "attributes": 1,
                "group": 0,
                "size": table["partitions"][name]["size"],
                "extents": [[
                    table["partitions"][name]["size"] // 512,
                    0,
                    table["partitions"][name]["start_sector"],
                    0,
                ]],
            }
            for name in labels
        ],
        "block_devices": [{"name": "super", "size": table["device_size"]}],
    }
    bench_path = tmp / ("bench-%s.json" % version)
    bench_path.write_text(json.dumps({"version": version, "meta": meta}, indent=2))
    bench = json.loads(bench_path.read_text())["meta"]
    try:
        mod.validate_super_meta(bench, cfg)
    except Exception as exc:
        print("FAIL %s: correct bench table was refused: %s" % (version, exc))
        sys.exit(1)
    bad = copy.deepcopy(bench)
    first = labels[0]
    bad["partitions"][0]["size"] += 512
    ext = bad["partitions"][0]["extents"][0]
    bad["partitions"][0]["extents"][0] = [ext[0] + 1, ext[1], ext[2], ext[3]]
    try:
        mod.validate_super_meta(bad, cfg)
    except ValueError as exc:
        msg = str(exc)
        if first not in msg or "size" not in msg or "want" not in msg:
            print("FAIL %s: refusal message lacks the wrong size: %s" % (version, msg))
            sys.exit(1)
        print("OK %s: %s passes; wrong %s size refused: %s" % (
            version, bench_path.name, first, msg))
    else:
        print("FAIL %s: wrong %s size was accepted" % (version, first))
        sys.exit(1)

if configs["v1-hyperos4"]["super_table"] == configs["v1-hyperos4-china"]["super_table"]:
    print("FAIL: Global and China super tables are identical")
    sys.exit(1)
print("OK: Global and China super tables are different")
PY
then
  pass "both version data sets pass their bench table and refuse a wrong size"
  sed 's/^/    /' "$TMP/bench.out"
else
  fail "a version data set failed the bench size test"
  sed 's/^/    /' "$TMP/bench.out"
fi

say ""
if [ "$FAILS" -gt 0 ]; then
  echo "SELFTEST: FAIL - $FAILS problem(s)"
  exit 1
fi
echo "SELFTEST: PASS"
exit 0
