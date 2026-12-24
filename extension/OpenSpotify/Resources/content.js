// Opens Spotify web and app-link URLs in the installed Spotify app by replacing the page with its
// spotify: URI. Runs in the top frame only, and does nothing when Safari restores the page from the
// back-forward cache or reloads it, so the user is never trapped in a redirect loop.
(function () {
  'use strict';

  if (window.top !== window.self) return;

  var ID = /^[A-Za-z0-9]{22}$/;
  var TYPES = { track: true, album: true, playlist: true, artist: true, show: true, episode: true, user: true };

  function isAppLink(host) {
    return /(^|\.)app\.link$/i.test(host);
  }

  function isFreshNavigation() {
    try {
      var entries = performance.getEntriesByType('navigation');
      if (entries && entries.length) return entries[0].type === 'navigate';
    } catch (error) {}
    return true;
  }

  function spotifyURI(raw) {
    var url;
    try {
      url = new URL(raw, location.href);
    } catch (error) {
      return null;
    }
    if (url.protocol === 'spotify:') return url.href;
    var host = url.hostname.toLowerCase();
    if (host !== 'open.spotify.com' && !isAppLink(host)) return null;

    if (isAppLink(host)) {
      var keys = ['link', 'deep_link_value', 'url'];
      for (var k = 0; k < keys.length; k++) {
        var value = url.searchParams.get(keys[k]);
        if (!value) continue;
        var decoded = value;
        try {
          decoded = decodeURIComponent(value);
        } catch (error) {}
        var nested = spotifyURI(decoded);
        if (nested) return nested;
      }
    }

    var parts = url.pathname.split('/').filter(Boolean);
    if (parts.length && /^intl-[a-z]{2}(-[a-z]{2})?$/i.test(parts[0])) parts.shift();
    if (parts[0] === 'embed') parts.shift();
    if (parts.length >= 4 && parts[0] === 'user' && parts[2] === 'playlist' && ID.test(parts[3])) {
      return 'spotify:playlist:' + parts[3];
    }
    if (parts.length >= 2 && TYPES[parts[0]] === true && ID.test(parts[1])) {
      return 'spotify:' + parts[0] + ':' + parts[1];
    }
    return null;
  }

  function openInSpotify(raw) {
    var uri = spotifyURI(raw);
    if (!uri) return false;
    location.replace(uri);
    return true;
  }

  // A short app link may not carry the destination in its query. Look for an open.spotify.com URL
  // in the page's inline scripts and links as a fallback.
  function pageSpotifyURI() {
    var scripts = document.scripts || [];
    var pattern = /https:\/\/open\.spotify\.com\/[^\s"'<>\\]+/i;
    for (var i = 0; i < scripts.length; i++) {
      var match = pattern.exec(scripts[i].textContent || '');
      if (!match) continue;
      var uri = spotifyURI(match[0]);
      if (uri) return uri;
    }
    var links = document.querySelectorAll ? document.querySelectorAll('a[href]') : [];
    for (var j = 0; j < links.length; j++) {
      var linked = spotifyURI(links[j].href);
      if (linked) return linked;
    }
    return null;
  }

  if (!isFreshNavigation()) return;

  var host = location.hostname.toLowerCase();
  if (isAppLink(host)) {
    // App links may show an App Store banner before redirecting. Wait for the document's inline
    // scripts to load: an App Store prompt is sent to the app's home instead, and anything else is
    // routed from the link's own query.
    window.addEventListener('load', function (event) {
      var inline = '';
      var scripts = document.scripts || [];
      for (var i = 0; i < scripts.length; i++) {
        if (!scripts[i].src) inline += (scripts[i].textContent || '') + '\n';
      }
      if (/apps\.apple\.com|itms-apps/i.test(inline)) {
        event.stopImmediatePropagation();
        location.replace('spotify:home');
        return;
      }
      if (openInSpotify(location.href)) return;
      var found = pageSpotifyURI();
      if (found) location.replace(found);
    }, true);
    return;
  }

  openInSpotify(location.href);
})();
