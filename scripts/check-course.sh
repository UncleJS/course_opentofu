#!/usr/bin/env bash
# shellcheck disable=SC2329  # step_* functions are called indirectly via "step_$s"
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Course checker. Runs INSIDE the container image (see Containerfile).
# Collects failures instead of aborting; prints a PASS/FAIL table; exits
# non-zero when anything failed.
set -euo pipefail

COURSE="${COURSE_DIR:-/course}"
export TF_IN_AUTOMATION=1 TF_INPUT=0 CHECKPOINT_DISABLE=1
export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-/cache/plugins}"
mkdir -p "$TF_PLUGIN_CACHE_DIR" 2>/dev/null || { TF_PLUGIN_CACHE_DIR=/tmp/plugins; export TF_PLUGIN_CACHE_DIR; mkdir -p "$TF_PLUGIN_CACHE_DIR"; }

STEPS=(fmt validate test broken shellcheck actionlint conftest links conventions)
ONLY=""; MODULE=""

usage() {
  cat <<EOF
Usage: check-course.sh [--only <step>] [--module <NN>] [-h|--help]

Steps: ${STEPS[*]}
  fmt         tofu fmt -check -recursive
  validate    init + validate + plan (+ apply/destroy with .course-check-apply)
  test        tofu test for dirs with tests/ or *.tftest.hcl
  broken      14-troubleshooting/examples/broken/* must fail as documented
  shellcheck  all *.sh files
  actionlint  GitHub workflow files
  conftest    conftest verify for dirs with policy/*_test.rego
  links       lychee --offline over *.md (links and anchors)
  conventions no required_version in .tf; every example/solution root declares language { compatible_with }

Markers in an example dir: .course-check-noplan, .course-check-apply,
.course-check.tfvars (passed as -var-file).
--module NN limits the module-based steps to modules/NN-*.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --only) ONLY="${2:?--only needs a step}"; shift 2 ;;
    --module) MODULE="${2:?--module needs a number}"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done
if [[ -n "$ONLY" ]]; then
  ok=0; for s in "${STEPS[@]}"; do [[ "$s" == "$ONLY" ]] && ok=1; done
  [[ $ok -eq 1 ]] || { echo "unknown step: $ONLY" >&2; usage >&2; exit 2; }
fi

# Keep a copy of the full output in the cache volume (read back by start.sh).
if [[ -d /cache ]] && [[ -w /cache ]]; then
  exec > >(tee /cache/last-run.log) 2>&1
  TEE_PID=$!
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

declare -a RESULTS=()   # "STATUS|step|target|detail"
record() { RESULTS+=("$1|$2|$3|${4:-}"); }
want() { [[ -z "$ONLY" || "$ONLY" == "$1" ]]; }
ts() { date '+%Y-%m-%d %H:%M:%S'; }

if [[ -n "$MODULE" ]]; then
  MODDIRS=("$COURSE"/modules/"$MODULE"-*)
  [[ -d "${MODDIRS[0]}" ]] || { echo "no module matches $MODULE" >&2; exit 2; }
else
  MODDIRS=("$COURSE/modules")
fi

# Directories with Tofu config, excluding broken examples and .terraform trees.
tf_dirs() {
  local d
  for d in "${MODDIRS[@]}"; do
    find "$d" \( -name .terraform -o -name node_modules \) -prune -o \
      \( -name '*.tf' -o -name '*.tofu' \) -type f -print
  done | xargs -r -n1 dirname | sort -u | grep -v '/examples/broken/' || true
}

rel() { echo "${1#"$COURSE"/}"; }

# Run a command, capture output into $LOG; return its status.
LOG="$WORK/last.log"
run() { "$@" >"$LOG" 2>&1; }
tail_log() { tail -n "${1:-8}" "$LOG" | tr '\n' ' ' | cut -c1-300; }

prepare() {  # copy the dir's whole course module to temp, echo the dir's copy
  local src="$1" dst base r mod
  base="$(mktemp -d "$WORK/ws.XXXXXX")"
  r="$(rel "$src")"; dst="$base/$r"
  # Copy the whole course module (modules/NN-name) so any relative source
  # inside it resolves, e.g. solutions/ex3 -> ../../../ex1/modules/x.
  mod="${r#modules/}"; mod="modules/${mod%%/*}"
  mkdir -p "$base/$mod"
  (cd "$COURSE/$mod" && tar --exclude=.terraform --exclude='*.tfstate*' -cf - .) | tar -xf - -C "$base/$mod"
  # Other course modules (tests may use ../../06-modules/...): expose read-only.
  local m
  for m in "$COURSE"/modules/*; do
    [[ -e "$base/modules/$(basename "$m")" ]] || ln -s "$m" "$base/modules/$(basename "$m")"
  done
  echo "$dst"
}

varfile_args() { [[ -f "$1/.course-check.tfvars" ]] && echo "-var-file=.course-check.tfvars" || true; }

# ── a. fmt ───────────────────────────────────────────────────────────────────
step_fmt() {
  local d
  for d in "${MODDIRS[@]}"; do
    if run tofu fmt -check -recursive -diff "$d"; then record PASS fmt "$(rel "$d")"
    else record FAIL fmt "$(rel "$d")" "$(grep -E '^[^ +@-].*\.(tf|tofu|tfvars)$' "$LOG" | head -5 | tr '\n' ' ')"; cat "$LOG"; fi
  done
}

# Local child modules ("source = \"./x\"" or "../x" in a .tf/.tofu file) are
# validated through the root config that calls them. Validating them alone can
# fail by design (e.g. ephemeral outputs are only allowed in child modules).
declare -A CHILD_DIRS=()
find_child_dirs() {
  local f d child c
  while IFS= read -r f; do
    d="$(dirname "$f")"
    while IFS= read -r child; do
      # A templated source such as "./modules/app-${var.v}" marks every match.
      for c in $d/${child//\$\{*\}/*}; do
        if [[ -d "$c" ]]; then CHILD_DIRS["$(cd "$c" && pwd)"]=1; fi
      done
    done < <(grep -hE '^[[:space:]]*source[[:space:]]*=[[:space:]]*"\.' "$f" | sed -E 's/^[^"]*"([^"]*)".*/\1/')
  done < <(find "${MODDIRS[@]}" -name .terraform -prune -o \( -name '*.tf' -o -name '*.tofu' \) -type f -print)
  return 0
}

