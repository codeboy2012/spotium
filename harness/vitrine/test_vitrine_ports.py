#!/usr/bin/env python3
"""Tests for Vitrine modules ported into Spotium (Phase 6).

Covers the app-wide font setting (from Vitrine Shared/Fonts, GPL-3.0) and the Spotify build
compatibility helper (from Vitrine Core/SGSpotifyBuild.h, GPL-3.0). Host tests compile and run
the production Foundation-only code on macOS; UI rendering remains device-unverified.
"""
import os
import plistlib
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCES = ROOT / "tweak" / "Sources"
FONTS = SOURCES / "Shared" / "Fonts"
COMMIT = "25deb9a6c40ed23696f982c8744a3b7daf0757a8"


def read(path):
    return Path(path).read_text(encoding="utf-8")


def clang():
    for candidate in ("/usr/bin/clang",):
        if os.access(candidate, os.X_OK):
            return candidate
    found = subprocess.run(["xcrun", "--find", "clang"], text=True, capture_output=True)
    return found.stdout.strip() if found.returncode == 0 else None


class VitrinePortTests(unittest.TestCase):
    def test_fonts_source_attribution_and_branding(self):
        for name in ("Fonts.h", "Fonts.x", "FontImport.m", "FontsCore.h", "FontsCore.m"):
            text = read(FONTS / name)
            self.assertIn("GPL-3.0", text, f"{name} lost its GPL attribution")
            self.assertIn("Vitrine", text, f"{name} lost its upstream attribution")
            self.assertIn(COMMIT, text, f"{name} lost the audited revision")
        fonts_h = read(FONTS / "Fonts.h")
        for key in ("SGKeyAppFont", "SGKeyAppFontFiles", "SGKeyAppFontName", "SGKeyAppFontFile", "SGKeyAppFontFamily"):
            line = next(l for l in fonts_h.splitlines() if f"#define {key} " in l)
            self.assertIn('@"spotifyglass.', line, f"{key} is outside Spotium's preference namespace")
        font_import = read(FONTS / "FontImport.m")
        self.assertIn('URLByAppendingPathComponent:@"Spotium"', font_import)
        self.assertNotIn('URLByAppendingPathComponent:@"Vitrine"', font_import)
        self.assertIn("SGFontSingleFamily", font_import)
        self.assertIn('#import "Shared/Fonts/Fonts.h"', font_import)
        self.assertIn('#import "FontsCore.h"', read(FONTS / "Fonts.h"))
        self.assertIn('self.title = @"Font"', font_import)
        self.assertNotIn("SGCheckCell(", font_import, "SGCheckCell does not exist in Spotium's SGPageStyle")
        # Spotium SGPage has no styleCount property; the page uses its own method.
        self.assertNotIn("self.styleCount", font_import)
        self.assertIn("[self styleCount]", font_import)
        # Unified Spotium selection-mark view rather than Vitrine's missing SGCheckCell helper.
        self.assertIn("SGLookSelectionMarkView", font_import)
        self.assertIn("UIAccessibilityTraitSelected", font_import)
        self.assertNotIn("SGSectionHeaderHeight()", font_import)
        fonts_x = read(FONTS / "Fonts.x")
        for needle in ("%hook UIFont", "+ (UIFont *)fontWithName:(NSString *)name size:(CGFloat)size",
                       "+ (UIFont *)fontWithDescriptor:(UIFontDescriptor *)descriptor size:(CGFloat)size",
                       "%group Designs", "+ (UIFont *)systemFontOfSize:(CGFloat)size weight:(UIFontWeight)weight",
                       "+ (UIFont *)boldSystemFontOfSize:(CGFloat)size", "SGAppFontFamilies", "SGRegisterCustomFont"):
            self.assertIn(needle, fonts_x)
        # Only Fonts.x may hook UIFont, so the app-wide font has no competing hook.
        hooking = [p.relative_to(SOURCES).as_posix() for p in SOURCES.rglob("*")
                   if p.is_file() and p.suffix in (".m", ".x") and "%hook UIFont" in read(p)]
        self.assertEqual(hooking, ["Shared/Fonts/Fonts.x"])
        pages = read(SOURCES / "App" / "Pages.m")
        self.assertIn('#import "Shared/Fonts/Fonts.h"', pages)
        self.assertEqual(pages.count("SGAppFontRows()"), 2, "font row must be offered under both looks")
        makefile = read(ROOT / "tweak" / "Makefile")
        self.assertIn("CoreText", makefile)
        self.assertIn("UniformTypeIdentifiers", makefile)

    def test_font_single_family_host(self):
        compiler = clang()
        if not compiler:
            self.skipTest("clang not available for host test")
        with tempfile.TemporaryDirectory(prefix="spotium-fontcore-") as temp:
            temp = Path(temp)
            main = temp / "main.m"
            main.write_text(
                '#import <Foundation/Foundation.h>\n'
                '#import "FontsCore.h"\n'
                'static int check(NSArray *names, NSString *want) {\n'
                '    NSString *got = SGFontSingleFamily(names);\n'
                '    BOOL ok = want ? [got isEqualToString:want] : got == nil;\n'
                '    if (!ok) printf("FAIL %s -> %s\\n", [[names description] UTF8String], [[got description] UTF8String]);\n'
                '    return ok ? 0 : 1;\n'
                '}\n'
                'int main(void) { @autoreleasepool {\n'
                '    int bad = 0;\n'
                '    bad |= check(@[@"Avenir Next", @"Avenir Next"], @"Avenir Next");\n'
                '    bad |= check(@[@"Avenir Next", @"Georgia"], nil);\n'
                '    bad |= check(@[], nil);\n'
                '    bad |= check(@[@""], nil);\n'
                '    bad |= check(@[@"Avenir Next", @""], nil);\n'
                '    bad |= check(nil, nil);\n'
                '    return bad;\n'
                '} }\n')
            binary = temp / "fontcore-test"
            result = subprocess.run([compiler, "-fobjc-arc", "-fmodules", "-framework", "Foundation",
                                     "-I", str(FONTS), str(FONTS / "FontsCore.m"), str(main), "-o", str(binary)],
                                    text=True, capture_output=True, timeout=120)
            self.assertEqual(result.returncode, 0, f"compile failed:\n{result.stderr}")
            run = subprocess.run([str(binary)], text=True, capture_output=True, timeout=30)
            self.assertEqual(run.returncode, 0, run.stdout + run.stderr)

    def _run_version_case(self, version):
        compiler = clang()
        if not compiler:
            self.skipTest("clang not available for host test")
        with tempfile.TemporaryDirectory(prefix="spotium-sgver-") as temp:
            temp = Path(temp)
            app = temp / "SGVersionTest.app"
            (app / "Contents" / "MacOS").mkdir(parents=True)
            main = temp / "main.m"
            main.write_text('#import <Foundation/Foundation.h>\n#import "Core/SGSpotifyBuild.h"\n'
                            'int main(void) { @autoreleasepool { printf("%d\\n", SGSpotifyUses92Architecture() ? 1 : 0); } return 0; }\n')
            binary = app / "Contents" / "MacOS" / "SGVersionTest"
            result = subprocess.run([compiler, "-fobjc-arc", "-fmodules", "-framework", "Foundation",
                                     "-I", str(SOURCES), str(main), "-o", str(binary)],
                                    text=True, capture_output=True, timeout=120)
            self.assertEqual(result.returncode, 0, f"compile failed:\n{result.stderr}")
            info = {"CFBundleIdentifier": "com.spotium.versiontest", "CFBundleExecutable": "SGVersionTest",
                    "CFBundlePackageType": "APPL", "CFBundleName": "SGVersionTest"}
            if version is not None:
                info["CFBundleShortVersionString"] = version
            (app / "Contents" / "Info.plist").write_bytes(plistlib.dumps(info))
            run = subprocess.run([str(binary)], text=True, capture_output=True, timeout=30)
            self.assertEqual(run.returncode, 0, run.stderr)
            return run.stdout.strip()

    def test_spotify_build_compatibility_host(self):
        header = read(SOURCES / "Core" / "SGSpotifyBuild.h")
        self.assertIn("GPL-3.0", header)
        self.assertIn("Vitrine", header)
        self.assertIn(COMMIT, header)
        self.assertIn("SGSpotifyUses92Architecture", header)
        cases = [("9.1.90", "0"), ("9.2.0", "1"), ("9.2.4", "1"), ("9.2.8", "1"), ("9.10.0", "1"),
                 ("10.0", "1"), (None, "0"), ("", "0")]
        for version, expected in cases:
            with self.subTest(version=version):
                self.assertEqual(self._run_version_case(version), expected,
                                 f"SGSpotifyUses92Architecture wrong for {version!r}")

    def test_adnetwork_uses_92_guard(self):
        ad = read(SOURCES / "Shared" / "AdBlock" / "AdNetwork.x")
        self.assertIn('#import "Core/SGSpotifyBuild.h"', ad)
        for function in ("pixieAttributesURL", "pixieRemoteURL"):
            body = ad.split(f"static BOOL {function}(NSURL *url) {{", 1)[1].split("}", 1)[0]
            self.assertIn("SGSpotifyUses92Architecture()", body,
                          f"{function} must not touch 9.2-only endpoints on 9.1.x builds")
        self.assertIn('urlPathHas(url, @"nebula/v1/configuration/attributes")', ad)
        self.assertIn('urlPathHas(url, @"remote-config-resolver/v3/configuration")', ad)

    def test_no_duplicate_font_settings(self):
        # The font keys are owned only by Shared/Fonts; no second font implementation exists.
        owners = [p.relative_to(SOURCES).as_posix() for p in SOURCES.rglob("*")
                  if p.is_file() and p.suffix in (".h", ".m", ".x", ".swift") and "SGKeyAppFont " in read(p)]
        self.assertEqual(owners, ["Shared/Fonts/Fonts.h"])
        font_rows = [p.relative_to(SOURCES).as_posix() for p in SOURCES.rglob("*")
                     if p.is_file() and p.suffix in (".h", ".m", ".x") and "SGAppFontRows" in read(p)]
        self.assertEqual(sorted(font_rows), ["App/Pages.m", "Shared/Fonts/FontImport.m", "Shared/Fonts/Fonts.h"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
