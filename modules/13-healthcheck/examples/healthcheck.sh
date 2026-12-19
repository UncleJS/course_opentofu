#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# ============================================================
# healthcheck.sh — OpenTofu project healthcheck
#
# Usage:
#   ./healthcheck.sh [--no-color] [--no-plan] [TARGET_DIR]
#   ./healthcheck.sh -h | --help
#
# Arguments:
#   TARGET_DIR  Path to the OpenTofu configuration directory to check.
#               Defaults to the current working directory.
#
# Side effects (read this before pointing it at a real project):
#   The script runs `tofu init` in TARGET_DIR, so it creates or updates
#   TARGET_DIR/.terraform/ and TARGET_DIR/.terraform.lock.hcl, exactly as
#   running `tofu init` yourself would. It never runs apply, and it never
#   changes .tf/.tofu files.
#
# Exit codes:
#   0  All checks passed (warnings are allowed)
#   1  One or more checks FAILED
#   2  Usage error (bad option or directory)
#
# Requires: tofu, awk, grep. Optional: jq (nicer version output), git.
# ============================================================

set -euo pipefail

usage() {
  sed -n '4,25p' "$0" | sed 's/^# \{0,1\}//'
}

# ── Argument parsing ──────────────────────────────────────────────────────
USE_COLOR=1
RUN_PLAN=1
TARGET_DIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    --no-color) USE_COLOR=0 ;;
    --no-plan) RUN_PLAN=0 ;;
    -*)
      echo "Error: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      if [ -n "$TARGET_DIR" ]; then
        echo "Error: only one TARGET_DIR may be given" >&2
        exit 2
      fi
      TARGET_DIR="$1"
      ;;
  esac
  shift
done
TARGET_DIR="${TARGET_DIR:-$(pwd)}"

if [ ! -d "$TARGET_DIR" ]; then
  echo "Error: directory not found: $TARGET_DIR" >&2
  exit 2
fi
TARGET_DIR="$(cd "$TARGET_DIR" && pwd -P)"

# No colours when asked, when NO_COLOR is set, or when stdout is not a terminal
if [ -n "${NO_COLOR:-}" ] || [ ! -t 1 ]; then
  USE_COLOR=0
fi
if [ "$USE_COLOR" -eq 1 ]; then
  RED='\033[0;31m'
  YELLOW='\033[1;33m'
  GREEN='\033[0;32m'
  CYAN='\033[0;36m'
  BOLD='\033[1m'
  RESET='\033[0m'
else
  RED='' YELLOW='' GREEN='' CYAN='' BOLD='' RESET=''
fi

# ── Counters and helpers ──────────────────────────────────────────────────
PASS=0
WARN=0
FAIL=0

pass() { printf '%b[PASS]%b %b\n' "$GREEN" "$RESET" "$*"; PASS=$((PASS + 1)); }
warn() { printf '%b[WARN]%b %b\n' "$YELLOW" "$RESET" "$*"; WARN=$((WARN + 1)); }
fail() { printf '%b[FAIL]%b %b\n' "$RED" "$RESET" "$*"; FAIL=$((FAIL + 1)); }
info() { printf '%b[INFO]%b %b\n' "$CYAN" "$RESET" "$*"; }
title() { printf '%b%s%b\n' "$BOLD" "$*" "$RESET"; }
indent() { sed 's/^/       /'; }

# All configuration files in the target directory (OpenTofu reads both .tf
# and .tofu; when foo.tofu and foo.tf both exist, foo.tofu wins).
CONFIG_FILES=()
while IFS= read -r f; do
  CONFIG_FILES+=("$f")
done < <(find "$TARGET_DIR" -maxdepth 1 -type f \( -name '*.tf' -o -name '*.tofu' \) | sort)

# grep -E over the config files; prints file:line:text with the path made
# relative to TARGET_DIR. Never fails (an empty result is fine).
grep_config() {
  [ "${#CONFIG_FILES[@]}" -gt 0 ] || return 0
  grep -HnE "$@" "${CONFIG_FILES[@]}" 2>/dev/null | sed "s|^$TARGET_DIR/||" || true
}

# ── Header ────────────────────────────────────────────────────────────────
echo ""
echo "══════════════════════════════════════════"
title "  OpenTofu Healthcheck"
info "  Directory : $TARGET_DIR"
info "  Date      : $(date '+%Y-%m-%d %H:%M:%S')"
echo "══════════════════════════════════════════"
echo ""

# ── Check 1: tofu binary ──────────────────────────────────────────────────
title "── 1. Binary"
if ! command -v tofu >/dev/null 2>&1; then
  fail "tofu binary not found in PATH"
  echo ""
  printf '  %bHealthcheck aborted: tofu not found%b\n' "$RED" "$RESET"
  exit 1
