#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Reproduce "Error: Saved plan is stale" with the local backend.
# Usage: ./demo.sh          (run inside this directory; needs tofu on PATH)
set -euo pipefail

cd "$(dirname "$0")"

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  sed -n '2,4p' "$0"
  exit 0
fi

tofu init -input=false >/dev/null

echo "==> 1. Save a plan (pet_count=1)"
tofu plan -input=false -out=old.tfplan >/dev/null

echo "==> 2. Someone else applies first (pet_count=2) — the state serial moves on"
tofu apply -input=false -auto-approve -var pet_count=2 >/dev/null

echo "==> 3. Apply the old saved plan"
rc=0
tofu apply -input=false old.tfplan || rc=$?
echo "tofu apply exited with ${rc}"

echo "==> 4. Recover: plan again from the current state, then apply that plan"
tofu plan -input=false -out=new.tfplan >/dev/null
tofu apply -input=false new.tfplan >/dev/null
echo "Applied the fresh plan."

echo "==> Clean up"
tofu destroy -input=false -auto-approve >/dev/null
rm -f old.tfplan new.tfplan
