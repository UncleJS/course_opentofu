#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Module 15, Exercise 1 solution: encrypt an existing local state using only
# TF_ENCRYPTION, then enforce it. Runs in a scratch copy of this directory.

set -euo pipefail

usage() { echo "Usage: migrate.sh [-h|--help]   (needs tofu >= 1.13 and jq)"; }
case "${1:-}" in -h|--help) usage; exit 0 ;; "") ;; *) usage >&2; exit 2 ;; esac
for bin in tofu jq; do command -v "$bin" >/dev/null || { echo "error: $bin not found" >&2; exit 1; }; done

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
cp "$here"/versions.tf "$here"/main.tf "$work"/
cd "$work"
export TF_IN_AUTOMATION=1 TF_INPUT=0

# In CI this comes from the secret store. Fake demo value, >= 16 characters.
PASSPHRASE="course-demo-ex1-passphrase-NOT-A-SECRET"

encryption_config() {  # $1 = "migrate" or "enforce"
  cat <<HCL
key_provider "pbkdf2" "main" {
  passphrase = "$PASSPHRASE"
}
method "aes_gcm" "main" {
  keys = key_provider.pbkdf2.main
}
HCL
  if [[ "$1" == migrate ]]; then
    cat <<'HCL'
method "unencrypted" "migrate" {}
state {
  method = method.aes_gcm.main
  fallback {
    method = method.unencrypted.migrate
  }
}
HCL
  else
    cat <<'HCL'
state {
  method   = method.aes_gcm.main
  enforced = true
}
plan {
  method   = method.aes_gcm.main
  enforced = true
}
HCL
  fi
}

echo "1. plaintext apply"
tofu init -input=false -no-color >/dev/null
tofu apply -auto-approve -input=false -no-color >/dev/null
if ! jq -e '.resources' terraform.tfstate >/dev/null; then
  echo "   FAIL: state is NOT plaintext JSON after the first apply" >&2; exit 1
fi
echo "   state is plaintext JSON"

echo "2. migrate with TF_ENCRYPTION (fallback = unencrypted)"
TF_ENCRYPTION="$(encryption_config migrate)" tofu apply -auto-approve -input=false -no-color >/dev/null
if ! jq -e 'has("encrypted_data") and (has("resources") | not)' terraform.tfstate >/dev/null; then
  echo "   FAIL: state is NOT encrypted after the migration apply" >&2; exit 1
fi
echo "   state is encrypted"

echo "3. enforce: no fallback, state and plan enforced"
export TF_ENCRYPTION
TF_ENCRYPTION="$(encryption_config enforce)"
# -detailed-exitcode: 0 = no changes, 1 = error, 2 = changes. Only 0 is a pass.
rc=0
tofu plan -input=false -no-color -detailed-exitcode >/dev/null || rc=$?
if [[ $rc -ne 0 ]]; then
  echo "   FAIL: enforced plan did NOT report \"no changes\" (exit code $rc)" >&2; exit 1
fi
echo "   plan: no changes"

echo "4. verify"
if grep -q "$(tofu state pull | jq -r '.resources[] | select(.type=="random_password") | .instances[0].attributes.result')" terraform.tfstate; then
  echo "   FAIL: the api key is readable in terraform.tfstate" >&2; exit 1
fi
echo "   the api key does not appear in terraform.tfstate"
if env -u TF_ENCRYPTION tofu plan -input=false -no-color >/dev/null 2>&1; then
  echo "   FAIL: plan worked without the key" >&2; exit 1
fi
echo "   without TF_ENCRYPTION the state cannot be read"
