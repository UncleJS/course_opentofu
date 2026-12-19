#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# airgap-demo.sh — Module 15.
#
#   1. (connected side)  tofu providers mirror  -> a directory of provider zips
#   2. (connected side)  tofu providers lock    -> lock file (the registry supplies
#                        hashes for every platform, no -platform flags needed)
#   3. (air-gapped side) tofu init with a CLI config that only allows the mirror
#   4. show that a provider missing from the mirror cannot sneak in
#
# Everything happens in a scratch directory; this directory is not changed.

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: airgap-demo.sh [-k|--keep] [-h|--help]

  -k, --keep  Keep the scratch directory and print its path.
  -h, --help  Show this help.

Step 1 needs network access to registry.opentofu.org; the rest runs offline.
USAGE
}

keep=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    -k|--keep) keep=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done
command -v tofu >/dev/null || { echo "error: tofu not found" >&2; exit 1; }

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
if [[ $keep -eq 0 ]]; then trap 'rm -rf "$work"' EXIT; fi
# A shared plugin cache would hide where providers come from.
unset TF_PLUGIN_CACHE_DIR TF_CLI_CONFIG_FILE
export TF_IN_AUTOMATION=1 TF_INPUT=0

mkdir -p "$work/connected" "$work/airgapped" "$work/mirror"
cp "$here"/versions.tf "$here"/main.tf "$work/connected/"
cp "$here"/versions.tf "$here"/main.tf "$work/airgapped/"

echo "=== 1. mirror the providers (connected machine) ==="
(cd "$work/connected" && tofu providers mirror -no-color \
  -platform=linux_amd64 -platform=linux_arm64 "$work/mirror")
echo "--- mirror layout ---"
(cd "$work/mirror" && find . -type f | sort)

echo
echo "=== 2. lock file from the registry (hashes for every platform) ==="
(cd "$work/connected" && tofu providers lock -no-color >/dev/null)
lock="$work/connected/.terraform.lock.hcl"
sed -n "/hashicorp\/random/,/^}/p" "$lock" | head -n 6
echo "    ..."
echo "random: $(sed -n "/hashicorp\/random/,/^}/p" "$lock" | grep -c "\"h1:") h1 hashes, $(sed -n "/hashicorp\/random/,/^}/p" "$lock" | grep -c "\"zh:") zh hashes"
cp "$work/connected/.terraform.lock.hcl" "$work/airgapped/"

echo
echo "=== 3. init on the air-gapped machine ==="
sed "s|MIRROR_DIR|$work/mirror|" "$here/offline.tfrc.example" >"$work/offline.tfrc"
export TF_CLI_CONFIG_FILE="$work/offline.tfrc"
(cd "$work/airgapped" && tofu init -input=false -no-color | sed -n '/Initializing provider plugins/,/^$/p')
(cd "$work/airgapped" && tofu apply -auto-approve -input=false -no-color | tail -n 3)

echo
echo "=== 4. a provider that is not in the mirror ==="
# An implicit provider (no required_providers entry) resolves to hashicorp/tls.
cat >"$work/airgapped/extra.tf" <<'TF'
resource "tls_private_key" "k" {
  algorithm = "ED25519"
}
TF
if (cd "$work/airgapped" && tofu init -input=false -no-color >"$work/init.log" 2>&1); then
  echo "unexpected: init succeeded" >&2; exit 1
fi
sed -n '/Error/,$p' "$work/init.log" | head -n 12

if [[ $keep -eq 1 ]]; then echo; echo "scratch directory kept: $work"; fi
