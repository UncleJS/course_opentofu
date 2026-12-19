#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# encryption-walkthrough.sh — Module 15.
#
# Runs the whole state-encryption life cycle on a scratch copy of this
# directory, printing the real state file after each phase:
#
#   1. plaintext   no encryption: the "sensitive" password is readable
#   2. migrate in  pbkdf2 + aes_gcm, with an unencrypted fallback
#   3. enforce     drop the fallback, enforced = true
#   4. rotate      new passphrase; the old key stays as fallback for one run
#   5. env only    the same config from TF_ENCRYPTION, nothing in code
#   6. wrong key   what happens when the passphrase is lost
#   7. migrate out back to plaintext (unencrypted method, old key as fallback)
#
# The passphrases are clearly fake demo values. Real ones come from a secret
# store or CI secret, never from Git.

set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: encryption-walkthrough.sh [-k|--keep] [-h|--help]

  -k, --keep  Keep the scratch directory and print its path at the end.
  -h, --help  Show this help.

Needs: tofu (>= 1.13), jq. Downloads hashicorp/local and hashicorp/random
unless TF_PLUGIN_CACHE_DIR already holds them.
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

for bin in tofu jq; do
  command -v "$bin" >/dev/null || { echo "error: $bin not found" >&2; exit 1; }
done

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
if [[ $keep -eq 0 ]]; then trap 'rm -rf "$work"' EXIT; fi

cp "$here"/versions.tf "$here"/main.tf "$here"/outputs.tf "$work"/
cd "$work"
export TF_IN_AUTOMATION=1 TF_INPUT=0

# Fake demo passphrases (>= 16 characters).
OLD_PASS="course-demo-passphrase-NOT-A-SECRET"
NEW_PASS="course-demo-rotated-passphrase-NOT-A-SECRET"

phase() { printf '\n=== %s ===\n' "$*"; }
tf() { tofu "$@" -no-color; }
show_state() {
  echo "--- terraform.tfstate (top-level keys) ---"
  jq -c 'keys' terraform.tfstate
  if jq -e 'has("encrypted_data")' terraform.tfstate >/dev/null; then
    jq -c '{serial, lineage, meta: (.meta | map_values(.[0:60] + "...")), encrypted_data: (.encrypted_data[0:40] + "..."), encryption_version}' terraform.tfstate
  else
    echo "password in state file: $(jq -r '.resources[] | select(.type=="random_password") | .instances[0].attributes.result' terraform.tfstate)"
  fi
}
write_encryption() { cat >encryption.tf; }

# ── 1. plaintext ─────────────────────────────────────────────────────────────
phase "1. plaintext state"
tf init -input=false >/dev/null
tf apply -auto-approve -input=false | tail -n 3
show_state

# ── 2. migrate in ────────────────────────────────────────────────────────────
phase "2. migrate in (fallback = unencrypted)"
cat >variables.tf <<'EOF'
variable "state_passphrase" {
  type      = string
  sensitive = true
}
EOF
write_encryption <<'EOF'
terraform {
  encryption {
    key_provider "pbkdf2" "v1" {
      passphrase = var.state_passphrase
    }
    method "aes_gcm" "v1" {
      keys = key_provider.pbkdf2.v1
    }
    # Declared only so it can be named in the fallback below.
    method "unencrypted" "migrate" {}

    state {
      method = method.aes_gcm.v1
      fallback {
        method = method.unencrypted.migrate
      }
    }
    plan {
      method = method.aes_gcm.v1
      fallback {
        method = method.unencrypted.migrate
      }
    }
  }
}
EOF
export TF_VAR_state_passphrase="$OLD_PASS"
tf apply -auto-approve -input=false | tail -n 3
show_state

# ── 3. enforce ───────────────────────────────────────────────────────────────
phase "3. enforce (no fallback, enforced = true)"
write_encryption <<'EOF'
terraform {
  encryption {
    key_provider "pbkdf2" "v1" {
      passphrase = var.state_passphrase
    }
    method "aes_gcm" "v1" {
      keys = key_provider.pbkdf2.v1
    }
    state {
      method   = method.aes_gcm.v1
      enforced = true
    }
    plan {
      method   = method.aes_gcm.v1
      enforced = true
    }
  }
}
EOF
tf plan -input=false | tail -n 1
echo "--- tofu state pull still prints plaintext to whoever has the key ---"
tofu state pull | jq -r '.resources[] | select(.type=="random_password") | "pulled password: \(.instances[0].attributes.result)"'
tf plan -input=false -out=tfplan >/dev/null
echo "--- saved plan file is encrypted too ---"
jq -c 'keys' tfplan
rm -f tfplan

