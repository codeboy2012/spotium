#!/bin/sh
# Checks that the Spotium v4 foundation gate rejects clean Spotify bases, modified
# IPAs, non-Spotify inputs, and unsafe Chroma overlays, before any build or packaging.
set -eu
REPO=$(cd "$(dirname "$0")/../.." && pwd)
cd "$REPO"
python3 - <<'PY'
import hashlib, json, os, plistlib, subprocess, sys, tempfile, zipfile

REPO = os.getcwd()
SCRIPT = os.path.join(REPO, "scripts", "verify-foundation.py")
PIPELINE = os.path.join(REPO, "scripts", "pipeline.sh")
STOCK_APPEX = {
    "9.2.4": ["IntentsExtension.appex", "NotificationContentExtension.appex",
              "NotificationServiceExtension.appex", "WidgetExtension.appex"],
    "9.2.8": ["IntentsExtension.appex", "LocalFilesShareExtension.appex",
              "NotificationContentExtension.appex", "NotificationServiceExtension.appex",
              "WidgetExtension.appex"],
}
failures = []

def check(cond, label):
    if not cond:
        failures.append(label)

def run(args):
    p = subprocess.run([sys.executable, SCRIPT] + args, capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr

def make_ipa(path, version, build, dylibs=None, extra_appex=(), bundle_id="com.spotify.client",
             main=True, appex=None):
    dylibs = dylibs or {}
    info = {
        "CFBundleIdentifier": bundle_id,
        "CFBundleShortVersionString": version,
        "CFBundleVersion": build,
        "CFBundleName": "Spotify",
        "CFBundleIcons": {"CFBundlePrimaryIcon": {"CFBundleIconName": "AppIcon"}},
    }
    appex_list = STOCK_APPEX.get(version, []) if appex is None else appex
    with zipfile.ZipFile(path, "w") as z:
        z.writestr("Payload/Spotify.app/Info.plist", plistlib.dumps(info))
        if main:
            z.writestr("Payload/Spotify.app/Spotify", b"fake-main")
        for name in list(appex_list) + list(extra_appex):
            z.writestr("Payload/Spotify.app/PlugIns/" + name + "/", b"")
        for name, data in dylibs.items():
            z.writestr("Payload/Spotify.app/Frameworks/" + name, data)

with tempfile.TemporaryDirectory(prefix="foundation-test-") as td:
    clean = os.path.join(td, "clean924.ipa")
    make_ipa(clean, "9.2.4", "920402656")
    rc, out, err = run([clean, "--mode", "identify"])
    check(rc == 0 and json.loads(out)["kind"] == "clean-spotify", "clean identify")
    rc, out, err = run([clean, "--mode", "v4"])
    check(rc == 3, "clean 9.2.4 v4 rejected with exit 3 (got %s)" % rc)
    check("clean Spotify" in err and "not acceptable" in err and "No IPA was built" in err,
          "clean v4 message")
    check("buildable Chroma foundation for Spotify 9.2.4" in err, "clean v4 message names the missing prerequisite")

    clean928 = os.path.join(td, "clean928.ipa")
    make_ipa(clean928, "9.2.8", "920802985")
    rc, out, err = run([clean928, "--mode", "identify"])
    check(rc == 0 and json.loads(out)["kind"] == "clean-spotify", "clean 9.2.8 identify")
    rc, out, err = run([clean928, "--mode", "v4"])
    check(rc == 3, "clean 9.2.8 v4 rejected with exit 3 (got %s)" % rc)

    # A random dylib, even with the stock appex set and a Spotify-looking Info.plist, must
    # never be treated as clean or accepted.
    other = os.path.join(td, "other-dylib.ipa")
    make_ipa(other, "9.2.4", "920402656", {"SomeOtherTweak.dylib": b"x"})
    rc, out, err = run([other, "--mode", "identify"])
    ident = json.loads(out) if out else {}
    check(rc == 0 and ident.get("kind") == "modified-unknown", "unexpected dylib identify")
    rc, out, err = run([other, "--mode", "v4"])
    check(rc == 4 and "SomeOtherTweak.dylib" in err, "unexpected dylib rejected with reason")

    extra = os.path.join(td, "extra-appex.ipa")
    make_ipa(extra, "9.2.4", "920402656", extra_appex=["Extra.appex"])
    rc, out, err = run([extra, "--mode", "v4"])
    check(rc == 4 and "Extra.appex" in err, "unexpected appex rejected with reason")

    # Synthetic malformed inputs: wrong bundle, missing executable, and a non-Spotify ZIP.
    wrong_bundle = os.path.join(td, "wrong-bundle.ipa")
    make_ipa(wrong_bundle, "9.2.4", "920402656", {"SomeOtherTweak.dylib": b"x"},
             bundle_id="com.other.app", main=False)
    rc, out, err = run([wrong_bundle, "--mode", "identify"])
    check(rc == 2 and json.loads(out).get("kind") == "not-spotify", "wrong bundle identify exit 2")
    rc, out, err = run([wrong_bundle, "--mode", "v4"])
    check(rc == 2, "wrong bundle v4 exit 2 (got %s)" % rc)

    no_payload = os.path.join(td, "not-spotify.zip")
    with zipfile.ZipFile(no_payload, "w") as z:
        z.writestr("hello.txt", "x")
    rc, out, err = run([no_payload, "--mode", "identify"])
    check(rc == 2 and json.loads(out).get("kind") == "not-spotify", "non-Spotify ZIP identify exit 2")

    # Malformed Info.plist and unreadable ZIP must be classified, not crash the validator.
    odd_plist = os.path.join(td, "odd-plist.ipa")
    with zipfile.ZipFile(odd_plist, "w") as z:
        z.writestr("Payload/Spotify.app/Info.plist", plistlib.dumps(["not", "a", "dictionary"]))
        z.writestr("Payload/Spotify.app/Spotify", b"fake-main")
    rc, out, err = run([odd_plist, "--mode", "identify"])
    ident = json.loads(out) if out else {}
    check(rc == 2 and ident.get("kind") == "not-spotify" and "not a dictionary" in ident.get("error", ""),
          "non-dictionary Info.plist identify exit 2 (got %s, %r)" % (rc, ident.get("error")))
    rc, out, err = run([odd_plist, "--mode", "v4"])
    check(rc == 2 and "not a dictionary" in err, "non-dictionary Info.plist v4 exit 2")

    # Malformed icon fields must also classify deterministically instead of raising.
    for name, icons_value, needle in (
        ("bad-icons.ipa", "oops", "CFBundleIcons is not a dictionary"),
        ("bad-primary.ipa", {"CFBundlePrimaryIcon": ["oops"]}, "CFBundlePrimaryIcon is not a dictionary"),
        ("bad-alt.ipa", {"CFBundleAlternateIcons": "oops"}, "CFBundleAlternateIcons is not a dictionary"),
    ):
        bad_icons = os.path.join(td, name)
        with zipfile.ZipFile(bad_icons, "w") as z:
            z.writestr("Payload/Spotify.app/Info.plist", plistlib.dumps({
                "CFBundleIdentifier": "com.spotify.client", "CFBundleShortVersionString": "9.2.4",
                "CFBundleVersion": "920402656", "CFBundleIcons": icons_value}))
            z.writestr("Payload/Spotify.app/Spotify", b"fake-main")
        rc, out, err = run([bad_icons, "--mode", "identify"])
        ident = json.loads(out) if out else {}
        check(rc == 2 and ident.get("kind") == "not-spotify" and needle in ident.get("error", ""),
              "malformed icons identify exit 2 (%s: got %s, %r)" % (name, rc, ident.get("error")))
        rc, out, err = run([bad_icons, "--mode", "v4"])
        check(rc == 2 and needle in err and "No IPA was built" in err,
              "malformed icons v4 exit 2 (%s)" % name)

    garbage = os.path.join(td, "garbage.ipa")
    with open(garbage, "wb") as handle:
        handle.write(b"this is not a zip archive")
    rc, out, err = run([garbage, "--mode", "identify"])
    check(rc == 2 and json.loads(out).get("kind") == "not-readable", "unreadable IPA identify exit 2")
    rc, out, err = run([garbage, "--mode", "v4"])
    check(rc == 2 and "cannot read" in err and "No IPA was built" in err, "unreadable IPA v4 message")

    # The real pipeline must reject a clean base before any compiler or packager runs and
    # must not create the requested output file.
    out_path = os.path.join(td, "should-not-build.ipa")
    p = subprocess.run([PIPELINE, clean, "--no-flex", "-o", out_path],
                       capture_output=True, text=True)
    check(p.returncode == 3, "pipeline clean base exit 3 (got %s)" % p.returncode)
    check("clean Spotify" in p.stderr and "refusing to build" in p.stderr, "pipeline refusal message")
    check(not os.path.exists(out_path), "pipeline created no output for clean base")

    # --check reports the foundation and prerequisites without compiling or writing an IPA, and
    # keeps the same exit status as a build.
    check_out = os.path.join(td, "check-should-not-build.ipa")
    p = subprocess.run([PIPELINE, clean, "--no-flex", "--check", "-o", check_out],
                       capture_output=True, text=True)
    check(p.returncode == 3, "pipeline --check clean base exit 3 (got %s)" % p.returncode)
    check("foundation: BLOCKED (status 3)" in p.stdout and "preflight" in p.stdout,
          "pipeline --check reports the foundation blocker")
    check("python3: " in p.stdout and "gmake: " in p.stdout and "cyan: " in p.stdout,
          "pipeline --check lists build prerequisites")
    check(not os.path.exists(check_out), "pipeline --check created no output")

    p = subprocess.run([PIPELINE, garbage, "--no-flex", "--check", "-o", check_out],
                       capture_output=True, text=True)
    check(p.returncode == 2 and "preflight: BLOCKED (status 2)" in (p.stdout + p.stderr)
          and "foundation: BLOCKED (status 2)" in p.stdout,
          "pipeline --check unreadable IPA exit 2 (got %s)" % p.returncode)

    # The pipeline must refuse to overwrite its own input, before the foundation gate runs.
    same = os.path.join(td, "same-input-output.ipa")
    with open(clean, "rb") as src, open(same, "wb") as dst:
        dst.write(src.read())
    before = open(same, "rb").read()
    p = subprocess.run([PIPELINE, same, "--no-flex", "-o", same], capture_output=True, text=True)
    check(p.returncode == 1 and "same file as the input IPA" in p.stderr,
          "pipeline refuses input == output (got %s: %s)" % (p.returncode, p.stderr.strip()[:120]))
    check(open(same, "rb").read() == before, "pipeline left the input untouched on output == input")

    # A directory output path is refused before any build step.
    out_dir = os.path.join(td, "output-dir")
    os.makedirs(out_dir)
    p = subprocess.run([PIPELINE, garbage, "--no-flex", "-o", out_dir], capture_output=True, text=True)
    check(p.returncode == 1 and "output path is a directory" in p.stderr,
          "pipeline refuses a directory output (got %s: %s)" % (p.returncode, p.stderr.strip()[:120]))

    # Publish-time checks: unchanged input plus non-empty staged IPA.
    helper = os.path.join(REPO, "scripts", "check-publishable.sh")
    pub_in = os.path.join(td, "publish-input.ipa")
    with open(pub_in, "wb") as handle:
        handle.write(b"input")
    digest = hashlib.sha256(b"input").hexdigest()
    pub_empty = os.path.join(td, "publish-empty.ipa")
    open(pub_empty, "wb").close()
    pub_staged = os.path.join(td, "publish-staged.ipa")
    with open(pub_staged, "wb") as handle:
        handle.write(b"output")
    p = subprocess.run(["sh", helper, pub_in, digest, pub_empty], capture_output=True, text=True)
    check(p.returncode == 1 and "staged IPA is missing or empty" in p.stderr,
          "publish check refuses an empty staged IPA (got %s)" % p.returncode)
    p = subprocess.run(["sh", helper, pub_in, digest, os.path.join(td, "no-staged.ipa")],
                       capture_output=True, text=True)
    check(p.returncode == 1 and "staged IPA is missing or empty" in p.stderr,
          "publish check refuses a missing staged IPA (got %s)" % p.returncode)
    p = subprocess.run(["sh", helper, pub_in, "0" * 64, pub_staged], capture_output=True, text=True)
    check(p.returncode == 1 and "input IPA changed during the build" in p.stderr,
          "publish check refuses a changed input (got %s)" % p.returncode)
    p = subprocess.run(["sh", helper, pub_in, digest, pub_staged], capture_output=True, text=True)
    check(p.returncode == 0 and p.stderr == "",
          "publish check accepts an unchanged input and non-empty staged IPA (got %s)" % p.returncode)

    # Real references in this workspace, when present. These check the classification and
    # fail-closed policy against the actual Chroma, Spotium, and clean-base archives.
    c13 = os.path.join(REPO, "out", "chroma-1.3.0.ipa")
    if os.path.exists(c13):
        rc, out, err = run([c13, "--mode", "identify"])
        ident = json.loads(out) if out else {}
        check(rc == 0 and ident.get("kind") == "chroma-1.3.0" and ident.get("verified") is True,
              "C13 identify verified")
        check(len(ident.get("appex", [])) == 7 and len(ident.get("dylibs", {})) == 4,
              "C13 structure")
        rc, out, err = run([c13, "--mode", "v4"])
        check(rc == 5, "C13 v4 blocked with exit 5 (got %s)" % rc)
        check("verified Chroma 1.3.0" in err and "Integration BLOCKED" in err,
              "C13 blocker message")

    c12 = os.path.join(REPO, "out", "chroma-1.2.0.ipa")
    if os.path.exists(c12):
        rc, out, err = run([c12, "--mode", "identify"])
        ident = json.loads(out) if out else {}
        check(rc == 0 and ident.get("kind") == "chroma-1.2.0" and ident.get("verified") is True,
              "C12 identify verified")
        rc, out, err = run([c12, "--mode", "v4"])
        check(rc == 5 and "1.2.0 kit contains only compiled" in err,
              "C12 v4 blocked with accurate message")

    real_clean = os.path.expanduser("~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa")
    if os.path.isfile(real_clean):
        rc, out, err = run([real_clean, "--mode", "identify"])
        ident = json.loads(out) if out else {}
        check(rc == 0 and ident.get("kind") == "clean-spotify"
              and ident.get("spotify_version") == "9.2.4" and ident.get("spotify_build") == "920402656",
              "real clean 9.2.4 IPA identifies as clean-spotify")
        p = subprocess.run([PIPELINE, real_clean, "--no-flex", "--check"], capture_output=True, text=True)
        check(p.returncode == 3 and "foundation: BLOCKED (status 3)" in p.stdout,
              "pipeline --check refuses the available clean 9.2.4 IPA with exit 3")

    built = os.path.join(REPO, "outputs", "Spotium-v4-test.ipa")
    if os.path.exists(built):
        rc, out, err = run([built, "--mode", "identify"])
        ident = json.loads(out) if out else {}
        check(rc == 0 and ident.get("kind") == "spotium-output", "built Spotium identify")
        rc, out, err = run([built, "--mode", "v4"])
        check(rc == 4 and "already-built Spotium output" in err, "built Spotium rejected")

if failures:
    for f in failures:
        print("FAIL:", f, file=sys.stderr)
    raise SystemExit(1)
print("Foundation checks: 0 failures")
PY