fi
TOFU_VER=""
if command -v jq >/dev/null 2>&1; then
  TOFU_VER="$(tofu version -json 2>/dev/null | jq -r '.terraform_version // empty' 2>/dev/null || true)"
fi
if [ -z "$TOFU_VER" ]; then
  TOFU_VER="$(tofu version 2>/dev/null | head -n 1 || true)"
fi
pass "tofu found: ${TOFU_VER:-unknown version}"
echo ""

# ── Check 2: files ────────────────────────────────────────────────────────
title "── 2. Files"
if [ "${#CONFIG_FILES[@]}" -gt 0 ]; then
  pass "configuration files found: ${#CONFIG_FILES[@]} (.tf/.tofu)"
else
  fail "no .tf or .tofu files found in $TARGET_DIR"
fi

if [ -f "$TARGET_DIR/versions.tf" ] || [ -f "$TARGET_DIR/versions.tofu" ]; then
  pass "versions.tf present"
else
  warn "versions.tf not found — keep the terraform {} block in one obvious place"
fi

# Remember whether the lock file existed BEFORE we run init (check 4 creates it)
LOCK_FILE="$TARGET_DIR/.terraform.lock.hcl"
LOCK_EXISTED=0
[ -f "$LOCK_FILE" ] && LOCK_EXISTED=1
echo ""

# ── Check 3: fmt ──────────────────────────────────────────────────────────
title "── 3. Format (tofu fmt -check)"
FMT_RC=0
FMT_OUT="$(tofu fmt -check -recursive -no-color "$TARGET_DIR" 2>&1)" || FMT_RC=$?
if [ "$FMT_RC" -eq 0 ]; then
  pass "fmt: all files are correctly formatted"
else
  fail "fmt: these files need formatting:"
  printf '%s\n' "$FMT_OUT" | sed "s|^$TARGET_DIR/||" | indent
  info "  Fix with: tofu fmt -recursive $TARGET_DIR"
fi
echo ""

# ── Check 4: init + validate ──────────────────────────────────────────────
title "── 4. Validate (tofu init -backend=false && tofu validate)"
cd "$TARGET_DIR"
INIT_OK=0
INIT_RC=0
INIT_OUT="$(tofu init -backend=false -input=false -no-color 2>&1)" || INIT_RC=$?
if [ "$INIT_RC" -ne 0 ]; then
  fail "init failed (required for validate):"
  printf '%s\n' "$INIT_OUT" | grep -v '^$' | tail -n 15 | indent
else
  INIT_OK=1
  VAL_RC=0
  VALIDATE_OUT="$(tofu validate -no-color 2>&1)" || VAL_RC=$?
  if [ "$VAL_RC" -eq 0 ]; then
    pass "validate: configuration is valid"
  else
    fail "validate: errors found:"
    printf '%s\n' "$VALIDATE_OUT" | grep -v '^$' | indent
  fi
fi
echo ""

# ── Check 5: version constraints and lock file ────────────────────────────
title "── 5. Version Constraints"
COMPAT="$(grep_config '^[[:space:]]*opentofu[[:space:]]*=' | head -n 1)"
REQ_ALL="$(grep_config '^[[:space:]]*required_version[[:space:]]*=')"
REQ_TOFU="$(printf '%s\n' "$REQ_ALL" | grep -E '^[^:]+\.tofu:' | head -n 1 || true)"
REQ_TF="$(printf '%s\n' "$REQ_ALL" | grep -E '^[^:]+\.tf:' | head -n 1 || true)"
if [ -n "$COMPAT" ]; then
  pass "language compatible_with found: $(printf '%s' "$COMPAT" | sed -E 's/^[^:]+:[0-9]+:[[:space:]]*//')"
elif [ -n "$REQ_TOFU" ]; then
  pass "required_version found in a .tofu file: $(printf '%s' "$REQ_TOFU" | sed -E 's/^[^:]+:[0-9]+:[[:space:]]*//')"
elif [ -n "$REQ_TF" ]; then
  warn "required_version only in a .tf file — ignored by OpenTofu >= 1.12; use a language { compatible_with { opentofu = \"...\" } } block"
else
  warn "no OpenTofu version constraint found — add a language { compatible_with { opentofu = \"...\" } } block"
fi
if [ -n "$COMPAT" ] && [ -n "$REQ_TF" ]; then
  warn "required_version in a .tf file is ignored by OpenTofu >= 1.12 — fine only as a Terraform-compatibility copy"
fi

