#!/usr/bin/env python3
"""Rewrite only fstab.exynos990 in an Android boot v2 image.

The boot image is copied byte for byte except for the ramdisk, and inside the
ramdisk only the fstab.exynos990 cpio record is changed. Every other cpio
record keeps its own header and data. Both gzip and legacy LZ4 ramdisks are
supported. The tool reads its own output back and stops if any section
(kernel, second, recovery_dtbo, dtb) or any other ramdisk entry changed.

Adapted from hw/boot/lib/{bootimg_ramdisk,ramdisk_cpio}.py of originos7-s20.

Usage:
  rebuild-boot.py --boot SRC.img --out OUT.img [--proof proof.txt]

Environment: none.
Exit: 0 image written and checked, 1 check failed, 2 usage or input error.
"""

import argparse
import ctypes
import ctypes.util
import gzip
import hashlib
import struct
import sys

MAGIC_BOOT = b"ANDROID!"
HEADER_V0 = 608
SECTIONS_V2 = ("kernel", "ramdisk", "second", "recovery_dtbo", "dtb")
MAGIC_CPIO = b"070701"
TRAILER = "TRAILER!!!"

# Logical partitions of this build's super.img that the LineageOS vendor
# fstab lacks. mi_ext is mounted where HyperOS init reads its build.prop and
# init rc files: /mnt/vendor/mi_ext (not /mi_ext).
EXTRA_ROWS = (
    ("odm", "/odm", "erofs", "wait,logical,first_stage_mount"),
    ("mi_ext", "/mnt/vendor/mi_ext", "erofs",
     "wait,logical,first_stage_mount,nofail"),
)
LZ4_LEGACY_MAGIC = b"\x02\x21\x4c\x18"
LZ4_LEGACY_MAX_BLOCK = 8 * 1024 * 1024


def lz4_lib():
    lib = ctypes.CDLL(ctypes.util.find_library("lz4") or "liblz4.so.1")
    lib.LZ4_compressBound.argtypes = [ctypes.c_int]
    lib.LZ4_compressBound.restype = ctypes.c_int
    lib.LZ4_compress_default.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
                                         ctypes.c_int, ctypes.c_int]
    lib.LZ4_compress_default.restype = ctypes.c_int
    lib.LZ4_decompress_safe.argtypes = [ctypes.c_void_p, ctypes.c_void_p,
                                        ctypes.c_int, ctypes.c_int]
    lib.LZ4_decompress_safe.restype = ctypes.c_int
    return lib


def lz4_legacy_decompress(blob):
    if blob[:4] != LZ4_LEGACY_MAGIC:
        raise SystemExit("not a legacy LZ4 ramdisk")
    lib = lz4_lib()
    out = bytearray()
    pos = 4
    while pos < len(blob):
        if pos + 4 > len(blob):
            raise SystemExit("truncated legacy LZ4 block header")
        size = struct.unpack_from("<I", blob, pos)[0]
        pos += 4
        block = blob[pos:pos + size]
        if len(block) != size:
            raise SystemExit("truncated legacy LZ4 block")
        src = ctypes.create_string_buffer(block, size)
        dst = ctypes.create_string_buffer(LZ4_LEGACY_MAX_BLOCK)
        n = lib.LZ4_decompress_safe(src, dst, size, LZ4_LEGACY_MAX_BLOCK)
        if n < 0:
            raise SystemExit("legacy LZ4 decompression failed")
        out += dst.raw[:n]
        pos += size
    return bytes(out)


def lz4_legacy_compress(data):
    lib = lz4_lib()
    out = bytearray(LZ4_LEGACY_MAGIC)
    for off in range(0, len(data), LZ4_LEGACY_MAX_BLOCK):
        chunk = data[off:off + LZ4_LEGACY_MAX_BLOCK]
        capacity = lib.LZ4_compressBound(len(chunk))
        src = ctypes.create_string_buffer(chunk, len(chunk))
        dst = ctypes.create_string_buffer(capacity)
        n = lib.LZ4_compress_default(src, dst, len(chunk), capacity)
        if n <= 0:
            raise SystemExit("legacy LZ4 compression failed")
        out += struct.pack("<I", n) + dst.raw[:n]
    return bytes(out)


def decompress_ramdisk(blob):
    if blob[:2] == b"\x1f\x8b":
        return "gzip", gzip.decompress(blob)
    if blob[:4] == LZ4_LEGACY_MAGIC:
        return "lz4-legacy", lz4_legacy_decompress(blob)
    raise SystemExit("unknown ramdisk compression")


