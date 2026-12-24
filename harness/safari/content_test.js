// Tests the Safari extension's content script routing with a minimal browser stub.
// Usage: node harness/safari/content_test.js extension/OpenSpotify/Resources/content.js
const fs = require('fs');
const vm = require('vm');

const source = fs.readFileSync(process.argv[2], 'utf8');
const id = '0123456789abcdefABCDEF';

function run(href, opts = {}) {
  let replaced = null;
  let loadListener = null;
  const loc = { href, hostname: new URL(href).hostname, replace(u) { replaced = u; } };
  const win = { addEventListener(type, fn) { if (type === 'load') loadListener = fn; } };
  win.top = win;
  win.self = win;
  const ctx = {
    window: win,
    location: loc,
    URL,
    decodeURIComponent,
    performance: { getEntriesByType: () => [{ type: opts.navType || 'navigate' }] },
    document: {
      scripts: opts.scripts || [],
      querySelectorAll: () => (opts.links || []).map(href => ({ href })),
    },
  };
  vm.runInNewContext(source, ctx);
  if (opts.fireLoad) {
    loadListener({
      stopImmediatePropagation() { opts.stopped = true; },
    });
  }
  return replaced;
}

let failures = 0;
function check(name, actual, expected) {
  if (actual !== expected) {
    failures++;
    console.log('FAIL', name, actual, '!=', expected);
  } else {
    console.log('ok', name);
  }
}

check('track', run(`https://open.spotify.com/track/${id}?si=x`), `spotify:track:${id}`);
check('intl album', run(`https://open.spotify.com/intl-de/album/${id}`), `spotify:album:${id}`);
check('embed playlist', run(`https://open.spotify.com/embed/playlist/${id}`), `spotify:playlist:${id}`);
check('legacy user playlist', run(`https://open.spotify.com/user/someone/playlist/${id}`), `spotify:playlist:${id}`);
check('bad id ignored', run('https://open.spotify.com/track/short'), null);
check('other path ignored', run('https://open.spotify.com/search/hello'), null);
check('reload ignored', run(`https://open.spotify.com/track/${id}`, { navType: 'reload' }), null);
check(
  'app link query',
  run(`https://spotify.app.link/?link=${encodeURIComponent(`https://open.spotify.com/track/${id}`)}`, { fireLoad: true }),
  `spotify:track:${id}`
);
check(
  'app link inline URL',
  run('https://spotify.app.link/abc', {
    fireLoad: true,
    scripts: [{ textContent: `window.location = "https://open.spotify.com/album/${id}?si=x";` }],
  }),
  `spotify:album:${id}`
);
check(
  'app link anchor',
  run('https://spotify.app.link/abc', { fireLoad: true, links: [`https://open.spotify.com/artist/${id}`] }),
  `spotify:artist:${id}`
);
let stopped = false;
const bannerOpts = {
  fireLoad: true,
  scripts: [{ textContent: 'https://apps.apple.com/app/spotify' }],
  set stopped(v) { stopped = v; },
};
check('app store banner', run('https://spotify.app.link/abc', bannerOpts), 'spotify:home');
check('app store banner stops propagation', stopped, true);

console.log('Safari content tests:', failures, 'failures');
process.exit(failures ? 1 : 0);
