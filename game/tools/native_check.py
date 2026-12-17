#!/usr/bin/env python3
"""Static library packing checks for the exact Lantern230.apk, not a device run.

Use with aapt, apksigner, zipalign and a physical device. See docs/VERIFY.md.
No binaries are extracted or executed. Only Python standard-library modules.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import zipfile

EXPECTED = "46c54bb8e20242caed24df49e4cacd3a57b9fb3d4a531db53c53bd3412e7e7a5"
PAGE = 16384
MACHINES = {"arm64-v8a": 183, "x86_64": 62}
NAMES = ("libc++_shared.so", "libgodot_android.so")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def check_library(raw, path, abi):
    require(raw[:7] == b"\x7fELF\x02\x01\x01", path + ": expected ELF64 LE")
    machine = struct.unpack_from("<H", raw, 18)[0]
    require(machine == MACHINES[abi], path + ": machine/ABI mismatch")
    start = struct.unpack_from("<Q", raw, 32)[0]
    stride, count = struct.unpack_from("<HH", raw, 54)
    require(stride == 56 and count > 0 and start + stride * count <= len(raw),
            path + ": unexpected program header table")
    loads, protected = [], []
    for i in range(count):
        kind, flags, off, virt, _, size, mem, align = struct.unpack_from(
            "<IIQQQQQQ", raw, start + i * stride)
        if kind == 1:  # PT_LOAD
            require(align >= PAGE and align & (align - 1) == 0,
                    path + ": load alignment below 16 KiB or not a power of two")
            require((off - virt) % PAGE == 0 and off + size <= len(raw) and size <= mem,
                    path + ": invalid load layout")
            loads.append({"align": align, "offset": off, "vaddr": virt,
                          "vaddr_end": virt + mem, "flags": flags})
        elif kind == 0x6474E552:  # PT_GNU_RELRO
            protected.append((virt, virt + mem))
    require(loads and len(protected) == 1, path + ": load/RELRO header missing")
    first, last = protected[0]
    writable = [x for x in loads if x["flags"] & 2]
    require(any(x["vaddr"] <= first < last <= x["vaddr_end"] for x in writable),
            path + ": RELRO outside the expected data segment")
    # If the last protected page also held writable data AFTER RELRO, it could
    # become read-only. Separate data segments may start on a subsequent page.
    page_end = (last + PAGE - 1) // PAGE * PAGE
    for x in writable:
        require(max(last, x["vaddr"]) >= min(page_end, x["vaddr_end"]),
                path + ": writable data beside RELRO within one 16 KiB page")
    return {"path": path, "sha256": hashlib.sha256(raw).hexdigest(),
            "elf_machine": machine, "bytes_uncompressed": len(raw), "loads": loads,
            "relro_end": last, "relro_next_page": page_end,
            "writable_bytes_after_relro_on_same_page": 0}


def inspect(apk):
    digest = hashlib.sha256()
    with apk.open("rb") as source:
        for chunk in iter(lambda: source.read(1048576), b""):
            digest.update(chunk)
        require(digest.hexdigest() == EXPECTED, "APK SHA-256 does not match the frozen game")
        source.seek(0)
        result = []
        with zipfile.ZipFile(source) as z:
            actual = [k for k in z.namelist() if k.endswith(".so")]
            targets = [f"lib/{abi}/{lib}" for abi in MACHINES for lib in NAMES]
            require(sorted(actual) == sorted(targets), "unexpected native libraries")
            for path in sorted(actual):
                info = z.getinfo(path)
                require(info.compress_type == zipfile.ZIP_DEFLATED,
                        "expected compressed libraries; check ZIP offsets for uncompressed files")
                item = check_library(z.read(path), path, path.split("/")[1])
                item["compression"] = "DEFLATE"
                result.append(item)
    return {"scope": "static packing checks; does not test device runtime",
            "apk_sha256": EXPECTED, "page_bytes": PAGE, "libraries": result,
            "total_loads": sum(len(r["loads"]) for r in result)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    print(json.dumps(inspect(parser.parse_args().apk), indent=2, sort_keys=True))

