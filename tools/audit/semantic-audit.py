#!/usr/bin/env python3
"""Semantic release checks for the HyperOS 4 x1s TWRP zip.

The expected super table, sizes, APEX/BPF values, SELinux counts and branding
come from tools/audit/versions/<version>.json. The version is read from the
VERSION line in FLASH-INFO.txt inside the zip; an unknown VERSION is refused
before any check runs.

Reads the zip alone (no intermediate image, no images.sha256) and checks:
  1. the liblp table in super.img: six partitions, names, sizes, group;
  2. the tethering APEX container signature, certificate and apex_pubkey;
  3. the BPF patch bytes at the documented offsets in the APEX payload;
  4. all DT_NEEDED entries of every vendor ELF resolve in vendor or system;
  5. the SELinux rules and service/file/property contexts for the five HAL
     interfaces (IFingerprint, IXiaomiFingerprint, IDisplayFeature, IPerf,
     IUniperf);
  6. the branding property in mi_ext /etc/build.prop;
  7. the first-stage fstab inside boot.img.

Each check emits one tab-separated line on stdout:
    OK<TAB><check name><TAB><detail>
    BAD<TAB><check name><TAB><detail>
Exit status: 0 all checks pass, 1 at least one check fails, 2 usage error.

Dependencies available on the build/audit host: python3, openssl, debugfs,
fsck.erofs and dump.erofs (in PATH, or erofs-utils in work/verify/sysroot),
and liblz4 for the legacy LZ4 ramdisk. When dump.erofs has no --cat option,
cat_erofs falls back to fsck.erofs extraction.
"""

import ctypes
import ctypes.util
import gzip
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]

VERSIONS_DIR = REPO_ROOT / "tools/audit/versions"


def _positive_int(value, where):
    if isinstance(value, bool) or not isinstance(value, int) or value <= 0:
        raise ValueError("%s must be a positive integer" % where)
    return value


def validate_version_config(cfg, source):
    if not isinstance(cfg, dict):
        raise ValueError("%s: top-level JSON must be an object" % source)
    version = cfg.get("version")
    if not isinstance(version, str) or not version:
        raise ValueError("%s: missing version string" % source)
    labels = cfg.get("partition_labels")
    if (not isinstance(labels, list) or len(labels) != 6
            or any(not isinstance(x, str) or not x for x in labels)
            or len(set(labels)) != 6):
        raise ValueError("%s: partition_labels must list six unique labels" % source)
    table = cfg.get("super_table")
    if not isinstance(table, dict):
        raise ValueError("%s: missing super_table object" % source)
    if not isinstance(table.get("group"), str) or not table["group"]:
        raise ValueError("%s: super_table.group must be a string" % source)
    _positive_int(table.get("group_max"), "%s: super_table.group_max" % source)
    _positive_int(table.get("device_size"), "%s: super_table.device_size" % source)
    parts = table.get("partitions")
    if not isinstance(parts, dict) or set(parts) != set(labels):
        raise ValueError("%s: super_table.partitions must match partition_labels" % source)
    for name in labels:
        item = parts[name]
        if not isinstance(item, dict):
            raise ValueError("%s: partition %s must be an object" % (source, name))
        _positive_int(item.get("size"), "%s: %s.size" % (source, name))
        _positive_int(item.get("start_sector"), "%s: %s.start_sector" % (source, name))
        if item["size"] % 512:
            raise ValueError("%s: %s.size is not a multiple of 512" % (source, name))
    needed = cfg.get("needed_partitions")
    if (not isinstance(needed, list) or not needed
            or any(x not in labels for x in needed)):
        raise ValueError("%s: needed_partitions must be labels" % source)
    apex = cfg.get("apex")
    if not isinstance(apex, dict):
        raise ValueError("%s: missing apex object" % source)
    for key in ("path_in_system", "cert_sha256", "pubkey_sha256",
                "manifest_package"):
        if not isinstance(apex.get(key), str) or not apex[key]:
            raise ValueError("%s: apex.%s must be a string" % (source, key))
    _positive_int(apex.get("payload_size"), "%s: apex.payload_size" % source)
    bpf = cfg.get("bpf_checks")
    if not isinstance(bpf, list) or not bpf:
        raise ValueError("%s: bpf_checks must be a non-empty list" % source)
    for i, item in enumerate(bpf):
        where = "%s: bpf_checks[%d]" % (source, i)
        if not isinstance(item, dict):
            raise ValueError("%s must be an object" % where)
        for key in ("path", "bytes"):
            if not isinstance(item.get(key), str) or not item[key]:
                raise ValueError("%s.%s must be a string" % (where, key))
        _positive_int(item.get("size"), "%s.size" % where)
        off = item.get("offset")
        if isinstance(off, str):
            try:
                off_int = int(off, 0)
            except ValueError:
                raise ValueError("%s.offset is not an integer" % where)
        elif isinstance(off, int) and not isinstance(off, bool):
            off_int = off
        else:
            raise ValueError("%s.offset must be an integer or hex string" % where)
        if off_int < 0:
            raise ValueError("%s.offset must be >= 0" % where)
        try:
            bytes.fromhex(item["bytes"])
        except ValueError:
            raise ValueError("%s.bytes is not valid hex" % where)
    branding = cfg.get("branding")
    if not isinstance(branding, dict):
        raise ValueError("%s: missing branding object" % source)
    for key in ("property", "name"):
        if not isinstance(branding.get(key), str) or not branding[key]:
            raise ValueError("%s: branding.%s must be a string" % (source, key))
    selinux = cfg.get("selinux")
    if not isinstance(selinux, dict):
        raise ValueError("%s: missing selinux object" % source)
    counts = selinux.get("allow_rule_counts")
    required_counts = ("IFingerprint", "IXiaomiFingerprint", "fingerprint_union",
                       "IDisplayFeature", "displayfeature_service",
                       "IPerf/IUniperf", "hyos_perf_service")
    if not isinstance(counts, dict):
        raise ValueError("%s: selinux.allow_rule_counts must be an object" % source)
    for key in required_counts:
        _positive_int(counts.get(key), "%s: selinux.allow_rule_counts.%s" % (source, key))
    _positive_int(selinux.get("displayfeature_property_contexts"),
                  "%s: selinux.displayfeature_property_contexts" % source)
    sizes = cfg.get("sizes")
    if not isinstance(sizes, dict):
        raise ValueError("%s: missing sizes object" % source)
    for key in ("super_partition", "super_image", "boot_partition",
                "boot_image", "dtbo_partition", "dtbo_image"):
        _positive_int(sizes.get(key), "%s: sizes.%s" % (source, key))
    return cfg


