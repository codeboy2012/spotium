#!/usr/bin/env python3
"""Phase 23 AES-256 testing archive helper.

Reads the archive password ONLY from the SPOTIUM_TEST_ARCHIVE_PASSWORD environment variable. It
never accepts a password argument, never writes the password to disk, and never prints it.

Requires pyzipper (tested with 0.4.0), which writes genuine WinZip AES-256 (AE-2 / method 99)
encryption, not legacy ZipCrypto.

Usage:
  python3 harness/phase23/package_encrypted_archive.py package IPA ZIP
  python3 harness/phase23/package_encrypted_archive.py verify ZIP --expected-sha256 HEX
"""
import argparse
import hashlib
import json
import os
import pathlib
import secrets
import struct
import sys
import tempfile

ENV_NAME = "SPOTIUM_TEST_ARCHIVE_PASSWORD"
EXPECTED_ARCHIVE_NAME = "Spotium-v4-Development-Preview-Testing.zip"
CHUNK = 1024 * 1024


def fail(message, code=1):
    print(f"ERROR: {message}", file=sys.stderr)
    return code


def password_from_env():
    value = os.environ.get(ENV_NAME, "")
    if not value:
        raise RuntimeError(f"{ENV_NAME} is not set; refusing to package or verify an encrypted archive")
    if len(value.encode("utf-8")) > 1024:
        raise RuntimeError("archive password is unreasonably long")
    return value.encode("utf-8")


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(CHUNK), b""):
            digest.update(chunk)
    return digest.hexdigest()


def inspect_aes256_archive(path):
    """Confirm the first/only entry uses WinZip AES-256 (AE-2, strength 3), not ZipCrypto."""
    with open(path, "rb") as handle:
        header = handle.read(30)
        if len(header) < 30 or header[:4] != b"PK\x03\x04":
            raise RuntimeError("not a ZIP local file header")
        flags, method = struct.unpack_from("<HH", header, 6)
        name_len, extra_len = struct.unpack_from("<HH", header, 26)
        name = handle.read(name_len)
        extra = handle.read(extra_len)
    aes = None
    offset = 0
    while offset + 4 <= len(extra):
        header_id, size = struct.unpack_from("<HH", extra, offset)
        data = extra[offset + 4:offset + 4 + size]
        offset += 4 + size
        if header_id == 0x9901 and len(data) >= 7:
            vendor_version, vendor_id, strength, actual_method = struct.unpack_from("<H2sBH", data, 0)
            aes = {
                "aesExtraField": "0x9901",
                "vendorVersion": vendor_version,
                "vendorId": vendor_id.decode("ascii", "replace"),
                "keyStrength": strength,
                "actualCompressionMethod": actual_method,
            }
            break
    if not (flags & 0x0001):
        raise RuntimeError("ZIP entry is not encrypted (general-purpose bit 0 clear)")
    if method != 99 or aes is None:
        raise RuntimeError("ZIP entry is not WinZip AES method 99 (legacy ZipCrypto or unencrypted)")
    if aes["vendorVersion"] != 2 or aes["vendorId"] != "AE" or aes["keyStrength"] != 3:
        raise RuntimeError(f"ZIP entry is not AES-256 AE-2: {aes}")
    return {
        "entryName": name.decode("utf-8", "replace"),
        "generalPurposeFlag": flags,
        "headerCompressionMethod": method,
        "actualCompressionMethod": aes["actualCompressionMethod"],
        "encryption": "AES-256 (WinZip AE-2, method 99, key strength 3)",
        **aes,
    }


