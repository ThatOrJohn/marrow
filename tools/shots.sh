#!/bin/bash
# Saves pictures of the app and the tutorials: tools/shots.sh DIR
# Drawing is mostly waiting, so four sets are drawn at once. The program is built once first, because
# two Blood builds at the same time cancel each other.
set -euo pipefail
out=${1:?usage: tools/shots.sh DIR}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")/.."

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
blood build app.shot.main -o "$work/shot"

running=()
for part in app lesson-1 lesson-2 lesson-3; do
  "$work/shot" "$out" "$part" &
  running+=($!)
done
failed=0
for id in "${running[@]}"; do wait "$id" || failed=1; done
exit $failed
