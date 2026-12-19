#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# drift-check.sh — Module 10, Exercise 3 solution.
#
# Detects drift between the OpenTofu state and the real infrastructure and
# prints a short report. Designed for a scheduled CI job.
#
# Exit codes (mirror `tofu plan -detailed-exitcode`):
#   0  no drift
#   1  error (init/plan failed, missing tool, bad arguments)
#   2  drift detected (report printed)

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: drift-check.sh [-C DIR] [--full] [-h|--help]

  -C DIR   Root module directory to check (default: current directory).
  --full   Run a full plan instead of a refresh-only plan. A full plan also
           exits 2 when the configuration has changes that were never applied;
           a refresh-only plan reports only differences between state and
           reality.
  -h       Show this help.

Requires: tofu (and jq for the per-resource summary; without jq only the
plain plan text is shown). Runs `tofu init` first, so the backend must be
reachable and credentials must already be in the environment.
USAGE
}

dir="."
mode="refresh-only"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -C) [[ $# -ge 2 ]] || { echo "error: -C needs a directory" >&2; exit 1; }
        dir="$2"; shift 2 ;;
    --full) mode="full"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "error: unknown argument: $1" >&2; usage >&2; exit 1 ;;
  esac
done

command -v tofu >/dev/null 2>&1 || { echo "error: tofu not found in PATH" >&2; exit 1; }
cd "$dir"

export TF_IN_AUTOMATION=1   # shorter, automation-friendly wording in output
export TF_INPUT=0           # never wait for interactive input

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
planfile="$workdir/drift.tfplan"

tofu init -input=false -no-color >"$workdir/init.log" 2>&1 || {
  echo "error: tofu init failed:" >&2
  cat "$workdir/init.log" >&2
  exit 1
}

plan_args=(-input=false -no-color -lock-timeout=60s -detailed-exitcode -out="$planfile")
[[ "$mode" == "refresh-only" ]] && plan_args+=(-refresh-only)

# -detailed-exitcode returns 2 on changes; under `set -e` a bare call would
# abort the script, so capture the code explicitly.
rc=0
tofu plan "${plan_args[@]}" >"$workdir/plan.log" 2>&1 || rc=$?

case "$rc" in
  0)
    echo "OK: no drift detected (${mode} plan) in $(pwd)"
    exit 0
    ;;
  2)
    ;;
  *)
    echo "error: tofu plan failed (exit ${rc}):" >&2
    cat "$workdir/plan.log" >&2
    exit 1
    ;;
esac

echo "=================================================================="
echo " DRIFT DETECTED (${mode} plan) in $(pwd)"
echo " $(date -u '+%Y-%m-%d %H:%M:%S') UTC"
echo "=================================================================="

if command -v jq >/dev/null 2>&1; then
  echo
  echo "Changed outside OpenTofu (state vs. reality):"
  tofu show -json "$planfile" | jq -r '
    [.resource_drift[]? | "  \(.change.actions | join(","))\t\(.address)"]
    | if length == 0 then "  (none)" else .[] end'
  if [[ "$mode" == "full" ]]; then
    echo
    echo "Planned actions (to make reality match the configuration):"
    tofu show -json "$planfile" | jq -r '
      [.resource_changes[]? | select(.change.actions != ["no-op"])
       | "  \(.change.actions | join(","))\t\(.address)"]
      | if length == 0 then "  (none)" else .[] end'
  fi
fi

echo
echo "------------------------------ plan ------------------------------"
cat "$workdir/plan.log"
echo "------------------------------------------------------------------"
echo "Remediate: 'tofu apply' to revert the drift, or"
echo "           'tofu apply -refresh-only' to accept it into state."
exit 2