def load_version_configs():
    if not VERSIONS_DIR.is_dir():
        raise RuntimeError("missing version data directory: %s" % VERSIONS_DIR)
    configs = {}
    for path in sorted(VERSIONS_DIR.glob("*.json")):
        try:
            cfg = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            raise RuntimeError("cannot read version data %s: %s" % (path, exc))
        validate_version_config(cfg, str(path))
        version = cfg["version"]
        if version in configs:
            raise RuntimeError("duplicate version %s in %s" % (version, path))
        configs[version] = cfg
    if not configs:
        raise RuntimeError("no version data files in %s" % VERSIONS_DIR)
    return configs


def read_flash_info_version(zip_path):
    try:
        with zipfile.ZipFile(zip_path) as zf:
            names = zf.namelist()
            if names.count("FLASH-INFO.txt") != 1:
                raise ValueError("zip must contain exactly one FLASH-INFO.txt")
            text = zf.read("FLASH-INFO.txt").decode("utf-8", "replace")
    except zipfile.BadZipFile as exc:
        raise ValueError("unreadable zip: %s" % exc)
    versions = []
    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("VERSION="):
            versions.append(line.split("=", 1)[1].strip())
    if len(versions) != 1 or not versions[0]:
        raise ValueError(
            "FLASH-INFO.txt must have exactly one non-empty VERSION line, found %d"
            % len(versions))
    return versions[0]


def load_config_for_zip(zip_path):
    version = read_flash_info_version(zip_path)
    configs = load_version_configs()
    if version not in configs:
        raise ValueError(
            "unknown FLASH-INFO VERSION '%s'; known versions: %s"
            % (version, ", ".join(sorted(configs))))
    return configs[version]

FSTAB_PATH = "system/etc/fstab.exynos990"
FSTAB_EXPECTED = {
    "system": ("/system", "erofs", ("wait", "logical", "first_stage_mount")),
    "system_ext": ("/system_ext", "erofs",
                   ("wait", "logical", "first_stage_mount")),
    "vendor": ("/vendor", "erofs", ("wait", "logical", "first_stage_mount")),
    "product": ("/product", "erofs",
                ("wait", "logical", "first_stage_mount")),
    "odm": ("/odm", "erofs", ("wait", "logical", "first_stage_mount")),
    "mi_ext": ("/mnt/vendor/mi_ext", "erofs",
               ("wait", "logical", "first_stage_mount", "nofail")),
}

SELINUX_SERVICE_CONTEXTS = (
    ("IFingerprint", "android.hardware.biometrics.fingerprint.IFingerprint/default",
     "hal_fingerprint_service", "plat"),
    ("IXiaomiFingerprint",
     "vendor.xiaomi.hardware.fingerprintextension.IXiaomiFingerprint/default",
     "hyos_fingerprint_ext_service", "vendor"),
    ("IDisplayFeature",
     "vendor.xiaomi.hardware.displayfeature_aidl.IDisplayFeature/default",
     "hyos_displayfeature_service", "vendor"),
    ("IPerf", "vendor.qti.hardware.perf2.IPerf/default",
     "hyos_perf_service", "vendor"),
    ("IUniperf", "vendor.xiaomi.hardware.uniperf.IUniperf/default",
     "hyos_perf_service", "vendor"),
)
SELINUX_MANIFESTS = (
    ("IFingerprint/default",
     "etc/vintf/manifest/android.hardware.biometrics.fingerprint-service.samsung.xml"),
    ("IXiaomiFingerprint/default",
     "etc/vintf/manifest/android.hardware.biometrics.fingerprint-service.samsung.xml"),
    ("IDisplayFeature/default",
     "etc/vintf/manifest/vendor.xiaomi.hardware.displayfeature-hyos990.xml"),
    ("IPerf/default",
     "etc/vintf/manifest/vendor.qti.hardware.perf2-hyos990.xml"),
    ("IUniperf/default",
     "etc/vintf/manifest/vendor.xiaomi.hardware.uniperf-hyos990.xml"),
)
SELINUX_FILE_CONTEXTS = (
    (r"/vendor/bin/hw/vendor\.xiaomi\.hardware\.displayfeature-service\.hyos990",
     "hyos_displayfeature_exec"),
    (r"/vendor/bin/hw/vendor\.hyos990\.perf-service", "hyos_perf_exec"),
    (r"/dev/hyperos_perf", "hyos_perf_device"),
    (r"-service\.samsung", "hal_fingerprint_default_exec"),
)
SELINUX_COMPILED_SYMBOLS = (
    "hyos_displayfeature", "hyos_displayfeature_exec",
    "hyos_displayfeature_service", "hyos_fingerprint_ext_service",
    "hyos_perf", "hyos_perf_device", "hyos_perf_exec",
    "hyos_perf_service",
)

# Names of the checks are part of the audit output contract.
CHECKS = {
    "super": "semantic: super table six partitions names and sizes",
    "apex": "semantic: tethering APEX signature and certificate",
    "bpf": "semantic: BPF patches at documented offsets",
    "needed": "semantic: vendor ELF NEEDED resolved",
    "selinux": "semantic: SELinux rules for 5 HAL interfaces",
    "branding": "semantic: mi_ext branding property",
    "fstab": "semantic: boot first-stage fstab",
}


def one_line(text):
    return " ".join(str(text).replace("\t", " ").split())


FAIL_COUNT = 0


def emit(status, key, detail):
    global FAIL_COUNT
    if status == "BAD":
        FAIL_COUNT += 1
    print("%s\t%s\t%s" % (status, CHECKS[key], one_line(detail)))
    sys.stdout.flush()


# --------------------------------------------------------------- tool lookup
def erofs_tool(name):
    """Return (argv0, env) for fsck.erofs/dump.erofs."""
    found = shutil.which(name)
    if found:
        return found, os.environ.copy()
    for root in (REPO_ROOT / "work/verify/sysroot",
                 REPO_ROOT / "work/sysroot"):
        cand = root / "usr/bin" / name
        if cand.is_file():
            env = os.environ.copy()
            libs = [str(root / "usr/lib/x86_64-linux-gnu"),
                    str(root / "lib/x86_64-linux-gnu")]
            old = env.get("LD_LIBRARY_PATH", "")
            env["LD_LIBRARY_PATH"] = ":".join(libs + ([old] if old else []))
            return str(cand), env
    raise RuntimeError("%s not found in PATH or work/verify/sysroot" % name)


