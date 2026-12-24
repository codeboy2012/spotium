#!/usr/bin/env python3
"""Verify WebPlayerPage.m embeds the current WebPlayerPage.html, check the page's structure and
forbidden Web Jam/audio remnants, and extract its script for node --check."""
import re
import sys

repo, out_js = sys.argv[1], sys.argv[2]
html_path = repo + "/tweak/Sources/Shared/WebPlayer/WebPlayerPage.html"
m_path = repo + "/tweak/Sources/Shared/WebPlayer/WebPlayerPage.m"
html = open(html_path, encoding="utf-8").read()
escaped = html.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "").replace("\t", "\\t")
m = open(m_path, encoding="utf-8").read()
assert ('@"' + escaped + '"') in m, "WebPlayerPage.m is out of date with WebPlayerPage.html"
script = re.search(r"<script>(.*?)</script>", html, re.S)
assert script, "no script block in page"
open(out_js, "w", encoding="utf-8").write(script.group(1))

required = [
    'id="nowTitle"', 'id="nowArtist"', 'id="artwork"', 'id="art"', 'id="artPlaceholder"', 'id="backdropArt"',
    'id="progress"', 'id="progressFill"', 'id="position"', 'id="duration"',
    'id="shuffleBtn"', 'id="prevBtn"', 'id="playBtn"', 'id="nextBtn"', 'id="repeatBtn"',
    'id="lyricsShell"', 'id="lyricsTrack"', 'id="lyricsEmpty"', 'id="connection"',
    'aria-label="Synchronized lyrics"', 'aria-label="Playback controls"',
    'fetch("/state"', 'fetch("/control"', '/artwork?v=', 'analyzeArtwork',
    'requestAnimationFrame', 'prefers-reduced-motion', 'class="backdrop"',
    '.lyric-line.active .word', '.lyric-line.active .word.sung', 'lyrics-track',
    'lineWordTimed', 'line.timing === "words"', 'formatRemaining', 'toggleHidden',
    'playIcon', 'pauseIcon', 'removeAttribute("hidden")',
    'currentArtToken = null', 'backdrop.onerror',
    'X-Spotium-Key', 'location.hash', 'createObjectURL', 'authHeaders',
    'accessDenied', 'Private link needed', 'revokeObjectURL', 'credentials: "omit"',
    'POLL_OFFLINE_BASE', 'POLL_OFFLINE_MAX', 'retryDelay', 'schedulePoll',
    'Temporarily unavailable', 'Reconnecting…', 'denied', 'document.hidden',
    'authError.accessDenied',
]
for token in required:
    assert token in html, "page is missing " + token

forbidden = [
    "/audio", "/add", "AudioContext", "webkitAudioContext", "WJAM", "Web Jam", "webjam",
    "requestForm", "listenBtn", "Start listening", "startListening", "guest",
    "queue", "song request", "listen along", "playlist request", "AudioOutputUnitStart",
    "localStorage", "sessionStorage", "document.cookie", "?k=", "&k=",
]
lower = html.lower()
for token in forbidden:
    assert token.lower() not in lower, "page still contains " + token
# The play/pause SVGs need attribute toggling: SVGElement has no HTMLElement `hidden` property.
assert 'playIcon").hidden' not in html and 'pauseIcon").hidden' not in html, "SVG hidden property fails"
assert 'lyricsLines' not in html and 'lineEnd' not in html, "dead page state remains"

# Artwork must come from the phone's own /artwork route, not a remote image host.
assert "https://i.scdn.co" not in lower and "https://" not in lower, "page loads a remote URL"
# The key is read from the fragment and sent only as a same-origin header, never in a query string.
assert 'headers["X-Spotium-Key"] = accessKey' in html, "key is not sent in the auth header"
# Offline polling must be bounded and must not keep the old fixed aggressive interval.
assert 'POLL_OFFLINE =' not in html, "old fixed offline poll interval remains"
assert 'Math.min(POLL_OFFLINE_MAX, POLL_OFFLINE_BASE * Math.pow(2, step))' in html, "offline backoff is not bounded exponential"
assert 'failures >= 3' in html and 'Temporarily unavailable' in html, "unavailable state is missing"
assert 'var denied = new Error' not in html, "poll error shadows the denied flag"
assert 'if (denied) return POLL_OFFLINE_MAX' in html, "auth denial does not use the longest poll delay"
assert 'if (destroyed || document.hidden) return;' in html, "failed polls are not paused while the page is hidden"
print("Page embedding: OK")
print("Page structure: OK")
