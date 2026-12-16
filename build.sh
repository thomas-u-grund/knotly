#!/bin/sh
# After a change in r/inst/www, r/inst/relay or r/tools: rebuild the pages and copy them where they are used.
set -e
cd "$(dirname "$0")"
node r/tools/browser/build_host.js
mkdir -p docs/web
node r/tools/web/build_web.js
cp r/inst/www/host.html stata/nwknotly_page.html
cp r/inst/relay/relay.py docs/web/index.html docs/web/survey.html LICENSE selfhost/
rm -f docs/knotly-selfhost.zip
zip -qrX docs/knotly-selfhost.zip selfhost
