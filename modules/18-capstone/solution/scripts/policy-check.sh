#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# policy-check.sh — Module 18 capstone.
#
# Plans one environment and runs the Rego policies in ../policy against the
# plan JSON, the same steps the CI job runs:
#   1. tofu init -reconfigure -var-file=env/<env>.tfvars
#   2. tofu plan -out=<tmp>/tfplan  (encrypted, like the state)
#   3. tofu show -json -var-file=env/<env>.tfvars <tmp>/tfplan > <tmp>/plan.json
#   4. conftest test --policy policy <tmp>/plan.json
#
# plan.json holds every planned value in clear text, so it lives in a
# temporary directory that is deleted on exit.

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: policy-check.sh [-h|--help] <dev|staging|prod> [-- PLAN_ARGS...]

  <env>         Environment to plan; reads env/<env>.tfvars.
  -- PLAN_ARGS  Extra arguments for `tofu plan`, e.g. -- -var 'labels={owner="me"}'
  -h, --help    Show this help.

Needs tofu and conftest on PATH, and the state passphrase in
TF_VAR_state_passphrase (or the whole encryption config in TF_ENCRYPTION).

Exit codes: 0 all policies pass, 1 policy violation or error.
USAGE
}

env_name=""
plan_args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --) shift; plan_args=("$@"); break ;;
    -*) echo "unknown option: $1" >&2; usage >&2; exit 1 ;;
    *)
      [[ -z "$env_name" ]] || { echo "only one environment, got '$env_name' and '$1'" >&2; exit 1; }
      env_name="$1"; shift ;;
  esac
done

case "$env_name" in
  dev|staging|prod) ;;
  "") echo "error: no environment given" >&2; usage >&2; exit 1 ;;
  *) echo "error: unknown environment '$env_name'" >&2; exit 1 ;;
esac

for bin in tofu conftest; do
  command -v "$bin" >/dev/null || { echo "error: $bin not found on PATH" >&2; exit 1; }
done
if [[ -z "${TF_VAR_state_passphrase:-}" && -z "${TF_ENCRYPTION:-}" ]]; then
  echo "error: set TF_VAR_state_passphrase (or TF_ENCRYPTION) first" >&2
  exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
var_file="env/${env_name}.tfvars"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export TF_IN_AUTOMATION=1 TF_INPUT=0

echo "==> tofu init ($env_name)"
tofu init -input=false -no-color -reconfigure -var-file="$var_file" >"$tmp/init.log" \
  || { cat "$tmp/init.log" >&2; exit 1; }

echo "==> tofu plan -out (${plan_args[*]:-no extra arguments})"
tofu plan -input=false -no-color -var-file="$var_file" -out="$tmp/tfplan" ${plan_args[@]+"${plan_args[@]}"} >"$tmp/plan.log" \
  || { cat "$tmp/plan.log" >&2; exit 1; }
grep -E '^(Plan:|No changes)' "$tmp/plan.log" || true

echo "==> tofu show -json"
# show needs the same variables: they select the state and the encryption key.
tofu show -json -var-file="$var_file" "$tmp/tfplan" >"$tmp/plan.json"

echo "==> conftest test"
conftest test --no-color --policy "$root/policy" "$tmp/plan.json"
