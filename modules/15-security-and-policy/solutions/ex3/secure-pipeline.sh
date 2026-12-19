#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# secure-pipeline.sh — Module 15, Exercise 3 solution.
#
# A local model of a hardened CI pipeline:
#   1. mirror     providers fetched once into a mirror directory
#   2. init       offline, from the mirror only, verified against the lock file
#   3. plan       saved plan, encrypted (TF_ENCRYPTION, enforced)
#   4. policy     tofu show -json | conftest test (fails the run on deny)
#   5. apply      exactly the reviewed, encrypted plan
#   6. verify     state encrypted, no secret in plaintext anywhere on disk
#
# The passphrase comes from PIPELINE_PASSPHRASE (a CI secret in real life).

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: PIPELINE_PASSPHRASE=... secure-pipeline.sh [-C DIR] [-p POLICY_DIR] [-h|--help] [-- PLAN_ARGS...]

  -C DIR         Root module (default: ../../examples/guarded). It is copied to
                 a scratch directory; the original is not changed.
  -p POLICY_DIR  Rego policies (default: ../../examples/policy).
  -h, --help     Show this help.
  -- PLAN_ARGS   Extra arguments for `tofu plan`.

PIPELINE_PASSPHRASE must be at least 16 characters.
Exit codes: 0 applied, 1 error, 3 policy violation (nothing applied).
USAGE
}

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
src="$here/../../examples/guarded"
policy="$here/../../examples/policy"
plan_args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    -C) [[ $# -ge 2 ]] || { echo "error: -C needs a directory" >&2; exit 1; }; src="$2"; shift 2 ;;
    -p) [[ $# -ge 2 ]] || { echo "error: -p needs a directory" >&2; exit 1; }; policy="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    --) shift; plan_args=("$@"); break ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 1 ;;
  esac
done

for bin in tofu conftest jq; do
  command -v "$bin" >/dev/null || { echo "error: $bin not found" >&2; exit 1; }
done
pass="${PIPELINE_PASSPHRASE:-}"
[[ ${#pass} -ge 16 ]] || { echo "error: set PIPELINE_PASSPHRASE (>= 16 characters)" >&2; exit 1; }
src="$(cd "$src" && pwd)"
policy="$(cd "$policy" && pwd)"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
unset TF_PLUGIN_CACHE_DIR TF_CLI_CONFIG_FILE
export TF_IN_AUTOMATION=1 TF_INPUT=0
mkdir -p "$work/mirror" "$work/run"
(cd "$src" && tar --exclude=.terraform --exclude='*.tfstate*' --exclude=out -cf - .) | tar -xf - -C "$work/run"

step() { printf '\n== %s ==\n' "$*"; }

step "1. mirror providers"
# providers mirror needs the module tree; `tofu get` installs modules only.
(cd "$work/run" && tofu get -no-color >/dev/null)
(cd "$work/run" && tofu providers mirror -no-color -platform=linux_amd64 -platform=linux_arm64 "$work/mirror" | grep -E '^- Mirroring|authenticated')
# The lock file a team would commit. From the registry it holds the checksums
# of every platform the registry lists; no -platform flags needed (1.12+).
(cd "$work/run" && tofu providers lock -no-color >/dev/null)

step "2. offline init from the mirror"
cat >"$work/pipeline.tfrc" <<EOF
provider_installation {
  filesystem_mirror {
    path    = "$work/mirror"
    include = ["registry.opentofu.org/*/*"]
  }
}
EOF
export TF_CLI_CONFIG_FILE="$work/pipeline.tfrc"
cd "$work/run"
tofu init -input=false -no-color | grep -E '^- Installed'

step "3. encrypted plan"
TF_ENCRYPTION="$(cat <<EOF
key_provider "pbkdf2" "ci" {
  passphrase = "$pass"
}
method "aes_gcm" "ci" {
  keys = key_provider.pbkdf2.ci
}
state {
  method   = method.aes_gcm.ci
  enforced = true
}
plan {
  method   = method.aes_gcm.ci
  enforced = true
}
EOF
)"
export TF_ENCRYPTION
tofu plan -input=false -no-color -out=tfplan ${plan_args[@]+"${plan_args[@]}"} | grep -E '^(Plan:|No changes)'
if ! jq -e 'has("encrypted_data")' tfplan >/dev/null; then
  echo "FAIL: saved plan is NOT encrypted" >&2; exit 1
fi
echo "saved plan is encrypted"

step "4. policy check"
# The JSON plan is plaintext: it lives only in the scratch directory.
tofu show -json tfplan >plan.json
if ! conftest test --no-color --policy "$policy" plan.json; then
  echo "policy violation: nothing applied" >&2
  exit 3
fi

step "5. apply the reviewed plan"
tofu apply -input=false -no-color tfplan | grep -E '^Apply complete'

step "6. verify"
if ! jq -e 'has("encrypted_data") and (has("resources") | not)' terraform.tfstate >/dev/null; then
  echo "FAIL: state is NOT encrypted" >&2; exit 1
fi
echo "state is encrypted"
rm -f plan.json
labels_owner="$(tofu state pull | jq -r '.resources[] | select(.type=="terraform_data") | .instances[0].attributes.input.value.labels.owner')"
for f in terraform.tfstate terraform.tfstate.backup tfplan; do
  [[ -f "$f" ]] || continue
  if grep -qF -- "$labels_owner" "$f"; then echo "FAIL: $f contains state content in plaintext" >&2; exit 1; fi
done
echo "state, backup and saved plan contain no plaintext state content (checked for \"$labels_owner\")"
