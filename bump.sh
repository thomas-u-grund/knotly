#!/bin/sh
# ./bump.sh 0.2.0 : one version number for the R package, nwknotly and the web version; then rebuild the pages
set -e
cd "$(dirname "$0")"
v="$1"; [ -n "$v" ] || { echo "usage: ./bump.sh X.Y.Z"; exit 1; }
d=$(date +%d%b%Y | tr 'A-Z' 'a-z')
echo "$v" > VERSION
sed -i '' "s/^Version: .*/Version: $v/" r/DESCRIPTION
sed -i '' "s/^d Version: .*/d Version: $v/; s/^d Distribution-Date: .*/d Distribution-Date: $d/" stata/nwknotly.pkg
printf '%s\n%s\n' "$v" "$d" > stata/VERSION
sed -i '' "1s/version [0-9.]*  [0-9a-z]*/version $v  $d/" stata/nwknotly.ado
sed -i '' "2s/version [0-9.]*  [0-9a-z]*/version $v  $d/" stata/nwknotly.sthlp
sed -i '' "s/Classroom network collection v[0-9.]*/Classroom network collection v$v/" stata/stata.toc
echo "Now add the entries to r/NEWS.md and stata/CHANGELOG.md, then ./build.sh"