def debugfs_tool():
    for cand in ("debugfs", "/usr/sbin/debugfs", "/sbin/debugfs"):
        p = shutil.which(cand) if "/" not in cand else (
            cand if os.path.isfile(cand) and os.access(cand, os.X_OK) else None)
        if p:
            return p
    raise RuntimeError("debugfs not found")


# ---------------------------------------------------------------- liblp read
GEOM_MAGIC = 0x616C4467
HDR_MAGIC = 0x414C5030
SECTOR = 512
METADATA_AT = 12288


def _sha(data):
    return hashlib.sha256(data).digest()


def parse_geometry(blob):
    if len(blob) < 52:
        raise ValueError("geometry is shorter than 52 bytes")
    magic, struct_size = struct.unpack_from("<II", blob, 0)
    if magic != GEOM_MAGIC or struct_size != 52:
        raise ValueError("bad liblp geometry magic or struct size")
    body = bytearray(blob[:52])
    body[8:40] = b"\0" * 32
    if blob[8:40] != _sha(bytes(body)):
        raise ValueError("liblp geometry checksum mismatch")
    max_size, slots, block = struct.unpack_from("<III", blob, 40)
    return max_size, slots, block


def parse_header(blob, off):
    if len(blob) < off + 128:
        raise ValueError("liblp metadata header is cut")
    magic, major, minor, header_size = struct.unpack_from("<IHHI", blob, off)
    if magic != HDR_MAGIC:
        raise ValueError("no liblp metadata header magic")
    if major != 10:
        raise ValueError("liblp metadata major version %d, want 10" % major)
    if header_size < 128:
        raise ValueError("liblp header_size %d is too small" % header_size)
    if len(blob) < off + header_size:
        raise ValueError("liblp header is cut")
    head = bytearray(blob[off:off + header_size])
    head[12:44] = b"\0" * 32
    if blob[off + 12:off + 44] != _sha(bytes(head)):
        raise ValueError("liblp header checksum mismatch")
    tables_size = struct.unpack_from("<I", blob, off + 44)[0]
    if len(blob) < off + header_size + tables_size:
        raise ValueError("liblp tables are cut")
    tables = blob[off + header_size:off + header_size + tables_size]
    if tables and blob[off + 48:off + 80] != _sha(tables):
        raise ValueError("liblp tables checksum mismatch")
    desc = [struct.unpack_from("<III", blob, off + 80 + 12 * i) for i in range(4)]
    return major, minor, header_size, tables_size, tables, desc


def parse_tables(tables, desc):
    part_d, ext_d, grp_d, bdev_d = desc
    for name, (off, num, size) in (
            ("partition", part_d), ("extent", ext_d),
            ("group", grp_d), ("block device", bdev_d)):
        if num and off + num * size > len(tables):
            raise ValueError("the %s table runs past the tables block" % name)
    out = {"groups": [], "partitions": [], "block_devices": []}
    off, num, size = grp_d
    for i in range(num):
        e = tables[off + i * size:off + (i + 1) * size]
        gname, flags, max_size = struct.unpack_from("<36sIQ", e, 0)
        out["groups"].append((gname.split(b"\0")[0].decode("ascii", "replace"),
                              flags, max_size))
    off, num, size = ext_d
    extents = []
    for i in range(num):
        e = tables[off + i * size:off + (i + 1) * size]
        extents.append(struct.unpack_from("<QIQI", e, 0))
    off, num, size = bdev_d
    for i in range(num):
        e = tables[off + i * size:off + (i + 1) * size]
        first, align, aoff, dsize, pname, flags = struct.unpack_from(
            "<QIIQ36sI", e, 0)
        out["block_devices"].append({
            "first_logical_sector": first, "alignment": align,
            "size": dsize,
            "name": pname.split(b"\0")[0].decode("ascii", "replace"),
        })
    off, num, size = part_d
    for i in range(num):
        e = tables[off + i * size:off + (i + 1) * size]
        pname, attrs, first, n, group = struct.unpack_from("<36sIIII", e, 0)
        mine = extents[first:first + n]
        out["partitions"].append({
            "name": pname.split(b"\0")[0].decode("ascii", "replace"),
            "attributes": attrs, "group": group,
            "size": sum(x[0] for x in mine) * SECTOR,
            "extents": mine,
        })
    return out


def parse_super_head(head):
    if len(head) < METADATA_AT:
        raise ValueError("super.img is shorter than the metadata area")
    if head[:4] == b"\x3a\xff\x26\xed":
        raise ValueError("super.img is sparse, not raw")
    max_size, slots, block = parse_geometry(head[4096:4096 + 52])
    if head[8192:8192 + 52] != head[4096:4096 + 52]:
        raise ValueError("second liblp geometry copy differs")
    major, minor, header_size, tables_size, tables, desc = parse_header(
        head, METADATA_AT)
    meta = parse_tables(tables, desc)
    meta.update({"major": major, "minor": minor, "max_size": max_size,
                 "slots": slots, "block": block})
    return meta