# ── 4. rotate ────────────────────────────────────────────────────────────────
phase "4. rotate the passphrase (old key as fallback)"
cat >variables.tf <<'EOF'
variable "state_passphrase" {
  type      = string
  sensitive = true
}
variable "old_state_passphrase" {
  type      = string
  sensitive = true
}
EOF
write_encryption <<'EOF'
terraform {
  encryption {
    key_provider "pbkdf2" "v2" {
      passphrase = var.state_passphrase
    }
    key_provider "pbkdf2" "v1" {
      passphrase = var.old_state_passphrase
    }
    method "aes_gcm" "v2" {
      keys = key_provider.pbkdf2.v2
    }
    method "aes_gcm" "v1" {
      keys = key_provider.pbkdf2.v1
    }
    state {
      method   = method.aes_gcm.v2
      enforced = true
      fallback {
        method = method.aes_gcm.v1
      }
    }
    plan {
      method   = method.aes_gcm.v2
      enforced = true
      fallback {
        method = method.aes_gcm.v1
      }
    }
  }
}
EOF
export TF_VAR_state_passphrase="$NEW_PASS" TF_VAR_old_state_passphrase="$OLD_PASS"
before="$(jq -r .serial terraform.tfstate)"
tf apply -auto-approve -input=false | tail -n 3
echo "serial before: $before, after: $(jq -r .serial terraform.tfstate)"
show_state
unset TF_VAR_old_state_passphrase
cat >variables.tf <<'EOF'
variable "state_passphrase" {
  type      = string
  sensitive = true
}
EOF
write_encryption <<'EOF'
terraform {
  encryption {
    key_provider "pbkdf2" "v2" {
      passphrase = var.state_passphrase
    }
    method "aes_gcm" "v2" {
      keys = key_provider.pbkdf2.v2
    }
    state {
      method   = method.aes_gcm.v2
      enforced = true
    }
    plan {
      method   = method.aes_gcm.v2
      enforced = true
    }
  }
}
EOF
echo "--- old key removed; only the new passphrase is needed now ---"
tf plan -input=false | tail -n 1

# ── 5. env only ──────────────────────────────────────────────────────────────
phase "5. the same configuration from TF_ENCRYPTION"
rm encryption.tf variables.tf
unset TF_VAR_state_passphrase
TF_ENCRYPTION="$(cat <<EOF
key_provider "pbkdf2" "v2" {
  passphrase = "$NEW_PASS"
}
method "aes_gcm" "v2" {
  keys = key_provider.pbkdf2.v2
}
state {
  method   = method.aes_gcm.v2
  enforced = true
}
plan {
  method   = method.aes_gcm.v2
  enforced = true
}
EOF
)"
export TF_ENCRYPTION
tf plan -input=false | tail -n 1

# ── 6. wrong key ─────────────────────────────────────────────────────────────
phase "6. wrong passphrase"
if TF_ENCRYPTION="${TF_ENCRYPTION/$NEW_PASS/course-demo-WRONG-passphrase}" \
   tofu plan -input=false -no-color >wrong.log 2>&1; then
  echo "unexpected: plan succeeded with the wrong key" >&2; exit 1
fi
grep -E 'Error|decrypt|cipher' wrong.log | head -n 4

# ── 7. migrate out ───────────────────────────────────────────────────────────
phase "7. migrate out (back to plaintext)"
TF_ENCRYPTION="$(cat <<EOF
key_provider "pbkdf2" "v2" {
  passphrase = "$NEW_PASS"
}
method "aes_gcm" "v2" {
  keys = key_provider.pbkdf2.v2
}
method "unencrypted" "migrate" {}
state {
  method   = method.unencrypted.migrate
  enforced = false
  fallback {
    method = method.aes_gcm.v2
  }
}
plan {
  method   = method.unencrypted.migrate
  enforced = false
  fallback {
    method = method.aes_gcm.v2
  }
}
EOF
)"
tf apply -auto-approve -input=false | tail -n 3
show_state

tf destroy -auto-approve -input=false | tail -n 1
if [[ $keep -eq 1 ]]; then echo; echo "scratch directory kept: $work"; fi
