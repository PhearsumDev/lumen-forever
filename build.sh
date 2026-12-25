#!/usr/bin/env bash
# bash tools/build.sh 1.20.5  ->  Lumen-1.20.5.zip and notes.md (that version's changelog)
set -euo pipefail
cd "$(dirname "$0")/.."
v="$1"
grep -q "^## Version: $v\r\?$" Lumen/Lumen.toc || { echo "Lumen.toc isn't at version $v"; exit 1; }
grep -qF "ns.VERSION = \"$v\"" Lumen/Core.lua || { echo "Core.lua isn't at version $v"; exit 1; }
awk -v h="## $v" '$0 == h { on = 1; next } /^## / { on = 0 } on' CHANGELOG.md > notes.md
[ -s notes.md ] || { echo "CHANGELOG.md has nothing for $v"; exit 1; }
rm -f "Lumen-$v.zip"
zip -qr "Lumen-$v.zip" Lumen
echo "Lumen-$v.zip"
