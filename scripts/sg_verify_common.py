#!/usr/bin/env python3
"""Shared status model and Mach-O helpers for the Spotium pipeline verifiers.

The verifiers must never turn an unchecked property into PASS. Every check reports one of
PASS, FAIL, BLOCKED, NOT_APPLICABLE or NOT_VERIFIABLE. The overall result is the most severe
non-PASS state: FAIL > BLOCKED > NOT_VERIFIABLE > PASS. NOT_APPLICABLE checks are informational
for a documented build mode (for example Pixie in a --no-pixie diagnostic build).
"""
import hashlib
import plistlib
import struct
from pathlib import Path

PASS = "PASS"
FAIL = "FAIL"
BLOCKED = "BLOCKED"
NOT_APPLICABLE = "NOT_APPLICABLE"
NOT_VERIFIABLE = "NOT_VERIFIABLE"
STATUSES = (PASS, FAIL, BLOCKED, NOT_APPLICABLE, NOT_VERIFIABLE)
EXIT_CODES = {PASS: 0, FAIL: 1, BLOCKED: 3, NOT_VERIFIABLE: 4}

CPU_TYPES = {
    0x0100000C: "arm64",
    0x01000007: "x86_64",
    0x00000007: "i386",
    0x0000000C: "arm",
    0x0200000C: "arm64_32",
}
CPU_SUBTYPE_ARM64E = 2


class MachOError(ValueError):
    pass


class Report:
    def __init__(self, kind, artifact=None, extra=None):
        self.kind = kind
        self.artifact = artifact
        self.extra = dict(extra or {})
        self.checks = []

    def add(self, check_id, status, detail="", name=None):
        if status not in STATUSES:
            raise ValueError("bad status: %r" % status)
        self.checks.append({
            "id": check_id,
            "name": name or check_id,
            "status": status,
            "detail": str(detail),
        })

    def counts(self):
        result = {status: 0 for status in STATUSES}
        for check in self.checks:
            result[check["status"]] += 1
        return result

    def overall(self):
        seen = self.counts()
        if seen[FAIL]:
            return FAIL
        if seen[BLOCKED]:
            return BLOCKED
        if seen[NOT_VERIFIABLE]:
            return NOT_VERIFIABLE
        return PASS

    def exit_code(self):
        return EXIT_CODES[self.overall()]

    def to_dict(self):
        return {
            "version": 1,
            "kind": self.kind,
            "artifact": self.artifact,
            "overall": self.overall(),
            "exit_code": self.exit_code(),
            "counts": self.counts(),
            "checks": self.checks,
            "summary": self.extra,
        }

    def render_text(self):
        lines = []
        for check in self.checks:
            detail = (" - " + check["detail"]) if check["detail"] else ""
            lines.append("%-14s %s%s" % (check["status"], check["id"], detail))
        overall = self.overall()
        lines.append("OVERALL: %s (exit %s)" % (overall, self.exit_code()))
        return "\n".join(lines)


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()



def _arch_name(cputype, cpusubtype):
    name = CPU_TYPES.get(cputype, "cpu_%#x" % cputype)
    if name == "arm64" and (cpusubtype & 0x00FFFFFF) == CPU_SUBTYPE_ARM64E:
        return "arm64e"
    if name == "arm64_32":
        return "arm64_32"
    return name


def _read_cstring(data, start, end):
    if start < 0 or start >= end:
        raise MachOError("string offset outside load command")
    raw = data[start:end]
    return raw.split(b"\x00", 1)[0].decode("utf-8", "replace")


def _parse_entitlements_blob(blob):
    if len(blob) < 12:
        raise MachOError("code signature blob is too short")
    magic, length, count = struct.unpack_from(">III", blob, 0)
    if magic != 0xFADE0CC0:
        raise MachOError("unexpected code signature superblob magic %#x" % magic)
    if length < 12 or length > len(blob) or count > 4096:
        raise MachOError("invalid code signature header")
    for index in range(count):
        entry = 12 + index * 8
        if entry + 8 > length:
            raise MachOError("truncated code signature index")
        blob_type, offset = struct.unpack_from(">II", blob, entry)
        if blob_type != 5:
            continue
        if offset + 8 > length:
            raise MachOError("truncated entitlements offset")
        blob_magic, blob_length = struct.unpack_from(">II", blob, offset)
        if blob_magic != 0xFADE7171:
            raise MachOError("unexpected entitlements magic %#x" % blob_magic)
        if blob_length < 8 or offset + blob_length > length:
            raise MachOError("invalid entitlements blob length")
        try:
            value = plistlib.loads(blob[offset + 8:offset + blob_length])
        except Exception as error:
            raise MachOError("cannot parse entitlements plist: %s" % error)
        if not isinstance(value, dict):
            raise MachOError("embedded entitlements are not a dictionary")
        return value
    return None


