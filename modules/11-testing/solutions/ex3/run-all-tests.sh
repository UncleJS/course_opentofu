#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Module 11, Exercise 3 solution: run `tofu test` in every course directory
# that has tests, print a summary table and exit non-zero if any failed.
#
# A directory is tested when it holds OpenTofu configuration (*.tf or *.tofu)
# AND tests (a tests/ directory, or *.tftest.hcl / *.tofutest.hcl files).
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: run-all-tests.sh [-v] [-f] [MODULES_DIR]

Find every examples/ and solutions/*/ directory under MODULES_DIR that has
OpenTofu configuration and tests, run `tofu init` + `tofu test` in it, and
print a summary table.

Arguments:
  MODULES_DIR   Course modules directory (default: the modules/ folder this
                script lives in, i.e. ../../..)

Options:
  -v            Verbose: print the full init/test output of every directory
  -f            Fail fast: stop at the first failing directory
  -h, --help    Show this help

Exit status: 0 if every directory passed, 1 if any failed, 2 on usage error.
EOF
}

verbose=false
fail_fast=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h | --help) usage; exit 0 ;;
    -v) verbose=true; shift ;;
    -f) fail_fast=true; shift ;;
    --) shift; break ;;
    -*) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) break ;;
  esac
done

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
modules_dir="${1:-${script_dir}/../../..}"

if [[ ! -d "$modules_dir" ]]; then
  echo "Not a directory: $modules_dir" >&2
  exit 2
fi
modules_dir="$(cd "$modules_dir" && pwd)"

if ! command -v tofu >/dev/null 2>&1; then
  echo "tofu not found in PATH" >&2
  exit 2
fi

log_dir="$(mktemp -d)"
trap 'rm -rf "$log_dir"' EXIT

has_files() { # has_files DIR GLOB...: true if DIR contains a file matching any GLOB
  local dir="$1" pattern
  shift
  for pattern in "$@"; do
    compgen -G "${dir}/${pattern}" >/dev/null && return 0
  done
  return 1
}

is_test_dir() {
  local dir="$1"
  has_files "$dir" '*.tf' '*.tofu' || return 1
  [[ -d "${dir}/tests" ]] && return 0
  has_files "$dir" '*.tftest.hcl' '*.tofutest.hcl'
}

candidates=()
for dir in "$modules_dir"/*/examples "$modules_dir"/*/solutions/*/; do
  dir="${dir%/}"
  [[ -d "$dir" ]] && is_test_dir "$dir" && candidates+=("$dir")
done

if [[ ${#candidates[@]} -eq 0 ]]; then
  echo "No directories with tests found under $modules_dir" >&2
  exit 1
fi

names=()
results=()
counts=()
failed=0

for dir in "${candidates[@]}"; do
  name="${dir#"$modules_dir"/}"
  log="${log_dir}/$(printf '%s' "$name" | tr '/' '_').log"
  printf '==> %s\n' "$name"

  status=PASS
  if ! (cd "$dir" && tofu init -input=false -no-color) >"$log" 2>&1; then
    status=INIT-FAIL
  elif ! (cd "$dir" && tofu test -no-color) >>"$log" 2>&1; then
    status=FAIL
  fi

  # Last summary line of tofu test, e.g. "Success! 12 passed, 0 failed."
  summary="$(grep -E '^(Success|Failure)!' "$log" | tail -n 1 || true)"

  if [[ "$verbose" == true ]]; then
    cat "$log"
  elif [[ "$status" != PASS ]]; then
    tail -n 30 "$log"
  fi

  names+=("$name")
  results+=("$status")
  counts+=("${summary:-n/a}")

  if [[ "$status" != PASS ]]; then
    failed=$((failed + 1))
    [[ "$fail_fast" == true ]] && break
  fi
done

printf '\n%-45s %-10s %s\n' "DIRECTORY" "RESULT" "TOFU TEST SUMMARY"
printf '%-45s %-10s %s\n' "---------" "------" "-----------------"
for i in "${!names[@]}"; do
  printf '%-45s %-10s %s\n' "${names[$i]}" "${results[$i]}" "${counts[$i]}"
done
printf '\n%d of %d directories passed.\n' "$(( ${#names[@]} - failed ))" "${#names[@]}"

[[ $failed -eq 0 ]]