WILDCARD="$(grep_config 'version[[:space:]]*=[[:space:]]*"(\*|>=[[:space:]]*0(\.0)*)"')"
if [ -n "$WILDCARD" ]; then
  fail "provider versions: unconstrained version found — pin with ~>:"
  printf '%s\n' "$WILDCARD" | indent
else
  pass "provider versions: no wildcard constraints found"
fi

if [ -f "$LOCK_FILE" ]; then
  if [ "$LOCK_EXISTED" -eq 1 ]; then
    pass ".terraform.lock.hcl present (provider versions and checksums locked)"
  else
    warn ".terraform.lock.hcl was missing — init has just created it; review and commit it"
  fi
  if command -v git >/dev/null 2>&1 && git -C "$TARGET_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    if git -C "$TARGET_DIR" ls-files --error-unmatch .terraform.lock.hcl >/dev/null 2>&1; then
      pass ".terraform.lock.hcl is tracked by git"
    elif git -C "$TARGET_DIR" check-ignore -q .terraform.lock.hcl; then
      warn ".terraform.lock.hcl is ignored by .gitignore — it should be committed"
    else
      warn ".terraform.lock.hcl is not committed yet — git add it"
    fi
  fi
elif [ "$INIT_OK" -eq 1 ]; then
  info "no .terraform.lock.hcl after init — the configuration uses no providers"
fi
echo ""

# ── Check 6: output documentation ─────────────────────────────────────────
title "── 6. Output Documentation"
# One line per output block: "file:line:name:has_description(0|1)"
OUTPUTS="$(
  [ "${#CONFIG_FILES[@]}" -gt 0 ] && awk '
    FNR == 1 { inblk = 0 }
    !inblk && match($0, /^[[:space:]]*output[[:space:]]+"[^"]+"/) {
      name = $0; sub(/^[[:space:]]*output[[:space:]]+"/, "", name); sub(/".*/, "", name)
      inblk = 1; depth = 0; desc = 0; start = FNR; file = FILENAME
    }
    inblk {
      if ($0 ~ /^[[:space:]]*description[[:space:]]*=[[:space:]]*("[^"]+"|<<-?[A-Za-z_]+)/) desc = 1
      line = $0; o = gsub(/\{/, "{", line); c = gsub(/\}/, "}", line); depth += o - c
      if (depth <= 0 && (o + c) > 0) { print file ":" start ":" name ":" desc; inblk = 0 }
    }
  ' "${CONFIG_FILES[@]}" | sed "s|^$TARGET_DIR/||"
)" || true
if [ -z "$OUTPUTS" ]; then
  info "no output blocks found — skipping"
else
  TOTAL="$(printf '%s\n' "$OUTPUTS" | wc -l | tr -d ' ')"
  MISSING="$(printf '%s\n' "$OUTPUTS" | awk -F: '$4 == 0' || true)"
  if [ -z "$MISSING" ]; then
    pass "outputs: all $TOTAL output(s) have a description"
  else
    warn "outputs: $(printf '%s\n' "$MISSING" | wc -l | tr -d ' ') of $TOTAL output(s) missing a description:"
    printf '%s\n' "$MISSING" | awk -F: '{ print $1 ":" $2 ": output \"" $3 "\"" }' | indent
  fi
fi
echo ""

# ── Check 7: security smells ──────────────────────────────────────────────
title "── 7. Security Smells"

SENS_FALSE="$(grep_config 'sensitive[[:space:]]*=[[:space:]]*false')"
if [ -n "$SENS_FALSE" ]; then
  warn "security: 'sensitive = false' found — review whether these values are secret:"
  printf '%s\n' "$SENS_FALSE" | indent
else
  pass "security: no 'sensitive = false' overrides found"
fi

# Variables whose NAME looks secret. Works on whole blocks, so it does not
# matter on which line `default` or `sensitive` appears.
# Output: "file:line:name:has_literal_default(0|1):is_sensitive(0|1)"
SECRET_NAME_RE='(^|_)(password|passwd|secret|token|api_?key|private_key|credentials?|passphrase)(_|$)'
SECRET_VARS="$(
  [ "${#CONFIG_FILES[@]}" -gt 0 ] && awk -v re="$SECRET_NAME_RE" '
    FNR == 1 { inblk = 0 }
    !inblk && match($0, /^[[:space:]]*variable[[:space:]]+"[^"]+"/) {
      name = $0; sub(/^[[:space:]]*variable[[:space:]]+"/, "", name); sub(/".*/, "", name)
      inblk = 1; depth = 0; lit = 0; sens = 0; start = FNR; file = FILENAME
    }
    inblk {
      if ($0 ~ /^[[:space:]]*default[[:space:]]*=[[:space:]]*"[^"]+"/) lit = 1
      if ($0 ~ /^[[:space:]]*sensitive[[:space:]]*=[[:space:]]*true/) sens = 1
      line = $0; o = gsub(/\{/, "{", line); c = gsub(/\}/, "}", line); depth += o - c
      if (depth <= 0 && (o + c) > 0) {
        if (tolower(name) ~ re) print file ":" start ":" name ":" lit ":" sens
        inblk = 0
      }
    }
  ' "${CONFIG_FILES[@]}" | sed "s|^$TARGET_DIR/||"
)" || true

