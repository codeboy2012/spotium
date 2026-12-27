#!/usr/bin/env python3
"""Phase 12 tests: explicit source-foundation contract, verifier hardening and gate retention.

The fixture builds a temporary source tree from the repository's real licence/notice files and
a synthetic completed disposition, plus synthetic IPA fixtures. No real Chroma artifact is
modified; no build, signing, installation or device operation is performed.
"""
import importlib.util
import json
import plistlib
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = ROOT / "scripts"
VERIFY_SOURCE = SCRIPTS / "verify-source-foundation.py"
VERIFY_IPA = SCRIPTS / "verify-ipa.py"
VERIFY_PREFLIGHT = SCRIPTS / "verify-preflight.py"
VERIFY_FOUNDATION = SCRIPTS / "verify-foundation.py"
PIPELINE = SCRIPTS / "pipeline.sh"
CLEAN_924 = Path.home() / "Downloads" / "SpotifyIPAs" / "com.spotify.client_v9.2.4_und3fined.ipa"
CHROMA_12 = ROOT / "out" / "chroma-1.2.0.ipa"
CHROMA_13 = ROOT / "out" / "chroma-1.3.0.ipa"
TEST_IPA = ROOT / "outputs" / "Spotium-v4-test.ipa"


def read(path):
    return Path(path).read_text(encoding="utf-8")


def run(args, timeout=180):
    return subprocess.run([str(arg) for arg in args], capture_output=True, text=True,
                          timeout=timeout, cwd=str(ROOT))


def load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def checks_by_id(payload):
    return {check["id"]: check for check in payload["checks"]}


