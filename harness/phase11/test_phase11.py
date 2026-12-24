#!/usr/bin/env python3
"""Phase 11 tests: root license alignment, authorized-successor and licensing consistency checks,
and the 9.2.4 verifier rule.

Host/static only. No build, signing, installation or device operation is performed; reference
IPAs are opened read-only.
"""
import hashlib
import importlib.util
import json
import os
import plistlib
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = ROOT / "scripts"
FOUNDATION = SCRIPTS / "verify-foundation.py"
VERIFY_IPA = SCRIPTS / "verify-ipa.py"
PHASE10_TEST = ROOT / "harness" / "phase10" / "test_phase10.py"
CLEAN_924 = Path(os.path.expanduser("~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa"))
PATTERNS_924 = ROOT / "vendor" / "vitrine-pixie" / "NativeDownloads" / "targets" / "patterns-9.2.4.json"
GPL3_SHA256 = "3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986"
SUCCESSOR_SENTENCES = (
    "**Spotium is an authorized successor project to PwEevee.** The copyright holder, `codeboy2012`, grants Spotium additional permission to use, copy, modify, adapt, and distribute eligible PwEevee code under Spotium's applicable licensing terms, notwithstanding the GNU General Public License version 3.",
    "This additional permission applies only to code for which `codeboy2012` holds the necessary copyright or licensing authority. Third-party contributions, dependencies, and components remain subject to their respective licences and obligations. Existing rights granted to PwEevee users under the GNU GPL-3.0 remain unchanged.",
)
PWEEVEE_ADAPTED_FILES = (
    "tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.h",
    "tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.m",
    "tweak/Sources/Shared/AudioEffects/AudioEffectsPresetsPage.m",
    "tweak/Sources/Shared/AudioEffects/SGDSPBalance.m",
    "tweak/Sources/Shared/AudioEffects/AutoEq.m",
    "tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.h",
    "tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.m",
    "tweak/Sources/Shared/LyricsTranslation/CloudTranslation.h",
    "tweak/Sources/Shared/LyricsTranslation/CloudTranslation.m",
    "tweak/Sources/Shared/LyricsTranslation/SavedTranslations.m",
)
LICENSE_CONTRADICTIONS = (
    re.compile(r"\broot\s+(?:tracked\s+)?(?:`?LICENSE`?|(?:project\s+)?licen[cs]e)\s+(?:is|remains)\s+(?:the\s+)?PolyForm", re.I),
    re.compile(r"\b(?:workspace|repository)\s+`LICENSE`\s+is\s+(?:the\s+)?PolyForm", re.I),
    re.compile(r"\b(?:all|every)\s+(?:tracked\s+)?(?:files?|code)\s+(?:is|are)\s+(?:now\s+)?(?:re)?licen[cs]ed\b", re.I),
    re.compile(r"\b(?:entire|whole)\s+(?:repository|tree|project)\s+(?:is|has been)\s+(?:now\s+)?(?:re)?licen[cs]ed\b", re.I),
    re.compile(r"\badditional permission applies to (?:all|every)\b", re.I),
    re.compile(r"\b(?:third[- ]party (?:code|components?|material)|Pixie|EeveeSpotify|Chroma)\s+(?:is|are)\s+(?:now\s+)?relicen[cs]ed\b", re.I),
    re.compile(r"\b(?:root|GPL-3\.0|successor)\s+alignment\s+relicenses\s+(?:third[- ]party|Chroma|Pixie|EeveeSpotify)\b", re.I),
)


def read(path):
    return Path(path).read_text(encoding="utf-8")


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def run(args, timeout=120):
    return subprocess.run([str(a) for a in args], capture_output=True, text=True,
                          timeout=timeout, cwd=str(ROOT))


