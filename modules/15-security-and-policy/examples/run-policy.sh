#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# run-policy.sh — Module 15.
#
# Policy as code on a saved plan, the same three steps a CI job runs:
#   1. tofu plan -out=tfplan        (extra plan arguments after --)
#   2. tofu show -json tfplan       (the machine-readable plan)
#   3. conftest test plan.json      (Rego policies from ./policy)
#
# The plan JSON contains every planned value, sensitive ones included, in
# plaintext. It is written to a temporary directory and deleted on exit;
# in CI keep it out of artefacts or treat it like a secret.

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: run-policy.sh [-C DIR] [-p POLICY_DIR] [-h|--help] [-- PLAN_ARGS...]

  -C DIR         Root module to plan (default: ./guarded next to this script).
  -p POLICY_DIR  Rego policies (default: ./policy next to this script).
  -h, --help     Show this help.
  -- PLAN_ARGS   Passed to `tofu plan`, e.g. -- -var file_permission=0666

Exit codes: 0 all policies pass, 1 policy violation or error.
USAGE
}

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dir="$here/guarded"
policy="$here/policy"
plan_args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -C) [[ $# -ge 2 ]] || { echo "error: -C needs a directory" >&2; exit 1; }; dir="$2"; shift 2 ;;
    -p) [[ $# -ge 2 ]] || { echo "error: -p needs a directory" >&2; exit 1; }; policy="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    --) shift; plan_args=("$@"); break ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 1 ;;
  esac
done

for bin in tofu conftest; do
  command -v "$bin" >/dev/null || { echo "error: $bin not found" >&2; exit 1; }
done
policy="$(cd "$policy" && pwd)"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export TF_IN_AUTOMATION=1 TF_INPUT=0

cd "$dir"
echo "==> tofu init"
tofu init -input=false -no-color >/dev/null
echo "==> tofu plan -out (${plan_args[*]:-no extra arguments})"
tofu plan -input=false -no-color -out="$tmp/tfplan" ${plan_args[@]+"${plan_args[@]}"} >"$tmp/plan.log" \
  || { cat "$tmp/plan.log" >&2; exit 1; }
grep -E '^(Plan:|No changes)' "$tmp/plan.log" || true
echo "==> tofu show -json"
tofu show -json "$tmp/tfplan" >"$tmp/plan.json"
echo "==> conftest test"
conftest test --no-color --policy "$policy" "$tmp/plan.json"
