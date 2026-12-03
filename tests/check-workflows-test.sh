#!/usr/bin/env bash
# Proves scripts/check-workflows.sh passes on good workflows and fails on each kind of breakage.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fails=0
expect() { # name expected-exit dir
  out=$("$here/scripts/check-workflows.sh" "$3" 2>&1); rc=$?
  if [ "$rc" -eq "$2" ]; then echo "ok   $1"; else echo "FAIL $1 (exit $rc, want $2)"; echo "$out"; fails=1; fi
}
wf() { # name setup-line
  printf 'name: %s\non:\n  workflow_call:\njobs:\n  check:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n      - %s\n      - run: make check\n' "$1" "$2"
}
old="b""un"
mk() { rm -rf "$tmp/w"; mkdir -p "$tmp/w/ci" "$tmp/w/.github/workflows"
  wf go-check 'uses: actions/setup-go@v5' > "$tmp/w/ci/go-check.yml"
  wf node-check 'uses: actions/setup-node@v4' > "$tmp/w/ci/node-check.yml"; }

mk
expect "good staged workflows pass" 0 "$tmp/w"
mk; rm "$tmp/w/ci/node-check.yml"
expect "missing node-check fails" 1 "$tmp/w"
mk; wf x "uses: oven-sh/setup-$old@v2" > "$tmp/w/.github/workflows/x.yml"
expect "a live workflow on the old runtime fails" 1 "$tmp/w"
mk; wf x "uses: oven-sh/setup-$old@v2" > "$tmp/w/.github/workflows/x.yml"; printf 'x.yml\n' > "$tmp/w/ci/remove.txt"
expect "a live workflow listed in remove.txt is skipped" 0 "$tmp/w"
mk; wf go-check "run: $old install" > "$tmp/w/.github/workflows/go-check.yml"
expect "a live workflow with a staged replacement is skipped" 0 "$tmp/w"
mk; printf 'on:\n  push:\njobs: {}\n' > "$tmp/w/ci/y.yml"
expect "a workflow without workflow_call fails" 1 "$tmp/w"
mk; wf y 'uses: actions/setup-go@main' > "$tmp/w/ci/y.yml"
expect "an action on a branch fails" 1 "$tmp/w"
mk; wf y 'uses: actions/setup-go@0123456789abcdef0123456789abcdef01234567' > "$tmp/w/ci/y.yml"
expect "an action on a commit sha passes" 0 "$tmp/w"
expect "this repo passes" 0 "$here"
exit $fails