# ── b. validate / plan / apply ───────────────────────────────────────────────
step_validate() {
  local src dst name vf
  find_child_dirs
  while IFS= read -r src; do
    [[ -n "$src" ]] || continue
    name="$(rel "$src")"
    if [[ -n "${CHILD_DIRS[$src]:-}" ]]; then
      record SKIP validate "$name" "child module, validated via its caller"; continue; fi
    dst="$(prepare "$src")"
    vf="$(varfile_args "$src")"
    # shellcheck disable=SC2086
    if ! (cd "$dst" && run tofu init -input=false -backend=false $vf -no-color); then
      record FAIL validate "$name" "init: $(tail_log)"; continue; fi
    if ! (cd "$dst" && run tofu validate -no-color); then
      record FAIL validate "$name" "validate: $(tail_log)"; continue; fi
    record PASS validate "$name"
    [[ -f "$src/.course-check-noplan" ]] && { record SKIP plan "$name" "noplan marker"; continue; }
    # shellcheck disable=SC2086
    if ! (cd "$dst" && run tofu init -input=false -reconfigure $vf -no-color); then
      record FAIL plan "$name" "init: $(tail_log)"; continue; fi
    # shellcheck disable=SC2086
    if ! (cd "$dst" && run tofu plan -input=false -lock=false -no-color $vf); then
      record FAIL plan "$name" "$(tail_log)"; continue; fi
    record PASS plan "$name"
    if [[ -f "$src/.course-check-apply" ]]; then
      # shellcheck disable=SC2086
      if (cd "$dst" && run tofu apply -input=false -auto-approve -no-color $vf); then
        # shellcheck disable=SC2086
        if (cd "$dst" && run tofu destroy -input=false -auto-approve -no-color $vf); then record PASS apply "$name"
        else record FAIL apply "$name" "destroy: $(tail_log)"; fi
      else
        record FAIL apply "$name" "$(tail_log)"
        (cd "$dst" && tofu destroy -input=false -auto-approve -no-color $vf >/dev/null 2>&1) || true
      fi
    fi
  done < <(tf_dirs)
}

# ── c. tofu test ─────────────────────────────────────────────────────────────
step_test() {
  local src dst name vf
  while IFS= read -r src; do
    [[ -n "$src" ]] || continue
    if [[ ! -d "$src/tests" ]] && ! compgen -G "$src/*.tftest.hcl" >/dev/null; then continue; fi
    name="$(rel "$src")"
    dst="$(prepare "$src")"
    vf="$(varfile_args "$src")"
    # shellcheck disable=SC2086
    if ! (cd "$dst" && run tofu init -input=false -backend=false $vf -no-color); then
      record FAIL test "$name" "init: $(tail_log)"; continue; fi
    # shellcheck disable=SC2086
    if (cd "$dst" && run tofu test -no-color $vf); then record PASS test "$name"
    else record FAIL test "$name" "$(tail_log)"; fi
  done < <(tf_dirs)
}

