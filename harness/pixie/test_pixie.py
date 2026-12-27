#!/usr/bin/env python3
"""Source-level tests for Pixie Download Manager integration in Spotium.

No device or IPA installation is needed. The target-selection tests read reference IPAs when they
are present on this machine (read-only) and skip the individual case otherwise.
"""
import json
import os
import plistlib
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
VENDOR = ROOT / "vendor" / "vitrine-pixie"
NATIVE = VENDOR / "NativeDownloads"
TOOLS = NATIVE / "tools"
TESTS = NATIVE / "tests"
SOURCES = ROOT / "tweak" / "Sources"
sys.path.insert(0, str(TOOLS))


def read(path):
    return Path(path).read_text(encoding="utf-8")


def run(args, cwd=None, timeout=300, env=None):
    return subprocess.run(args, cwd=cwd, text=True, capture_output=True, timeout=timeout, env=env)


class PixieSourceTests(unittest.TestCase):
    def test_provenance_and_license_preserved(self):
        license_text = read(VENDOR / "LICENSE")
        self.assertIn("GNU GENERAL PUBLIC LICENSE", license_text)
        self.assertIn("Version 3, 29 June 2007", license_text)
        self.assertTrue((VENDOR / "SOURCE.md").is_file())
        integration = read(VENDOR / "SPOTIUM-INTEGRATION.md")
        self.assertIn("GPL", integration)
        self.assertIn("aligned to GPL-3.0 in Phase 11", integration)
        self.assertGreaterEqual(sum(1 for path in NATIVE.rglob("*") if path.is_file()), 300)
        notices = read(NATIVE / "vendor" / "M4A-NOTICES.md")
        self.assertIn("stb_vorbis", notices)
        self.assertIn("Copyright", notices)

    def test_engine_source_and_profile(self):
        import pixie_target
        self.assertEqual(pixie_target.PROFILE.get("pixie_version"), "1.5")
        sources = list(pixie_target.companion_sources())
        self.assertGreaterEqual(len(sources), 85)
        for rel in sources:
            path = NATIVE / "src" / str(rel)
            self.assertTrue(path.is_file(), f"missing companion source {rel}")
        for rel in ("UI/PixieManagerSettings.m", "Spotify/OfflineLyrics.m", "Spotify/OfflineConfig.m",
                    "Spotify/OfflineBackup.m", "Public/TrackDownload.h", "Public/ArtistDownloadsUI.h",
                    "Public/OfflineLyrics.h", "Public/OfflineBackup.h"):
            self.assertTrue((NATIVE / "src" / rel).is_file(), f"missing {rel}")
        self.assertTrue((NATIVE / "targets" / "spotify-9.1.90.json").is_file())
        for version in ("9.2.2", "9.2.4", "9.2.6"):
            self.assertTrue((NATIVE / "targets" / f"patterns-{version}.json").is_file(), f"missing patterns for {version}")
        profiles = [json.loads(p.read_text()) for p in sorted((NATIVE / "targets").glob("spotify-*.json"))]
        self.assertTrue(all(p.get("pixie_version") == "1.5" for p in profiles), "a target profile is not Pixie 1.5")
        checked_in = [p for p in profiles if str(p.get("uuid", "")).lower().startswith("fbce22c17e1b")]
        self.assertTrue(checked_in, "the checked-in 9.1.90 profile fbce22c17e1b... is missing")
        self.assertEqual(str(checked_in[0].get("spotify_version")), "9.1.90")
        # 9.2.4 has no checked-in profile: it is discovered from the executable (d7a6a3ae...), tested below.

    def test_vendor_adaptations_are_minimal(self):
        builder = read(TOOLS / "build_vitrine_9190.py")
        self.assertIn('SAP_BUILD_REVISION "spotium-', builder)
        self.assertIn("SAP_SPOTIUM_SOURCE_COMMIT", builder)
        self.assertIn("SAP_VITRINE_SOURCE_COMMIT", builder)
        settings = read(NATIVE / "src" / "UI" / "PixieManagerSettings.m")
        self.assertIn("Spotium Pixie (Vitrine-Pixie v1.5)", settings)
        # The engine is not duplicated anywhere else in the workspace.
        builders = [p for p in ROOT.rglob("build_vitrine_9190.py") if ".git" not in p.parts]
        self.assertEqual(builders, [TOOLS / "build_vitrine_9190.py"])
        host_settings = [p for p in SOURCES.rglob("*") if p.is_file() and "SAPCreateDownloadsSettings" in p.read_text(errors="ignore")]
        # Only the restricted probe wrapper (PixieDownloads.m) names the symbol; the settings page goes
        # through SGPixieCreateDownloadsSettings().
        self.assertEqual(sorted(p.relative_to(SOURCES).as_posix() for p in host_settings),
                         ["Shared/Pixie/PixieDownloads.m"])

    def test_upstream_python_tests(self):
        for script in ("compare_patterns.py", "offline_success_layout.py", "test_offline_library_package.py"):
            result = run([sys.executable, str(TESTS / script)], cwd=TESTS, timeout=180)
            self.assertEqual(result.returncode, 0, f"{script} failed:\n{result.stdout[-2000:]}\n{result.stderr[-2000:]}")
            self.assertTrue("OK" in result.stdout or "OK" in result.stderr, f"{script} did not report OK")

    def test_select_target_on_reference_ipas(self):
        cases = [
            (ROOT / "outputs" / "Spotium-v4-test.ipa", 0, "9.2.4"),
            (Path("/Users/codeboy2012/Downloads/SpotifyIPAs/9.1.90-clean.ipa"), 0, "9.1.90"),
            (Path("/Users/codeboy2012/Downloads/SpotifyIPAs/com.spotify.client_v9.2.8_und3fined.ipa"), 3, "9.2.8"),
        ]
        ran = 0
        for ipa, expected, version in cases:
            if not ipa.is_file():
                print(f"SKIP select_target {version}: {ipa} not present", file=sys.stderr)
                continue
            ran += 1
            with tempfile.TemporaryDirectory(prefix="pixie-select-test-") as temp:
                profile = Path(temp) / f"profile-{version}.json"
                result = run([sys.executable, str(TOOLS / "select_target.py"), str(ipa), "--profile-out", str(profile)], timeout=300)
                self.assertEqual(result.returncode, expected, f"select_target {version} exit {result.returncode}:\n{result.stderr[-3000:]}")
                if expected == 0:
                    self.assertTrue(profile.is_file(), f"no profile written for {version}")
                    data = json.loads(profile.read_text())
                    self.assertEqual(data.get("pixie_version"), "1.5")
                    self.assertEqual(str(data.get("spotify_version")), version)
                    if version == "9.2.4":
                        self.assertTrue(str(data.get("uuid", "")).lower().startswith("d7a6a3ae"))
                else:
                    self.assertFalse(profile.exists(), "generic fallback must not write a target profile")
        self.assertGreater(ran, 0, "no reference IPA was available to test select_target.py")

    def test_pixie_host_classes_in_reference_binaries(self):
        """Static-only check: Pixie's Spotium host hooks target classes/selectors present in all three IPAs.

        A pass means the symbols exist in the executable bytes. It does not prove runtime layout,
        method signatures, or Swift vtable stability on a device.
        """
        cases = [
            (ROOT / "outputs" / "Spotium-v4-test.ipa", "9.2.4"),
            (Path("/Users/codeboy2012/Downloads/SpotifyIPAs/9.1.90-clean.ipa"), "9.1.90"),
            (Path("/Users/codeboy2012/Downloads/SpotifyIPAs/com.spotify.client_v9.2.8_und3fined.ipa"), "9.2.8"),
        ]
        required = [
            b"_TtC21Settings_PlatformImpl26SettingsListViewController",
            b"_TtC23SideDrawer_ListPageImpl18ListViewController",
            b"_TtC24ContextMenu_InternalImpl25ContextMenuViewController",
            b"SPTDataLoaderService",
            b"_TtC26Connectivity_HttpClientKit20HttpClientURLSession",
            b"SPTCoreURLSessionDataDelegate",
            b"SPTPlayerState",
            b"SPTPlayerTrack",
            b"_TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation",
            b"_TtC32Lyrics_FullscreenElementPageImpl14FullscreenView",
            b"_TtC22Lyrics_NPVContainerKit19LyricsContainerView",
            b"_TtC19NowPlaying_ViewImpl24NowPlayingViewController",
            b"_TtC21NowPlaying_ScrollImpl23NPVScrollViewController",
            b"SPTEsperantoPlayer",
            b"URLSession:dataTask:didReceiveResponse:completionHandler:",
            b"URLSession:dataTask:didReceiveData:",
            b"URLSession:task:didCompleteWithError:",
            b"dataTaskWithRequest:",
            b"viewDidLayoutSubviews",
            b"spt_pageURI",
            b"fontWithName:size:",
            b"fontWithDescriptor:size:",
        ]
        ran = 0
        for ipa, version in cases:
            if not ipa.is_file():
                print(f"SKIP host symbols {version}: {ipa} not present", file=sys.stderr)
                continue
            ran += 1
            with zipfile.ZipFile(ipa) as archive:
                binary_name = next((n for n in archive.namelist()
                                    if not n.endswith("/") and n.rsplit("/", 1)[-1] == "Spotify"
                                    and n.startswith("Payload/Spotify.app/")), None)
                self.assertIsNotNone(binary_name, f"Spotify executable not found in {ipa}")
                blob = archive.read(binary_name)
            for symbol in required:
                self.assertIn(symbol, blob, f"{version} missing {symbol.decode()}")
            if version in ("9.2.4", "9.2.8"):
                self.assertNotIn(b"SPTNowPlayingPlaybackControllerImplementation", blob,
                                 f"{version}: expected ArtistSkip controller hook to be inactive")
        self.assertGreater(ran, 0, "no reference IPA was available for host symbol checks")

    def test_host_symbol_lookup_is_restricted(self):
        downloads = read(SOURCES / "Shared" / "Pixie" / "PixieDownloads.m")
        self.assertIn("probeSymbol", downloads)
        self.assertIn("void *SGPixieProbeSymbol(const char *name)", downloads)
        self.assertIn('strcmp(base, "SpotifyAudioProbe.dylib") != 0', downloads)
        self.assertIn("dladdr(symbol, &info)", downloads)
        self.assertIn("info.dli_fbase == _dyld_get_image_header(i)", downloads)
        self.assertIn("SGPixieCreateDownloadsSettings", downloads)
        self.assertIn("SGPixieOfflineLyricsPatched", downloads)
        self.assertIn("SGPixieFetchOfflineLyricsMetadata", downloads)
        host_pixie = list((SOURCES / "Shared" / "Pixie").glob("*.m")) + list((SOURCES / "Shared" / "Pixie").glob("*.x"))
        for path in host_pixie:
            text = read(path)
            self.assertNotIn("dlsym(RTLD_DEFAULT", text, f"{path.name} bypasses the restricted probe")
            if path.name != "PixieDownloads.m":
                self.assertNotIn("<dlfcn.h>", text, f"{path.name} includes dlfcn directly")
                self.assertNotIn("dlsym(", text, f"{path.name} resolves symbols outside PixieDownloads")
        settings = read(SOURCES / "Shared" / "Pixie" / "PixieSettings.m")
        self.assertIn("SGPixieCreateDownloadsSettings()", settings)
        self.assertNotIn("SAPCreateDownloadsSettings", settings)
        self.assertNotIn("SGPixieProbeSymbol", settings)
        offline = read(SOURCES / "Shared" / "Pixie" / "OfflineLyrics.x")
        self.assertIn("SGPixieOfflineLyricsPatched()", offline)
        self.assertIn("SGPixieFetchOfflineLyricsMetadata(", offline)

    def test_pixie_entry_point_hardening(self):
        downloads = read(SOURCES / "Shared" / "Pixie" / "PixieDownloads.m")
        core = read(SOURCES / "Shared" / "Pixie" / "PixieCore.m")
        # The shared Foundation-only rules (URI shape, state codes, timeout clamp, once gate) exist and
        # match the engine's own rules.
        for needle in ("spotify:track:", "spotify:artist:", "text.length != prefix.length + 22",
                       "SGPixieTrackStateForCode", "case 3:", "case 4: case 5: case 6: case 7:",
                       "SGPixieClampTimeout", "SGPixieOnce", "- (BOOL)claim", "NSLock"):
            self.assertIn(needle, core, needle)
        # Creating the engine's settings controller is main-thread only.
        settings_fn = downloads.split("UIViewController *SGPixieCreateDownloadsSettings(void) {", 1)[1].split("\n}", 1)[0]
        self.assertIn("if (!NSThread.isMainThread) return nil;", settings_fn)
        # Download entry: exact URI, one progress line, one completion (duplicates dropped), banner on main.
        self.assertIn("return trackDownloader() && SGPixieIsTrackURI(uri);", downloads)
        download_fn = downloads.split("void SGPixieDownloadTrack(", 1)[1].split("\n}", 1)[0]
        for needle in ("SGPixieOnce *progressOnce", "SGPixieOnce *doneOnce",
                       "if ([progressOnce claim]) banner(message, NO);", "if ([doneOnce claim]) banner(message, failure);",
                       "[title isKindOfClass:NSString.class] ? title : @\"\"",
                       "dispatch_async(dispatch_get_main_queue(), ^{ show(message, failure); });"):
            self.assertIn(needle, download_fn, needle)
        # Engine metadata callbacks are made safe: dictionary or nil, answered once, on the main thread,
        # with a 30 s host fallback for a callback that never comes.
        fetch_fn = downloads.split("void SGPixieFetchOfflineLyricsMetadata(", 1)[1].split("\n}", 1)[0]
        for needle in ("[metadata isKindOfClass:NSDictionary.class] ? metadata : nil",
                       "SGPixieOnce *once = [SGPixieOnce new];", "if (![once claim]) return;",
                       "if (NSThread.isMainThread) done(safe);",
                       "dispatch_async(dispatch_get_main_queue(), ^{ done(safe); });",
                       "static const NSTimeInterval kMetadataTimeout = 30;",
                       "dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kMetadataTimeout * NSEC_PER_SEC))",
                       "!SGPixieIsTrackURI(uri)"):
            self.assertIn(needle, fetch_fn, needle)
        # A track state read clamps its wait to 30 s, maps the engine's codes exactly and answers once.
        state_fn = downloads.split("void SGPixieReadTrackState(", 1)[1].split("\n}", 1)[0]
        for needle in ("NSTimeInterval wait = SGPixieClampTimeout(timeout, 30.0);",
                       "(int64_t)(wait * NSEC_PER_SEC)", "SGPixieTrackStateForCode(code)",
                       "SGPixieOnce *once", "if ([once claim]) done(state);"):
            self.assertIn(needle, state_fn, needle)
        # The artist picker validates the URI and presenter before calling the engine.
        artist_fn = downloads.split("void SGPixieShowArtistDownloads(", 1)[1].split("\n}", 1)[0]
        for needle in ("SGPixieArtistURIString(uri)", "[presenter isKindOfClass:UIViewController.class]",
                       "[name isKindOfClass:NSString.class]"):
            self.assertIn(needle, artist_fn, needle)
        artist_menu = read(SOURCES / "Shared" / "Pixie" / "PixieArtistMenu.x")
        self.assertIn("SGPixieArtistURIString(callPageURI(", artist_menu)
        self.assertNotIn("exactArtistURI", artist_menu, "artist URI validation lives in PixieCore, not a copy")

    def test_adnetwork_regressions(self):
        ad = read(SOURCES / "Shared" / "AdBlock" / "AdNetwork.x")
        self.assertIn("sg_pixieOfflineBackup = SGPixieOfflineBackupPatched();", ad)
        self.assertNotIn("sg_pixieAttributes && SGPixieOfflineBackupPatched", ad)
        self.assertIn("if (!sg_adNetworkOn && !sg_pixieAttributes && !sg_pixieOfflineBackup) return;", ad)
        self.assertIn("if (sg_pixieAttributes || sg_pixieOfflineBackup || sg_adNetworkOn)", ad)
        self.assertIn("%init(SGPixieLocalCompletionRequests);", ad)
        self.assertIn("dataTaskWithRequest:(NSURLRequest *)request completionHandler:", ad)
        self.assertIn("kPixieMaxBuffer = 4 * 1024 * 1024", ad)
        self.assertIn("kPixieBypassKey", ad)
        self.assertIn("passing through unrewritten", ad)
        self.assertIn("patchedClearCache(url)", ad)
        self.assertIn("if (!changed || !current.length) { patchedClearCache(url); return nil; }", ad)
        self.assertIn("kPixieReplayKey", ad)
        self.assertIn("swallowData((id)self, session, task, data)", ad)
        self.assertNotIn("swallowData(task, data)", ad)
        # unconditionalPixie must not require the attributes rewriter when only Offline Backup is active.
        unconditional = ad.split("static NSURLRequest *unconditionalPixie", 1)[1].split("%group SGPixieRequests", 1)[0]
        self.assertNotIn("sg_pixieAttributes", unconditional)
        self.assertIn("pixiePatchedURL(url)", unconditional)

    def test_offline_lyrics_and_sqlite_regressions(self):
        offline = read(SOURCES / "Shared" / "Pixie" / "OfflineLyrics.x")
        self.assertIn("static NSUInteger sg_askGeneration;", offline)
        self.assertIn("sg_askGeneration++", offline)
        self.assertIn("NSUInteger generation = ++sg_askGeneration;", offline)
        self.assertGreaterEqual(offline.count("if (generation != sg_askGeneration) return;"), 3)
        self.assertIn("if (![trackID isKindOfClass:NSString.class] || !trackID.length || !done || !patched()) return NO;", offline)
        # Notification observers marshal all queue-state work to the main queue and validate the engine's
        # track lists and metadata values instead of trusting them.
        self.assertIn("static void onMain(dispatch_block_t block)", offline)
        self.assertIn("if (![uris isKindOfClass:NSArray.class]) return @[];", offline)
        self.assertIn("SGPixieTrackIDFromURI(uri)", offline)
        self.assertIn("[name isKindOfClass:NSString.class] ? name : nil", offline)
        self.assertIn("[artist isKindOfClass:NSString.class] ? artist : nil", offline)
        self.assertIn("[note.userInfo isKindOfClass:NSDictionary.class] ? note.userInfo : nil", offline)
        requested = offline.split('addObserverForName:@"SAPOfflineLyricsRequested"', 1)[1].split("addObserverForName:@\"SAPOfflineLyricsRemoved\"", 1)[0]
        self.assertIn("onMain(^{", requested)
        self.assertNotIn("[sg_pending addObjectsFromArray", requested.split("onMain(^{", 1)[0],
                         "requested tracks must not touch queue state on the posting thread")
        removed = offline.split('addObserverForName:@"SAPOfflineLyricsRemoved"', 1)[1].split("// Pixie's dylib loads", 1)[0]
        self.assertIn("onMain(^{", removed)
        self.assertNotIn("[sg_pending removeAllObjects]", removed.split("onMain(^{", 1)[0],
                         "removed tracks must not touch queue state on the posting thread")
        self.assertIn("[SGOfflineLyricsStore remove:all ? nil : ids done:", offline)
        self.assertIn("NSMutableOrderedSet<NSString *> *unique", offline, "catalog track ids are deduplicated")
        # Observers are installed whenever the patch is present, even with saving off at launch, and the
        # bridge catches up when saving is turned back on.
        startup = offline.split("// Pixie's dylib loads", 1)[1]
        self.assertIn("if (!patched()) return;", startup.split("if (savingOn())", 1)[0])
        self.assertNotIn("if (!patched() || !savingOn()) return;", startup.split("addObserverForName:SGImportedLRCDidChangeNotification", 1)[0])
        enable = offline.split("+ (void)setDownloadsEnabled:(BOOL)enabled {", 1)[1].split("\n}", 1)[0]
        self.assertIn("else if (patched()) {", enable)
        self.assertIn("if (sg_statsLoaded) checkSources();", enable)
        self.assertIn("else readStatistics();", enable)
        # The SQLite side moved to its own file so it can be host-tested without UIKit.
        store = read(SOURCES / "Shared" / "Pixie" / "OfflineLyricsStore.swift")
        database = read(SOURCES / "Shared" / "Pixie" / "OfflineLyricsDatabase.swift")
        self.assertNotIn("private final class Database", store)
        self.assertIn("SGOfflineLyricsDatabase", store)
        for needle in ("private var open = true", "if open {", "sqlite3_close(db)", "sqlite3_bind_zeroblob",
                       "sqlite3_bind_text", "sqlite3_bind_blob", "guard status == SQLITE_OK else { throw error() }",
                       "guard finish == SQLITE_OK", "sqlite3_finalize(probe)", "sqlite3_finalize(statement)"):
            self.assertIn(needle, database, needle)
        self.assertNotIn("sqlite3_command_bind_empty_blob", database)
        # Only rows Spotify still reads as ours count as saved lyrics.
        stats_sql = database.split("func statistics() throws", 1)[1].split("private func error()", 1)[0]
        self.assertIn("JOIN lyrics_entities e ON e.track_uri = p.track_uri AND e.entity_data = p.injected", stats_sql)
        # The connection is closed if any statement in Database.init throws after sqlite3_open_v2.
        init_body = database.split("init(url: URL) throws {", 1)[1].split("deinit {", 1)[0]
        self.assertIn("catch {", init_body)
        self.assertIn("sqlite3_close(db)", init_body)
        self.assertIn("throw error", init_body)

    def test_verify_pixie_report_validation(self):
        verifier = ROOT / "scripts" / "verify-pixie.py"
        with tempfile.TemporaryDirectory(prefix="verify-pixie-report-") as temp:
            fake = Path(temp) / "fake.ipa"
            fake.write_bytes(b"not an ipa")
            cases = [
                ("[]", "not a JSON object"),
                ('{"pixie_version": "1.5"}', "missing a boolean 'generic'"),
                ('{"pixie_version": "1.5", "generic": false}', "no valid 'key_request_mode'"),
                ('{"pixie_version": "1.5", "generic": true, "audio_imports": "bad"}', "'audio_imports'"),
                ('{"pixie_version": "1.5", "generic": true, "companion_dependency": {"added": false}, "audio_imports": []}',
                 "neither a companion dependency nor redirected audio imports"),
                ('{"pixie_version": "1.5", "generic": false, "key_request_mode": {"applied": true}, '
                 '"native_limits": {"applied": true}, "offline_lyrics": {"applied": true}, '
                 '"offline_backup": {"applied": false}}', "required patches: offline_backup"),
                ('{"pixie_version": "1.5", "generic": false, "sha256": "' + "0" * 64 + '"}', "sha256 does not match"),
            ]
            for index, (text, expected) in enumerate(cases):
                report = Path(temp) / f"report-{index}.json"
                report.write_text(text)
                result = run([sys.executable, str(verifier), str(fake), "--report", str(report), "--quiet"])
                self.assertEqual(result.returncode, 1, f"case {index} accepted: {text}")
                self.assertIn(expected, result.stderr, f"case {index}: {result.stderr}")

    def test_pixie_report_extraction_and_input_hash(self):
        reporter = ROOT / "scripts" / "pixie-report.py"
        with tempfile.TemporaryDirectory(prefix="pixie-report-test-") as temp:
            temp = Path(temp)
            log = temp / "build.log"
            log.write_text('::warning::example\n{"output": "/tmp/old.ipa", "pixie_version": "1.5", "generic": false}\n'
                           'noise\n{"output": "/tmp/new.ipa", "pixie_version": "1.5", "generic": true,\n'
                           ' "companion_dependency": {"added": true}}\n')
            out = temp / "report.json"
            digest = "a" * 64
            result = run([sys.executable, str(reporter), str(log), "--input-sha256", digest, "-o", str(out)])
            self.assertEqual(result.returncode, 0, result.stderr)
            report = json.loads(out.read_text())
            self.assertEqual(report["output"], "/tmp/new.ipa")
            self.assertEqual(report["input_sha256"], digest)
            first = out.read_text()
            result = run([sys.executable, str(reporter), str(log), "--input-sha256", digest, "-o", str(out)])
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(out.read_text(), first, "report output is not deterministic")
            bad = run([sys.executable, str(reporter), str(log), "--input-sha256", "xyz", "-o", str(out)])
            self.assertEqual(bad.returncode, 1)
            self.assertIn("64-character hex", bad.stderr)

    def test_pixie_host_entry_points(self):
        """Compiles the real Pixie host glue (PixieDownloads, PixieCore, PixieNetwork) on the Mac and
        runs it against a fake SpotifyAudioProbe.dylib: absent, missing symbols, and full. Covers URI
        validation, state-code mapping and timeouts, duplicate/background callbacks, malformed
        metadata, main-thread rules, missing runtime symbols and flag forcers."""
        if shutil.which("xcrun") is None:
            self.skipTest("xcrun is needed for the Mac host test")
        clang = ["xcrun", "--sdk", "macosx", "clang"]
        here = ROOT / "harness" / "pixie"
        stubs = here / "host_stubs"
        with tempfile.TemporaryDirectory(prefix="pixie-host-") as temp:
            temp = Path(temp)
            includes = ["-I", str(stubs), "-I", str(SOURCES), "-I", str(SOURCES / "Shared" / "Pixie")]
            for mode, define in (("probe_full", []), ("probe_partial", ["-DPIXIE_FAKE_PARTIAL"])):
                folder = temp / mode
                folder.mkdir()
                result = run(clang + ["-fobjc-arc", "-fblocks", "-dynamiclib", "-framework", "Foundation",
                                      "-install_name", "@rpath/SpotifyAudioProbe.dylib"] + define +
                                     ["-I", str(stubs), "-I", str(SOURCES / "Shared" / "Pixie"),
                                      str(here / "test_probe.m"), "-o", str(folder / "SpotifyAudioProbe.dylib")],
                             cwd=ROOT, timeout=120)
                self.assertEqual(result.returncode, 0, f"fake probe ({mode}) did not compile:\n{result.stderr[-3000:]}")
            objects = []
            objdir = temp / "obj"
            objdir.mkdir()
            for source in (here / "test_host.m", here / "test_flagforce_stub.m",
                           SOURCES / "Shared" / "Pixie" / "PixieDownloads.m",
                           SOURCES / "Shared" / "Pixie" / "PixieCore.m",
                           SOURCES / "Shared" / "Pixie" / "PixieNetwork.m",
                           SOURCES / "Shared" / "Lyrics" / "Protobuf.m"):
                obj = objdir / (source.stem + ".o")
                result = run(clang + ["-fobjc-arc", "-fblocks", "-c"] + includes + [str(source), "-o", str(obj)],
                             cwd=ROOT, timeout=120)
                self.assertEqual(result.returncode, 0, f"host compile failed for {source.name}:\n{result.stderr[-3000:]}")
                objects.append(str(obj))
            binaries = {}
            for mode in ("none", "partial", "full"):
                binary = temp / f"host_{mode}"
                args = clang + objects
                if mode != "none":
                    folder = temp / ("probe_full" if mode == "full" else "probe_partial")
                    args += [str(folder / "SpotifyAudioProbe.dylib"), f"-Wl,-rpath,{folder}"]
                args += ["-framework", "Foundation", "-o", str(binary)]
                result = run(args, cwd=ROOT, timeout=120)
                self.assertEqual(result.returncode, 0, f"host link ({mode}) failed:\n{result.stderr[-3000:]}")
                binaries[mode] = binary
            for mode in ("none", "partial", "full"):
                result = run([str(binaries[mode]), mode], cwd=ROOT, timeout=60)
                self.assertEqual(result.returncode, 0,
                                 f"host entry-point test ({mode}) failed:\n{result.stdout[-5000:]}\n{result.stderr[-2000:]}")
                self.assertIn(f"Pixie host tests ({mode}):", result.stdout)
                self.assertIn("0 failures", result.stdout)
                self.assertNotIn("FAIL ", result.stdout)

    def test_offline_lyrics_database_host(self):
        """Compiles the real SQLite side of the offline lyrics store with Swift on the Mac and checks
        save/restore ownership, replaced-row handling and the active-row statistics query."""
        if shutil.which("xcrun") is None:
            self.skipTest("xcrun is needed for the Swift host test")
        with tempfile.TemporaryDirectory(prefix="pixie-store-") as temp:
            temp = Path(temp)
            shutil.copy2(SOURCES / "Shared" / "Pixie" / "OfflineLyricsDatabase.swift", temp / "OfflineLyricsDatabase.swift")
            shutil.copy2(ROOT / "harness" / "pixie" / "offline_store_main.swift", temp / "main.swift")
            binary = temp / "offline-store-test"
            result = run(["xcrun", "--sdk", "macosx", "swiftc", str(temp / "OfflineLyricsDatabase.swift"),
                          str(temp / "main.swift"), "-o", str(binary)], cwd=ROOT, timeout=180)
            self.assertEqual(result.returncode, 0, f"offline database host compile failed:\n{result.stderr[-3000:]}")
            result = run([str(binary)], cwd=ROOT, timeout=60)
            self.assertEqual(result.returncode, 0,
                             f"offline database host test failed:\n{result.stdout[-5000:]}\n{result.stderr[-2000:]}")
            self.assertIn("Offline lyrics database tests:", result.stdout)
            self.assertIn("0 failures", result.stdout)
            self.assertNotIn("FAIL ", result.stdout)

    def _pipeline_fixture(self, temp, foundation_exit=0, select_exit=3, gmake_exit=1, version="3.6.2"):
        temp = Path(temp)
        (temp / "scripts").mkdir(parents=True)
        shutil.copy2(ROOT / "scripts" / "pipeline.sh", temp / "scripts" / "pipeline.sh")
        (temp / "version.txt").write_text(version + "\n")
        (temp / "tweak" / "Sources" / "Shared" / "Flags").mkdir(parents=True)
        (temp / "tweak" / "Sources" / "Shared" / "Flags" / "SGFlagList.m").write_text("// fixture\n")
        (temp / "out").mkdir()
        (temp / "theos" / "sdks" / "iPhoneOS26.0.sdk").mkdir(parents=True)
        (temp / "bin").mkdir()
        for name in ("gmake", "ldid", "dpkg-deb", "cyan"):
            path = temp / "bin" / name
            path.write_text("#!/bin/sh\nexit 1\n" if name == "gmake" else "#!/bin/sh\nexit 0\n")
            path.chmod(0o755)
        (temp / "bin" / "gmake").write_text(f"#!/bin/sh\nexit {gmake_exit}\n")
        (temp / "bin" / "readlink").write_text(
            "#!/bin/sh\nif [ \"$1\" = \"-f\" ]; then python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' \"$2\"; "
            "else exec /usr/bin/readlink \"$@\"; fi\n")
        (temp / "bin" / "readlink").chmod(0o755)
        (temp / "scripts" / "verify-foundation.py").write_text(f"#!/usr/bin/env python3\nimport sys\nsys.exit({foundation_exit})\n")
        # Minimal Pixie source preflight fixture; select_target exits as requested.
        tools = temp / "vendor" / "vitrine-pixie" / "NativeDownloads" / "tools"
        tools.mkdir(parents=True)
        (temp / "vendor" / "vitrine-pixie" / "LICENSE").write_text("GPL fixture\n")
        (temp / "vendor" / "vitrine-pixie" / "NativeDownloads" / "src").mkdir()
        (temp / "vendor" / "vitrine-pixie" / "NativeDownloads" / "targets").mkdir()
        (tools / "build_vitrine_9190.py").write_text("# fixture\n")
        (tools / "select_target.py").write_text(
            f"#!/usr/bin/env python3\nimport sys\nprint('no profile for fixture', file=sys.stderr)\nsys.exit({select_exit})\n")
        (temp / "scripts" / "pixie-report.py").write_text("# fixture\n")
        (temp / "scripts" / "verify-pixie.py").write_text("# fixture\n")
        (temp / "scripts" / "verify-preflight.py").write_text(
            "#!/usr/bin/env python3\nimport sys\nsys.exit(0)\n")
        (temp / "scripts" / "verify-ipa.py").write_text(
            "#!/usr/bin/env python3\nimport sys\nsys.exit(0)\n")
        ipa = temp / "input.ipa"
        with zipfile.ZipFile(ipa, "w") as archive:
            archive.writestr("Payload/Spotify.app/Info.plist", plistlib.dumps({
                "CFBundleShortVersionString": "9.2.8", "CFBundleVersion": "920802985", "CFBundleIdentifier": "com.spotify.client"}))
        return temp, ipa

    def test_pipeline_preflight_missing_pixie_source(self):
        with tempfile.TemporaryDirectory(prefix="pipeline-preflight-") as temp:
            temp = Path(temp)
            (temp / "scripts").mkdir()
            shutil.copy2(ROOT / "scripts" / "pipeline.sh", temp / "scripts" / "pipeline.sh")
            for script in ("sg_verify_common.py", "verify-preflight.py"):
                shutil.copy2(ROOT / "scripts" / script, temp / "scripts" / script)
            ipa = temp / "input.ipa"
            ipa.write_bytes(b"not an ipa")
            env = dict(os.environ, THEOS=str(temp / "theos"))
            result = run(["bash", str(temp / "scripts" / "pipeline.sh"), str(ipa), "--no-icon"], env=env, timeout=60)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Pixie source is missing", result.stderr)
            self.assertIn("sha256", result.stdout)
            self.assertNotIn("checking foundation", result.stdout, "preflight must run before the foundation check")
            # --check must still print the full preflight table and report the missing sources there.
            result = run(["bash", str(temp / "scripts" / "pipeline.sh"), str(ipa), "--no-icon", "--check"], env=env, timeout=60)
            self.assertEqual(result.returncode, 2)
            self.assertIn("foundation: BLOCKED (status 2)", result.stdout)
            self.assertIn("Pixie sources: MISSING", result.stdout)
            self.assertIn("preflight: BLOCKED", result.stderr)

    def test_pipeline_fails_closed_unsupported_target_and_cleans_stage(self):
        with tempfile.TemporaryDirectory(prefix="pipeline-failclosed-") as temp:
            temp, ipa = self._pipeline_fixture(temp, select_exit=3)
            env = dict(os.environ, THEOS=str(temp / "theos"), PATH=f"{temp / 'bin'}:{os.environ['PATH']}")
            result = run(["bash", str(temp / "scripts" / "pipeline.sh"), str(ipa), "--no-icon"], env=env, timeout=60)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("refusing this unsupported target", result.stderr)
            self.assertIn("no Pixie target profile for Spotify 9.2.8", result.stderr)
            self.assertIn("sha256", result.stdout)
            self.assertEqual(list((temp / "out").glob(".spotium-stage.*")), [], "staging directory was not cleaned up")
            self.assertFalse((temp / "out" / "Spotium-3.6.2.ipa").exists(), "no final IPA may be written on failure")

    def test_pipeline_no_pixie_is_diagnostic_and_cleans_stage(self):
        with tempfile.TemporaryDirectory(prefix="pipeline-nopixie-") as temp:
            temp, ipa = self._pipeline_fixture(temp, gmake_exit=1)
            env = dict(os.environ, THEOS=str(temp / "theos"), PATH=f"{temp / 'bin'}:{os.environ['PATH']}")
            result = run(["bash", str(temp / "scripts" / "pipeline.sh"), str(ipa), "--no-icon", "--no-pixie"], env=env, timeout=60)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Spotium-3.6.2-nopixie-DIAGNOSTIC.ipa", result.stdout)
            self.assertIn("not a complete Spotium v4 build", result.stderr)
            self.assertFalse((temp / "out" / "Spotium-3.6.2.ipa").exists())
            self.assertEqual(list((temp / "out").glob("*nopixie*")), [], "failed diagnostic build left an IPA behind")
            self.assertEqual(list((temp / "out").glob(".spotium-stage.*")), [], "staging directory was not cleaned up")

    def test_verify_pixie_failure_modes(self):
        verifier = ROOT / "scripts" / "verify-pixie.py"
        compile_result = run([sys.executable, "-m", "py_compile", str(verifier)])
        self.assertEqual(compile_result.returncode, 0, compile_result.stderr)
        with tempfile.TemporaryDirectory(prefix="verify-pixie-test-") as temp:
            fake = Path(temp) / "fake.ipa"
            with zipfile.ZipFile(fake, "w") as archive:
                archive.writestr("Payload/Demo.app/Info.plist", plistlib.dumps({"CFBundleShortVersionString": "9.2.4", "CFBundleVersion": "1", "CFBundleIdentifier": "com.example.demo"}))
                archive.writestr("Payload/Demo.app/Spotify", b"not a mach-o")
            result = run([sys.executable, str(verifier), str(fake), "--quiet"])
            self.assertEqual(result.returncode, 1, "verifier accepted an IPA without Pixie")
            self.assertIn("SpotifyAudioProbe.dylib", result.stderr)
        missing = run([sys.executable, str(verifier), "/tmp/does-not-exist-spotium-pixie.ipa", "--quiet"])
        self.assertEqual(missing.returncode, 1)

    def test_host_integration_sources(self):
        mod = read(SOURCES / "App" / "ModSettings.x")
        self.assertIn("Shared/Pixie/PixieDownloads.h", mod)
        self.assertIn("Pixie Download Manager", mod)
        self.assertIn("SGPixieSettingsPage", mod)
        self.assertIn("SGPixieRowSummary", mod)

        downloads = read(SOURCES / "Shared" / "Pixie" / "PixieDownloads.m")
        for symbol in ("SAPDownloadTrackReporting", "SAPShowBanner", "SAPShowArtistDownloads", "SAPReadTrackOfflineState",
                       "SAPRewriteOfflineAccountAttributes", "SAPOfflineBackupPatched", "SpotifyAudioProbe.dylib"):
            self.assertIn(symbol, downloads)
        for flag in ("ios-feature-remotedownloads-ui.enable_remote_downloads",
                     "ios-feature-remotedownloads-offline2.enable_manager",
                     "ios-feature-remotedownloads-offline2.enable_all_devices",
                     "ios-feature-settings.enable_offline_listening_toggle"):
            self.assertIn(flag, downloads)
        self.assertIn("probeSymbol", downloads)

        settings = read(SOURCES / "Shared" / "Pixie" / "PixieSettings.m")
        self.assertIn("SGPixieCreateDownloadsSettings()", settings)
        self.assertIn("SGPixieSettingsPage", settings)
        self.assertNotIn("UIViewController *SGPixieSettingsPage(void) {\n    return", settings)

        network = read(SOURCES / "Shared" / "Pixie" / "PixieNetwork.m")
        self.assertIn("core-offline", network)
        self.assertIn("offline_playable_cache", network)
        ad_network = read(SOURCES / "Shared" / "AdBlock" / "AdNetwork.x")
        for needle in ("Shared/Pixie/PixieDownloads.h", "SGPixieCanRewriteAttributes", "SGPixieRewriteAccountAttributes",
                       "SGPixieForceOfflineBackup", "pixieReplayResponse", "unconditionalPixie", "If-None-Match",
                       "If-Modified-Since", "sg_pixieAttributes"):
            self.assertIn(needle, ad_network)

        player_path = SOURCES / "Shared" / "Pixie" / "PlayerDownload.x"
        self.assertTrue(player_path.is_file(), "PlayerDownload.x must live in Shared so both looks run it")
        self.assertFalse((SOURCES / "Native" / "Player" / "PlayerDownload.x").exists())
        player = read(player_path)
        self.assertNotIn("SGL(@", player)
        for needle in ('@"Download"', '@"Downloaded"', '@"Downloading…"', "SGPixieDownloadTrack", "SGPlayerMenuIsPlayers"):
            self.assertIn(needle, player)
        self.assertNotIn("SGNativeUI", player, "the shared player row must not be gated to the native look")
        artist = read(SOURCES / "Shared" / "Pixie" / "PixieArtistMenu.x")
        for needle in ("SGPixieCanShowArtistDownloads", "SGPixieShowArtistDownloads", "spt_pageURI", "SGPlayerMenuIsPlayers", "Download artist…"):
            self.assertIn(needle, artist)

        speed_h = read(SOURCES / "Shared" / "Player" / "SpeedPitch.h")
        speed_x = read(SOURCES / "Shared" / "Player" / "SpeedPitchMenu.x")
        self.assertIn("SGPlayerMenuIsPlayers", speed_h)
        self.assertIn("BOOL SGPlayerMenuIsPlayers(UIViewController *menu)", speed_x)

        offline = read(SOURCES / "Shared" / "Pixie" / "OfflineLyrics.x")
        for needle in ("SGPixieLyricsBridge", "SAPOfflineLyricsRequested", "SAPOfflineLyricsRemoved",
                       "SGLyricsNoteTrackNames", "SGLyricsForgetTrack", "SAPOfflineLyricsPatched",
                       "SGKeyLyricsSimulateWords", "Shared/LyricsSources/LocalLyrics.h"):
            self.assertIn(needle, offline)
        store = read(SOURCES / "Shared" / "Pixie" / "OfflineLyricsStore.swift") + read(SOURCES / "Shared" / "Pixie" / "OfflineLyricsDatabase.swift")
        for needle in ("SGOfflineLyricsStore", "lyrics_offline.sqlite3", "spotium_lyrics_projection_v1"):
            self.assertIn(needle, store)
        karaoke = read(SOURCES / "Shared" / "Lyrics" / "KaraokeSource.x")
        self.assertIn("SGPixieSavedLines", karaoke)
        self.assertIn("SGPixieOfflineLyricsOn", karaoke)
        lyrics_h = read(SOURCES / "Shared" / "Lyrics" / "Lyrics.h")
        self.assertIn("SGPixieOfflineLyricsOn", lyrics_h)
        self.assertIn("SGPixieSavedLines", lyrics_h)
        sources_h = read(SOURCES / "Shared" / "LyricsSources" / "LyricsSources.h")
        self.assertIn("SGLyricsForgetTrack", sources_h)
        self.assertIn("SGLyricsNoteTrackNames", sources_h)
        sources_m = read(SOURCES / "Shared" / "LyricsSources" / "LyricsSources.m")
        self.assertIn("void SGLyricsForgetTrack(NSString *trackID)", sources_m)
        self.assertIn("void SGLyricsNoteTrackNames(NSString *trackID", sources_m)
        self.assertIn("sg_notedNames", sources_m)

        makefile = read(ROOT / "tweak" / "Makefile")
        self.assertIn("spotifyglass_LIBRARIES := sqlite3", makefile)

    def test_pipeline_wiring(self):
        pipeline = read(ROOT / "scripts" / "pipeline.sh")
        for needle in ("--no-pixie", "WITH_PIXIE", "select_target.py", "--profile-out", "PIXIE_TARGET_PROFILE",
                       "build_vitrine_9190.py", "verify-pixie.py", "PIXIE=0", "-nopixie-DIAGNOSTIC.ipa",
                       "Pixie source is missing", "refusing this unsupported target", "mktemp -d",
                       "trap cleanup EXIT INT TERM", "--input-sha256", "check-publishable.sh",
                       "verify-preflight.py", "verify-ipa.py", "--expected-bundle-id",
                       'mv -f "$WORK_OUT" "$OUT"'):
            self.assertIn(needle, pipeline)
        self.assertNotIn("--generic", pipeline, "generic patching is diagnostic-only, not a pipeline fallback")
        # Final verification must run before the publish check and the atomic rename.
        self.assertLess(pipeline.index("verify-ipa.py"), pipeline.index("check-publishable.sh"))
        self.assertLess(pipeline.index("check-publishable.sh"), pipeline.index('mv -f "$WORK_OUT" "$OUT"'))
        self.assertLess(pipeline.index("verify-preflight.py"), pipeline.index("need gmake"))
        check_section = pipeline.split('if [ "$CHECK" = 1 ]', 1)[1].split("\nfi\n", 1)[0]
        self.assertIn("verify-preflight.py", check_section, "--check must run the architecture preflight")
        for script in ("pipeline.sh", "check-publishable.sh"):
            syntax = run(["bash", "-n", str(ROOT / "scripts" / script)])
            self.assertEqual(syntax.returncode, 0, syntax.stderr)
        verifier = read(ROOT / "scripts" / "verify-pixie.py")
        for symbol in ("SAPCreateDownloadsSettings", "SAPDownloadTrackReporting", "SAPRewriteOfflineAccountAttributes",
                       "PixieExportLicenses/M4A-NOTICES.md", "PixieExportLicenses/GPL-3.0.txt", "SpotifyAudioProbe.dylib",
                       "validate_report", 'and not name.endswith("/")'):
            self.assertIn(symbol, verifier)


if __name__ == "__main__":
    unittest.main(verbosity=2)
