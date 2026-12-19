#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Exercise 3 solution: pre-flight checks before and after an OpenTofu upgrade.
#
# Usage: upgrade-check.sh <config-dir> [backup-dir]
#
# 1. records the OpenTofu version
# 2. backs up the current state with `tofu state pull`
# 3. runs `tofu init -upgrade` and shows how the lock file changed
# 4. runs `tofu plan -detailed-exitcode` and fails unless the plan is a no-op
#
# backup-dir defaults to <config-dir>/upgrade-backup; a relative backup-dir
# is resolved against the directory you run the script from.
set -euo pipefail

usage() {
  sed -n '5,15p' "$0" | sed 's/^# \{0,1\}//'
}

case "${1:-}" in
-h | --help)
  usage
  exit 0
  ;;
"")
  usage >&2
  exit 2
  ;;
esac

dir=$(cd "$1" && pwd)
if [[ $# -ge 2 ]]; then
  # Resolve against the caller's working directory, before the cd below.
  mkdir -p "$2"
  backup_dir=$(cd "$2" && pwd)
else
  backup_dir="$dir/upgrade-backup"
fi
stamp=$(date -u +%Y-%m-%d_%H%M%S)

cd "$dir"
mkdir -p "$backup_dir"

echo "== OpenTofu version"
tofu version

echo "== Backing up state"
state=$(tofu state pull 2>/dev/null || true)
if [[ -n $state ]]; then
  printf '%s\n' "$state" >"$backup_dir/state-$stamp.tfstate"
  echo "saved $backup_dir/state-$stamp.tfstate"
else
  echo "no state to back up (empty or not initialised)"
fi

echo "== Upgrading providers and modules"
lock=.terraform.lock.hcl
if [[ -f $lock ]]; then
  cp "$lock" "$backup_dir/lock-$stamp.hcl"
fi
tofu init -upgrade -input=false >/dev/null
if [[ -f "$backup_dir/lock-$stamp.hcl" ]]; then
  diff -u "$backup_dir/lock-$stamp.hcl" "$lock" || true
fi

echo "== Plan must be a no-op"
rc=0
tofu plan -detailed-exitcode -input=false -lock=false >/dev/null || rc=$?
case $rc in
0) echo "OK: no changes" ;;
2)
  echo "FAIL: the upgrade changes the plan; review 'tofu plan' before going on" >&2
  exit 1
  ;;
*)
  echo "FAIL: plan errored (exit $rc)" >&2
  exit 1
  ;;
esac