# ── d. broken configs ────────────────────────────────────────────────────────
step_broken() {
  local base="$COURSE/modules/14-troubleshooting/examples/broken" d name stage expect dst got
  [[ -d "$base" ]] || { record SKIP broken "-" "no broken examples dir"; return; }
  [[ -z "$MODULE" || "$MODULE" == "14" ]] || return 0
  for d in "$base"/*/; do
    d="${d%/}"; name="$(rel "$d")"
    stage=""; expect=""
    if [[ -f "$d/README.md" ]]; then
      stage="$(sed -n 's/.*<!--[[:space:]]*expected-stage:[[:space:]]*\([a-z]*\)[[:space:]]*-->.*/\1/p' "$d/README.md" | head -1)"
      expect="$(sed -n 's/.*<!--[[:space:]]*expected-error:[[:space:]]*\(.*[^[:space:]]\)[[:space:]]*-->.*/\1/p' "$d/README.md" | head -1)"
    fi
    if [[ -z "$stage" || -z "$expect" ]]; then record FAIL broken "$name" "missing markers"; continue; fi
    dst="$(prepare "$d")"
    got=""
    for s in init validate plan; do
      case "$s" in
        init) cmd=(tofu init -input=false -no-color) ;;
        validate) cmd=(tofu validate -no-color) ;;
        plan) cmd=(tofu plan -input=false -lock=false -no-color) ;;
      esac
      if (cd "$dst" && run "${cmd[@]}"); then
        [[ "$s" == "$stage" ]] && { record FAIL broken "$name" "stage $s unexpectedly succeeded"; got=yes; break; }
      else
        if [[ "$s" != "$stage" ]]; then record FAIL broken "$name" "failed at $s, expected $stage: $(tail_log 3)"
        elif grep -qF -- "$expect" "$LOG"; then record PASS broken "$name" "$stage: $expect"
        else record FAIL broken "$name" "$stage failed without '$expect': $(tail_log 3)"; fi
        got=yes; break
      fi
    done
    [[ -n "$got" ]] || record FAIL broken "$name" "stage '$stage' is not one of init|validate|plan"
  done
}