def verify_archive(zip_path, expected_sha256=None, expected_name=None):
    password = password_from_env()
    import pyzipper

    zip_path = pathlib.Path(zip_path)
    if not zip_path.is_file():
        raise RuntimeError(f"archive not found: {zip_path}")
    raw = inspect_aes256_archive(zip_path)
    with pyzipper.AESZipFile(zip_path) as zf:
        infos = zf.infolist()
        if len(infos) != 1:
            raise RuntimeError(f"archive must contain exactly one file entry, found {len(infos)}")
        info = infos[0]
        if info.is_dir():
            raise RuntimeError("archive contains a directory entry instead of the IPA")
        name = info.filename
        if expected_name and name != expected_name:
            raise RuntimeError(f"archive entry name {name!r} != expected {expected_name!r}")
        if name != raw["entryName"]:
            raise RuntimeError("local header entry name differs from central directory")
        if info.compress_type != raw["actualCompressionMethod"]:
            raise RuntimeError("central directory compression method differs from AES header")
        size = info.file_size

        # 1) No password must fail with the library's explicit password-required error.
        zf.setpassword(None)
        try:
            zf.read(name, pwd=None)
            raise RuntimeError("archive opened without a password")
        except RuntimeError as error:
            if "requires a password" not in str(error):
                raise
        passwordless_failed = True

        # 2) A random wrong password must fail with the library's bad-password error.
        zf.setpassword(secrets.token_bytes(24))
        try:
            zf.read(name)
            raise RuntimeError("archive opened with an incorrect password")
        except RuntimeError as error:
            if "Bad password for file" not in str(error):
                raise
        wrong_password_failed = True

        # 3) The configured password must pass and extract the exact expected bytes.
        zf.setpassword(password)
        test_result = zf.testzip()
        if test_result is not None:
            raise RuntimeError(f"archive integrity check failed for {test_result}")
        # Stream extraction into a temporary file so the IPA is never placed in a public
        # release directory; compare its SHA-256 and size, then remove it immediately.
        with tempfile.TemporaryDirectory(prefix="spotium-phase23-extract.") as tmp:
            extracted = pathlib.Path(tmp) / pathlib.Path(name).name
            with zf.open(name, pwd=password) as source, open(extracted, "wb") as target:
                for chunk in iter(lambda: source.read(CHUNK), b""):
                    target.write(chunk)
            extracted_size = extracted.stat().st_size
            extracted_sha = sha256_file(extracted)
            extracted.unlink()
        if extracted_size != size:
            raise RuntimeError(f"extracted size {extracted_size} != archive entry size {size}")
        if expected_sha256 and extracted_sha != expected_sha256:
            raise RuntimeError(f"extracted SHA-256 {extracted_sha} != expected {expected_sha256}")
    return {
        "archive": str(zip_path),
        "archiveSize": zip_path.stat().st_size,
        "archiveSha256": sha256_file(zip_path),
        "entryName": name,
        "entrySize": size,
        "encryption": raw["encryption"],
        "aesExtraField": raw["aesExtraField"],
        "vendorVersion": raw["vendorVersion"],
        "vendorId": raw["vendorId"],
        "keyStrength": raw["keyStrength"],
        "headerCompressionMethod": raw["headerCompressionMethod"],
        "actualCompressionMethod": raw["actualCompressionMethod"],
        "generalPurposeFlag": raw["generalPurposeFlag"],
        "passwordlessOpenFailed": passwordless_failed,
        "wrongPasswordOpenFailed": wrong_password_failed,
        "correctPasswordVerified": True,
        "extractedIpaSha256": extracted_sha,
        "extractedIpaSize": extracted_size,
        "sha256MatchesExpected": bool(expected_sha256 and extracted_sha == expected_sha256),
        "temporaryExtractionRemoved": True,
        "passwordDisclosed": False,
    }


def package_archive(ipa_path, zip_path):
    password = password_from_env()
    import pyzipper
    from pyzipper import WZ_AES

    ipa_path = pathlib.Path(ipa_path)
    zip_path = pathlib.Path(zip_path)
    if not ipa_path.is_file():
        raise RuntimeError(f"IPA not found: {ipa_path}")
    if ipa_path.suffix.lower() != ".ipa":
        raise RuntimeError("only an .ipa input can be packaged")
    if zip_path.suffix.lower() != ".zip":
        raise RuntimeError("output must be a .zip archive")
    if zip_path.name != EXPECTED_ARCHIVE_NAME:
        raise RuntimeError(f"output archive must be named {EXPECTED_ARCHIVE_NAME}")
    if zip_path.exists():
        raise RuntimeError(f"refusing to overwrite existing archive: {zip_path}")
    ipa_sha = sha256_file(ipa_path)
    ipa_size = ipa_path.stat().st_size
    zip_path.parent.mkdir(parents=True, exist_ok=True)
    partial = zip_path.with_name(zip_path.name + ".partial")
    if partial.exists():
        partial.unlink()
    try:
        with pyzipper.AESZipFile(partial, "w", compression=pyzipper.ZIP_STORED,
                                 encryption=WZ_AES, allowZip64=True) as zf:
            zf.setpassword(password)
            zf.setencryption(WZ_AES, nbits=256, force_wz_aes_version=2)
            zf.write(ipa_path, arcname=ipa_path.name)
        # Verify the complete AES-256 archive at its temporary path BEFORE publishing it to
        # the final filename. Any failure removes the partial file and leaves no archive.
        verification = verify_archive(partial, expected_sha256=ipa_sha, expected_name=ipa_path.name)
        os.replace(partial, zip_path)
    except BaseException:
        if partial.exists():
            partial.unlink()
        raise
    verification["archive"] = str(zip_path)
    return {
        "label": "LOCAL ENCRYPTED TESTING ARCHIVE — NOT PUBLISHED YET",
        "sourceIpa": str(ipa_path),
        "sourceIpaSize": ipa_size,
        "sourceIpaSha256": ipa_sha,
        "verification": verification,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    pkg = sub.add_parser("package", help="create and verify an AES-256 archive")
    pkg.add_argument("ipa")
    pkg.add_argument("zip")
    ver = sub.add_parser("verify", help="verify an existing AES-256 archive")
    ver.add_argument("zip")
    ver.add_argument("--expected-sha256", required=True)
    ver.add_argument("--expected-name", default=None)
    args = parser.parse_args()
    try:
        if args.command == "package":
            result = package_archive(args.ipa, args.zip)
        else:
            result = verify_archive(args.zip, expected_sha256=args.expected_sha256,
                                    expected_name=args.expected_name)
    except ModuleNotFoundError as error:
        if error.name == "pyzipper":
            return fail("pyzipper is required: python3 -m pip install --target <dir> pyzipper "
                        "and run with PYTHONPATH=<dir>", 2)
        raise
    except Exception as error:
        return fail(str(error), 2)
    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