def compress_ramdisk(fmt, raw):
    if fmt == "gzip":
        return gzip.compress(raw, 9, mtime=0)
    if fmt == "lz4-legacy":
        return lz4_legacy_compress(raw)
    raise SystemExit("unknown ramdisk compression: %s" % fmt)


def pad(blob, page):
    rest = len(blob) % page
    return blob if rest == 0 else blob + b"\0" * (page - rest)


def read_boot(path):
    with open(path, "rb") as fh:
        data = fh.read()
    if len(data) < HEADER_V0 or data[:8] != MAGIC_BOOT:
        raise SystemExit("%s: not an Android boot image" % path)
    h = {"_data": data}
    for key, off in (("kernel_size", 8), ("kernel_addr", 12),
                     ("ramdisk_size", 16), ("ramdisk_addr", 20),
                     ("second_size", 24), ("second_addr", 28),
                     ("tags_addr", 32), ("page_size", 36),
                     ("header_version", 40), ("os_version", 44),
                     ("recovery_dtbo_size", 1632), ("header_size", 1644),
                     ("dtb_size", 1648)):
        h[key] = struct.unpack_from("<I", data, off)[0]
    h["dtb_addr"] = struct.unpack_from("<Q", data, 1652)[0]
    if h["header_version"] != 2:
        raise SystemExit("%s: header version %d, expected 2"
                         % (path, h["header_version"]))
    if len(data) < 1660:
        raise SystemExit("%s: boot v2 header is cut" % path)
    page = h["page_size"]
    if page not in (2048, 4096):
        raise SystemExit("%s: unexpected page size %d" % (path, page))
    pos = page
    for name in SECTIONS_V2:
        size = h[name + "_size"]
        h[name] = data[pos:pos + size]
        if len(h[name]) != size:
            raise SystemExit("%s: the %s section is cut" % (path, name))
        pos += (size + page - 1) // page * page
    h["_end"] = pos
    return h


def build_boot(h, ramdisk):
    page = h["page_size"]
    head = bytearray(h["_data"][:page])
    if len(ramdisk) != h["ramdisk_size"]:
        struct.pack_into("<I", head, 16, len(ramdisk))
    img_id = hashlib.sha1(h["kernel"] + ramdisk + h["second"]
                          + h["recovery_dtbo"] + h["dtb"]).digest()
    head[576:608] = img_id + b"\0" * 12
    out = bytearray(head)
    for name in SECTIONS_V2:
        out += pad(ramdisk if name == "ramdisk" else h[name], page)
    return bytes(out) + h["_data"][h["_end"]:]


def cpio_pad(n):
    return (4 - n % 4) % 4


class Record:
    __slots__ = ("ino", "mode", "uid", "gid", "nlink", "mtime", "devmajor",
                 "devminor", "rdevmajor", "rdevminor", "name", "data")

    def __init__(self, **kw):
        for key in self.__slots__:
            if key in kw:
                setattr(self, key, kw[key])
            elif key == "data":
                self.data = b""
            elif key == "name":
                self.name = ""
            else:
                setattr(self, key, 0)

    def header(self):
        fields = (self.ino, self.mode, self.uid, self.gid, self.nlink,
                  self.mtime, len(self.data), self.devmajor, self.devminor,
                  self.rdevmajor, self.rdevminor, len(self.name) + 1, 0)
        return MAGIC_CPIO + b"".join(b"%08X" % (int(f) & 0xFFFFFFFF)
                                     for f in fields)

    def raw(self):
        out = self.header()
        name = self.name.encode() + b"\0"
        out += name + b"\0" * cpio_pad(110 + len(name))
        out += self.data + b"\0" * cpio_pad(len(self.data))
        return out


def read_cpio(data):
    records, pos = [], 0
    while pos + 110 <= len(data):
        if data[pos:pos + 6] != MAGIC_CPIO:
            raise SystemExit("no newc magic at offset %d" % pos)
        f = [int(data[pos + 6 + i * 8:pos + 14 + i * 8], 16) for i in range(13)]
        namesize, filesize = f[11], f[6]
        name = data[pos + 110:pos + 110 + namesize].rstrip(b"\0").decode(
            "utf-8", "replace")
        start = pos + 110 + namesize + cpio_pad(110 + namesize)
        body = data[start:start + filesize]
        pos = start + filesize + cpio_pad(filesize)
        if name == TRAILER:
            break
        records.append(Record(ino=f[0], mode=f[1], uid=f[2], gid=f[3],
                              nlink=f[4], mtime=f[5], devmajor=f[7],
                              devminor=f[8], rdevmajor=f[9], rdevminor=f[10],
                              name=name, data=body))
    return records