# ── e. shellcheck ────────────────────────────────────────────────────────────
step_shellcheck() {
  local files=() f
  if [[ -n "$MODULE" ]]; then
    while IFS= read -r f; do files+=("$f"); done < <(find "${MODDIRS[@]}" -name '*.sh' -not -path '*/.terraform/*' | sort)
  else
    while IFS= read -r f; do files+=("$f"); done < <(find "$COURSE" -name '*.sh' -not -path '*/.terraform/*' | sort)
  fi
  if [[ ${#files[@]} -eq 0 ]]; then record SKIP shellcheck "-" "no scripts"; return; fi
  for f in "${files[@]}"; do
    if run shellcheck -x -P SCRIPTDIR "$f"; then record PASS shellcheck "$(rel "$f")"
    else record FAIL shellcheck "$(rel "$f")" "$(grep -c '^In ' "$LOG") finding(s)"; cat "$LOG"; fi
  done
}

# ── f. actionlint ────────────────────────────────────────────────────────────
step_actionlint() {
  local files=() f
  while IFS= read -r f; do files+=("$f"); done < <(
    { [[ -z "$MODULE" ]] && find "$COURSE/.github/workflows" -maxdepth 1 \( -name '*.yml' -o -name '*.yaml' \) 2>/dev/null
      find "${MODDIRS[@]}" -path '*/.github/workflows/*' \( -name '*.yml' -o -name '*.yaml' \) 2>/dev/null
    } | sort)
  if [[ ${#files[@]} -eq 0 ]]; then record SKIP actionlint "-" "no workflows"; return; fi
  for f in "${files[@]}"; do
    if run actionlint -no-color "$f"; then record PASS actionlint "$(rel "$f")"
    else record FAIL actionlint "$(rel "$f")" "$(tail_log 3)"; cat "$LOG"; fi
  done
}

# ── g. conftest verify ───────────────────────────────────────────────────────
step_conftest() {
  local d found=0 p
  while IFS= read -r p; do
    d="$(dirname "$p")"; found=1
    if run conftest verify -p "$d"; then record PASS conftest "$(rel "$d")"
    else record FAIL conftest "$(rel "$d")" "$(tail_log 3)"; cat "$LOG"; fi
  done < <(find "${MODDIRS[@]}" -path '*/policy/*_test.rego' -not -path '*/.terraform/*' | sort -u | awk -F/ '{d=$0; sub("/[^/]*$","",d); if(!(d in s)){s[d]=1; print $0}}')
  [[ $found -eq 1 ]] || record SKIP conftest "-" "no policy/*_test.rego"
}

# ── h. links ─────────────────────────────────────────────────────────────────
step_links() {
  local files=() f
  if [[ -n "$MODULE" ]]; then
    while IFS= read -r f; do files+=("$f"); done < <(find "${MODDIRS[@]}" -name '*.md' -not -path '*/.terraform/*' | sort)
  else
    while IFS= read -r f; do files+=("$f"); done < <(find "$COURSE" -name '*.md' -not -path '*/.terraform/*' | sort)
  fi
  [[ ${#files[@]} -gt 0 ]] || { record SKIP links "-" "no markdown"; return; }
  if run lychee --offline --include-fragments --no-progress --root-dir "$COURSE" "${files[@]}"; then
    record PASS links "${#files[@]} markdown files"
  else
    record FAIL links "${#files[@]} markdown files" "see log above"; cat "$LOG"
  fi
}

# ── i. conventions ───────────────────────────────────────────────────────────
# OpenTofu >= 1.12 ignores `required_version` in .tf files, so the course pins
# the version with `language { compatible_with { opentofu = "..." } }`.
step_conventions() {
  local f d bad=0 cfg=() roots=() child
  declare -A is_child=() has_compat=()
  # a) no required_version in .tf files (Terraform-compat copy is allowed in modules/16 terraform-project*)
  while IFS= read -r f; do
    case "$f" in */modules/16-migrating-from-terraform/examples/terraform-project*) continue ;; esac
    if grep -nE '^[[:space:]]*required_version[[:space:]]*=' "$f" >"$LOG" 2>&1; then
      echo "  required_version in .tf (ignored since 1.12): $(rel "$f"):$(head -n1 "$LOG" | cut -d: -f1)"; bad=1
    fi
  done < <(find "${MODDIRS[@]}" -name .terraform -prune -o -name '*.tf' -type f -print | sort)
  # b) every root dir under examples/ or solutions/ declares compatible_with
  while IFS= read -r f; do cfg+=("$f"); done < <(find "${MODDIRS[@]}" -name .terraform -prune -o \( -name '*.tf' -o -name '*.tofu' \) -type f -print | sort)
  for f in "${cfg[@]}"; do
    d="$(dirname "$f")"
    if grep -qE '^[[:space:]]*compatible_with[[:space:]]*\{' "$f"; then has_compat["$d"]=1; fi
    while IFS= read -r child; do
      [[ -d "$d/$child" ]] && is_child["$(cd "$d/$child" && pwd)"]=1
    done < <(grep -hE '^[[:space:]]*source[[:space:]]*=[[:space:]]*"\.' "$f" | sed -E 's/^[^"]*"([^"]*)".*/\1/')
  done
  while IFS= read -r d; do
    case "$d" in */examples|*/examples/*|*/solutions/*|*/starter|*/starter/*|*/solution|*/solution/*) ;; *) continue ;; esac
    case "$d" in */modules/16-migrating-from-terraform/examples/terraform-project*) continue ;; esac
    [[ -n "${is_child[$d]:-}" ]] && continue
    roots+=("$d")
  done < <(for f in "${cfg[@]}"; do dirname "$f"; done | sort -u)
  for d in "${roots[@]}"; do
    if [[ -z "${has_compat[$d]:-}" ]]; then echo "  no compatible_with declaration: $(rel "$d")"; bad=1; fi
  done
  if [[ $bad -eq 0 ]]; then record PASS conventions "${#roots[@]} root dirs"
  else record FAIL conventions "modules" "see offending files above"; fi
}

echo "course-check started $(ts) (only=${ONLY:-all}, module=${MODULE:-all})"
tofu version | head -1
for s in "${STEPS[@]}"; do
  want "$s" || continue
  echo "── step: $s ──"
  "step_$s"
done

# ── report ───────────────────────────────────────────────────────────────────
pass=0; fail=0; skip=0
echo
echo "== Results ($(ts)) =="
printf '%-5s  %-11s  %-60s  %s\n' STATUS STEP TARGET DETAIL
for r in "${RESULTS[@]}"; do
  IFS='|' read -r st step tgt det <<<"$r"
  case "$st" in PASS) pass=$((pass+1)) ;; FAIL) fail=$((fail+1)) ;; *) skip=$((skip+1)) ;; esac
  printf '%-5s  %-11s  %-60s  %s\n' "$st" "$step" "$tgt" "$det"
done
echo
echo "Summary: $pass passed, $fail failed, $skip skipped"
rc=0; [[ $fail -eq 0 ]] || rc=1
# Let tee flush the log before bash (PID 1 in the container) exits.
if [[ -n "${TEE_PID:-}" ]]; then exec >&- 2>&-; wait "$TEE_PID" 2>/dev/null || true; fi
exit "$rc"