class Phase12Tests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = load_module("phase12_verify_source", VERIFY_SOURCE)
        cls.phase10 = load_module("phase12_phase10_helpers", ROOT / "harness" / "phase10" / "test_phase10.py")
        cls.preflight = load_module("phase12_verify_preflight", VERIFY_PREFLIGHT)

    def setUp(self):
        self._temp = tempfile.TemporaryDirectory(prefix="phase12-")
        self.temp = Path(self._temp.name)

    def tearDown(self):
        self._temp.cleanup()

    def make_source_tree(self):
        """Valid synthetic source tree: real licence/notice inputs, all required paths, full status."""
        root = self.temp / "source"
        root.mkdir()
        for rel in self.source.NOTICE_FILES:
            destination = root / rel
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / rel, destination)
        for rel in ("tweak/Sources/Core/SGSpotifySupport.h",
                    "vendor/vitrine-pixie/NativeDownloads/targets/patterns-9.2.4.json"):
            destination = root / rel
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / rel, destination)
        overlay = root / "plist" / "liquid-glass.plist"
        overlay.parent.mkdir(parents=True, exist_ok=True)
        overlay.write_bytes(plistlib.dumps(self.phase10.HOST_INFO_BASE))
        for rel in set(self.source.SOURCE_REQUIRED_FILES) | set(self.source.PIXIE_REQUIRED_FILES):
            path = root / rel
            if path.exists():
                continue
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"fixture source input\n")
        for rel in set(self.source.SOURCE_REQUIRED_DIRS) | set(self.source.PIXIE_REQUIRED_DIRS):
            path = root / rel
            path.mkdir(parents=True, exist_ok=True)
            if not any(item.is_file() for item in path.rglob("*")):
                (path / ".fixture").write_bytes(b"fixture\n")
        (root / "icons" / "fixture.png").write_bytes(b"\x89PNG\r\n\x1a\nfixture")
        disposition = json.loads(read(ROOT / "outputs" / "phase8-chroma-disposition.json"))
        required = 0
        for feature in disposition["features"]:
            origin = feature.get("phase7_origin") or {}
            if origin.get("exists_in_chroma_1_2") is True:
                feature["phase7_status"] = self.source.ALLOWED_FEATURE_STATUS
                required += 1
        self.assertEqual(required, 77)
        destination = root / "outputs" / "phase8-chroma-disposition.json"
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_text(json.dumps(disposition, indent=2), encoding="utf-8")
        return root

    def candidate(self, name="candidate.ipa", **kwargs):
        return self.phase10.build_ipa(self.temp / name, **kwargs)

    def run_contract(self, source_root, *extra):
        result = run([sys.executable, VERIFY_SOURCE, "--source-root", source_root, "--json", *extra])
        try:
            payload = json.loads(result.stdout)
        except json.JSONDecodeError:
            self.fail("contract did not print JSON (rc %s):\n%s\n%s" % (
                result.returncode, result.stdout, result.stderr))
        return result, payload

    def run_verify_ipa(self, ipa, overlay, *extra):
        result = run([sys.executable, VERIFY_IPA, ipa, "--overlay-plist", overlay, "--json", *extra])
        try:
            payload = json.loads(result.stdout)
        except json.JSONDecodeError:
            self.fail("verify-ipa did not print JSON (rc %s):\n%s\n%s" % (
                result.returncode, result.stdout, result.stderr))
        return result, payload

    def test_valid_source_fixture_accepted(self):
        source_root = self.make_source_tree()
        ipa = self.candidate()
        result, payload = self.run_contract(source_root, "--ipa", ipa)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(payload["overall"], "PASS")
        self.assertEqual(payload["exit_code"], 0)
        checks = checks_by_id(payload)
        for check_id in ("provenance.root_license", "provenance.pixie_license", "provenance.notice",
                         "provenance.notice_files", "provenance.no_conflicting_header",
                         "provenance.no_chroma_binary", "source.components",
                         "source.pixie_integration", "target.spotify_924", "features.chroma_1_2",
                         "candidate.ipa"):
            self.assertEqual(checks[check_id]["status"], "PASS", "%s: %s" % (check_id, checks[check_id]))
        self.assertIn("77/77", checks["features.chroma_1_2"]["detail"])
        self.assertEqual(payload["summary"]["candidate_sha256"], __import__("hashlib").sha256(
            ipa.read_bytes()).hexdigest())

    def test_real_repository_contract_is_blocked(self):
        result = run([sys.executable, VERIFY_SOURCE, "--json"])
        self.assertEqual(result.returncode, 3, result.stdout + result.stderr)
        payload = json.loads(result.stdout)
        self.assertEqual(payload["overall"], "BLOCKED")
        checks = checks_by_id(payload)
        for check_id in ("provenance.root_license", "provenance.pixie_license", "provenance.notice",
                         "provenance.notice_files", "provenance.no_conflicting_header",
                         "provenance.no_chroma_binary", "source.components",
                         "source.pixie_integration", "target.spotify_924"):
            self.assertEqual(checks[check_id]["status"], "PASS", "%s: %s" % (check_id, checks[check_id]))
        self.assertEqual(checks["features.chroma_1_2"]["status"], "BLOCKED")
        disposition = json.loads((ROOT / "outputs/phase8-chroma-disposition.json").read_text())
        required = [f for f in disposition["features"]
                    if f.get("phase7_origin", {}).get("exists_in_chroma_1_2")]
        expected_counts = dict(__import__("collections").Counter(f["phase7_status"] for f in required))
        self.assertIn("%d/77" % expected_counts.get("implemented_unverified_in_spotium", 0),
                      checks["features.chroma_1_2"]["detail"])
        self.assertEqual(checks["candidate.ipa"]["status"], "BLOCKED")
        payload_counts = {k: v for k, v in expected_counts.items() if k != "implemented_unverified_in_spotium"}
        self.assertEqual(payload["summary"]["chroma_1_2_feature_counts"], payload_counts)

    def test_wrong_spotify_version_rejected(self):
        source_root = self.make_source_tree()
        wrong = self.candidate("wrong-version.ipa", version="9.2.8", build="920802985")
        result, payload = self.run_contract(source_root, "--ipa", wrong)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertEqual(payload["overall"], "FAIL")
        checks = checks_by_id(payload)
        self.assertEqual(checks["candidate.ipa"]["status"], "FAIL")
        self.assertIn("app.version", checks["candidate.ipa"]["detail"])

        wrong_build = self.candidate("wrong-build.ipa", version="9.2.4", build="920402657")
        result, payload = self.run_contract(source_root, "--ipa", wrong_build)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        checks = checks_by_id(payload)
        self.assertEqual(checks["candidate.ipa"]["status"], "FAIL")
        self.assertIn("app.build", checks["candidate.ipa"]["detail"])

        patterns = source_root / "vendor/vitrine-pixie/NativeDownloads/targets/patterns-9.2.4.json"
        value = json.loads(read(patterns))
        value["reference_version"] = "9.2.8"
        value["reference_build"] = "920802985"
        patterns.write_text(json.dumps(value), encoding="utf-8")
        result, payload = self.run_contract(source_root)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        checks = checks_by_id(payload)
        self.assertEqual(checks["target.spotify_924"]["status"], "FAIL")
        self.assertIn("9.2.8", checks["target.spotify_924"]["detail"])

    def test_missing_required_components_rejected(self):
        source_root = self.make_source_tree()
        shutil.rmtree(source_root / "tweak/Sources/Redesigned")
        (source_root / "extension/OpenSpotify/Resources/content.js").unlink()
        result, payload = self.run_contract(source_root)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertEqual(payload["overall"], "FAIL")
        checks = checks_by_id(payload)
        self.assertEqual(checks["source.components"]["status"], "FAIL")
        self.assertIn("tweak/Sources/Redesigned/", checks["source.components"]["detail"])
        self.assertIn("extension/OpenSpotify/Resources/content.js", checks["source.components"]["detail"])
        self.assertEqual(checks["source.pixie_integration"]["status"], "PASS")
        self.assertEqual(checks["target.spotify_924"]["status"], "PASS")
        self.assertEqual(checks["features.chroma_1_2"]["status"], "PASS")

    def test_missing_pixie_source_rejected(self):
        source_root = self.make_source_tree()
        (source_root / "vendor/vitrine-pixie/NativeDownloads/tools/select_target.py").unlink()
        (source_root / "tweak/Sources/Shared/Pixie/PixieNetwork.m").unlink()
        result, payload = self.run_contract(source_root, "--ipa", self.candidate())
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        checks = checks_by_id(payload)
        self.assertEqual(checks["source.pixie_integration"]["status"], "FAIL")
        detail = checks["source.pixie_integration"]["detail"]
        self.assertIn("select_target.py", detail)
        self.assertIn("PixieNetwork.m", detail)

    def test_candidate_without_pixie_rejected(self):
        source_root = self.make_source_tree()
        no_pixie = self.candidate("no-pixie.ipa", include_pixie=False)
        result, payload = self.run_contract(source_root, "--ipa", no_pixie)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        checks = checks_by_id(payload)
        self.assertEqual(checks["candidate.ipa"]["status"], "FAIL")
        detail = checks["candidate.ipa"]["detail"]
        for check_id in ("pixie.engine", "pixie.injection", "pixie.notices"):
            self.assertIn(check_id, detail)

    def test_incorrect_load_commands_rejected(self):
        source_root = self.make_source_tree()
        bad = self.candidate("bad-loads.ipa", main_libs=["@rpath/spotifyglass.dylib"])
        result, direct = self.run_verify_ipa(bad, source_root / "plist/liquid-glass.plist")
        self.assertEqual(result.returncode, 1)
        direct_checks = checks_by_id(direct)
        self.assertEqual(direct_checks["main.load.spotifyglass"]["status"], "PASS")
        self.assertEqual(direct_checks["main.load.appgroups"]["status"], "FAIL")
        self.assertEqual(direct_checks["pixie.injection"]["status"], "FAIL")

        result, payload = self.run_contract(source_root, "--ipa", bad)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        checks = checks_by_id(payload)
        self.assertEqual(checks["candidate.ipa"]["status"], "FAIL")
        self.assertIn("main.load.appgroups", checks["candidate.ipa"]["detail"])
        self.assertIn("pixie.injection", checks["candidate.ipa"]["detail"])

    def test_invalid_archives_rejected_without_traceback(self):
        source_root = self.make_source_tree()
        overlay = source_root / "plist/liquid-glass.plist"
        garbage = self.temp / "garbage.ipa"
        garbage.write_bytes(b"this is not a zip archive\n")
        result, payload = self.run_contract(source_root, "--ipa", garbage)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        checks = checks_by_id(payload)
        self.assertEqual(checks["candidate.ipa"]["status"], "FAIL")
        self.assertIn("archive.readable", checks["candidate.ipa"]["detail"])

        result = run([sys.executable, VERIFY_PREFLIGHT, garbage, "--no-pixie", "--json"])
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("Traceback", result.stderr + result.stdout)
        payload = json.loads(result.stdout)
        self.assertEqual(payload["overall"], "FAIL")
        self.assertEqual(checks_by_id(payload)["target.ipa.readable"]["status"], "FAIL")

        stored = self.candidate("encrypted-main.ipa", compression=zipfile.ZIP_STORED)
        self.phase10.mark_stored_entry_encrypted(stored, "Payload/Spotify.app/Spotify")
        result = run([sys.executable, VERIFY_PREFLIGHT, stored, "--no-pixie", "--json"])
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("Traceback", result.stderr + result.stdout)
        payload = json.loads(result.stdout)
        check = checks_by_id(payload)["target.architecture"]
        self.assertEqual(check["status"], "FAIL")
        self.assertIn("cannot read main executable", check["detail"])

        result, payload = self.run_verify_ipa(stored, overlay)
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("Traceback", result.stderr)

        stored_dylib = self.candidate("encrypted-dylib.ipa", compression=zipfile.ZIP_STORED)
        self.phase10.mark_stored_entry_encrypted(
            stored_dylib, "Payload/Spotify.app/Frameworks/spotifyglass.dylib")
        result = run([sys.executable, VERIFY_FOUNDATION, stored_dylib, "--mode", "identify", "--json"])
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertNotIn("Traceback", result.stderr + result.stdout)
        classification = json.loads(result.stdout)
        self.assertEqual(classification["kind"], "not-readable")
        self.assertIn("cannot read archive member", classification["error"])

    def test_failed_build_does_not_overwrite_existing_artifact(self):
        clean = self.temp / "clean-9.2.4.ipa"
        info = {
            "CFBundleIdentifier": "com.spotify.client",
            "CFBundleShortVersionString": "9.2.4",
            "CFBundleVersion": "920402656",
            "CFBundleExecutable": "Spotify",
        }
        with zipfile.ZipFile(clean, "w", zipfile.ZIP_DEFLATED) as archive:
            archive.writestr("Payload/Spotify.app/Info.plist", plistlib.dumps(info))
            archive.writestr("Payload/Spotify.app/Spotify", self.phase10.thin_macho(load_libs=[]))
            for appex, (bundle_id, executable, point) in self.phase10.STOCK_APPEX.items():
                archive.writestr("Payload/Spotify.app/PlugIns/%s/Info.plist" % appex,
                                 self.phase10.appex_plist(bundle_id, executable, point))
                archive.writestr("Payload/Spotify.app/PlugIns/%s/%s" % (appex, executable),
                                 self.phase10.thin_macho())
        result = run([sys.executable, VERIFY_FOUNDATION, clean, "--mode", "identify", "--json"])
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(json.loads(result.stdout)["kind"], "clean-spotify")

        out_dir = self.temp / "out"
        out_dir.mkdir()
        existing = out_dir / "Spotium-existing.ipa"
        original = b"previously valid artifact bytes\n"
        existing.write_bytes(original)
        result = run(["bash", PIPELINE, clean, "--no-flex", "--no-icon", "-o", existing])
        self.assertEqual(result.returncode, 3, result.stdout + result.stderr)
        self.assertEqual(existing.read_bytes(), original)
        self.assertEqual(sorted(item.name for item in out_dir.iterdir()), ["Spotium-existing.ipa"])
        self.assertNotIn("verify-source-foundation", read(PIPELINE))

        explicit_v4 = run(["bash", PIPELINE, clean, "--foundation", "v4", "--no-flex", "--no-icon",
                           "-o", existing])
        self.assertEqual(explicit_v4.returncode, 3, explicit_v4.stdout + explicit_v4.stderr)
        self.assertEqual(existing.read_bytes(), original)

        for bad_mode in ("source", "identify", "V4", "v4 "):
            result = run(["bash", PIPELINE, clean, "--foundation", bad_mode, "--no-flex", "--no-icon",
                          "-o", existing])
            self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
            self.assertIn("only v4 is supported", result.stderr)
            self.assertNotIn("Traceback", result.stdout + result.stderr)
            self.assertEqual(existing.read_bytes(), original)

        # Diagnostic/identify modes are not a pipeline bypass, with or without --check.
        for args, message in (
            (["--foundation", "identify", "-o", existing], "only v4 is supported"),
            (["--foundation=identify", "-o", existing], "only v4 is supported"),
            ([clean, "--foundation", "identify", "--check", "--no-flex", "--no-icon", "-o", existing],
             "only v4 is supported"),
            ([clean, "--foundation"], "only v4 is supported"),
            ([clean, "--foundation", "v4", "--foundation", "identify", "-o", existing], "only once"),
            ([clean, "--unknown-option", "-o", existing], "unknown option"),
            ([clean, clean, "-o", existing], "unexpected extra input"),
        ):
            result = run(["bash", PIPELINE, *args])
            self.assertEqual(result.returncode, 2, (args, result.stdout + result.stderr))
            self.assertIn(message, result.stderr, args)
            self.assertNotIn("Traceback", result.stdout + result.stderr)
            self.assertNotIn("unbound variable", result.stderr, args)
            self.assertEqual(existing.read_bytes(), original, args)
            self.assertEqual(sorted(item.name for item in out_dir.iterdir()), ["Spotium-existing.ipa"], args)

        preview_check_out = out_dir / "preview-check.ipa"
        result = run(["bash", PIPELINE, clean, "--development-preview", "--check", "--no-flex",
                      "--no-icon", "-o", preview_check_out])
        self.assertEqual(result.returncode, 3, result.stdout + result.stderr)
        self.assertIn("foundation: BLOCKED (status 3)", result.stdout)
        self.assertFalse(preview_check_out.exists(), "preview --check must run the gate and write no IPA")
        self.assertEqual(sorted(item.name for item in out_dir.iterdir()), ["Spotium-existing.ipa"])

    def test_retained_gate_statuses(self):
        checked = 0
        if TEST_IPA.is_file():
            checked += 1
            self.assertEqual(run([sys.executable, VERIFY_FOUNDATION, TEST_IPA, "--mode", "v4"]).returncode, 4)
        for path, expected in ((CLEAN_924, 3), (CHROMA_12, 5), (CHROMA_13, 5)):
            if path.is_file():
                checked += 1
                result = run([sys.executable, VERIFY_FOUNDATION, path, "--mode", "v4"])
                self.assertEqual(result.returncode, expected, path)
        if checked == 0:
            self.skipTest("local gitignored reference IPAs unavailable")

    def test_preflight_provenance_checks(self):
        source_root = self.make_source_tree()
        report = self.source.Report("provenance-test")
        self.preflight.check_provenance(report, root=source_root)
        statuses = {check["id"]: check["status"] for check in report.to_dict()["checks"]}
        for check_id in ("provenance.root_license", "provenance.pixie_license",
                         "provenance.notice", "provenance.notice_files"):
            self.assertEqual(statuses[check_id], "PASS", check_id)

        (source_root / "LICENSE").unlink()
        report = self.source.Report("provenance-test")
        self.preflight.check_provenance(report, root=source_root)
        statuses = {check["id"]: check["status"] for check in report.to_dict()["checks"]}
        self.assertEqual(statuses["provenance.root_license"], "FAIL")
        shutil.copyfile(ROOT / "LICENSE", source_root / "LICENSE")

        pixie = source_root / "vendor/vitrine-pixie/LICENSE"
        pixie.write_text("not the licence\n", encoding="utf-8")
        report = self.source.Report("provenance-test")
        self.preflight.check_provenance(report, root=source_root)
        statuses = {check["id"]: check["status"] for check in report.to_dict()["checks"]}
        self.assertEqual(statuses["provenance.pixie_license"], "FAIL")
        shutil.copyfile(ROOT / "vendor/vitrine-pixie/LICENSE", pixie)
        shutil.copyfile(ROOT / "NOTICE.md", source_root / "NOTICE.md")

        notice = source_root / "NOTICE.md"
        notice.write_text(read(notice).replace("eligible PwEevee code", "removed wording"), encoding="utf-8")
        report = self.source.Report("provenance-test")
        self.preflight.check_provenance(report, root=source_root)
        statuses = {check["id"]: check["status"] for check in report.to_dict()["checks"]}
        self.assertEqual(statuses["provenance.notice"], "FAIL")
        shutil.copyfile(ROOT / "NOTICE.md", notice)

        (source_root / "vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md").unlink()
        report = self.source.Report("provenance-test")
        self.preflight.check_provenance(report, root=source_root)
        statuses = {check["id"]: check["status"] for check in report.to_dict()["checks"]}
        self.assertEqual(statuses["provenance.notice_files"], "FAIL")

    def test_no_main_never_reports_load_checks_pass(self):
        source_root = self.make_source_tree()
        good = self.candidate("good.ipa")
        no_main = self.phase10.modify_ipa(good, self.temp / "no-main.ipa",
                                          remove=("Payload/Spotify.app/Spotify",))
        result, payload = self.run_verify_ipa(no_main, source_root / "plist/liquid-glass.plist")
        self.assertEqual(result.returncode, 1)
        checks = checks_by_id(payload)
        self.assertEqual(checks["main.executable"]["status"], "FAIL")
        for check_id in ("main.load.spotifyglass", "main.load.appgroups", "pixie.injection"):
            self.assertEqual(checks[check_id]["status"], "NOT_VERIFIABLE", check_id)


if __name__ == "__main__":
    unittest.main(verbosity=2)