def _parse_thin(data, base=0):
    if base < 0 or base + 28 > len(data):
        raise MachOError("file is too short for a Mach-O header")
    short = struct.unpack_from("<I", data, base)[0]
    if short == 0xFEEDFACE:
        endian, is64 = "<", False
    elif short == 0xFEEDFACF:
        endian, is64 = "<", True
    elif short == 0xCEFAEDFE:
        endian, is64 = ">", False
    elif short == 0xCFFAEDFE:
        endian, is64 = ">", True
    else:
        raise MachOError("not a Mach-O file (magic %s)" % data[base:base + 4].hex())
    header_size = 32 if is64 else 28
    if base + header_size > len(data):
        raise MachOError("truncated Mach-O header")
    cputype, cpusubtype, filetype, ncmds, sizeofcmds, flags = struct.unpack_from(
        endian + "IIIIII", data, base + 4)
    if ncmds > 65535 or header_size + sizeofcmds > len(data) - base:
        raise MachOError("invalid Mach-O load command table")
    arch = _arch_name(cputype, cpusubtype)
    load_dylibs = []
    id_dylib = None
    entitlements = None
    entitlements_error = None
    offset = base + header_size
    end = offset + sizeofcmds
    for _ in range(ncmds):
        if offset + 8 > end:
            raise MachOError("truncated load command")
        cmd, cmdsize = struct.unpack_from(endian + "II", data, offset)
        if cmdsize < 8 or offset + cmdsize > end:
            raise MachOError("invalid load command size")
        plain = cmd & 0x7FFFFFFF
        if plain in (0x0C, 0x18, 0x1F, 0x20, 0x23, 0x0D):
            if cmdsize < 24:
                raise MachOError("truncated dylib command")
            name_offset = struct.unpack_from(endian + "I", data, offset + 8)[0]
            name = _read_cstring(data, offset + name_offset, offset + cmdsize)
            if plain == 0x0D:
                id_dylib = name
            else:
                load_dylibs.append(name)
        elif plain == 0x1D:
            if cmdsize < 16:
                raise MachOError("truncated code signature command")
            dataoff, datasize = struct.unpack_from(endian + "II", data, offset + 8)
            if dataoff + datasize > len(data) or datasize <= 0:
                entitlements_error = "code signature points outside the file"
            else:
                try:
                    entitlements = _parse_entitlements_blob(data[dataoff:dataoff + datasize])
                    if entitlements is None:
                        entitlements_error = "code signature has no entitlements blob"
                except MachOError as error:
                    entitlements_error = str(error)
        offset += cmdsize
    return {
        "arch": arch,
        "cputype": cputype,
        "cpusubtype": cpusubtype,
        "filetype": filetype,
        "load_dylibs": load_dylibs,
        "id_dylib": id_dylib,
        "entitlements": entitlements,
        "entitlements_error": entitlements_error,
        "error": None,
    }


def macho_info(data):
    """Return {'format': 'thin'|'fat', 'slices': [...], 'archs': [...]} or raise MachOError."""
    if len(data) < 4:
        raise MachOError("file is too short to be a Mach-O binary")
    head = data[:4]
    if head in (b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf", b"\xbe\xba\xfe\xca", b"\xbf\xba\xfe\xca"):
        endian = ">" if head in (b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf") else "<"
        fat64 = head in (b"\xca\xfe\xba\xbf", b"\xbf\xba\xfe\xca")
        if len(data) < 8:
            raise MachOError("truncated fat Mach-O header")
        nfat = struct.unpack_from(endian + "I", data, 4)[0]
        if nfat == 0 or nfat > 64:
            raise MachOError("invalid fat Mach-O slice count %d" % nfat)
        entry_size = 32 if fat64 else 20
        if 8 + nfat * entry_size > len(data):
            raise MachOError("truncated fat Mach-O slice table")
        slices = []
        for index in range(nfat):
            entry = 8 + index * entry_size
            if fat64:
                cputype, cpusubtype, offset, size, align, _reserved = struct.unpack_from(
                    endian + "IIQQII", data, entry)
            else:
                cputype, cpusubtype, offset, size, align = struct.unpack_from(
                    endian + "IIIII", data, entry)
                _reserved = 0
            if offset + size > len(data) or size < 28:
                raise MachOError("fat Mach-O slice %d points outside the file" % index)
            try:
                parsed = _parse_thin(data[offset:offset + size], 0)
                parsed["slice_offset"] = offset
                parsed["slice_size"] = size
                parsed["align"] = align
                slices.append(parsed)
            except MachOError as error:
                raise MachOError("fat Mach-O slice %d: %s" % (index, error))
        return {"format": "fat", "slices": slices, "archs": [item["arch"] for item in slices]}
    parsed = _parse_thin(data, 0)
    parsed["slice_offset"] = 0
    parsed["slice_size"] = len(data)
    return {"format": "thin", "slices": [parsed], "archs": [parsed["arch"]]}


def archive_archs(path):
    """Return (archs, member_count) for a Mach-O static archive, or raise MachOError."""
    try:
        data = Path(path).read_bytes()
    except OSError as error:
        raise MachOError("cannot read archive: %s" % error)
    if not data.startswith(b"!<arch>\n"):
        raise MachOError("not an ar archive")
    archs = []
    members = 0
    offset = 8
    while offset + 60 <= len(data):
        header = data[offset:offset + 60]
        if header[58:60] != b"`\n":
            raise MachOError("invalid ar member header")
        name = header[:16].decode("ascii", "replace").strip()
        try:
            size = int(header[48:58].decode("ascii").strip() or "0")
        except ValueError:
            raise MachOError("invalid ar member size")
        start = offset + 60
        end = start + size
        if end > len(data):
            raise MachOError("truncated ar member")
        payload = data[start:end]
        if name.startswith("#1/"):
            # BSD extended names prefix the member payload with the real file name.
            try:
                name_length = int(name[3:])
            except ValueError:
                raise MachOError("invalid BSD ar extended name")
            if name_length < 0 or name_length > len(payload):
                raise MachOError("truncated BSD ar extended name")
            name = payload[:name_length].split(b"\x00", 1)[0].decode("utf-8", "replace")
            payload = payload[name_length:]
        if not name.startswith("__.SYMDEF") and not name.startswith("/"):
            try:
                info = macho_info(payload)
            except MachOError:
                info = None
            if info is not None:
                members += 1
                for arch in info["archs"]:
                    if arch not in archs:
                        archs.append(arch)
        offset = end + (size % 2)
    if members == 0:
        raise MachOError("archive contains no Mach-O members")
    return archs, members
