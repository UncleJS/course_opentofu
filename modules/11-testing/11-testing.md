<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 11 — Testing

[![Module](https://img.shields.io/badge/module-11%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Advanced-red?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-120%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

> Write real tests for your OpenTofu modules with the native `tofu test` framework, then add linting and external tools where they pay off.

---

## Table of Contents

- [Overview](#overview)
  - [Learning Objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [Why Test Infrastructure Code?](#why-test-infrastructure-code)
- [The Test Pyramid](#the-test-pyramid)
- [How `tofu test` Works](#how-tofu-test-works)
  - [Key terms](#key-terms)
  - [Lifecycle](#lifecycle)
- [Test File Anatomy](#test-file-anatomy)
  - [File discovery and naming](#file-discovery-and-naming)
- [Running Tests](#running-tests)
  - [CLI flags](#cli-flags)
- [Assertions That Mean Something](#assertions-that-mean-something)
  - [Contract tests](#contract-tests)
- [Testing Failures with `expect_failures`](#testing-failures-with-expect_failures)
  - [Variable validation](#variable-validation)
  - [`check` blocks](#check-blocks)
  - [Pre- and postconditions](#pre--and-postconditions)
- [Multi-Step Scenarios](#multi-step-scenarios)
  - [Passing values between runs](#passing-values-between-runs)
  - [`plan_options`](#plan_options)
- [Mocks and Overrides](#mocks-and-overrides)
  - [`mock_provider` with defaults](#mock_provider-with-defaults)
  - [`override_resource`, `override_data`, `override_module`](#override_resource-override_data-override_module)
- [Testing Other Modules](#testing-other-modules)
  - [Unit vs integration in module terms](#unit-vs-integration-in-module-terms)
- [Beyond `tofu test`: tflint, Terratest, Policy](#beyond-tofu-test-tflint-terratest-policy)
  - [tflint](#tflint)
  - [Terratest](#terratest)
  - [Policy as code](#policy-as-code)
- [Testing in CI](#testing-in-ci)
  - [What to test, and when](#what-to-test-and-when)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Run and extend the example tests](#exercise-1--easy-run-and-extend-the-example-tests)
  - [Exercise 2 — Medium: Test a module from scratch](#exercise-2--medium-test-a-module-from-scratch)
  - [Exercise 3 — Hard: CI-style test runner](#exercise-3--hard-ci-style-test-runner)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Infrastructure code breaks like any other code, and the cost of a bug is a broken environment rather than a red unit test. OpenTofu ships its own test framework, `tofu test`, which runs plans and applies against your configuration and checks the results with assertions. Since 1.8 it can also replace providers with mocks, so most tests never touch real infrastructure.

This module works with a small example in [`examples/`](examples/): a `random_id`, a set of `local_file` service configs, variable validations, a resource postcondition and a `check` block, plus **29 tests in 7 files** under [`examples/tests/`](examples/tests/).

### Learning Objectives

By the end of this module you will be able to:

- Explain what each layer of the infrastructure test pyramid catches and what it costs
- Write `.tftest.hcl` files with `run`, `assert`, `variables`, `command` and `plan_options`
- Prove that validations, pre/postconditions and `check` blocks fire, using `expect_failures`
- Chain runs with `run.<name>.<output>` and understand the shared state and cleanup order
- Replace providers, resources, data sources and modules with `mock_provider` and `override_*` blocks, including the 1.13 instance and wildcard targets
- Test a different module from the same test file with `run { module { source = "..." } }`
- Know where tflint, Terratest and policy-as-code fit, and run `tofu test` in CI

### Prerequisites

- [Module 04 — Variables & Outputs](../04-variables-and-outputs/04-variables-and-outputs.md) (validation blocks)
- [Module 05 — State Management](../05-state-management/05-state-management.md) (`-replace`, refresh-only plans)
- [Module 06 — Modules](../06-modules/06-modules.md) (the `file-generator` child module tested here)
- [Module 10 — CI/CD Integration](../10-cicd-integration/10-cicd-integration.md) (the pipeline we add a test job to)

[↑ Back to TOC](#table-of-contents)

---

## Why Test Infrastructure Code?

| Bug type | Example | Caught by |
|---|---|---|
| Formatting / syntax | Missing `}`, unformatted file | `tofu fmt -check`, `tofu validate` |
| Provider misuse, bad practice | Deprecated argument, unpinned provider | tflint |
| Logic error | Wrong `for_each` key, wrong output reference | `tofu test` (plan or mocked apply) |
| Contract violation | Output changes type or key format | `tofu test` contract tests |
| Regression | Refactor breaks existing behaviour | `tofu test` in CI |
| Real-world behaviour | Service unreachable after apply | `tofu test` with `command = apply`, Terratest |
| Policy violation | Resource missing a required tag | Policy as code (OPA/Conftest), see module 15 |

> **Under the hood:** `tofu test` has been generally available since OpenTofu 1.6 (it came with the Terraform 1.6 code base OpenTofu forked from). Each `.tftest.hcl` file is a test suite and each `run` block is a test case. Runs with `command = apply` (the default) create **real** resources; `tofu test` destroys them again at the end of each file.

[↑ Back to TOC](#table-of-contents)

---

## The Test Pyramid

Cheap, fast checks go at the bottom and run on every commit. Slow tests that create real infrastructure go at the top and run less often.

```mermaid
flowchart BT
    A["Static checks<br/>tofu fmt -check · tofu validate<br/>seconds, every commit"]
    B["Linting<br/>tflint (+ provider rulesets)<br/>seconds, every commit"]
    C["Unit tests<br/>tofu test: command = plan, mock_provider<br/>seconds, every commit"]
    D["Integration tests<br/>tofu test: command = apply on real providers<br/>minutes, every PR or nightly"]
    E["End-to-end tests<br/>Terratest / scripts that call the deployed system<br/>minutes to hours, nightly or pre-release"]
    A --> B --> C --> D --> E
```

| Layer | Tool | Creates real resources? | Typical trigger |
|---|---|---|---|
| Static | `tofu fmt -check`, `tofu validate` | No | Every commit / pre-commit hook |
| Lint | tflint | No | Every commit |
| Unit | `tofu test` with `command = plan` or mocks | No | Every commit |
| Integration | `tofu test` with `command = apply` | Yes (destroyed per file) | Every PR, or nightly for slow stacks |
| End-to-end | Terratest, smoke-test scripts | Yes | Nightly, before release |

Policy checks (OPA/Conftest on `tofu show -json` plans) run beside this pyramid; they're covered in [Module 15 — Security & Policy](../15-security-and-policy/15-security-and-policy.md).

[↑ Back to TOC](#table-of-contents)

---

## How `tofu test` Works

### Key terms

| Term | Meaning |
|---|---|
| **Test file** | A `*.tftest.hcl` (or `*.tofutest.hcl`) file; one suite with its own state |
| **`run` block** | One test case: a plan, or a plan + apply, followed by assertions |
| **`assert` block** | A `condition` that must be true, plus an `error_message` |
| **`variables` block** | Input values, at file level (all runs) or inside a `run` |
| **`command`** | `apply` (default) or `plan` |
| **`expect_failures`** | Checkable objects that **must** fail in this run |
| **`mock_provider`** | A fake provider: no API calls, generated values (1.8+) |
| **`override_*`** | Fixed values for one resource, data source or module call (1.8+) |

### Lifecycle

```mermaid
flowchart TD
    start([tofu test]) --> files{Next test file?}
    files -- yes --> runs{Next run block?}
    runs -- yes --> plan[plan the module under test]
    plan --> cmd{command}
    cmd -- plan --> assert[evaluate assert blocks<br/>and expect_failures]
    cmd -- apply --> apply[apply, update this file's state] --> assert
    assert --> runs
    runs -- no --> destroy[destroy everything created by this file<br/>in reverse run order]
    destroy --> files
    files -- no --> report([report pass / fail / skip])
```

- Files run one after another, in alphabetical order; runs inside a file run in the order they are written.
- All runs in a file that test the same module share **one state**. A later `run` sees what earlier runs created, which is how you write create → change → verify scenarios.
- When a run fails, the remaining runs in that file are reported as `skip`, but cleanup still happens.
- At the end of each file, OpenTofu destroys what the file created, in reverse run order (since 1.7). If cleanup fails, it writes the leftover state to a file so you can clean up by hand.

[↑ Back to TOC](#table-of-contents)

---

## Test File Anatomy

This is [`examples/tests/basic.tftest.hcl`](examples/tests/basic.tftest.hcl), shortened:

```hcl
# Variable values for ALL run blocks in this file
variables {
  project_name = "test-project"
  environment  = "dev"
  output_dir   = "/tmp/tofu-test-module11"
  file_count   = 2
}

# Plan only: fast, nothing is created
run "plan_succeeds_with_defaults" {
  command = plan

  assert {
    condition     = var.environment == "dev"
    error_message = "environment variable should be 'dev'"
  }
}

# Apply (the default): real files are written, then destroyed at the end of the file
run "creates_correct_file_count" {
  command = apply

  assert {
    condition     = output.service_count == 2
    error_message = "expected 2 service files, got ${output.service_count}"
  }

  assert {
    condition     = length(output.service_paths) == 2
    error_message = "service_paths map should have exactly 2 entries"
  }
}

# Per-run override of one variable
run "environment_output_matches_variable" {
  variables {
    environment = "staging"
  }

  assert {
    condition     = output.environment == "staging"
    error_message = "output.environment should equal the input variable"
  }
}

# Negative test: the validation block must reject this value
run "rejects_file_count_zero" {
  command = plan

  variables {
    file_count = 0 # minimum is 1
  }

  expect_failures = [var.file_count]
}
```

What an assertion can reference depends on the run:

| Reference | Available |
|---|---|
| `var.<name>` | Always: module variables and test-only variables set in `variables` blocks |
| `output.<name>` | After the run; values only known after apply are unknown in `command = plan` |
| `<resource>.<name>.<attr>`, `data.…`, `module.<name>.<output>` | Objects of the module under test |
| `run.<name>.<output>` | Only in `variables` blocks (and, since 1.10, `provider` blocks) of later runs |

### File discovery and naming

- `tofu test` looks for test files in the root module directory **and** in `tests/`. Change the second with `-test-directory`.
- Extensions: `.tftest.hcl` (shared with Terraform), `.tofutest.hcl` (OpenTofu only), and the JSON forms `.tftest.json` / `.tofutest.json`.
- If `main.tftest.hcl` and `main.tofutest.hcl` sit side by side, **only the `.tofutest.hcl` file is loaded**. Module authors who support both tools use this to ship OpenTofu-specific tests (for example, tests that use 1.13 wildcard overrides) next to Terraform-compatible ones.
- Run names must not contain spaces (enforced since 1.8).
- Other files in `tests/` (like the fixture modules in `tests/fixtures/`) are ignored by discovery; only test files are loaded.

[↑ Back to TOC](#table-of-contents)

---

## Running Tests

```bash
cd modules/11-testing/examples
tofu init            # also installs modules referenced from test files
tofu test
```

Real output (OpenTofu 1.13.12):

```text
tests/advanced.tftest.hcl... pass
  run "minimum_file_count"... pass
  run "maximum_file_count"... pass
  run "custom_tags_accepted"... pass
  run "prod_environment_accepted"... pass
  run "service_paths_naming_convention"... pass
tests/basic.tftest.hcl... pass
  run "plan_succeeds_with_defaults"... pass
  run "creates_correct_file_count"... pass
  run "project_id_is_valid_hex"... pass
  run "environment_output_matches_variable"... pass
  run "rejects_invalid_environment"... pass
  run "rejects_short_project_name"... pass
  run "rejects_file_count_zero"... pass
  run "prod_with_one_service_fails_check"... pass
tests/contract.tftest.hcl... pass
  run "output_contract"... pass
tests/fixtures.tftest.hcl... pass
  run "mock_data_defaults"... pass
  run "override_data_in_one_run"... pass
  run "override_module_outputs"... pass
tests/mocks.tftest.hcl... pass
  run "mocked_apply_is_deterministic"... pass
  run "override_single_instance"... pass
  run "override_all_instances"... pass
  run "postcondition_rejects_bad_hex"... pass
tests/module_file_generator.tftest.hcl... pass
  run "file_generator_creates_files"... pass
  run "file_generator_rejects_empty_map"... pass
  run "read_back_generated_file"... pass
tests/workflow.tftest.hcl... pass
  run "create"... pass
  run "id_is_stable"... pass
  run "reuse_previous_output"... pass
  run "force_new_project_id"... pass
  run "no_drift"... pass

Success! 29 passed, 0 failed.
```

### CLI flags

| Flag | Effect |
|---|---|
| `-filter=tests/basic.tftest.hcl` | Run only this file. Repeat the flag for several files. The path includes the test directory. |
| `-test-directory=path` | Look for tests here instead of `tests/` (relative to the current directory) |
| `-var 'k=v'`, `-var-file=f.tfvars` | Set root module variables, as for `plan` |
| `-verbose` | Print the plan or state of every run |
| `-json` | Machine-readable output (one JSON object per line) |
| `-json-into=out.json` | Human output on screen **and** JSON into a file (1.12+) |
| `-no-color` | No ANSI colours (logs, CI) |

```bash
# Two files only
tofu test -filter=tests/mocks.tftest.hcl -filter=tests/contract.tftest.hcl

# Tests kept elsewhere: the exercise 1 solution runs against this example
tofu test -test-directory=../solutions/ex1

# Machine-readable summary for CI dashboards
tofu test -json | jq -c 'select(.type == "test_summary") | .test_summary'
# {"status":"pass","passed":29,"failed":0,"errored":0,"skipped":0}
```

> **Precedence gotcha (checked with 1.13.12):** a `variables` block in the test file wins over `-var` on the command line. `tofu test -filter=tests/basic.tftest.hcl -var file_count=3` still passes, because `basic.tftest.hcl` sets `file_count = 2` at file level. Use `-var` for values the test files leave open.

[↑ Back to TOC](#table-of-contents)

---

## Assertions That Mean Something

Any expression that returns a `bool` works. The trick is to assert on behaviour and shape, not on things that are always true.

```hcl
# Format: byte_length = 8 gives exactly 16 lowercase hex characters
assert {
  condition     = can(regex("^[a-f0-9]{16}$", output.project_id))
  error_message = "project_id must be 16 lowercase hex characters, got: ${output.project_id}"
}

# Collection shape: exact keys, in order (keys() returns them sorted)
assert {
  condition     = keys(output.service_paths) == ["svc-01", "svc-02"]
  error_message = "service_paths keys must be svc-01, svc-02"
}

# Every element satisfies a rule
assert {
  condition = alltrue([
    for p in values(output.service_paths) :
    startswith(p, "/tmp/tofu-test-module11-contract/staging/") && endswith(p, ".json")
  ])
  error_message = "every service path must be <output_dir>/<environment>/*.json"
}

# Look inside generated content
assert {
  condition     = jsondecode(local_file.service_config["svc-02"].content).project_id == output.project_id
  error_message = "service config must embed the project_id"
}
```

### Contract tests

A contract test pins the interface that callers depend on: output names, types, key formats and value formats. `can(output.project_id)` is **not** a contract test: a declared output always exists, so it is always true, and referencing an undeclared output is already a static error. [`examples/tests/contract.tftest.hcl`](examples/tests/contract.tftest.hcl) checks the shape instead:

```hcl
run "output_contract" {
  command = apply # with mock providers: nothing touches disk

  assert {
    condition     = can(regex("^[0-9a-f]{16}$", output.project_id))
    error_message = "project_id must be 16 lowercase hex characters"
  }

  assert {
    condition     = output.service_count == length(output.service_paths) && floor(output.service_count) == output.service_count
    error_message = "service_count must be a whole number matching service_paths"
  }

  assert {
    condition     = output.environment == var.environment && output.project_name == var.project_name
    error_message = "environment and project_name outputs must echo the inputs"
  }
}
```

If someone renames `service_paths` or changes its keys from `svc-01` to `service-1`, this test fails before any caller breaks.

[↑ Back to TOC](#table-of-contents)

---

## Testing Failures with `expect_failures`

A run that lists objects in `expect_failures` **passes only if every listed object fails** its custom condition, and fails if the plan succeeds. You can list:

| Target | Example | What must fail |
|---|---|---|
| Input variable | `var.file_count` | A `validation` block |
| Resource or data source | `random_id.project` | A `precondition` or `postcondition` in its `lifecycle` |
| Output | `output.service_paths` | A `precondition` in the output block |
| Check block | `check.prod_redundancy` | An `assert` in the `check` block |

`expect_failures` only covers these custom conditions. Errors raised by a provider (an API rejecting a value) can't be expected; the run just errors.

### Variable validation

```hcl
run "rejects_invalid_environment" {
  command = plan

  variables {
    environment = "production" # not in the allowed list
  }

  expect_failures = [var.environment]
}
```

### `check` blocks

The example has a `check` block in [`examples/main.tf`](examples/main.tf):

```hcl
check "prod_redundancy" {
  assert {
    condition     = var.environment != "prod" || var.file_count >= 2
    error_message = "prod should run at least 2 services for redundancy (file_count = ${var.file_count})."
  }
}
```

In `tofu plan` and `tofu apply`, a failing check is only a **warning**; the run goes on:

```text
Warning: Check block assertion failed

  on main.tf line 66, in check "prod_redundancy":
  66:     condition     = var.environment != "prod" || var.file_count >= 2
    ├────────────────
    │ var.environment is "prod"
    │ var.file_count is 1

prod should run at least 2 services for redundancy (file_count = 1).
```

Inside `tofu test` the same failure **fails the run** (checked with 1.13.12), unless you expect it:

```hcl
run "prod_with_one_service_fails_check" {
  command = plan

  variables {
    environment = "prod"
    file_count  = 1
  }

  expect_failures = [check.prod_redundancy]
}
```

That is why `advanced.tftest.hcl` uses `file_count = 2` in its prod run.

### Pre- and postconditions

`random_id.project` has a postcondition that promises a 16-character hex ID. With real providers it never fails, so [`examples/tests/mocks.tftest.hcl`](examples/tests/mocks.tftest.hcl) breaks it on purpose with an override (see [Mocks and Overrides](#mocks-and-overrides)) and proves the guard works:

```hcl
run "postcondition_rejects_bad_hex" {
  command = plan

  override_resource {
    target = random_id.project
    values = {
      hex = "not-hex"
    }
  }

  expect_failures = [random_id.project]
}
```

> **Tip:** put negative tests in `command = plan` runs. When the expected failure happens during plan, there is nothing to apply and nothing to clean up.

[↑ Back to TOC](#table-of-contents)

---

## Multi-Step Scenarios

[`examples/tests/workflow.tftest.hcl`](examples/tests/workflow.tftest.hcl) applies, re-applies, forces a replacement and checks for drift, all against one state.

### Passing values between runs

`run.<name>.<output>` reads an output of an earlier run. There is no `.output.` in the path:

```hcl
run "create" {
  command = apply
}

run "id_is_stable" {
  command = apply

  # previous_id isn't declared in the module: it's a test-only variable
  variables {
    previous_id = run.create.project_id
  }

  assert {
    condition     = output.project_id == var.previous_id
    error_message = "project_id changed although keepers did not"
  }
}
```

Two rules, checked with 1.13.12:

- `run.<name>` can only be used in `variables` blocks (and `provider` blocks since 1.10), not directly in `assert`. Copy the value into a test-only variable as above.
- For runs that apply the same module, only the **latest** applied run is kept in `run`. After `id_is_stable` has applied, `run.create` is gone (`run is object with 1 attribute "id_is_stable"`). Plan-only runs don't replace it. Reference the most recent apply.

### `plan_options`

`plan_options` gives a run the same knobs as the CLI ([module 05](../05-state-management/05-state-management.md) covers the CLI versions):

| Option | CLI equivalent | Values |
|---|---|---|
| `mode` | `-refresh-only` | `normal` (default) or `refresh-only` |
| `refresh` | `-refresh=false` | `true` (default) / `false` |
| `replace` | `-replace=ADDR` | List of resource addresses |
| `target` | `-target=ADDR` | List of resource or module addresses |

```hcl
# Same as: tofu apply -replace=random_id.project
run "force_new_project_id" {
  command = apply

  plan_options {
    replace = [random_id.project]
  }

  variables {
    previous_id = run.id_is_stable.project_id
  }

  assert {
    condition     = output.project_id != var.previous_id
    error_message = "replace should have generated a new project_id"
  }
}

# Same as: tofu plan -refresh-only
run "no_drift" {
  command = plan

  plan_options {
    mode = refresh-only
  }

  assert {
    condition     = output.service_count == 2
    error_message = "refresh-only plan should still see both service files"
  }
}
```

[↑ Back to TOC](#table-of-contents)

---

## Mocks and Overrides

Apply tests are honest but slow, and with cloud providers they cost money and need credentials. Since **OpenTofu 1.8** a test file can swap a provider for a mock: OpenTofu skips the provider's API calls and generates values for computed attributes, so even `command = apply` creates nothing.

```mermaid
flowchart LR
    R[resource in config] --> Q{override_* for this<br/>address or instance?}
    Q -- yes --> O[use override values]
    Q -- no --> M{provider mocked?}
    M -- no --> P[real provider call]
    M -- yes --> D{mock_resource / mock_data<br/>defaults for this type?}
    D -- yes --> DV[use defaults]
    D -- no --> G[generated values]
```

### `mock_provider` with defaults

From [`examples/tests/mocks.tftest.hcl`](examples/tests/mocks.tftest.hcl):

```hcl
# Every resource of these providers is mocked in this file.
mock_provider "local" {}

mock_provider "random" {
  # mock_resource sets *computed* attributes for every random_id.
  # Arguments from the configuration (byte_length, keepers) can't be mocked.
  mock_resource "random_id" {
    defaults = {
      hex = "0123456789abcdef"
    }
  }
}

run "mocked_apply_is_deterministic" {
  command = apply # "applies" against the mocks: nothing is written to disk

  assert {
    condition     = output.project_id == "0123456789abcdef"
    error_message = "project_id should come from the mock_resource default"
  }

  assert {
    # The JSON content is computed from config, so it is real even when mocked.
    condition     = jsondecode(local_file.service_config["svc-02"].content).project_id == "0123456789abcdef"
    error_message = "service config must embed the (mocked) project_id"
  }
}
```

Things to know:

- Configuration values (`filename`, `content`, `byte_length`) are always taken from your code. Only computed attributes (`id`, `hex`, `b64_std`, a data source's `content`) are generated or taken from `defaults`.
- Generated values follow the provider schema (for example, strings become random text). Since 1.11 they follow the schema strictly, and invalid mock values are errors. Random text is why `contract.tftest.hcl` gives `random_id` a realistic `hex` default: generated text would (rightly) trip the postcondition.
- `mock_data "<type>" { defaults = {...} }` does the same for data sources.
- A mock with `alias` is used only in runs that select it: `providers = { random = random.fake }`. Without an alias it replaces the provider for the whole file.
- Since **1.11** `mock_provider` takes `for_each` (together with `alias`) to declare a family of mocks; select one with `random.fake["b"]`. Note that `each.key` can't be used inside `mock_resource` defaults (`Variables may not be used here`).

### `override_resource`, `override_data`, `override_module`

Overrides pin the values of one specific object. They can sit at file level, inside a `run` (wins for that run), or (since **1.9**) inside a `mock_provider` (scoped to that provider). File/run-level overrides take precedence over those inside `mock_provider`, and any override beats `mock_resource`/`mock_data` defaults.

```hcl
# One instance (instance addresses in overrides: 1.13+)
run "override_single_instance" {
  command = apply

  override_resource {
    target = local_file.service_config["svc-01"]
    values = {
      id = "fixed-id-for-svc-01"
    }
  }

  assert {
    condition     = local_file.service_config["svc-01"].id == "fixed-id-for-svc-01"
    error_message = "svc-01 should use the overridden id"
  }
}

# All instances with a wildcard (1.13+)
run "override_all_instances" {
  command = apply

  override_resource {
    target = local_file.service_config[*]
    values = {
      id = "same-for-all"
    }
  }

  assert {
    condition     = alltrue([for f in local_file.service_config : f.id == "same-for-all"])
    error_message = "every service_config instance should use the wildcard override"
  }
}
```

Before 1.13, `target` had to be the whole resource (`local_file.service_config`), which applied the same values to every instance. Overriding resources inside indexed modules (`module.x[0]`) was fixed in a 1.13 patch release.

[`examples/tests/fixtures.tftest.hcl`](examples/tests/fixtures.tftest.hcl) tests a small fixture module ([`tests/fixtures/reader`](examples/tests/fixtures/reader/main.tf)) that reads a file with `data "local_file"` and passes it to a child module. No file is ever read:

```hcl
mock_provider "local" {
  mock_data "local_file" {
    defaults = {
      content = "line one\nline two\n"
    }
  }
}

run "override_data_in_one_run" {
  command = plan

  module {
    source = "./tests/fixtures/reader"
  }

  override_data {
    target = data.local_file.input
    values = {
      content = "a\nb\nc\n"
    }
  }

  assert {
    condition     = output.line_count == 3
    error_message = "override_data should win over mock_data defaults"
  }
}

run "override_module_outputs" {
  command = plan

  module {
    source = "./tests/fixtures/reader"
  }

  # module.stats is not evaluated; its outputs are replaced.
  override_module {
    target = module.stats
    outputs = {
      line_count = 42
    }
  }

  assert {
    condition     = output.line_count == 42
    error_message = "override_module should replace module.stats outputs"
  }
}
```

`override_module` replaces every instance of a module call; outputs you don't list become `null`.

> **When not to mock:** mocks prove your *logic* (expressions, `for_each` keys, conditions, wiring between modules). They can't prove the provider accepts your values or that the result works. Keep at least one real `command = apply` run per module, even if it only runs nightly.

[↑ Back to TOC](#table-of-contents)

---

## Testing Other Modules

By default a `run` tests the root module in the directory where you run `tofu test`. A `module` block inside a run switches the module under test for that run:

```hcl
run "file_generator_creates_files" {
  command = apply

  module {
    source = "../../06-modules/examples/file-generator"
  }

  variables {
    files = {
      alpha = "first file"
      beta  = "second file"
    }
    file_prefix = "unit"
  }

  assert {
    condition     = output.file_count == 2
    error_message = "file-generator should create exactly 2 files"
  }
}
```

That's from [`examples/tests/module_file_generator.tftest.hcl`](examples/tests/module_file_generator.tftest.hcl). Points that trip people up:

- **Relative paths resolve from the root module directory** (`examples/`), not from the test file in `tests/`. Module 06's `file-generator` is therefore `../../06-modules/examples/file-generator`.
- Inputs go in `variables`, not in the `module` block. `module` only takes `source` and `version`.
- `file-generator`'s `files` input is a `map(string)` (key → file content), and its outputs are `file_paths` and `file_count`.
- Registry and remote sources work too (`version` for registry modules; remote sources since 1.10). Run `tofu init` after adding them.
- Each module under test gets its own state in the file. Runs that test the same module share it.

Combined with `run.<name>.<output>`, a fixture can inspect what another module created. The same file reads back a generated file:

```hcl
run "read_back_generated_file" {
  command = apply

  module {
    source = "./tests/fixtures/reader"
  }

  variables {
    path = run.file_generator_creates_files.file_paths["beta"]
  }

  assert {
    condition     = strcontains(output.content, "environment : test")
    error_message = "the generated file should carry the environment footer"
  }
}
```

### Unit vs integration in module terms

| Pattern | How | Example |
|---|---|---|
| Unit test of a child module | `run { module { source = "<child>" } }`, often with `mock_provider` | `solutions/ex2/tests/file_generator_unit.tftest.hcl` |
| Integration test of a root module | Plain `run` blocks against the root, real providers | `solutions/ex2/tests/root_module.tftest.hcl` |
| Setup / verification helper | A small fixture module under `tests/fixtures/` that creates prerequisites or reads results | `examples/tests/fixtures/reader` |

[↑ Back to TOC](#table-of-contents)

---

## Beyond `tofu test`: tflint, Terratest, Policy

### tflint

[tflint](https://github.com/terraform-linters/tflint) is a pluggable linter for HCL: unused declarations, missing version constraints, naming conventions, and (with provider rulesets such as `tflint-ruleset-aws`) invalid instance types or regions that `validate` can't know about.

```hcl
# .tflint.hcl in the module root
config {
  call_module_type = "all" # default "local"; "all" also inspects remote module calls
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}
```

```bash
tflint --init        # download the plugins listed in .tflint.hcl
tflint --recursive   # lint every module directory below here
```

> **OpenTofu note:** tflint's documentation targets Terraform v1.x syntax and doesn't mention OpenTofu. Plain HCL that both tools accept lints fine. OpenTofu-only features may not be understood: `.tofu` files, provider `for_each`, the `encryption` block, `enabled`/`const` and newer test syntax. Run it on shared-syntax modules, and check the results on files that use OpenTofu-only features before you trust them.

### Terratest

[Terratest](https://terratest.gruntwork.io/) is a Go library for end-to-end tests: apply a configuration, then make real HTTP calls, SSH in or query APIs, then destroy. It drives OpenTofu if you set `TerraformBinary`:

```go
package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
)

func TestExample(t *testing.T) {
	opts := &terraform.Options{
		TerraformDir:    "../examples",
		TerraformBinary: "tofu", // use OpenTofu instead of terraform
		Vars:            map[string]interface{}{"file_count": 3},
	}
	defer terraform.Destroy(t, opts)

	terraform.InitAndApply(t, opts)

	assert.Equal(t, "3", terraform.Output(t, opts, "service_count"))
}
```

Use it when the test needs real behaviour that HCL assertions can't express (an HTTP 200, a database login, retries). For checks on plans and outputs, `tofu test` is simpler and needs no Go toolchain.

### Policy as code

Tests ask "does this module do what I meant?". Policies ask "is this plan allowed here?" (required tags, no public buckets, approved regions). The common OpenTofu setup renders the plan with `tofu show -json plan.out` and evaluates it with OPA/Conftest or Checkov in CI. HashiCorp Sentinel only runs inside HCP Terraform/Terraform Enterprise, so it isn't an option for OpenTofu. See [Module 15 — Security & Policy](../15-security-and-policy/15-security-and-policy.md).

[↑ Back to TOC](#table-of-contents)

---

## Testing in CI

Add a test job to the [module 10](../10-cicd-integration/10-cicd-integration.md) workflow, after `validate` and before `plan`:

```yaml
env:
  TOFU_VERSION: "1.13.12"

jobs:
  # ... validate job from module 10 ...

  test:
    name: Test
    runs-on: ubuntu-latest
    needs: [validate]
    defaults:
      run:
        working-directory: modules/11-testing/examples
    steps:
      - uses: actions/checkout@v7
      - uses: opentofu/setup-opentofu@v2
        with:
          tofu_version: ${{ env.TOFU_VERSION }}
      - run: tofu init -input=false
      # Human-readable log in the job output, JSON for later steps/dashboards
      - run: tofu test -no-color -json-into=test-results.json
```

To test every module that has tests, use the [exercise 3 script](solutions/ex3/run-all-tests.sh) as the job's only step.

### What to test, and when

| Target | What to test | Where it runs |
|---|---|---|
| Every reusable module | Output contract, one `expect_failures` per validation/condition | Every commit (plan or mocks) |
| Complex locals / `for_each` keys | Mocked apply with assertions on resource attributes | Every commit |
| `check` blocks, postconditions | `expect_failures`, with overrides to force bad values | Every commit |
| Root modules | `command = apply` against real (or local) providers | Every PR, or nightly if slow |
| Deployed system | Terratest / smoke tests | Nightly, pre-release |

[↑ Back to TOC](#table-of-contents)

---

## Exercises

### Exercise 1 — Easy: Run and extend the example tests

```bash
cd modules/11-testing/examples
tofu init
tofu test
tofu test -verbose -filter=tests/workflow.tftest.hcl
```

Observe which runs use `command = plan`, which apply against real files, and which apply against mocks. After `tofu test`, run `ls /tmp`: there are directories for the real apply runs (emptied again by cleanup), but no `/tmp/tofu-test-module11-mocks`, because mocked runs never write files.

**Challenge:** write a new test file **outside** `tests/` with one run that applies `environment = "prod"` and `file_count = 3`, and asserts that every `service_paths` value contains `/prod/` and the keys are exactly `svc-01`…`svc-03`. Run it with `-test-directory`.

Solution: [solutions/ex1](solutions/ex1/README.md)

---

### Exercise 2 — Medium: Test a module from scratch

Create a new root module that calls module 06's [`file-generator`](../06-modules/examples/file-generator/) and write tests for both:

1. A unit-test file that targets `file-generator` with `run { module { source = "..." } }` and a `mock_provider "local"`: file count, exact `file_paths` keys, the prefix rule, and `expect_failures` for `var.files` (empty map) and `var.file_permission` (`"644"`).
2. An integration-test file for your root module: plan succeeds with defaults, apply creates the files, and a validation on your own input variable rejects bad values.

Solution: [solutions/ex2](solutions/ex2/README.md)

---

### Exercise 3 — Hard: CI-style test runner

Write `run-all-tests.sh` that:

1. Finds every `modules/*/examples` and `modules/*/solutions/*` directory that has OpenTofu configuration and tests (`tests/`, `*.tftest.hcl` or `*.tofutest.hcl`)
2. Runs `tofu init` and `tofu test` in each
3. Prints a summary table (directory, result, `tofu test` summary line)
4. Exits non-zero if any directory fails
5. Supports `-h`, and is clean under `shellcheck`

Solution: [solutions/ex3](solutions/ex3/README.md)

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. What is the default `command` of a `run` block, and what does it mean for real infrastructure?

<details><summary>Answer</summary>

`apply`. The run creates real resources (unless the provider is mocked). `tofu test` destroys everything a test file created at the end of that file, in reverse run order.

</details>

2. A `check` block assertion fails. What happens in `tofu apply`, and what happens in `tofu test`?

<details><summary>Answer</summary>

In `tofu apply` it is a warning and the apply continues. In `tofu test` the run fails, unless the run lists `check.<name>` in `expect_failures`.

</details>

3. Why is `assert { condition = can(output.project_id) }` a useless contract test?

<details><summary>Answer</summary>

A declared output always exists, so the condition is always true, and referencing an undeclared output is already a static error. A contract test should check type, keys and format, e.g. `can(regex("^[0-9a-f]{16}$", output.project_id))` and `keys(output.service_paths) == [...]`.

</details>

4. In a test file under `tests/`, you write `module { source = "../modules/net" }`. Relative to which directory is that path resolved?

<details><summary>Answer</summary>

The root module directory where you run `tofu test` (the directory that contains `tests/`), not the `tests/` directory itself.

</details>

5. How do you use an output from an earlier run in an assertion?

<details><summary>Answer</summary>

`run.<name>.<output>` is allowed in `variables` blocks, not in `assert`. Copy it into a (test-only) variable, e.g. `variables { previous_id = run.create.project_id }`, then assert on `var.previous_id`. Note that only the latest applied run of a module is kept.

</details>

6. What do `mock_resource` defaults and `override_resource` each control, and which wins?

<details><summary>Answer</summary>

`mock_resource "<type>"` sets computed attributes for every resource of that type of a mocked provider. `override_resource` pins values for one address, and since 1.13 one instance or `[*]` for all instances. An override wins over mock defaults. Configuration arguments are never replaced by either.

</details>

7. `main.tftest.hcl` and `main.tofutest.hcl` are both in `tests/`. Which runs under OpenTofu?

<details><summary>Answer</summary>

Only `main.tofutest.hcl`. Terraform ignores `.tofutest.hcl`, so this pair lets one module ship tool-specific tests.

</details>

8. Name two things `tofu test` with mocks can't tell you, and the tool that can.

<details><summary>Answer</summary>

Whether the real provider/API accepts the values, and whether the deployed system works (reachable endpoint, working login). Real `command = apply` integration runs cover the first; end-to-end tools such as Terratest cover the second.

</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu `tofu test` command and test language](https://opentofu.org/docs/cli/commands/test/): run blocks, mocks, overrides, CLI flags
- [OpenTofu custom conditions](https://opentofu.org/docs/language/expressions/custom-conditions/): validations, pre/postconditions, `check` blocks
- [OpenTofu 1.8 release notes](https://opentofu.org/blog/opentofu-1-8-0/): provider mocking and overrides
- [tflint](https://github.com/terraform-linters/tflint) and its [compatibility notes](https://github.com/terraform-linters/tflint/blob/master/docs/user-guide/compatibility.md)
- [Terratest](https://terratest.gruntwork.io/) and its [`terraform` package](https://pkg.go.dev/github.com/gruntwork-io/terratest/modules/terraform)
- [Open Policy Agent](https://www.openpolicyagent.org/) / [Conftest](https://www.conftest.dev/) for policy tests on plan JSON

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key takeaway |
|---|---|
| `tofu test` | Built in since 1.6; each file is a suite with its own state, cleaned up at the end of the file |
| `command` | `apply` (default) creates real resources; `plan` is fast and creates nothing |
| Assertions | Test shape and behaviour (keys, formats, content), not mere existence |
| `expect_failures` | Variables, resources/data (pre/postconditions), outputs, `check` blocks |
| Multi-step runs | Shared state per module; `run.<name>.<output>` in `variables`; `plan_options` for replace/refresh-only/target |
| Mocks (1.8+) | `mock_provider`, `mock_resource`/`mock_data` defaults; `for_each` mocks in 1.11 |
| Overrides | `override_resource`/`_data`/`_module`; inside `mock_provider` in 1.9; instances and `[*]` in 1.13 |
| Other modules | `run { module { source } }`, paths relative to the root module directory |
| `.tofutest.hcl` | OpenTofu-only tests; wins over a same-named `.tftest.hcl` |
| Around `tofu test` | fmt/validate and tflint below it, Terratest above it, policy as code beside it |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 12 — Advanced Patterns](../12-advanced-patterns/12-advanced-patterns.md)**

Dynamic blocks, lifecycle conditions and `check` blocks, provider aliasing, `moved`/`import` at scale, complex variable types and the dependency graph.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
