#!/usr/bin/env bash
# Workflow check. Usage: scripts/check-workflows.sh [root]   (root defaults to the repo root)
# The effective set is every staged ci/*.yml, plus every live .github/workflows/*.yml that has no
# staged replacement and is not listed in ci/remove.txt. It fails when:
#   1. go-check.yml or node-check.yml is missing from the effective set,
#   2. a workflow mentions the old JavaScript runtime the org moved off,
#   3. a workflow is not reusable (no workflow_call trigger), or
#   4. a `uses:` action is not pinned to a major tag (@vN) or a full commit sha.
set -u
root=${1:-$(cd "$(dirname "$0")/.." && pwd)}
cd "$root" || exit 2
bad=0
fail() { echo "FAIL: $*"; bad=1; }
old="b""un" # split so this file does not match the pattern it checks for

removed() { [ -f ci/remove.txt ] && grep -qxF "$1" ci/remove.txt; }

files=()
for f in ci/*.yml; do [ -e "$f" ] && files+=("$f"); done
for f in .github/workflows/*.yml; do
  [ -e "$f" ] || continue
  name=$(basename "$f")
  [ -e "ci/$name" ] && continue
  removed "$name" && continue
  files+=("$f")
done

for want in go-check.yml node-check.yml; do
  found=0
  for f in "${files[@]}"; do [ "$(basename "$f")" = "$want" ] && found=1; done
  [ $found -eq 1 ] || fail "no $want workflow"
done

for f in "${files[@]}"; do
  if grep -Eiqw "$old" "$f"; then fail "$f mentions $old"; fi
  grep -q '^  workflow_call:' "$f" || fail "$f is not a reusable workflow (no workflow_call)"
  while IFS= read -r ref; do
    case $ref in
      *@v[0-9]|*@v[0-9][0-9]) ;;
      *) [[ $ref =~ @[0-9a-f]{40}$ ]] || fail "$f uses $ref, pin it to @vN or a commit sha" ;;
    esac
  done < <(sed -n 's/^ *\(- \)\{0,1\}uses: *\([^ #]*\).*/\2/p' "$f")
done

[ $bad -eq 0 ] && echo "workflows check: ok (${#files[@]} workflows)"
exit $bad