HARDCODED="$(printf '%s\n' "$SECRET_VARS" | awk -F: 'NF && $4 == 1 { print $1 ":" $2 ": variable \"" $3 "\" has a literal default" }')"
NOT_SENSITIVE="$(printf '%s\n' "$SECRET_VARS" | awk -F: 'NF && $5 == 0 { print $1 ":" $2 ": variable \"" $3 "\" is not marked sensitive" }')"
if [ -n "$HARDCODED" ]; then
  fail "security: possible hardcoded secret in a variable default:"
  printf '%s\n' "$HARDCODED" | indent
else
  pass "security: no hardcoded defaults on secret-looking variables"
fi
if [ -n "$NOT_SENSITIVE" ]; then
  warn "security: secret-looking variables without 'sensitive = true':"
  printf '%s\n' "$NOT_SENSITIVE" | indent
else
  pass "security: secret-looking variables are marked sensitive"
fi

# Literal credentials as arguments (e.g. password = "hunter2") anywhere,
# including backend blocks. References like var.x are fine.
LITERAL_CREDS="$(grep_config '^[[:space:]]*[a-z_]*(password|passwd|secret|token|access_key|secret_key|client_secret)[a-z_]*[[:space:]]*=[[:space:]]*"[^"$]+"' |
  grep -vE ':[[:space:]]*(description|sensitive)[[:space:]]*=' || true)"
if [ -n "$LITERAL_CREDS" ]; then
  warn "security: literal credential-like arguments — use variables or environment variables:"
  printf '%s\n' "$LITERAL_CREDS" | indent
else
  pass "security: no literal credential arguments found"
fi
info "  For real projects add a scanner (Trivy, Checkov) and policy checks — see Module 15"
echo ""

# ── Check 8: plan (drift detection) ───────────────────────────────────────
title "── 8. Plan / Drift Detection"
# A plan needs the real backend. `.terraform/terraform.tfstate` is NOT state:
# it is the backend cache written by a previous full `tofu init`, so it tells
# us this directory has been used with a backend before. terraform.tfstate
# in the directory is real state from the default local backend.
if [ "$RUN_PLAN" -eq 0 ]; then
  info "plan: skipped (--no-plan)"
elif [ "$INIT_OK" -ne 1 ]; then
  info "plan: skipped (init failed)"
elif [ -f "$TARGET_DIR/.terraform/terraform.tfstate" ] || [ -f "$TARGET_DIR/terraform.tfstate" ]; then
  BINIT_RC=0
  BINIT_OUT="$(tofu init -input=false -no-color 2>&1)" || BINIT_RC=$?
  if [ "$BINIT_RC" -ne 0 ]; then
    fail "plan: backend init failed:"
    printf '%s\n' "$BINIT_OUT" | grep -v '^$' | tail -n 10 | indent
  else
    PLAN_EXIT=0
    PLAN_OUT="$(tofu plan -input=false -no-color -detailed-exitcode -lock-timeout=60s 2>&1)" || PLAN_EXIT=$?
    case "$PLAN_EXIT" in
      0) pass "plan: no changes — infrastructure matches the configuration" ;;
      2)
        SUMMARY="$(printf '%s\n' "$PLAN_OUT" | grep -E '^(Plan:|Changes to Outputs:)' | head -n 1 || true)"
        warn "plan: changes pending — ${SUMMARY:-see tofu plan}"
        ;;
      *)
        fail "plan: errors detected:"
        printf '%s\n' "$PLAN_OUT" | grep -v '^$' | tail -n 15 | indent
        ;;
    esac
  fi
else
  info "plan: skipped (no state or backend found — run 'tofu init' and 'tofu apply' first)"
fi
echo ""

# ── Summary ───────────────────────────────────────────────────────────────
echo "══════════════════════════════════════════"
title "  Results"
printf '  %b%d passed%b   %b%d warned%b   %b%d failed%b\n' \
  "$GREEN" "$PASS" "$RESET" "$YELLOW" "$WARN" "$RESET" "$RED" "$FAIL" "$RESET"
echo "══════════════════════════════════════════"
echo ""

if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
