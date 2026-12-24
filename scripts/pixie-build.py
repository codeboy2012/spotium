#!/usr/bin/env python3
"""Run the vendored Pixie builder with an @rpath companion dependency.

The vendored Pixie profile adds LC_LOAD_DYLIB @loader_path/Frameworks/SpotifyAudioProbe.dylib
to the Spotify executable, while the companion's own install name is
@rpath/SpotifyAudioProbe.dylib. scripts/verify-ipa.py requires the main executable to load
@rpath/SpotifyAudioProbe.dylib (the same convention as spotifyglass.dylib and the App Group
shim). This wrapper selects the @rpath spelling inside Pixie's own build, before Pixie hashes
and reports the IPA, so the Pixie report, verify-pixie.py and verify-ipa.py all describe the
same artifact. Vendored Pixie sources are not modified.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT / "vendor/vitrine-pixie/NativeDownloads/tools"
DEPENDENCY = "@rpath/SpotifyAudioProbe.dylib"

if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

import patch_imports  # noqa: E402
import build_vitrine_9190  # noqa: E402


def patch_audio_imports(data):
    return patch_imports.patch(data, DEPENDENCY)


def add_companion_dependency(data):
    return patch_imports.add_dependency(data, DEPENDENCY)


build_vitrine_9190.patch_audio_imports = patch_audio_imports
build_vitrine_9190.add_companion_dependency = add_companion_dependency

if __name__ == "__main__":
    sys.argv[0] = str(TOOLS / "build_vitrine_9190.py")
    build_vitrine_9190.main()