# ---------------------------------------------------------------- zip/super
def validate_super_meta(meta, cfg):
    table = cfg["super_table"]
    labels = cfg["partition_labels"]
    expected_group = table["group"]
    expected_group_max = table["group_max"]
    expected_device_size = table["device_size"]
    expected_partitions = {
        name: (table["partitions"][name]["size"],
               table["partitions"][name]["start_sector"])
        for name in labels
    }
    part_by_name = {p["name"]: p for p in meta["partitions"]}
    problems = []
    if set(part_by_name) != set(expected_partitions):
        problems.append("partition names %s, expected %s" % (
            sorted(part_by_name), sorted(expected_partitions)))
    else:
        for pname in labels:
            want_size, want_sector = expected_partitions[pname]
            p = part_by_name[pname]
            if p["size"] != want_size:
                problems.append("%s size %d, want %d" % (
                    pname, p["size"], want_size))
            gidx = p["group"]
            gname = meta["groups"][gidx][0] if gidx < len(meta["groups"]) else "?"
            if gname != expected_group:
                problems.append("%s group %r, want %s" % (
                    pname, gname, expected_group))
            if p["attributes"] != 1:
                problems.append("%s attributes 0x%x, want readonly 0x1" % (
                    pname, p["attributes"]))
            if len(p["extents"]) != 1:
                problems.append("%s has %d extents, want 1" % (
                    pname, len(p["extents"])))
                continue
            sectors, ttype, tdata, _tsource = p["extents"][0]
            if ttype != 0:
                problems.append("%s extent type %d, want linear 0" % (
                    pname, ttype))
            if tdata != want_sector:
                problems.append("%s start sector %d, want %d" % (
                    pname, tdata, want_sector))
            if sectors * SECTOR != want_size:
                problems.append("%s extent bytes %d, want %d" % (
                    pname, sectors * SECTOR, want_size))
    if not any(g[0] == expected_group and g[2] == expected_group_max
               for g in meta["groups"]):
        problems.append("group %s maximum is not %d" % (
            expected_group, expected_group_max))
    bdev = [b for b in meta["block_devices"] if b["name"] == "super"]
    if not bdev or bdev[0]["size"] != expected_device_size:
        problems.append("block device super size is not %d" % expected_device_size)
    if problems:
        raise ValueError("; ".join(problems))
    detail = (
        "metadata %d.%d, group %s max %d, slots %d; " % (
            meta["major"], meta["minor"], expected_group,
            expected_group_max, meta["slots"])
        + " ".join("%s=%d@%d" % (
            name, expected_partitions[name][0], expected_partitions[name][1])
            for name in labels))
    return expected_partitions, detail


def carve_super(zip_path, outdir, cfg):
    """Parse super.img from the zip and write only the needed partitions."""
    targets = {}
    with zipfile.ZipFile(zip_path) as zf:
        names = zf.namelist()
        if names.count("super.img") != 1:
            raise ValueError("zip must contain exactly one super.img")
        with zf.open("super.img") as src:
            head = src.read(262144)
            meta = parse_super_head(head)
            expected_partitions, detail = validate_super_meta(meta, cfg)
            part_by_name = {p["name"]: p for p in meta["partitions"]}

            for pname in cfg["needed_partitions"]:
                p = part_by_name[pname]
                sectors, _t, tdata, _s = p["extents"][0]
                start = tdata * SECTOR
                size = sectors * SECTOR
                path = Path(outdir) / (pname + ".img")
                targets[pname] = {
                    "start": start, "size": size, "path": path,
                    "fh": open(path, "wb"), "written": 0,
                }
            max_end = max(t["start"] + t["size"] for t in targets.values())

            def consume(buf, base):
                if not buf:
                    return
                lo_base = base
                hi_base = base + len(buf)
                for t in targets.values():
                    lo = max(lo_base, t["start"])
                    hi = min(hi_base, t["start"] + t["size"])
                    if lo < hi:
                        t["fh"].write(buf[lo - lo_base:hi - lo_base])
                        t["written"] += hi - lo

            try:
                consume(head, 0)
                pos = len(head)
                while pos < max_end:
                    chunk = src.read(min(4 * 1024 * 1024, max_end - pos))
                    if not chunk:
                        break
                    consume(chunk, pos)
                    pos += len(chunk)
            finally:
                for t in targets.values():
                    t["fh"].close()
            for pname, t in targets.items():
                if t["written"] != t["size"] or t["path"].stat().st_size != t["size"]:
                    raise ValueError("could not carve %s from super.img" % pname)

            return detail, {n: t["path"] for n, t in targets.items()}


# --------------------------------------------------------------- EROFS tools
def extract_erofs(image, dest):
    tool, env = erofs_tool("fsck.erofs")
    dest = Path(dest)
    dest.mkdir(parents=True, exist_ok=True)
    r = subprocess.run([tool, "-d2", "--extract=%s" % dest, str(image)],
                       env=env, stdout=subprocess.DEVNULL,
                       stderr=subprocess.PIPE)
    if r.returncode != 0:
        raise RuntimeError("fsck.erofs --extract failed rc=%d: %s" % (
            r.returncode, r.stderr.decode("utf-8", "replace")[-300:]))


