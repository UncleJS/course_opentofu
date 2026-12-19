#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# plan-gate.sh — Module 10, Exercise 2 solution.
#
# plan -> review -> apply gate, the same shape as a CI pipeline:
#   1. save a plan with -detailed-exitcode
#   2. show it (the "review" step)
#   3. apply exactly that saved plan, only after approval
#
# Approval: answer "yes" at the prompt, or set APPROVE=yes for an unattended
# run (the CI equivalent is a protected environment / manual job).

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: [APPROVE=yes] plan-gate.sh [-C DIR] [-h|--help]

  -C DIR   Root module directory (default: current directory).
  -h       Show this help.

Exit codes: 0 applied or nothing to do, 1 error, 3 not approved.
USAGE
}

dir="."
while [[ $# -gt 0 ]]; do
  case "$1" in
    -C) [[ $# -ge 2 ]] || { echo "error: -C needs a directory" >&2; exit 1; }
        dir="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "error: unknown argument: $1" >&2; usage >&2; exit 1 ;;
  esac
done

cd "$dir"
export TF_IN_AUTOMATION=1

tofu init -input=false >/dev/null

rc=0
tofu plan -input=false -detailed-exitcode -out=tfplan || rc=$?
echo "Plan exit code: ${rc}  (0 = no changes, 1 = error, 2 = changes)"

case "$rc" in
  0) echo "Nothing to apply."; rm -f tfplan; exit 0 ;;
  2) ;;
  *) echo "error: plan failed" >&2; exit 1 ;;
esac

echo
echo "=== Review (tofu show tfplan) ==="
tofu show -no-color tfplan

answer="${APPROVE:-}"
if [[ -z "$answer" ]]; then
  if [[ -t 0 ]]; then
    read -r -p "Apply these changes? (yes/no): " answer
  else
    echo "error: no terminal and APPROVE is not set; refusing to apply" >&2
    rm -f tfplan
    exit 3
  fi
fi

if [[ "$answer" != "yes" ]]; then
  echo "Not approved; the saved plan was discarded."
  rm -f tfplan
  exit 3
fi

# Applying a saved plan never prompts: approving it was the gate above.
tofu apply -input=false tfplan
rm -f tfplan
