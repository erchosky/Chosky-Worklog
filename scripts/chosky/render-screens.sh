#!/bin/bash
# Dibuja las pantallas con datos inventados: scripts/chosky/render-screens.sh [carpeta]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DESTINATION="${1:-$ROOT/docs/capturas}"
mkdir -p "$DESTINATION"
DESTINATION="$(cd "$DESTINATION" && pwd)"
OUTPUT="$(mktemp -d "${TMPDIR:-/tmp}/chosky-render.XXXXXX")"
trap 'rm -rf "$OUTPUT"' EXIT

ditto --noextattr "$ROOT/ChoskyWorklog/Sources/ChoskyWorklog" "$OUTPUT/Sources"
ditto --noextattr "$ROOT/ChoskyWorklog/Sources/CSQLite" "$OUTPUT/CSQLite"
rm "$OUTPUT/Sources/ChoskyWorklogApp.swift"
cp "$ROOT/ChoskyWorklog/Tests/ShowcaseRenderer.swift" "$OUTPUT/Sources/"

swiftc -parse-as-library -module-cache-path "$OUTPUT/ModuleCache" \
  -I "$OUTPUT/CSQLite" -lsqlite3 "$OUTPUT"/Sources/*.swift "$OUTPUT"/Sources/Views/*.swift -o "$OUTPUT/render"

mkdir "$OUTPUT/home"
CFFIXED_USER_HOME="$OUTPUT/home" "$OUTPUT/render" "$DESTINATION"
