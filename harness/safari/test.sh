#!/bin/sh
# Runs the Safari content script routing tests. Needs Node.js.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
if ! command -v node >/dev/null 2>&1; then
    echo "node is required for the Safari content tests" >&2
    exit 1
fi
exec node "$HERE/content_test.js" "$REPO/extension/OpenSpotify/Resources/content.js"