def write_cpio(records):
    out = b"".join(r.raw() for r in records)
    out += Record(name=TRAILER, nlink=1, mode=0).raw()
    return out + b"\0" * cpio_pad(len(out))


def rewrite_fstab(text):
    """Insert the missing odm and mi_ext rows after the product rows."""
    lines = text.splitlines(True)
    present = set()
    for line in lines:
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        cols = stripped.split()
        if len(cols) >= 2:
            present.add(cols[1])
    missing = [row for row in EXTRA_ROWS if row[1] not in present]
    if not missing:
        raise SystemExit("fstab.exynos990 already has odm and mi_ext")
    product = [i for i, line in enumerate(lines)
               if len(line.split()) >= 2
               and not line.lstrip().startswith("#")
               and line.split()[1] == "/product"]
    if not product:
        raise SystemExit("no product row in fstab.exynos990")
    insert_at = product[-1] + 1
    rows = ["%s\t%s\t%s\tro\t%s\n" % row for row in missing]
    new_lines = lines[:insert_at] + rows + lines[insert_at:]
    return "".join(new_lines), [], [x.rstrip("\n") for x in new_lines]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--boot", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--proof", default="")
    args = ap.parse_args()

    image = read_boot(args.boot)
    rd_fmt, ramdisk_raw = decompress_ramdisk(image["ramdisk"])
    records = read_cpio(ramdisk_raw)
    names = {r.name: r for r in records}
    fstab_name = None
    for cand in ("fstab.exynos990", "system/etc/fstab.exynos990",
                 "first_stage_ramdisk/fstab.exynos990",
                 "first_stage_ramdisk/system/etc/fstab.exynos990"):
        if cand in names:
            fstab_name = cand
            break
    if fstab_name is None:
        raise SystemExit("no fstab.exynos990 in the ramdisk")
    before_text = names[fstab_name].data.decode("utf-8", "replace")
    after_text, removed, added = rewrite_fstab(before_text)
    names[fstab_name].data = after_text.encode()

    new_raw = write_cpio(records)
    new_rd = compress_ramdisk(rd_fmt, new_raw)
    out = build_boot(image, new_rd)
    with open(args.out, "wb") as fh:
        fh.write(out)

    # Read back and prove the edit.
    back = read_boot(args.out)
    if back["ramdisk"] != new_rd:
        raise SystemExit("the ramdisk of the new image is not the one written")
    for name in ("kernel", "second", "recovery_dtbo", "dtb"):
        if back[name] != image[name]:
            raise SystemExit("the %s section changed" % name)
    back_records = read_cpio(decompress_ramdisk(back["ramdisk"])[1])
    original_records = read_cpio(ramdisk_raw)
    before_by_name = {r.name: r for r in original_records}
    after_by_name = {r.name: r for r in back_records}
    if set(before_by_name) != set(after_by_name):
        raise SystemExit("the set of ramdisk entries changed")
    changed = [n for n in before_by_name
               if before_by_name[n].raw() != after_by_name[n].raw()]
    if changed != [fstab_name]:
        raise SystemExit("entries changed besides the fstab: %s"
                         % ", ".join(changed))
    if back["kernel"] != image["kernel"]:
        raise SystemExit("kernel differs")
    if len(out) > 61865984:
        raise SystemExit("boot image is larger than the boot partition")

    before_lines = before_text.splitlines()
    after_lines = after_text.splitlines()
    diff = ["- " + x for x in before_lines if x not in after_lines]
    diff += ["+ " + x for x in after_lines if x not in before_lines]
    src_sha = hashlib.sha256(image["_data"]).hexdigest()
    out_sha = hashlib.sha256(out).hexdigest()
    proof = []
    proof.append("boot edit proof")
    proof.append("source: %s (%d bytes, sha256 %s)"
                 % (args.boot, len(image["_data"]), src_sha))
    proof.append("result: %s (%d bytes, sha256 %s)"
                 % (args.out, len(out), out_sha))
    proof.append("ramdisk %s: %d -> %d bytes"
                 % (rd_fmt, len(image["ramdisk"]), len(new_rd)))
    proof.append("header id: %s -> %s"
                 % (image["_data"][576:596].hex(), out[576:596].hex()))
    proof.append("sections: kernel, second, recovery_dtbo, dtb byte for byte identical")
    proof.append("ramdisk entries: %d before, %d after; changed: %s"
                 % (len(records), len(back_records), ", ".join(changed)))
    proof.append("fstab diff:")
    proof.extend("  " + ln for ln in diff)
    text = "\n".join(proof) + "\n"
    if args.proof:
        with open(args.proof, "w", encoding="utf-8") as fh:
            fh.write(text)
    sys.stdout.write(text)


if __name__ == "__main__":
    main()
