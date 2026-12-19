#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# check-variables.sh — Module 13, Exercise 3 solution.
#
# Rule: every `variable` block must have a non-empty `description` AND a
# `type`. Prints one [PASS] or [FAIL] line per directory, lists offenders,
# and exits 1 when any variable breaks the rule.
#
# Usage:
#   ./check-variables.sh [TARGET_DIR]
#   ./check-variables.sh -h | --help
#
# To add it to healthcheck.sh, copy the awk program and the PASS/FAIL logic
# into a new "── 9. Variable Documentation" section (see README.md).

set -euo pipefail

case "${1:-}" in
  -h | --help)
    sed -n '4,15p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
esac

TARGET_DIR="${1:-.}"
if [ ! -d "$TARGET_DIR" ]; then
  echo "Error: directory not found: $TARGET_DIR" >&2
  exit 2
fi

FILES=()
while IFS= read -r f; do
  FILES+=("$f")
done < <(find "$TARGET_DIR" -maxdepth 1 -type f \( -name '*.tf' -o -name '*.tofu' \) | sort)

if [ "${#FILES[@]}" -eq 0 ]; then
  echo "[INFO] no .tf/.tofu files in $TARGET_DIR"
  exit 0
fi

# One line per variable: "file:line:name:has_description:has_type"
RESULTS="$(awk '
  FNR == 1 { inblk = 0 }
  !inblk && match($0, /^[[:space:]]*variable[[:space:]]+"[^"]+"/) {
    name = $0; sub(/^[[:space:]]*variable[[:space:]]+"/, "", name); sub(/".*/, "", name)
    inblk = 1; depth = 0; desc = 0; typ = 0; start = FNR; file = FILENAME
  }
  inblk {
    if ($0 ~ /^[[:space:]]*description[[:space:]]*=[[:space:]]*("[^"]+"|<<-?[A-Za-z_]+)/) desc = 1
    if ($0 ~ /^[[:space:]]*type[[:space:]]*=/) typ = 1
    line = $0; o = gsub(/\{/, "{", line); c = gsub(/\}/, "}", line); depth += o - c
    if (depth <= 0 && (o + c) > 0) { print file ":" start ":" name ":" desc ":" typ; inblk = 0 }
  }
' "${FILES[@]}")"

if [ -z "$RESULTS" ]; then
  echo "[INFO] no variable blocks in $TARGET_DIR"
  exit 0
fi

TOTAL="$(printf '%s\n' "$RESULTS" | wc -l | tr -d ' ')"
BAD="$(printf '%s\n' "$RESULTS" | awk -F: '$4 == 0 || $5 == 0 {
  why = ($4 == 0 && $5 == 0) ? "description and type" : ($4 == 0 ? "description" : "type")
  print "       " $1 ":" $2 ": variable \"" $3 "\" is missing a " why
}')"

if [ -z "$BAD" ]; then
  echo "[PASS] variables: all $TOTAL variable(s) have a description and a type"
  exit 0
fi
echo "[FAIL] variables: $(printf '%s\n' "$BAD" | wc -l | tr -d ' ') of $TOTAL variable(s) break the rule:"
printf '%s\n' "$BAD"
exit 1
