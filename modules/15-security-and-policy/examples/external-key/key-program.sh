#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# key-program.sh — a toy external key provider for OpenTofu state encryption.
#
# Protocol v1 (https://opentofu.org/docs/language/state/encryption/):
#   1. print a header line: {"magic":"OpenTofu-External-Key-Provider","version":1}
#   2. read stdin: `null` when OpenTofu only encrypts, or the metadata this
#      program returned last time ({"external_data": {...}}) when it decrypts
#   3. print {"keys": {"encryption_key": b64, "decryption_key": b64}, "meta": {...}}
#
# A real program would call a secret manager or KMS. This one derives a
# 32-byte key from COURSE_KEY_SEED (a fake demo default) and a key id, so a
# "rotation" is just a new key id. Never ship a key generator like this.

set -euo pipefail

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  echo "Usage: key-program.sh  (run by OpenTofu; speaks the external key provider protocol on stdin/stdout)"
  echo "Env: COURSE_KEY_SEED (demo seed), COURSE_KEY_ID (key id for new encryptions, default k1)"
  exit 0
fi

seed="${COURSE_KEY_SEED:-course-demo-seed-NOT-A-SECRET}"
current_id="${COURSE_KEY_ID:-k1}"

# key for an id: sha256(seed:id) as raw bytes, base64-encoded
key_for() {
  local hex
  hex="$(printf '%s:%s' "$seed" "$1" | sha256sum | cut -d' ' -f1)"
  # The format string is the key as \xNN escapes (SC2059), built with sed (SC2001).
  # shellcheck disable=SC2059,SC2001
  printf "$(sed 's/../\\x&/g' <<<"$hex")" | base64 | tr -d '\n'
}

echo '{"magic":"OpenTofu-External-Key-Provider","version":1}'

input="$(cat)"
old_id="$(jq -r 'if . == null then "" else (.external_data.key_id // "") end' <<<"$input")"

if [[ -z "$old_id" ]]; then
  jq -cn --arg ek "$(key_for "$current_id")" --arg id "$current_id" \
    '{keys: {encryption_key: $ek}, meta: {external_data: {key_id: $id}}}'
else
  jq -cn --arg ek "$(key_for "$current_id")" --arg dk "$(key_for "$old_id")" --arg id "$current_id" \
    '{keys: {encryption_key: $ek, decryption_key: $dk}, meta: {external_data: {key_id: $id}}}'
fi