def cat_erofs(image, path):
    tool, env = erofs_tool("dump.erofs")
    r = subprocess.run([tool, "--path=%s" % path, "--cat", str(image)],
                       env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if r.returncode == 0:
        return r.stdout
    first_err = r.stderr.decode("utf-8", "replace")[-300:]
    # Older erofs-utils (1.7.x) has no --cat option. Fall back to extracting
    # the image next to it with fsck.erofs, then read the requested file.
    tmp = Path(tempfile.mkdtemp(prefix=".cat-",
                                dir=str(Path(image).resolve().parent)))
    try:
        extract_erofs(image, tmp)
        target = tmp / path.lstrip("/")
        if not target.is_file():
            raise RuntimeError("dump.erofs --cat %s failed rc=%d: %s; "
                               "extracted image has no %s" % (
                                   path, r.returncode, first_err, path))
        return target.read_bytes()
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


# ---------------------------------------------------------- APEX signature
def _u32(b, o):
    return struct.unpack_from("<I", b, o)[0]


def _lp(b, o):
    n = _u32(b, o)
    if o + 4 + n > len(b):
        raise ValueError("length-prefixed field is cut")
    return b[o + 4:o + 4 + n], o + 4 + n


def _lp_records(blk):
    o, out = 0, []
    while o < len(blk):
        rec, o = _lp(blk, o)
        out.append(rec)
    if o != len(blk):
        raise ValueError("length-prefixed record block length mismatch")
    return out


def _chunk_digest(data, cd_off, eocd_off, block_start):
    eocd = bytearray(data[eocd_off:])
    struct.pack_into("<I", eocd, 16, block_start)
    sections = [data[:block_start], data[cd_off:eocd_off], bytes(eocd)]
    digs = []
    for sec in sections:
        for i in range(0, len(sec), 1024 * 1024):
            c = sec[i:i + 1024 * 1024]
            h = hashlib.sha256()
            h.update(b"\xa5" + struct.pack("<I", len(c)))
            h.update(c)
            digs.append(h.digest())
    h = hashlib.sha256()
    h.update(b"\x5a" + struct.pack("<I", len(digs)))
    for d in digs:
        h.update(d)
    return h.digest()


def verify_apex_signature(path, cert_sha256):
    data = Path(path).read_bytes()
    magic = b"APK Sig Block 42"
    eocd = data.rfind(b"PK\x05\x06")
    if eocd < 0 or len(data) < eocd + 22:
        raise ValueError("no EOCD in APEX")
    cd_off = _u32(data, eocd + 16)
    if data.rfind(magic) != cd_off - 16:
        raise ValueError("no APK signing block before the central directory")
    sf = struct.unpack_from("<Q", data, cd_off - 24)[0]
    bs = cd_off - (sf + 8)
    if bs < 0 or struct.unpack_from("<Q", data, bs)[0] != sf:
        raise ValueError("bad APK signing block size")
    q, end = bs + 8, cd_off - 24
    pairs = {}
    while q < end:
        ln = struct.unpack_from("<Q", data, q)[0]
        q += 8
        if ln < 4 or q + ln - 4 > end:
            raise ValueError("bad APK signature pair length")
        pid = _u32(data, q)
        q += 4
        pairs[pid] = data[q:q + ln - 4]
        q += ln - 4
    if q != end:
        raise ValueError("APK signature block length mismatch")
    digest = _chunk_digest(data, cd_off, eocd, bs)
    checked = []
    for pid, label in ((0x7109871A, "v2"), (0xF05368C0, "v3")):
        if pid not in pairs:
            raise ValueError("missing APEX signature scheme %s" % label)
        val = pairs[pid]
        signers_len = _u32(val, 0)
        if signers_len != len(val) - 4:
            raise ValueError("%s signers length mismatch" % label)
        o = 4
        valid = False
        signers = 0
        while o < len(val):
            sd, o = _lp(val, o)
            signers += 1
            p = 0
            signed, p = _lp(sd, p)
            if pid == 0xF05368C0:
                p += 8
            sigs_blk, p = _lp(sd, p)
            _pk, p = _lp(sd, p)
            if p != len(sd):
                raise ValueError("%s signed data trailing bytes" % label)
            sp = 0
            dblk, sp = _lp(signed, sp)
            for rec in _lp_records(dblk):
                alg, dl = struct.unpack_from("<II", rec, 0)
                if alg != 0x0103 or dl != 32:
                    raise ValueError("%s digest alg/length not SHA-256" % label)
                if rec[8:8 + dl] != digest:
                    raise ValueError("%s content digest mismatch" % label)
            cblk, sp = _lp(signed, sp)
            certs = _lp_records(cblk)
            if not certs:
                raise ValueError("%s has no certificate" % label)
            cert_hash = hashlib.sha256(certs[0]).hexdigest()
            if cert_hash != cert_sha256:
                raise ValueError("%s certificate %s, want %s" % (
                    label, cert_hash, cert_sha256))
            sig_recs = _lp_records(sigs_blk)
            with tempfile.TemporaryDirectory() as td:
                td = Path(td)
                cert_path = td / "cert.der"
                cert_path.write_bytes(certs[0])
                pub = subprocess.run(
                    ["openssl", "x509", "-inform", "DER", "-in", str(cert_path),
                     "-pubkey", "-noout"], capture_output=True)
                if pub.returncode != 0:
                    raise ValueError("openssl cannot read APEX certificate")
                pub_path = td / "pub.pem"
                pub_path.write_bytes(pub.stdout)
                signed_path = td / "signed.bin"
                signed_path.write_bytes(signed)
                for rec in sig_recs:
                    alg, sl = struct.unpack_from("<II", rec, 0)
                    if alg != 0x0103:
                        continue
                    sig = rec[8:8 + sl]
                    sig_path = td / "sig.bin"
                    sig_path.write_bytes(sig)
                    r = subprocess.run(
                        ["openssl", "dgst", "-sha256", "-verify", str(pub_path),
                         "-signature", str(sig_path), str(signed_path)],
                        capture_output=True)
                    if r.returncode == 0:
                        valid = True
                        break
            if signers != 1:
                raise ValueError("%s has %d signers, want 1" % (label, signers))
        if not valid:
            raise ValueError("%s signature does not verify" % label)
        checked.append(label)
    return data, "+".join(checked)


# --------------------------------------------------------------- BPF checks
def debugfs_dump(payload, inner_path, out_path):
    dbg = debugfs_tool()
    try:
        os.unlink(out_path)
    except FileNotFoundError:
        pass
    r = subprocess.run([dbg, "-R", "dump %s %s" % (inner_path, out_path),
                        str(payload)], capture_output=True)
    if r.returncode != 0 or not os.path.isfile(out_path):
        raise RuntimeError("debugfs dump %s failed" % inner_path)


def check_bpf(apex_payload, workdir, bpf_checks):
    cache = {}
    problems = []
    summary = []
    for item in bpf_checks:
        inner = item["path"]
        want_size = item["size"]
        offset = (int(item["offset"], 0) if isinstance(item["offset"], str)
                  else item["offset"])
        want_hex = item["bytes"]
        summary.append("%s@0x%x=%s" % (inner, offset, want_hex))
        if inner not in cache:
            out = Path(workdir) / Path(inner).name
            debugfs_dump(apex_payload, "/" + inner, str(out))
            cache[inner] = Path(out).read_bytes()
        data = cache[inner]
        if len(data) != want_size:
            problems.append("%s size %d, want %d" % (
                inner, len(data), want_size))
            continue
        got = data[offset:offset + len(want_hex) // 2].hex()
        if got != want_hex:
            problems.append("%s @0x%x is %s, want %s" % (
                inner, offset, got, want_hex))
    if problems:
        return False, "; ".join(problems)
    return True, ", ".join(summary)


# ------------------------------------------------------------ ELF NEEDED
def elf_needed(path):
    data = Path(path).read_bytes()
    if len(data) < 64 or data[:4] != b"\x7fELF":
        return None
    cls, endian = data[4], data[5]
    if cls not in (1, 2) or endian not in (1, 2):
        return None
    e = "<" if endian == 1 else ">"
    loads = []
    dynamic = None
    if cls == 2:
        phoff = struct.unpack_from(e + "Q", data, 32)[0]
        phentsize, phnum = struct.unpack_from(e + "HH", data, 54)
        if phentsize < 56:
            return []
        for i in range(phnum):
            off = phoff + i * phentsize
            if off + 56 > len(data):
                break
            p_type, _flags, p_offset, p_vaddr, _paddr, p_filesz = \
                struct.unpack_from(e + "IIQQQQ", data, off)
            if p_type == 1:
                loads.append((p_vaddr, p_offset, p_filesz))
            elif p_type == 2:
                dynamic = (p_offset, p_filesz)
        entsize, dyn_fmt = 16, "qQ"
    else:
        phoff = struct.unpack_from(e + "I", data, 28)[0]
        phentsize, phnum = struct.unpack_from(e + "HH", data, 42)
        if phentsize < 32:
            return []
        for i in range(phnum):
            off = phoff + i * phentsize
            if off + 32 > len(data):
                break
            p_type, p_offset, p_vaddr, _paddr, p_filesz = \
                struct.unpack_from(e + "IIIII", data, off)
            if p_type == 1:
                loads.append((p_vaddr, p_offset, p_filesz))
            elif p_type == 2:
                dynamic = (p_offset, p_filesz)
        entsize, dyn_fmt = 8, "iI"
    if dynamic is None:
        return []
    needed_offsets = []
    strtab = None
    off, size = dynamic
    for p in range(off, min(off + size, len(data)), entsize):
        if p + entsize > len(data):
            break
        tag, val = struct.unpack_from(e + dyn_fmt, data, p)
        if tag == 0:
            break
        if tag == 1:
            needed_offsets.append(val)
        elif tag == 5:
            strtab = val
    if strtab is None:
        return []
    str_off = None
    for vaddr, foff, fsz in loads:
        if vaddr <= strtab < vaddr + fsz:
            str_off = foff + (strtab - vaddr)
            break
    if str_off is None or str_off >= len(data):
        raise ValueError("cannot map DT_STRTAB in %s" % path)
    names = []
    for noff in needed_offsets:
        start = str_off + noff
        if start >= len(data):
            continue
        end = data.find(b"\0", start)
        if end < 0:
            end = len(data)
        names.append(data[start:end].decode("utf-8", "replace"))
    return names


def check_needed(system_tree, vendor_tree):
    avail = set()
    for root in (Path(system_tree), Path(vendor_tree)):
        for dp, dn, fn in os.walk(root):
            for n in fn + dn:
                if n.endswith(".so") or ".so." in n:
                    avail.add(n)
    total = 0
    unresolved = {}
    for dp, dn, fn in os.walk(vendor_tree):
        for n in fn:
            p = Path(dp) / n
            if p.is_symlink() or not p.is_file():
                continue
            try:
                if p.read_bytes()[:4] != b"\x7fELF":
                    continue
                needed = elf_needed(p) or []
            except Exception:
                continue
            total += 1
            for dep in needed:
                if dep not in avail:
                    unresolved.setdefault(dep, []).append(
                        str(p.relative_to(vendor_tree)))
    if total == 0:
        return False, "no ELF binary found in vendor"
    if unresolved:
        sample = "; ".join("%s (%d files, e.g. %s)" % (
            dep, len(files), files[0])
            for dep, files in sorted(unresolved.items())[:8])
        return False, "%d ELF checked, %d unresolved NEEDED: %s" % (
            total, len(unresolved), sample)
    return True, "%d vendor ELF checked, all DT_NEEDED resolved in vendor or system" % total


# ---------------------------------------------------------------- SELinux
def split_contexts(path):
    out = {}
    if not Path(path).is_file():
        return out
    for raw in Path(path).read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) >= 2:
            out[parts[0]] = parts[1]
    return out


def check_selinux(system_tree, vendor_tree, selinux_cfg):
    sel = Path(vendor_tree) / "etc/selinux"
    plat_sc = split_contexts(
        Path(system_tree) / "system/etc/selinux/plat_service_contexts")
    vend_sc = split_contexts(sel / "vendor_service_contexts")
    problems = []
    svc_ok = 0
    for label, name, want_type, where in SELINUX_SERVICE_CONTEXTS:
        got = (plat_sc if where == "plat" else vend_sc).get(name, "")
        want = "u:object_r:%s:s0" % want_type
        if got == want:
            svc_ok += 1
        else:
            problems.append("service context %s: %r, want %r" % (label, got, want))
    manifests_ok = 0
    for fqname, rel in SELINUX_MANIFESTS:
        p = Path(vendor_tree) / rel
        if p.is_file() and fqname in p.read_text(encoding="utf-8", errors="replace"):
            manifests_ok += 1
        else:
            problems.append("VINTF manifest missing %s in %s" % (fqname, rel))
    cil_path = sel / "vendor_sepolicy.cil"
    if not cil_path.is_file():
        raise RuntimeError("vendor_sepolicy.cil is missing")
    cil_lines = [l.strip() for l in cil_path.read_text(
        encoding="utf-8", errors="replace").splitlines()
                 if l.strip() and not l.strip().startswith(";")]
    allows = [l for l in cil_lines if l.startswith("(allow ")]
    fp_domain = sum(1 for l in allows if "hal_fingerprint_default" in l)
    fp_ext = sum(1 for l in allows if "hyos_fingerprint_ext_service" in l)
    fp_union = sum(1 for l in allows
                   if "hal_fingerprint_default" in l or
                   "hyos_fingerprint_ext_service" in l)
    display_rules = sum(1 for l in allows if "hyos_displayfeature" in l)
    display_service = sum(1 for l in allows
                          if "hyos_displayfeature_service" in l)
    perf_rules = sum(1 for l in allows if "hyos_perf" in l)
    perf_service = sum(1 for l in allows if "hyos_perf_service" in l)
    counts_cfg = selinux_cfg["allow_rule_counts"]
    want_prop = selinux_cfg["displayfeature_property_contexts"]
    counts = {
        "IFingerprint": (fp_domain, counts_cfg["IFingerprint"]),
        "IXiaomiFingerprint": (fp_ext, counts_cfg["IXiaomiFingerprint"]),
        "fingerprint_union": (fp_union, counts_cfg["fingerprint_union"]),
        "IDisplayFeature": (display_rules, counts_cfg["IDisplayFeature"]),
        "displayfeature_service": (display_service,
                                   counts_cfg["displayfeature_service"]),
        "IPerf/IUniperf": (perf_rules, counts_cfg["IPerf/IUniperf"]),
        "hyos_perf_service": (perf_service, counts_cfg["hyos_perf_service"]),
    }
    for label, (got, want) in counts.items():
        if got != want:
            problems.append("SELinux allow rules %s=%d, want %d" % (
                label, got, want))
    prop_path = sel / "vendor_property_contexts"
    prop_count = 0
    if prop_path.is_file():
        prop_count = sum(
            1 for l in prop_path.read_text(encoding="utf-8", errors="replace").splitlines()
            if "u:object_r:vendor_displayfeature_prop:s0" in l)
    if prop_count != want_prop:
        problems.append("displayfeature property contexts=%d, want %d" % (
            prop_count, want_prop))
    fc_lines = []
    fc_path = sel / "vendor_file_contexts"
    if fc_path.is_file():
        fc_lines = fc_path.read_text(encoding="utf-8", errors="replace").splitlines()
    fc_ok = 0
    for pattern, ctx in SELINUX_FILE_CONTEXTS:
        if any(pattern in l and ctx in l for l in fc_lines):
            fc_ok += 1
        else:
            problems.append("file context missing %s -> %s" % (pattern, ctx))
    pol_path = sel / "precompiled_sepolicy"
    symbols_ok = 0
    if pol_path.is_file():
        pol = pol_path.read_bytes()
        for sym in SELINUX_COMPILED_SYMBOLS:
            if sym.encode("ascii") in pol:
                symbols_ok += 1
            else:
                problems.append("compiled policy missing symbol %s" % sym)
    else:
        problems.append("precompiled_sepolicy is missing")
    detail = (
        "IFingerprint=%d, IXiaomiFingerprint=%d, IDisplayFeature=%d, "
        "IPerf/IUniperf=%d, service_contexts=%d/5, manifests=%d/5, "
        "property_contexts=%d, file_contexts=%d/4, compiled_symbols=%d/%d" % (
            fp_domain, fp_ext, display_rules, perf_rules, svc_ok, manifests_ok,
            prop_count, fc_ok, symbols_ok, len(SELINUX_COMPILED_SYMBOLS)))
    if problems:
        return False, "; ".join(problems[:8])
    return True, detail


# ---------------------------------------------------------------- boot/fstab
LZ4_LEGACY_MAGIC = b"\x02\x21\x4c\x18"
LZ4_LEGACY_MAX_BLOCK = 8 * 1024 * 1024


def lz4_legacy_decompress(blob):
    if blob[:4] != LZ4_LEGACY_MAGIC:
        raise ValueError("not a legacy LZ4 ramdisk")
    name = ctypes.util.find_library("lz4") or "liblz4.so.1"
    lib = ctypes.CDLL(name)
    lib.LZ4_decompress_safe.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
                                        ctypes.c_int, ctypes.c_int]
    lib.LZ4_decompress_safe.restype = ctypes.c_int
    out = bytearray()
    pos = 4
    while pos < len(blob):
        if pos + 4 > len(blob):
            raise ValueError("truncated legacy LZ4 block header")
        size = struct.unpack_from("<I", blob, pos)[0]
        pos += 4
        block = blob[pos:pos + size]
        if len(block) != size:
            raise ValueError("truncated legacy LZ4 block")
        src = ctypes.create_string_buffer(block, size)
        dst = ctypes.create_string_buffer(LZ4_LEGACY_MAX_BLOCK)
        n = lib.LZ4_decompress_safe(src, dst, size, LZ4_LEGACY_MAX_BLOCK)
        if n < 0:
            raise ValueError("legacy LZ4 decompression failed")
        out += dst.raw[:n]
        pos += size
    return bytes(out)