def load_phase10_helpers():
    spec = importlib.util.spec_from_file_location("phase10_test_helpers", PHASE10_TEST)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class LicenseConsistencyTests(unittest.TestCase):
    def test_root_license_is_verified_gpl3_text(self):
        license_path = ROOT / "LICENSE"
        text = read(license_path)
        self.assertEqual(sha256(license_path), GPL3_SHA256)
        self.assertEqual(license_path.read_bytes(), (ROOT / "vendor" / "vitrine-pixie" / "LICENSE").read_bytes())
        self.assertIn("GNU GENERAL PUBLIC LICENSE", text)
        self.assertIn("Version 3, 29 June 2007", text)
        self.assertNotIn("PolyForm", text)
        self.assertEqual(len(text.encode("utf-8")), 35149)

    def test_maintained_docs_and_app_page_agree_with_root_license(self):
        self.assertIn("GNU General Public License version 3.0",
                      read(ROOT / "README.md").split("## License", 1)[1])
        self.assertIn("GNU General Public License version 3.0", read(ROOT / "COMMERCIAL-USE.md"))
        third_party = read(ROOT / "docs" / "detailed" / "licensing-and-provenance" / "third-party-components.md")
        self.assertIn("GPL-3.0", third_party)
        self.assertNotIn("root tracking licence\nis PolyForm Strict", third_party)
        # The Licenses page now reads from SGLicenseCatalog + generated verbatim texts (Phase 21).
        # Check that the catalog maps Spotium to GPL-3.0 and the embedded GPL-3.0 text, and that
        # the page no longer carries the old PolyForm label.
        app_page = read(ROOT / "tweak" / "Sources" / "App" / "About" / "Licenses.m")
        catalog = read(ROOT / "tweak" / "Sources" / "Shared" / "Legal" / "SGLicenseCatalog.m")
        license_texts = read(ROOT / "tweak" / "Sources" / "Shared" / "Legal" / "SGLicenseTexts.m")
        self.assertIn('@"GPL-3.0"', catalog)
        self.assertIn('document(@"spotium", @"Spotium", @"licenses.mod_subtitle", @"GPL-3.0", SGLicenseTextGPLv3)', catalog)
        self.assertIn("GNU GENERAL PUBLIC LICENSE", license_texts)
        self.assertIn("Version 3, 29 June 2007", license_texts)
        self.assertNotIn("PolyForm Strict License 1.0.0", app_page)
        self.assertIn("aligned to GPL-3.0 in Phase 11",
                      read(ROOT / "vendor" / "vitrine-pixie" / "SPOTIUM-INTEGRATION.md"))

    def test_third_party_notices_and_headers_are_preserved(self):
        self.assertTrue((ROOT / "vendor" / "vitrine-pixie" / "LICENSE").is_file())
        self.assertEqual(sha256(ROOT / "vendor" / "vitrine-pixie" / "LICENSE"), GPL3_SHA256)
        self.assertTrue((ROOT / "vendor" / "audio" / "libbs2b" / "COPYING").is_file())
        self.assertTrue((ROOT / "vendor" / "audio" / "wdl" / "LICENSE").is_file())
        self.assertTrue((ROOT / "vendor" / "cloudflare-tunnel" / "upstream" / "LICENSE-APACHE").is_file())
        self.assertTrue((ROOT / "vendor" / "cloudflare-tunnel" / "upstream" / "LICENSE-MIT").is_file())
        notices = read(ROOT / "vendor" / "vitrine-pixie" / "NativeDownloads" / "vendor" / "M4A-NOTICES.md")
        self.assertIn("stb_vorbis", notices)
        self.assertIn("Copyright", notices)

    def test_authorized_successor_declaration_matches_pwneevee_readme(self):
        notice = read(ROOT / "NOTICE.md")
        commercial = read(ROOT / "COMMERCIAL-USE.md")
        review = read(ROOT / "outputs" / "licensing-redistribution-review.md")
        for sentence in SUCCESSOR_SENTENCES:
            self.assertIn(sentence, notice)
            self.assertIn(sentence, commercial)
        self.assertIn("2c8494ce1bc66baac672149524b42986f4b8ea6e", notice)
        self.assertIn("1c58f499b4e4566588814f6627eceb1c4fc06c34", notice)
        self.assertIn("2c8494ce1bc66baac672149524b42986f4b8ea6e", review)
        for text in (notice, commercial, review):
            lower = text.lower()
            self.assertIn("eligible", lower)
            self.assertIn("third-party", lower)
            self.assertIn("not a general relicensing", lower)
        section = read(ROOT / "README.md").split("## License", 1)[1]
        self.assertIn("authorized successor", section.lower())
        self.assertIn("NOTICE.md", section)
        self.assertIn("eligible", section)
        self.assertIn("not a general relicensing", section)

    def test_license_scope_limits_and_provenance_classification(self):
        notice = read(ROOT / "NOTICE.md")
        commercial = read(ROOT / "COMMERCIAL-USE.md")
        third_party = read(ROOT / "docs" / "detailed" / "licensing-and-provenance" / "third-party-components.md")
        for text in (notice, commercial, third_party):
            self.assertIn("codeboy2012", text)
            self.assertIn("Taurus", text)
            self.assertIn("Chroma", text)
        self.assertIn("does not by itself prove ownership", notice)
        self.assertIn("407", notice)
        self.assertEqual(len(PWEEVEE_ADAPTED_FILES), 10)
        for rel in PWEEVEE_ADAPTED_FILES:
            path = ROOT / rel
            self.assertTrue(path.is_file(), rel)
            self.assertIn("Reused from PwEevee 3.6.2 (owner-authorized", read(path)[:200], rel)
        for needle in ("Newly developed Spotium code", "Inherited PwEevee code",
                       "Third-party GPL-3.0 components", "Chroma / upstream"):
            self.assertIn(needle, third_party)
        # Product source and extensions must not carry a conflicting PolyForm header.
        for folder in ("tweak/Sources", "extension"):
            for path in (ROOT / folder).rglob("*"):
                if path.is_file() and path.suffix in {".m", ".h", ".x", ".swift", ".c", ".mm"}:
                    self.assertNotIn("polyform", read(path).lower(), str(path))
        for rel in ("NOTICE.md", "vendor/vitrine-pixie/LICENSE", "vendor/audio/libbs2b/COPYING",
                    "vendor/audio/wdl/LICENSE", "vendor/cloudflare-tunnel/upstream/LICENSE-APACHE",
                    "vendor/cloudflare-tunnel/upstream/LICENSE-MIT",
                    "vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md"):
            self.assertTrue((ROOT / rel).is_file(), rel)

    def test_no_contradictory_license_statements(self):
        docs = (
            "README.md", "NOTICE.md", "COMMERCIAL-USE.md", "CONTRIBUTING.md", "docs/README.md",
            "docs/detailed/licensing-and-provenance/third-party-components.md", "docs/detailed/licensing-and-provenance/vitrine-integration.md",
            "docs/detailed/verification/verification-status.md", "docs/detailed/architecture/pixie.md",
            "docs/detailed/development/testing.md",
        )
        for rel in docs:
            text = read(ROOT / rel)
            for pattern in LICENSE_CONTRADICTIONS:
                self.assertIsNone(pattern.search(text), f"{rel}: {pattern.pattern}")
        self.assertNotIn("Root `LICENSE`: **GNU GPL-3.0** (Phase 11",
                         read(ROOT / "docs" / "detailed" / "licensing-and-provenance" / "third-party-components.md"))
        self.assertNotIn("Root `LICENSE`: GNU GPL-3.0", read(ROOT / "README.md"))
        self.assertNotIn("Root `LICENSE`: GNU GPL-3.0", read(ROOT / "COMMERCIAL-USE.md"))


