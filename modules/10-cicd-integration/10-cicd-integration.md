<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 10 — CI/CD Integration

[![Module](https://img.shields.io/badge/module-10%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Advanced-red?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-90%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

> Automate OpenTofu across GitHub Actions, GitLab CI, and generic pipelines — with safe plan/apply gates, drift detection, short-lived credentials and policy checks.

---

## Table of Contents

- [Overview](#overview)
  - [Learning Objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [Why Automate OpenTofu?](#why-automate-opentofu)
- [CI/CD Principles for IaC](#cicd-principles-for-iac)
  - [The pipeline invariants](#the-pipeline-invariants)
  - [The golden rule](#the-golden-rule)
- [Pipeline Anatomy](#pipeline-anatomy)
  - [Stage responsibilities](#stage-responsibilities)
- [Running OpenTofu Non-Interactively](#running-opentofu-non-interactively)
  - [`-detailed-exitcode` and `set -e`](#-detailed-exitcode-and-set--e)
  - [Provider plugin cache](#provider-plugin-cache)
- [Saved Plans: What's Inside and Why They Go Stale](#saved-plans-whats-inside-and-why-they-go-stale)
- [GitHub Actions Workflow](#github-actions-workflow)
- [GitLab CI Workflow](#gitlab-ci-workflow)
- [Credentials and OIDC](#credentials-and-oidc)
  - [What must never appear in `.tf` files, variables files in Git, or logs](#what-must-never-appear-in-tf-files-variables-files-in-git-or-logs)
  - [Injection patterns (best → worst)](#injection-patterns-best--worst)
  - [OIDC on GitHub Actions](#oidc-on-github-actions)
  - [OIDC on GitLab CI](#oidc-on-gitlab-ci)
- [Policy, Security and Cost Checks](#policy-security-and-cost-checks)
- [Drift Detection Jobs](#drift-detection-jobs)
  - [Refresh-only plan vs. full plan](#refresh-only-plan-vs-full-plan)
  - [Remediation options](#remediation-options)
- [Environment Promotion](#environment-promotion)
- [Automation Platforms](#automation-platforms)
  - [Minimal `atlantis.yaml` using OpenTofu](#minimal-atlantisyaml-using-opentofu)
- [Shift Left: Local Checks Before CI](#shift-left-local-checks-before-ci)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Validate stage (local simulation)](#exercise-1--easy-validate-stage-local-simulation)
  - [Exercise 2 — Medium: Plan/apply gate](#exercise-2--medium-planapply-gate)
  - [Exercise 3 — Hard: Drift detection](#exercise-3--hard-drift-detection)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Up to now you have run every `tofu` command by hand. In a team, infrastructure changes should go through the same review-and-merge flow as application code: a pull request shows *what will change*, a reviewer approves it, and a pipeline applies exactly that change. This module builds that pipeline twice — on GitHub Actions and on GitLab CI — and adds drift detection, short-lived cloud credentials and pointers to policy checks.

The runnable pieces are in [`examples/`](examples/):

| File | What it is |
|---|---|
| [`examples/main.tf`](examples/main.tf) etc. | A small local-only configuration (`random_id`, `local_file`, `terraform_data`) the pipelines operate on |
| [`examples/.github/workflows/opentofu.yml`](examples/.github/workflows/opentofu.yml) | Complete GitHub Actions workflow (passes `actionlint`) |
| [`examples/.gitlab-ci.yml`](examples/.gitlab-ci.yml) | Complete GitLab CI pipeline |
| [`solutions/`](solutions/) | `plan-gate.sh` and `drift-check.sh` for Exercises 2 and 3 |

### Learning Objectives

By the end of this module you will be able to:

- Design a plan-on-PR, apply-on-merge pipeline and explain why the apply must use the **saved** plan.
- Run OpenTofu non-interactively with `-input=false`, `TF_IN_AUTOMATION`, `-detailed-exitcode`, `-lock-timeout` and the plugin cache.
- Explain what a saved plan file contains, why it is sensitive, and when OpenTofu rejects it as stale.
- Build working GitHub Actions and GitLab CI pipelines, including an updating PR comment and GitLab's MR plan widget.
- Replace stored cloud keys with OIDC federation on both platforms.
- Schedule drift detection and choose between a refresh-only and a full plan.
- Promote changes through environments by promoting **code**, not plan files.
- Place policy (Conftest), security (Checkov, Trivy) and cost (Infracost) checks in the pipeline, and compare hosted automation platforms.

### Prerequisites

- [Module 05 — State Management](../05-state-management/05-state-management.md): state, refresh, drift, `-target`.
- [Module 07 — Workspaces](../07-workspaces/07-workspaces.md): workspaces vs. separate state per environment.
- [Module 09 — Backends & Remote State](../09-backends-and-remote-state/09-backends-and-remote-state.md): remote backends, locking, partial configuration and state/plan encryption.
- Basic familiarity with Git pull/merge requests and YAML.

[↑ Back to TOC](#table-of-contents)

---

## Why Automate OpenTofu?

Manual `tofu apply` runs are fast to start but brittle at scale:

| Problem | CI/CD Solution |
|---|---|
| Forgotten plan review | Plan posted on every PR; apply only after approval |
| State drift goes unnoticed | Scheduled drift-detection job |
| Long-lived cloud keys on laptops | OIDC federation: the pipeline gets short-lived credentials per run |
| Inconsistent versions | Pin `tofu` in the pipeline, commit `.terraform.lock.hcl` |
| No audit trail | Pipeline logs + PR history + state versions in the backend |

> **Under the hood:** OpenTofu is entirely CLI-driven — there is no daemon. A CI job installs the binary, gets credentials from the environment, and calls the same commands you run locally. The remote backend's lock is what stops two pipelines from writing the state at the same time.

[↑ Back to TOC](#table-of-contents)

---

## CI/CD Principles for IaC

### The pipeline invariants

1. **Plan before apply** — the apply step runs a *saved* plan that a human (or a policy) has seen.
2. **Separate stages** — `fmt/validate → plan → apply` are distinct jobs with explicit dependencies.
3. **Apply only from the protected branch** — feature branches only plan; `main` applies, behind an approval gate.
4. **Remote state with locking** — a CI runner is thrown away after each job, so a local state file is lost and has no shared lock. Use a remote backend (S3 with `use_lockfile = true`, http, gcs, azurerm …, see [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md)). Never pass `-lock=false` in CI.
5. **One pipeline per state at a time** — the backend lock protects a single command; serialise whole pipelines too (`concurrency:` on GitHub, `resource_group:` on GitLab) so a drift check can't interleave with plan → apply.

### The golden rule

> *"Plan in every PR. Apply only on merge."*

This pattern (popularised by Atlantis) looks like this:

```mermaid
flowchart LR
    PR["Pull request"] --> V["fmt + validate"] --> P["tofu plan -out=tfplan"]
    P --> C["Plan posted as PR comment"]
    C --> R{"Review + merge"}
    R -->|merged to main| P2["tofu plan -out=tfplan<br/>(on the merge commit)"]
    P2 --> G{"Approval gate<br/>(environment)"}
    G -->|approved| A["tofu apply tfplan"]
```

Note that `main` makes **its own** plan on the merge commit. The PR plan was made from the PR branch; after the merge the code (and possibly the state) is different, so that plan is not the one to apply.

[↑ Back to TOC](#table-of-contents)

---

## Pipeline Anatomy

```mermaid
flowchart LR
    I["init<br/>tofu init -input=false"] --> V["validate<br/>tofu fmt -check<br/>tofu validate"]
    V --> P["plan<br/>tofu plan -out=tfplan<br/>-detailed-exitcode"]
    P --> A["apply<br/>tofu apply tfplan<br/>(protected branch + gate)"]
    P --> F[("artefact<br/>tfplan + plan.txt")]
    F --> A
```

### Stage responsibilities

| Stage | Command | Fails on |
|---|---|---|
| `init` | `tofu init -input=false` | Missing provider, bad backend config, lock-file checksum mismatch |
| `validate` | `tofu fmt -check -recursive` + `tofu validate` | Formatting, syntax errors, bad references, type errors |
| `test` (optional) | `tofu test` — see [Module 11](../11-testing/11-testing.md) | Failed assertions |
| `plan` | `tofu plan -out=tfplan -detailed-exitcode` | Provider/API errors, failed conditions, policy checks run on the plan |
| `apply` | `tofu apply tfplan` | Apply errors, lock conflicts, stale plan |

`tofu validate` needs an initialised directory (providers installed). In the validate stage use `tofu init -backend=false` so it doesn't need backend credentials.

[↑ Back to TOC](#table-of-contents)

---

## Running OpenTofu Non-Interactively

| Setting | What it really does |
|---|---|
| `-input=false` / `TF_INPUT=false` | Never prompt. If a value is missing (variable without a default, backend setting) the command **fails** instead of hanging until the job times out. |
| `TF_IN_AUTOMATION=true` | Only adjusts output wording for automation (for example it drops hints that tell you to run `tofu apply` next). It does **not** suppress or answer prompts. |
| `-auto-approve` | Skips the "Enter a value: yes" confirmation of `apply`/`destroy` *without* a plan file. Applying a saved plan never asks, so you don't need it there. |
| `-no-color` | Removes ANSI colour codes — needed for text that goes into PR comments or files. |
| `-detailed-exitcode` | `plan` exit code: **0** no changes, **1** error, **2** changes present. |
| `-lock-timeout=120s` | Wait up to 120 s for the state lock instead of failing at once (another job may hold it briefly). |
| `-parallelism=n` | Number of concurrent resource operations (default 10). Lower it when a provider hits API rate limits. |
| `-refresh=false` | Skip reading remote objects during plan. Faster on large states, but the plan can't see drift — use it only when a recent refresh-only job has run. |
| `-concise` | Drops progress messages such as "Refreshing state…" (added for `plan` in 1.7, extended to `plan`/`apply` in 1.10). Handy for short logs. |
| `-json` / `-json-into=FILE` | `-json` replaces the human output with machine-readable lines. `-json-into=FILE` (1.12) writes the same JSON stream to a file **and** keeps the normal human output on stdout — one run feeds both the log and a tool. |
| `TF_CLI_ARGS_plan="-no-color"` | Extra arguments for one subcommand (`TF_CLI_ARGS` applies to all of them). |

### `-detailed-exitcode` and `set -e`

CI shells usually run with `-e` (exit on the first failing command). Exit code 2 *is* a failure to the shell, so a naive script dies exactly when there are changes to show. Capture the code explicitly:

```bash
set +e
tofu plan -input=false -no-color -detailed-exitcode -out=tfplan
rc=$?
set -e
case "$rc" in
  0) echo "No changes" ;;
  2) echo "Changes present" ;;
  *) echo "Plan failed"; exit 1 ;;
esac
```

(`tofu plan … || rc=$?` with `rc=0` beforehand is the shorter equivalent.) Piping into `tee` hides the exit code unless you use `${PIPESTATUS[0]}` or `set -o pipefail` — another reason to write the plan to a file and print it with `tofu show` afterwards.

### Provider plugin cache

Every job starts empty and `tofu init` downloads the providers again. Point `TF_PLUGIN_CACHE_DIR` at a directory (it must exist) and let the CI system cache it, keyed on the hash of `.terraform.lock.hcl`. Since 1.10 the cache is safe for concurrent `tofu init` runs, and since 1.12 `tofu init` records checksums for all platforms in the lock file, so a lock file created on a Mac works with the cache on a Linux runner. **Commit `.terraform.lock.hcl`**: it pins the exact provider builds the plan was made with.

[↑ Back to TOC](#table-of-contents)

---

## Saved Plans: What's Inside and Why They Go Stale

`tofu plan -out=tfplan` writes a **zip archive**, not just a diff. Listing one made from this module's example (real output):

```text
$ unzip -l tfplan
  Length      Date    Time    Name
---------  ---------- -----   ----
     2536  12-19-2026 06:51   tfplan
      457  12-19-2026 06:51   tfstate
      117  12-19-2026 06:51   tfstate-prev
     1643  12-19-2026 06:51   tfconfig/m-/main.tf
      550  12-19-2026 06:51   tfconfig/m-/outputs.tf
      880  12-19-2026 06:51   tfconfig/m-/variables.tf
     1344  12-19-2026 06:51   tfconfig/m-/versions.tf
       41  12-19-2026 06:51   tfconfig/modules.json
     4243  12-19-2026 06:51   .terraform.lock.hcl
      897  12-19-2026 06:51   tfschemas
 --------                     -------
    12708                     10 files
```

So a plan file holds:

- the **planned changes** and the **variable values** used (`tfplan`),
- the **prior state** and the refreshed state (`tfstate-prev`, `tfstate`),
- a **snapshot of the configuration** and the **dependency lock file**,
- provider schemas.

Consequences:

- **It contains secrets.** Sensitive values are only *masked in the output*; in the state and in the plan file they are stored in **clear text**, unless you configure state and plan encryption ([Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md)). Treat plan artefacts like credentials: short retention, restricted access.
- **It is not portable.** Apply it with the same OpenTofu version, the same provider versions and the same configuration — in practice: the same commit, in a fresh `tofu init` of that commit.
- **It goes stale.** The plan records which state it was made against. If anything writes the state in between (another apply, a `-refresh-only` apply, a `state` command), OpenTofu refuses:

```text
$ tofu apply tfplan
Error: Saved plan is stale

The given plan file can no longer be applied because the state was changed by
another operation after the plan was created.
```

  This is a safety feature: re-run the pipeline to get a fresh plan.

`tofu apply tfplan` applies *exactly* the saved actions, with no re-evaluation. `tofu apply` without a plan computes a new plan at apply time — any change between "review" and "apply" would go through unseen. Since 1.11 you may pass `-var` to `apply tfplan` only for values that the plan marks as ephemeral; you can't change ordinary inputs of a saved plan.

To review a saved plan as text: `tofu show -no-color tfplan`. As JSON (for policy tools): `tofu show -json tfplan`.

[↑ Back to TOC](#table-of-contents)

---

## GitHub Actions Workflow

The complete workflow is in [`examples/.github/workflows/opentofu.yml`](examples/.github/workflows/opentofu.yml). GitHub runs workflows only from the repository root's `.github/workflows/`, so copy it into your own repository and change `TF_DIR` and `defaults.run.working-directory`.

```mermaid
flowchart TB
    subgraph PR["pull_request"]
        v1["validate"] --> p1["plan<br/>comment on PR"]
    end
    subgraph MAIN["push to main"]
        v2["validate"] --> p2["plan<br/>upload tfplan"] --> a2["apply tfplan<br/>environment: production"]
    end
    subgraph SCHED["schedule / workflow_dispatch"]
        d["drift<br/>plan -refresh-only"]
    end
```

Highlights (read the file for the full details):

```yaml
on:
  pull_request:
    branches: [main]
  push:
    branches: [main]
  schedule:
    - cron: "17 2 * * *"      # drift check
  workflow_dispatch:

permissions:
  contents: read              # least privilege; jobs widen it where needed

concurrency:
  group: opentofu-${{ github.event.pull_request.number || github.ref }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}

env:
  TOFU_VERSION: "1.13.12"
  TF_INPUT: "false"
  TF_IN_AUTOMATION: "true"
  TF_PLUGIN_CACHE_DIR: ${{ github.workspace }}/.tofu-plugin-cache
```

The plan step captures the exit code and keeps a text rendering of the saved plan:

```yaml
      - name: tofu plan
        id: plan
        run: |
          set +e
          tofu plan -input=false -no-color -lock-timeout=120s \
            -detailed-exitcode -out=tfplan
          rc=$?
          set -e
          echo "exitcode=${rc}" >> "$GITHUB_OUTPUT"
          if [ "$rc" -eq 1 ]; then exit 1; fi
          tofu show -no-color tfplan > plan.txt
```

The apply job only runs after a merge, only when there are changes, and only after the `production` environment's required reviewers approve. It downloads the plan artefact made in the same run, from the same commit:

```yaml
  apply:
    needs: [plan]
    if: >-
      github.event_name == 'push' &&
      github.ref == 'refs/heads/main' &&
      needs.plan.outputs.exitcode == '2'
    environment: production
```

Design points:

| Point | Why |
|---|---|
| `opentofu/setup-opentofu@v2` with `tofu_wrapper: false` | The wrapper captures stdout/stderr/exit code as step outputs; we handle exit codes ourselves and keep the real `tofu` binary on `PATH`. |
| `pull-requests: write` only on the plan job | It's needed only to post the comment. `id-token: write` is added only where OIDC is used. |
| PR comment **upserted** via `actions/github-script@v9` | The script finds its own earlier comment by a hidden `<!-- opentofu-plan:… -->` marker and updates it, instead of adding a new comment on every push. |
| Plan artefact only when exit code is 2, `retention-days: 5` | It holds secrets in clear text (see above). |
| `concurrency` | Never cancels a run on `main` (an apply killed half-way leaves a held lock and a half-applied change). Note: GitHub keeps only one *pending* run per group, so a third queued run replaces the second. |
| `if: >-` folded scalar for multi-line conditions | A `#` comment inside an `if:` expression is not a YAML comment — it becomes part of the expression and breaks it. Put comments on their own lines above. |
| PRs from forks | They get a read-only token and no secrets, so plan (and commenting) fails for them. Don't "fix" this with `pull_request_target` plus checking out the fork's code: that runs untrusted code with your secrets. |

Lint any workflow before you push it. [actionlint](https://github.com/rhysd/actionlint) catches expression, context and permission mistakes, and runs `shellcheck` on every `run:` block. Its official image (which includes shellcheck) reads the workflow from stdin, so no bind mount is needed:

```bash
cd modules/10-cicd-integration/examples
podman run --rm -i docker.io/rhysd/actionlint:latest -no-color - < .github/workflows/opentofu.yml
```

No output and exit code 0 means the workflow is clean. A `#` comment inside the multi-line `if:` of the apply job, for example, is reported as:

```text
<stdin>:227:112: got unexpected character '#' while lexing expression, expecting 'a'..'z', 'A'..'Z', '_', '0'..'9', ''', '}', '(', ')', '[', ']', '.', '!', '<', '>', '=', '&', '|', '*', ',', ' ' [expression]
```

[↑ Back to TOC](#table-of-contents)

---

## GitLab CI Workflow

The complete pipeline is in [`examples/.gitlab-ci.yml`](examples/.gitlab-ci.yml) (copy it to your repository root as `.gitlab-ci.yml`). Key parts:

```yaml
default:
  image:
    name: ghcr.io/opentofu/opentofu:${TOFU_VERSION}
    entrypoint: [""]          # the image's ENTRYPOINT is `tofu`; GitLab needs a shell
```

The official image is Alpine-based (verified for `1.13.12`: Alpine 3.20 with `apk`, `bash` and `git`, but **no `jq`**). Since OpenTofu 1.10 it is not meant to be used as a *base image* in a `FROM` line — use the `-minimal` tag with `COPY --from` for that — but as a CI job image it works as-is.

GitLab's merge-request widget does **not** read the plan text. `artifacts:reports:terraform` expects a small JSON summary `{"create": N, "update": N, "delete": N}`, produced from the JSON plan:

```yaml
  script:
    - apk add --no-cache jq >/dev/null
    - tofu init -input=false -no-color
    - |
      set +e
      tofu plan -input=false -no-color -lock-timeout=120s -detailed-exitcode -out=tfplan
      rc=$?
      set -e
      if [ "$rc" -eq 1 ]; then exit 1; fi
    - |
      set -o pipefail
      tofu show -json tfplan | jq -r '([.resource_changes[]?.change.actions?] | flatten)
        | {"create": (map(select(. == "create")) | length),
           "update": (map(select(. == "update")) | length),
           "delete": (map(select(. == "delete")) | length)}' > plan-summary.json
  artifacts:
    paths: [ "${TF_DIR}/tfplan", "${TF_DIR}/plan.txt" ]
    reports:
      terraform: ${TF_DIR}/plan-summary.json
```

Run against this module's example with `app_version` and `resource_count` changed, the summary matches the plan (real output):

```text
{
  "create": 4,
  "update": 0,
  "delete": 5
}
Plan: 4 to add, 0 to change, 5 to destroy.
```

(A replacement counts as one create plus one delete.) `set -o pipefail` matters: without it a failing `tofu show` would be hidden by a successful `jq`.

Other points:

- **State:** GitLab-managed state uses the `http` backend. The pipeline sets `TF_HTTP_ADDRESS`, `TF_HTTP_LOCK_ADDRESS`, `TF_HTTP_UNLOCK_ADDRESS`, the lock methods, `TF_HTTP_USERNAME=gitlab-ci-token` and `TF_HTTP_PASSWORD=$CI_JOB_TOKEN`; the configuration only needs `backend "http" {}`.
- **Apply** is `when: manual` in `environment: production`; protect that environment to control who may run it. `needs: [plan]` downloads the saved plan.
- **`resource_group`** makes GitLab run only one plan/apply/drift job for that state at a time.
- **OpenTofu CI/CD component:** instead of maintaining all this yourself you can `include` GitLab's component, which ships a `gitlab-tofu` wrapper and images and configures the MR report for you:

  ```yaml
  include:
    - component: $CI_SERVER_FQDN/components/opentofu/validate-plan-apply@<VERSION>
  ```

  See <https://gitlab.com/components/opentofu> for the current version and inputs.

[↑ Back to TOC](#table-of-contents)

---

## Credentials and OIDC

### What must never appear in `.tf` files, variables files in Git, or logs

- Cloud provider credentials (`AWS_ACCESS_KEY_ID`, client secrets, service account keys)
- Backend tokens and state/plan encryption passphrases
- Secrets you pass into resources (use ephemeral values and write-only attributes where the provider supports them)

### Injection patterns (best → worst)

| Pattern | How | Notes |
|---|---|---|
| **OIDC / workload identity federation** | CI issues a signed, short-lived token; the cloud exchanges it for temporary credentials | No stored cloud secret at all. Best. |
| CI secret store → env var | `TF_VAR_db_pass: ${{ secrets.DB_PASS }}` | Masked in logs; still a long-lived secret to rotate |
| Secrets manager at run time | Vault / cloud secret manager read by a data source or ephemeral resource | Short-lived; the value can still reach state unless it's ephemeral or write-only |
| Variables file stored as a CI file variable | Written to disk for the job | Acceptable; delete after use |
| Plaintext in `.tf` / committed `.tfvars` | ❌ Never | ❌ |

`TF_VAR_name` environment variables are read like `-var` values (lower precedence than variable files and `-var`; see [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md)). Marking a variable `sensitive = true` only hides it in CLI output: **the value is still stored in clear text in state and plan files** unless you configure state and plan encryption ([Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md)), or the value never reaches state (ephemeral variables/resources and write-only attributes, OpenTofu 1.11+).

### OIDC on GitHub Actions

The job needs `id-token: write`; the cloud side needs a trust policy that accepts tokens for *this* repository (and ideally only `refs/heads/main` or the `production` environment for the apply role).

```yaml
    permissions:
      contents: read
      id-token: write          # allow this job to request an OIDC token
    steps:
      # AWS
      - uses: aws-actions/configure-aws-credentials@v6
        with:
          role-to-assume: ${{ vars.AWS_APPLY_ROLE_ARN }}
          aws-region: eu-west-1
      # or Azure (the azurerm provider/backend also need ARM_USE_OIDC=true)
      - uses: azure/login@v3
        with:
          client-id: ${{ vars.AZURE_CLIENT_ID }}
          tenant-id: ${{ vars.AZURE_TENANT_ID }}
          subscription-id: ${{ vars.AZURE_SUBSCRIPTION_ID }}
```

Role ARNs and client IDs are identifiers, not secrets — repository *variables* (`vars.*`) are fine. Use a **read-only role for plan** and a **write role for apply**, and restrict the write role's trust policy to the protected environment.

### OIDC on GitLab CI

```yaml
plan:
  id_tokens:
    AWS_OIDC_TOKEN:
      aud: sts.amazonaws.com
  script:
    - echo "$AWS_OIDC_TOKEN" > "$CI_BUILDS_DIR/web-identity-token"
    - export AWS_ROLE_ARN="$PLAN_ROLE_ARN"
    - export AWS_WEB_IDENTITY_TOKEN_FILE="$CI_BUILDS_DIR/web-identity-token"
    - tofu init -input=false && tofu plan -input=false -out=tfplan
```

`id_tokens` creates the named variable holding a JWT with the given audience; the AWS SDK used by the provider exchanges it via `AssumeRoleWithWebIdentity`.

[↑ Back to TOC](#table-of-contents)

---

## Policy, Security and Cost Checks

The JSON form of the saved plan (`tofu show -json tfplan`) is the natural input for checks that run between plan and apply. Typical steps, all optional:

| Tool | Checks | Typical CI step |
|---|---|---|
| [Conftest](https://www.conftest.dev/) (OPA/Rego) | Your own rules on the planned changes ("no public buckets", "tags required", "no deletes in prod") | `tofu show -json tfplan > plan.json && conftest test plan.json` |
| [Checkov](https://www.checkov.io/) | Built-in security/compliance rules on code or plan JSON | `checkov -d .` or `checkov -f plan.json` |
| [Trivy](https://trivy.dev/) | Misconfiguration scanning of IaC (successor to tfsec) | `trivy config .` |
| [Infracost](https://www.infracost.io/docs/) | Cost estimate and cost diff, posted on the PR | `infracost breakdown --path plan.json` |

Run them in the plan job, fail the job on a hard policy violation, and post the results next to the plan comment. HashiCorp Sentinel is tied to HCP Terraform/Terraform Enterprise and is not an option for OpenTofu pipelines. The full treatment — writing Rego policies against plan JSON, supply-chain controls and scanners — is in [Module 15 — Security & Policy as Code](../15-security-and-policy/15-security-and-policy.md).

[↑ Back to TOC](#table-of-contents)

---

## Drift Detection Jobs

Drift is a difference between what the state records and what really exists. Common causes: manual console changes during an incident, other tools changing the same resources, provider-side defaults. [Module 05](../05-state-management/05-state-management.md) explains how refresh finds it; in CI you run the check on a **schedule**:

```yaml
on:
  schedule:
    - cron: "17 2 * * *"     # 02:17 UTC every night
  workflow_dispatch:          # and on demand
```

The drift job must be guarded by `if: github.event_name == 'schedule' || github.event_name == 'workflow_dispatch'` (GitLab: `rules: - if: $CI_PIPELINE_SOURCE == "schedule"`), and the trigger must exist in `on:` — a job that checks for `schedule` in a workflow without a `schedule:` trigger never runs.

### Refresh-only plan vs. full plan

| Command | Exits 2 when … | Use it for |
|---|---|---|
| `tofu plan -refresh-only -detailed-exitcode` | real objects differ from the state (changed or deleted outside OpenTofu) | Pure drift detection: "did someone touch prod?" |
| `tofu plan -detailed-exitcode` | drift **or** the configuration on `main` has changes not yet applied | "Is reality equal to `main`?" — also catches a merged-but-never-applied change |

Real output of a refresh-only drift check on the example after deleting `svc-01.json` by hand (trimmed):

```text
Note: Objects have changed outside of OpenTofu

OpenTofu detected the following changes made outside of OpenTofu since the
last "tofu apply" which may have affected this plan:

  # local_file.deployment["svc-01"] has been deleted
  - resource "local_file" "deployment" {
      ...
    }

This is a refresh-only plan, so OpenTofu will not take any actions to undo
these.
```

### Remediation options

| Situation | Action |
|---|---|
| The manual change was right (an incident fix) | Update the code to match, or `tofu apply -refresh-only` to accept the new values into state |
| The drift must be reverted | A normal `tofu plan`/`apply` through the pipeline puts reality back to the configuration |
| Only one resource is affected and you must act fast | `-target` (see [Module 05](../05-state-management/05-state-management.md)) — an exception, not a routine |

A drift job should make noise: fail the run (red runs trigger notifications), write the plan to the job summary, or open an issue.

[↑ Back to TOC](#table-of-contents)

---

## Environment Promotion

**Promote code, not plans.** A plan file is bound to one state (and is stale as soon as that state changes), so a plan made for `dev` can never be applied to `prod`. What moves from environment to environment is a **commit or tag**; each environment makes and reviews its *own* plan from it.

```mermaid
flowchart LR
    C["commit / tag v1.4.0"] --> PD["plan dev"] --> AD["apply dev<br/>(automatic)"]
    AD -->|tests pass| PS["plan staging"] --> AS["apply staging<br/>(automatic)"]
    AS -->|smoke tests pass| PP["plan prod"] --> G{"manual approval"} --> AP["apply prod"]
```

Each environment needs its own state. You can use separate backend keys per environment (`tofu init -backend-config="key=prod/terraform.tfstate"`), separate root modules per environment, or workspaces. [Module 07](../07-workspaces/07-workspaces.md) compares these; for strict isolation (different credentials, different approvers) separate state locations per environment are usually preferred over workspaces in one backend. In a pipeline, also give each environment its own `environment:` (GitHub) / `environment:` + protected environment (GitLab) so approvals and credentials are scoped per environment.

[↑ Back to TOC](#table-of-contents)

---

## Automation Platforms

Instead of hand-written pipelines you can use a tool or service built for IaC pull-request workflows. Features and pricing change often — check each vendor's current documentation.

| Tool | Model | OpenTofu | Notes |
|---|---|---|---|
| Hand-written CI (this module) | Your CI runners | Yes | Full control; you maintain locking, comments, approvals |
| [Atlantis](https://www.runatlantis.io/) | Self-hosted server, PR comments (`atlantis plan` / `atlantis apply`) | Yes, `terraform_distribution: opentofu` per project (Atlantis 0.33+) | Open source; locks per directory/workspace |
| [Digger](https://github.com/diggerhq/digger) | Runs plan/apply inside your existing CI | Advertises OpenTofu support | Open-source core |
| [Terrateam](https://terrateam.io/) | GitHub app, runs in GitHub Actions | Advertises OpenTofu support | |
| [Spacelift](https://spacelift.io/), [env0](https://www.env0.com/), [Scalr](https://scalr.com/) | Hosted IaC platforms (SaaS, runners can be self-hosted) | Advertise OpenTofu support | Policy, drift, cost, RBAC built in. Spacelift and env0 were among the founding backers of OpenTofu |
| HCP Terraform / Terraform Enterprise | HashiCorp's hosted platform | **No** — runs Terraform only | OpenTofu can't be selected as the engine |

### Minimal `atlantis.yaml` using OpenTofu

```yaml
# atlantis.yaml (repository root)
version: 3
projects:
  - name: cicd-demo
    dir: modules/10-cicd-integration/examples
    terraform_distribution: opentofu   # use tofu instead of terraform
    # terraform_version: omitted -> Atlantis resolves the version constraint
    # (">= 1.13.0") against OpenTofu releases
    autoplan:
      enabled: true
      when_modified: ["*.tf", "*.tofu", ".terraform.lock.hcl"]
```

Atlantis comments the plan on the PR; a reviewer types `atlantis apply` after approval. Some keys (custom `workflow`s, `apply_requirements`) are restricted and must be allowed in the server-side repo config.

[↑ Back to TOC](#table-of-contents)

---

## Shift Left: Local Checks Before CI

The cheapest failure is the one that never reaches CI. Run the same checks locally:

- **pre-commit hooks** — [pre-commit](https://pre-commit.com/) with [pre-commit-terraform](https://github.com/antonbabenko/pre-commit-terraform) runs `fmt`, `validate`, TFLint, docs generation and scanners on each commit (its hooks can be pointed at the `tofu` binary; see its README).
- **terraform-docs** — [terraform-docs](https://terraform-docs.io/) generates the inputs/outputs tables of a module README from the code, so docs don't drift from variables.
- **Editor support / LSP** — [tofu-ls](https://github.com/opentofu/tofu-ls), the OpenTofu language server, gives completion, hover docs and validation in editors that speak LSP (VS Code, Neovim, …).
- **`tofu test`** — run unit tests locally before pushing ([Module 11](../11-testing/11-testing.md)).

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Run the commands wherever you installed `tofu` in [Module 02](../02-installation/02-installation.md) (or in a container, as shown there). The example writes into `/tmp/tofu-cicd-demo/<environment>/`.

### Exercise 1 — Easy: Validate stage (local simulation)

**Goal:** Run the validate stage of a pipeline by hand.

```bash
cd modules/10-cicd-integration/examples
tofu init -backend=false -input=false
tofu fmt -check -recursive
tofu validate
echo "Validate stage: PASSED"
```

**Challenge:** Break the formatting of `main.tf` (e.g. misalign an `=`), and separately introduce a reference to an undeclared variable. Which command catches which problem? Fix both and re-run. Then lint the workflow file with actionlint as shown in [GitHub Actions Workflow](#github-actions-workflow), add a `# comment` at the end of a line inside the apply job's `if: >-` condition, and see actionlint reject it.

---

### Exercise 2 — Medium: Plan/apply gate

**Goal:** Implement plan → human review → apply of the saved plan, handling `-detailed-exitcode` correctly.

```bash
cd modules/10-cicd-integration/examples
tofu init -input=false

# Step 1: plan and save (capture the exit code; don't let 2 abort the script)
rc=0
tofu plan -input=false -detailed-exitcode -out=tfplan || rc=$?
echo "Plan exit code: $rc"   # 0 = no changes, 1 = error, 2 = changes

# Step 2: review the plan (the human step)
tofu show tfplan

# Step 3: apply exactly that plan, only if there are changes and you approve
if [ "$rc" -eq 2 ]; then
  read -r -p "Apply these changes? (yes/no): " confirm
  [ "$confirm" = "yes" ] && tofu apply tfplan
fi
```

**Challenge:**
1. Export `TF_VAR_resource_count=5` and re-run: the plan shows two new files without any `.tf` change.
2. Make a plan, then change the state with a different apply (`tofu apply -auto-approve -var app_version=9.9.9`), then try `tofu apply tfplan`. You should get `Error: Saved plan is stale`.

A scripted version that also works unattended (`APPROVE=yes`) is in [`solutions/ex2/plan-gate.sh`](solutions/ex2/plan-gate.sh).

---

### Exercise 3 — Hard: Drift detection

**Goal:** Simulate drift and build a detection + remediation flow.

```bash
cd modules/10-cicd-integration/examples
tofu init -input=false && tofu apply -auto-approve -input=false

# Simulate drift: delete a managed file outside of OpenTofu
rm /tmp/tofu-cicd-demo/dev/svc-01.json

# Detect drift
rc=0; tofu plan -refresh-only -detailed-exitcode -input=false || rc=$?
echo "Exit: $rc"     # 2: OpenTofu saw that svc-01.json was deleted

# Option A: revert the drift (recreate the file)
tofu apply -auto-approve -input=false

# Option B: accept the drift (record the deletion in state, recreate nothing)
# tofu apply -refresh-only -auto-approve -input=false

# Verify
rc=0; tofu plan -detailed-exitcode -input=false || rc=$?; echo "Exit: $rc"
```

After option A the final check exits 0. After option B it exits 2 again — the configuration still wants `svc-01`, so a full plan proposes to create it while a refresh-only plan reports no drift. That's the difference between the two checks.

**Challenge:** Write `drift-check.sh` that:
1. runs `tofu plan -refresh-only -detailed-exitcode`,
2. exits 0 if there is no drift,
3. prints a formatted drift report (which resources changed, and how) on exit code 2,
4. exits non-zero for CI (2 for drift, 1 for errors).

One solution: [`solutions/ex3/drift-check.sh`](solutions/ex3/drift-check.sh) (with `--full` for a full plan).

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. Why must the apply job use `tofu apply tfplan` instead of `tofu apply -auto-approve`?
   <details><summary>Answer</summary>

   `apply` without a plan file computes a **new** plan at apply time and applies it. Anything that changed between the review and the apply (code, state, real infrastructure) would be applied without anyone seeing it. A saved plan applies exactly the reviewed actions, and OpenTofu refuses it as stale if the state changed in between.
   </details>

2. A plan step runs `tofu plan -detailed-exitcode -out=tfplan` in a shell with `set -e`. Why does the job fail exactly when there are changes, and how do you fix it?
   <details><summary>Answer</summary>

   Exit code 2 means "changes present", but to the shell any non-zero code is a failure, so `-e` aborts the step. Capture the code (`set +e` … `rc=$?` … `set -e`, or `rc=0; tofu plan … || rc=$?`) and treat only 1 as an error.
   </details>

3. Does `TF_IN_AUTOMATION=true` stop OpenTofu from waiting for input?
   <details><summary>Answer</summary>

   No. It only changes output wording for automation. Use `-input=false` or `TF_INPUT=false` so that a missing value makes the command fail instead of hanging.
   </details>

4. Name three things a saved plan file contains, and say why it must be treated as a secret.
   <details><summary>Answer</summary>

   The planned changes with the variable values, the prior and refreshed state, a snapshot of the configuration and the dependency lock file (plus provider schemas). Sensitive values are stored there in clear text — `sensitive` only masks output — unless plan encryption is configured.
   </details>

5. What is the difference between a drift job using `plan -refresh-only -detailed-exitcode` and one using a plain `plan -detailed-exitcode`?
   <details><summary>Answer</summary>

   The refresh-only plan exits 2 only when real objects differ from the state (changes made outside OpenTofu). The full plan also exits 2 when the configuration has changes that were never applied, so it answers "does reality match `main`?" rather than "did someone touch it?".
   </details>

6. Why can't you apply the plan you made for `staging` to `prod`, and what do you promote instead?
   <details><summary>Answer</summary>

   A plan is bound to the state (and configuration and provider versions) it was made from; for another environment's state it is invalid, and even for the same state it goes stale after any write. You promote the **code** (a commit or tag); each environment makes and reviews its own plan.
   </details>

7. What does GitLab's `artifacts:reports:terraform` expect, and why does the job need `entrypoint: [""]`?
   <details><summary>Answer</summary>

   A JSON summary `{"create": N, "update": N, "delete": N}` (built with `tofu show -json tfplan | jq …`), not the plan text. The official image's ENTRYPOINT is `tofu`; GitLab needs to start a shell to run the script, so the entrypoint is reset.
   </details>

8. What does OIDC replace in a pipeline, and what permission does a GitHub job need to use it?
   <details><summary>Answer</summary>

   It replaces long-lived cloud access keys stored as CI secrets with short-lived credentials obtained per run by exchanging a signed CI token. The job needs `permissions: id-token: write` (GitLab: an `id_tokens:` entry).
   </details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu `plan` command — planning options](https://opentofu.org/docs/cli/commands/plan/)
- [OpenTofu environment variables (`TF_INPUT`, `TF_IN_AUTOMATION`, `TF_CLI_ARGS`, `TF_PLUGIN_CACHE_DIR`)](https://opentofu.org/docs/cli/config/environment-variables/)
- [OpenTofu CLI configuration file (plugin cache)](https://opentofu.org/docs/cli/config/config-file/)
- [OpenTofu state and plan encryption](https://opentofu.org/docs/language/state/encryption/)
- [opentofu/setup-opentofu GitHub Action](https://github.com/opentofu/setup-opentofu)
- [GitHub — OpenID Connect in GitHub Actions](https://docs.github.com/en/actions/concepts/security/openid-connect)
- [GitLab — OpenTofu state](https://docs.gitlab.com/user/infrastructure/iac/terraform_state/)
- [GitLab — Show plan output in merge requests](https://docs.gitlab.com/user/infrastructure/iac/mr_integration/)
- [GitLab — OpenTofu CI/CD component](https://gitlab.com/components/opentofu)
- [GitLab — OIDC ID token authentication](https://docs.gitlab.com/ci/secrets/id_token_authentication/)
- [Atlantis — repo-level `atlantis.yaml`](https://www.runatlantis.io/docs/repo-level-atlantis-yaml.html)

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key point |
|---|---|
| Golden rule | Plan on every PR; apply on merge, from the merge commit, behind an approval gate |
| Saved plan | Zip with config snapshot, state, lock file and all values in clear text; apply it unchanged; "Saved plan is stale" if state moved |
| Non-interactive | `-input=false`/`TF_INPUT=false` stops prompts; `TF_IN_AUTOMATION` only rewords output |
| Exit codes | `-detailed-exitcode`: 0 none, 1 error, 2 changes — capture it under `set -e` |
| State | Remote backend with locking is mandatory in CI; serialise pipelines per state |
| GitHub Actions | `setup-opentofu@v2`, least-privilege `permissions`, upserted PR comment, `environment` gate, plugin cache |
| GitLab CI | `entrypoint: [""]`, JSON summary for `reports:terraform`, manual apply, `resource_group`, OpenTofu component |
| Credentials | OIDC (`id-token: write` / `id_tokens`) over stored keys; separate plan and apply roles |
| Drift | Scheduled job; refresh-only = touched outside OpenTofu, full plan = reality ≠ `main` |
| Promotion | Promote code (commit/tag), never plan files |
| Extras | Conftest/Checkov/Trivy/Infracost on plan JSON; Atlantis and hosted platforms; pre-commit, terraform-docs, tofu-ls |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 11 — Testing](../11-testing/11-testing.md)**

Write automated tests for your modules with `tofu test`, mock providers and assertions — and run them in the pipeline you just built.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