def read_cpio(data):
    records = {}
    pos = 0
    while pos + 110 <= len(data):
        if data[pos:pos + 6] != b"070701":
            raise ValueError("no newc cpio magic at offset %d" % pos)
        f = [int(data[pos + 6 + i * 8:pos + 14 + i * 8], 16) for i in range(13)]
        namesize, filesize = f[11], f[6]
        name = data[pos + 110:pos + 110 + namesize].rstrip(b"\0").decode(
            "utf-8", "replace")
        start = pos + 110 + namesize + ((4 - (110 + namesize) % 4) % 4)
        body = data[start:start + filesize]
        pos = start + filesize + ((4 - filesize % 4) % 4)
        if name == "TRAILER!!!":
            break
        records[name] = body
    return records


def extract_boot_fstab(boot_data):
    if len(boot_data) < 1660 or boot_data[:8] != b"ANDROID!":
        raise ValueError("boot.img is not an Android boot image")
    if struct.unpack_from("<I", boot_data, 40)[0] != 2:
        raise ValueError("boot.img is not header version 2")
    page = struct.unpack_from("<I", boot_data, 36)[0]
    if page not in (2048, 4096):
        raise ValueError("unexpected boot page size %d" % page)
    kernel_size = struct.unpack_from("<I", boot_data, 8)[0]
    ramdisk_size = struct.unpack_from("<I", boot_data, 16)[0]
    r_off = page + ((kernel_size + page - 1) // page) * page
    ramdisk = boot_data[r_off:r_off + ramdisk_size]
    if len(ramdisk) != ramdisk_size:
        raise ValueError("boot ramdisk is cut")
    if ramdisk[:2] == b"\x1f\x8b":
        raw = gzip.decompress(ramdisk)
    elif ramdisk[:4] == LZ4_LEGACY_MAGIC:
        raw = lz4_legacy_decompress(ramdisk)
    else:
        raise ValueError("unknown boot ramdisk compression")
    records = read_cpio(raw)
    if FSTAB_PATH not in records:
        raise ValueError("ramdisk has no %s" % FSTAB_PATH)
    return records[FSTAB_PATH].decode("utf-8", "replace")


def check_fstab(boot_data):
    text = extract_boot_fstab(boot_data)
    rows = {}
    for raw in text.splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        cols = line.split()
        if len(cols) < 4:
            continue
        src, mnt, fstype = cols[0], cols[1], cols[2]
        opts = [x for x in cols[3].split(",") if x]
        flags = []
        for c in cols[4:]:
            flags.extend(x for x in c.split(",") if x)
        rows.setdefault(src, []).append((mnt, fstype, set(opts), set(flags)))
    problems = []
    for src, (want_mnt, want_fs, want_flags) in FSTAB_EXPECTED.items():
        matches = [r for r in rows.get(src, [])
                   if r[0] == want_mnt and r[1] == want_fs and
                   set(want_flags).issubset(r[3])]
        if not matches:
            problems.append("%s -> %s %s missing or lacking %s" % (
                src, want_mnt, want_fs, ",".join(want_flags)))
    if problems:
        return False, "; ".join(problems)
    return True, "ramdisk %s has all six first-stage erofs rows; odm=/odm, mi_ext=/mnt/vendor/mi_ext (nofail)" % FSTAB_PATH


# ---------------------------------------------------------------- branding
def check_branding(mi_ext_img, branding_cfg):
    data = cat_erofs(mi_ext_img, "/etc/build.prop")
    text = data.decode("utf-8", "replace")
    lines = text.splitlines()
    prop = branding_cfg["property"]
    prefix = prop + "="
    expected = prefix + branding_cfg["name"]
    hits = [(i + 1, l) for i, l in enumerate(lines)
            if l.startswith(prefix)]
    if len(hits) != 1:
        return False, "expected one %s line, found %d" % (prop, len(hits))
    lineno, line = hits[0]
    if line != expected:
        return False, "line %d is %r, want %r" % (lineno, line, expected)
    return True, "line %d is %s" % (lineno, expected)


# --------------------------------------------------------------------- main
def main(argv):
    if len(argv) != 3:
        print("usage: semantic-audit.py <zip> <workdir>", file=sys.stderr)
        return 2
    zip_path, workdir = argv[1], Path(argv[2])
    if not os.path.isfile(zip_path):
        print("semantic-audit.py: no such file: %s" % zip_path, file=sys.stderr)
        return 2
    try:
        cfg = load_config_for_zip(zip_path)
    except Exception as exc:
        print("semantic-audit.py: refusing zip: %s" % exc, file=sys.stderr)
        return 1
    workdir.mkdir(parents=True, exist_ok=True)

    # Check 1: super table and partition carving.
    parts = None
    try:
        detail, parts = carve_super(zip_path, workdir, cfg)
        emit("OK", "super", detail)
    except Exception as exc:
        emit("BAD", "super", str(exc))

    # Check 2 and 3: APEX signature and BPF offsets.
    apex_data = None
    apex_ok = False
    system_tree = workdir / "system_tree"
    vendor_tree = workdir / "vendor_tree"
    system_extracted = False
    vendor_extracted = False
    if parts is not None:
        try:
            extract_erofs(parts["system"], system_tree)
            system_extracted = True
        except Exception as exc:
            emit("BAD", "apex", "cannot extract system.img: %s" % exc)
            emit("BAD", "bpf", "cannot extract system.img: %s" % exc)
        try:
            extract_erofs(parts["vendor"], vendor_tree)
            vendor_extracted = True
        except Exception as exc:
            emit("BAD", "needed", "cannot extract vendor.img: %s" % exc)
            emit("BAD", "selinux", "cannot extract vendor.img: %s" % exc)

        if system_extracted:
            apex_cfg = cfg["apex"]
            apex_path = system_tree / apex_cfg["path_in_system"]
            try:
                if not apex_path.is_file():
                    raise ValueError("missing %s" % apex_path)
                apex_data, schemes = verify_apex_signature(
                    apex_path, apex_cfg["cert_sha256"])
                with zipfile.ZipFile(apex_path) as az:
                    names = az.namelist()
                    if az.getinfo("apex_payload.img").file_size != apex_cfg["payload_size"]:
                        raise ValueError("apex_payload.img size %d, want %d" % (
                            az.getinfo("apex_payload.img").file_size,
                            apex_cfg["payload_size"]))
                    pub = az.read("apex_pubkey")
                    pub_sha = hashlib.sha256(pub).hexdigest()
                    if pub_sha != apex_cfg["pubkey_sha256"]:
                        raise ValueError("apex_pubkey sha256 %s, want %s" % (
                            pub_sha, apex_cfg["pubkey_sha256"]))
                    man = az.read("apex_manifest.pb")
                    if apex_cfg["manifest_package"].encode() not in man:
                        raise ValueError("apex_manifest.pb lacks %s" % apex_cfg["manifest_package"])
                    payload_path = workdir / "apex_payload.img"
                    with az.open("apex_payload.img") as src, open(payload_path, "wb") as dst:
                        shutil.copyfileobj(src, dst, 4 * 1024 * 1024)
                emit("OK", "apex",
                     "%s signature verified with AOSP cert %s; apex_pubkey matches %s; payload %d bytes" % (
                         schemes, apex_cfg["cert_sha256"],
                         apex_cfg["pubkey_sha256"][:16] + "...",
                         apex_cfg["payload_size"]))
                try:
                    ok_bpf, bpf_detail = check_bpf(
                        payload_path, workdir, cfg["bpf_checks"])
                    emit("OK" if ok_bpf else "BAD", "bpf", bpf_detail)
                except Exception as exc:
                    emit("BAD", "bpf", str(exc))
            except Exception as exc:
                emit("BAD", "apex", str(exc))
                emit("BAD", "bpf", "APEX extraction failed: %s" % exc)
    else:
        for key in ("apex", "bpf", "needed", "selinux"):
            emit("BAD", key, "super.img table or partition extraction failed")

    # Check 4: unresolved NEEDED in vendor.
    if parts is not None and vendor_extracted and system_extracted:
        try:
            ok_need, detail = check_needed(system_tree, vendor_tree)
            emit("OK" if ok_need else "BAD", "needed", detail)
        except Exception as exc:
            emit("BAD", "needed", str(exc))
    elif parts is not None:
        if vendor_extracted and not system_extracted:
            emit("BAD", "needed", "system.img extraction failed; cannot resolve platform libs")

    # Check 5: SELinux rules for the five interfaces.
    if parts is not None and vendor_extracted and system_extracted:
        try:
            ok_sel, detail = check_selinux(system_tree, vendor_tree, cfg["selinux"])
            emit("OK" if ok_sel else "BAD", "selinux", detail)
        except Exception as exc:
            emit("BAD", "selinux", str(exc))

    # Check 6: mi_ext branding.
    if parts is not None:
        try:
            ok_brand, detail = check_branding(parts["mi_ext"], cfg["branding"])
            emit("OK" if ok_brand else "BAD", "branding", detail)
        except Exception as exc:
            emit("BAD", "branding", str(exc))
    else:
        emit("BAD", "branding", "super.img partition extraction failed")

    # Check 7: boot first-stage fstab.
    try:
        with zipfile.ZipFile(zip_path) as zf:
            if zf.namelist().count("boot.img") != 1:
                raise ValueError("zip must contain exactly one boot.img")
            boot_data = zf.read("boot.img")
        ok_fstab, detail = check_fstab(boot_data)
        emit("OK" if ok_fstab else "BAD", "fstab", detail)
    except Exception as exc:
        emit("BAD", "fstab", str(exc))

    return 1 if FAIL_COUNT else 0


if __name__ == "__main__":
    try:
        rc = main(sys.argv)
    except Exception as exc:  # keep the contract visible to the shell caller
        print("semantic-audit.py: fatal: %s" % exc, file=sys.stderr)
        rc = 2
    sys.exit(rc)
