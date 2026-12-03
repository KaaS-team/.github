#!/bin/sh
# Copies the staged workflows in ci/ into .github/workflows and deletes the ones ci/remove.txt lists.
# Run by a person with workflow scope; cloud sessions cannot push .github/workflows.
set -eu
cd "$(dirname "$0")/.."
for f in ci/*.yml; do
  [ -e "$f" ] || continue
  cp "$f" ".github/workflows/$(basename "$f")"
  echo "copied $f"
done
if [ -f ci/remove.txt ]; then
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    git rm -q --ignore-unmatch ".github/workflows/$name"
    echo "removed .github/workflows/$name"
  done < ci/remove.txt
fi
