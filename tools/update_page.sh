#!/bin/sh
# The class page is made in the R package (tools/browser/build_host.js there). Copy it here after a change.
here=$(cd "$(dirname "$0")/.." && pwd)
cp "${KNOTLY_R:-$here/../nwdraw}/inst/www/host.html" "$here/nwknotly_page.html"