class FoundationDispositionTests(unittest.TestCase):
    def test_924_patterns_manifest_matches_target_and_is_not_the_blocker(self):
        patterns = json.loads(read(PATTERNS_924))
        self.assertEqual(patterns["reference_uuid"], "d7a6a3ae1b3a3f7c9f9029d39340d28e")
        self.assertEqual(patterns["reference_version"], "9.2.4")
        self.assertEqual(patterns["reference_build"], "920402656")
        self.assertGreater(len(patterns["signatures"]), 0)

    @unittest.skipUnless(CLEAN_924.is_file(), "clean 9.2.4 reference IPA is not present")
    def test_clean_924_is_refused_by_v4_policy_with_exact_classification(self):
        identify = run([sys.executable, FOUNDATION, CLEAN_924, "--mode", "identify"])
        self.assertEqual(identify.returncode, 0, identify.stderr)
        result = json.loads(identify.stdout)
        self.assertEqual(result["kind"], "clean-spotify")
        self.assertEqual(result["spotify_version"], "9.2.4")
        self.assertEqual(result["spotify_build"], "920402656")
        self.assertEqual(result["dylibs"], {})
        self.assertEqual(result["integration"], "not-a-chroma-foundation")
        self.assertEqual(result["primary_icon"], "AppIcon")
        self.assertIsNone(result["primary_icon_look"])
        self.assertEqual(result["alternate_icon_count"], 0)
        self.assertFalse(result["verified"])

        gate = run([sys.executable, FOUNDATION, CLEAN_924, "--mode", "v4", "--json"])
        self.assertEqual(gate.returncode, 3)
        payload = json.loads(gate.stdout)
        self.assertEqual(payload["kind"], "clean-spotify")
        self.assertIn("clean Spotify 9.2.4 (920402656) with no Chroma foundation", gate.stderr)
        self.assertIn("authorized, buildable Chroma foundation for Spotify 9.2.4", gate.stderr)
        self.assertIn("No IPA was built.", gate.stderr)


class Verifier924EntitlementRegressionTests(unittest.TestCase):
    def test_924_main_entitlements_without_localfiles_group_pass(self):
        helpers = load_phase10_helpers()
        with tempfile.TemporaryDirectory(prefix="phase11-ipa-") as temp_dir:
            temp = Path(temp_dir)
            groups_924 = dict(helpers.MAIN_ENTITLEMENTS)
            groups_924["com.apple.security.application-groups"] = [
                "group.com.spotify.client.notification",
                "group.com.spotify.client.widget",
            ]
            ipa = helpers.build_ipa(temp / "924-groups.ipa", main_entitlements=groups_924)
            overlay = temp / "overlay.plist"
            overlay.write_bytes(plistlib.dumps(helpers.HOST_INFO_BASE))
            result = run([sys.executable, VERIFY_IPA, ipa, "--overlay-plist", overlay, "--json"])
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            payload = json.loads(result.stdout)
            checks = {check["id"]: check for check in payload["checks"]}
            self.assertEqual(checks["entitlements.main"]["status"], "PASS")
            self.assertEqual(payload["overall"], "PASS")

            groups_missing_widget = dict(groups_924)
            groups_missing_widget["com.apple.security.application-groups"] = [
                "group.com.spotify.client.notification",
            ]
            bad = helpers.build_ipa(temp / "missing-widget.ipa", main_entitlements=groups_missing_widget)
            result = run([sys.executable, VERIFY_IPA, bad, "--overlay-plist", overlay, "--json"])
            self.assertEqual(result.returncode, 1)
            payload = json.loads(result.stdout)
            checks = {check["id"]: check for check in payload["checks"]}
            self.assertEqual(checks["entitlements.main"]["status"], "FAIL")
            self.assertIn("widget", checks["entitlements.main"]["detail"])
            self.assertNotIn("localfiles", checks["entitlements.main"]["detail"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
