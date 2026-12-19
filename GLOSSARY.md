# OpenTofu Course — Glossary of Terms

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](LICENSE)
[![OpenTofu 1.13](https://img.shields.io/badge/OpenTofu-1.13-blue?logo=opentofu)](https://opentofu.org)
[![Terms](https://img.shields.io/badge/Terms-120%2B-blue)](#table-of-contents)

A plain-English reference for the terms used in this course. Every entry links to the module section that teaches it. Version numbers say when OpenTofu introduced a feature. See also the [Cheat Sheet](./CHEATSHEET.md) and the [course README](./README.md).

---

## Table of Contents

Jump to a letter:

- [A](#a)
- [B](#b)
- [C](#c)
- [D](#d)
- [E](#e)
- [F](#f)
- [G](#g)
- [H](#h)
- [I](#i)
- [J](#j)
- [K](#k)
- [L](#l)
- [M](#m)
- [N](#n)
- [O](#o)
- [P](#p)
- [R](#r)
- [S](#s)
- [T](#t)
- [U](#u)
- [V](#v)
- [W](#w)

---

## A

### Actual State
The real-world condition of your infrastructure as it currently exists, as reported by the provider. Contrast with **desired state**. When the two differ, **drift** has occurred.
→ See [Module 05 — State Management: State Drift](./modules/05-state-management/05-state-management.md#state-drift)

### Apply
The command (`tofu apply`) that executes the changes in a **plan**. Apply calls the provider's create, update or delete operations to bring actual state in line with desired state.
→ See [Module 01 — Introduction to OpenTofu: `tofu apply`](./modules/01-introduction/01-introduction.md#tofu-apply)

### Argument
A named value assigned inside a block, for example `filename = "hello.txt"`. Arguments are what you set; **attributes** are what you can read back.
→ See [Module 03 — Providers & Resources: Providers and resources](./modules/03-providers-and-resources/03-providers-and-resources.md#what-is-a-provider)

### Assume Functions (`assume*`)
Functions added in OpenTofu 1.13 (`assumenotnull`, `assumeequal`, `assumestringprefix`, `assumelistlength` and relatives) that tell OpenTofu what you know about a value that is still unknown during planning. OpenTofu uses the hint in the plan and checks it during apply.
→ See [Module 08 — Functions & Expressions: `assume*` functions](./modules/08-functions-and-expressions/08-functions-and-expressions.md#assume-functions-opentofu-113)

### Attribute
A value that a resource or data source exposes, for example `local_file.example.filename`. Some attributes are only known after apply.
→ See [Module 03 — Providers & Resources: Resources and meta-arguments](./modules/03-providers-and-resources/03-providers-and-resources.md#resource-meta-arguments)

### Auto-approve
The flag `tofu apply -auto-approve` that skips the interactive confirmation. Use it in CI only for a **saved plan** that a human or gate already approved.
→ See [Module 10 — CI/CD Integration: Running OpenTofu non-interactively](./modules/10-cicd-integration/10-cicd-integration.md#running-opentofu-non-interactively)

[↑ Back to TOC](#table-of-contents)

---

## B

### Backend
The component that stores **state** and, for some backends, locks it. A backend can be local (a file) or remote (HTTP, S3 and others). Declared in `terraform { backend "type" { ... } }`.
→ See [Module 09 — Backends & Remote State: What a backend does](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#what-a-backend-does) · [Module 05 — State Management: Where state lives](./modules/05-state-management/05-state-management.md#where-state-lives-backends-in-brief)

### Backend Configuration
The `backend` block inside `terraform { }`. Since OpenTofu 1.8 it may use variables and locals (**early evaluation**). Credentials are best supplied through **partial configuration**.
→ See [Module 09 — Backends & Remote State: Backend settings from variables](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#backend-settings-from-variables-early-evaluation) · [Module 09 — Backends & Remote State: Partial configuration](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#partial-configuration-and-credentials)

### Block
The basic structural unit of HCL: a type, optional labels and a body in `{ }`, for example `resource "local_file" "example" { ... }`.
→ See [Module 01 — Introduction to OpenTofu: HCL primer](./modules/01-introduction/01-introduction.md#hcl-primer) · [Module 01 — Introduction to OpenTofu: Block types](./modules/01-introduction/01-introduction.md#block-types)

[↑ Back to TOC](#table-of-contents)

---

## C

### `can()`
A function that returns `true` if an expression evaluates without error and `false` otherwise. Often paired with `try()`.
→ See [Module 08 — Functions & Expressions: `can()`](./modules/08-functions-and-expressions/08-functions-and-expressions.md#can--test-expression-validity)

### `check` Block
A top-level block with optional scoped **data sources** and `assert` blocks. A failing assertion produces a **warning**, not an error, so it suits soft invariants and health checks. Tests can expect check failures with `expect_failures`.
→ See [Module 12 — Advanced Patterns: `check` blocks with scoped data sources](./modules/12-advanced-patterns/12-advanced-patterns.md#check-blocks-with-scoped-data-sources) · [Module 11 — Testing: `expect_failures` on `check` blocks](./modules/11-testing/11-testing.md#check-blocks)

### Child Module
A module called from another module with a `module` block. The caller is the parent; the top-level directory is the **root module**.
→ See [Module 06 — Modules: Root module vs child modules](./modules/06-modules/06-modules.md#root-module-vs-child-modules)

### Configuration Drift
See **Drift**.
→ See [Module 05 — State Management: State Drift](./modules/05-state-management/05-state-management.md#state-drift)

### Conftest
A tool that evaluates OPA **Rego** policies against files, here the JSON form of a plan (`tofu show -json plan`). Used for **policy as code**. The course checker runs `conftest verify` on the policy unit tests.
→ See [Module 11 — Testing: Policy as code](./modules/11-testing/11-testing.md#policy-as-code) · [Module 10 — CI/CD Integration: Policy, security and cost checks](./modules/10-cicd-integration/10-cicd-integration.md#policy-security-and-cost-checks)

### `const` Variable
A variable declared with `const = true` (OpenTofu 1.12+). Its value must be computable without state, so it can always be used for **early evaluation** such as module `source` and `version` or backend settings.
→ See [Module 04 — Variables & Outputs: `const`](./modules/04-variables-and-outputs/04-variables-and-outputs.md#const-112)

### Contract Test
A test that checks a module's external interface (its inputs and outputs) so a refactor cannot silently break callers.
→ See [Module 11 — Testing: Contract tests](./modules/11-testing/11-testing.md#contract-tests)

### `convert()`
A function added in OpenTofu 1.13 that converts a value to a type given with variable type-constraint syntax, for example `convert(["a"], set(string))`.
→ See [Module 08 — Functions & Expressions: Type conversion functions](./modules/08-functions-and-expressions/08-functions-and-expressions.md#type-conversion-functions)

### `count`
A meta-argument that creates a number of instances addressed `type.name[index]`. Prefer `for_each` for named instances.
→ See [Module 03 — Providers & Resources: `count`](./modules/03-providers-and-resources/03-providers-and-resources.md#count--numbered-instances)

[↑ Back to TOC](#table-of-contents)

---

## D

### DAG (Directed Acyclic Graph)
The graph OpenTofu builds from resources and their dependencies. OpenTofu walks it to decide order and what can run in parallel. A cycle is an error.
→ See [Module 01 — Introduction to OpenTofu: The dependency graph](./modules/01-introduction/01-introduction.md#the-dependency-graph-dag) · [Module 12 — Advanced Patterns: DAG internals](./modules/12-advanced-patterns/12-advanced-patterns.md#dag-internals-and-parallelism)

### Data Source
A read-only lookup declared with a `data` block. It is read during plan when its arguments are known, otherwise during apply.
→ See [Module 03 — Providers & Resources: Data sources](./modules/03-providers-and-resources/03-providers-and-resources.md#data-sources) · [Module 03 — Providers & Resources: When is a data source read?](./modules/03-providers-and-resources/03-providers-and-resources.md#when-is-a-data-source-read)

### Declarative
A style where you describe the end state, not the steps. OpenTofu is declarative.
→ See [Module 01 — Introduction to OpenTofu: Declarative vs imperative](./modules/01-introduction/01-introduction.md#declarative-vs-imperative)

### `depends_on`
A meta-argument that adds an explicit dependency when no attribute reference creates one. Use it sparingly.
→ See [Module 03 — Providers & Resources: `depends_on`](./modules/03-providers-and-resources/03-providers-and-resources.md#depends_on--explicit-dependencies)

### Deprecated (`deprecated`)
An argument on variables and outputs (OpenTofu 1.10+) that marks them as deprecated and shows a warning to callers that use them. The `-deprecation=` flag controls which warnings are shown.
→ See [Module 04 — Variables & Outputs: `deprecated`](./modules/04-variables-and-outputs/04-variables-and-outputs.md#deprecated-110) · [Module 06 — Modules: Deprecating inputs and outputs](./modules/06-modules/06-modules.md#deprecating-inputs-and-outputs)

### Desired State
The infrastructure described in your configuration. OpenTofu reconciles **actual state** with it.
→ See [Module 05 — State Management: What is state](./modules/05-state-management/05-state-management.md#what-is-state-and-why-it-exists)

### Destroy
The command (`tofu destroy`) that removes everything the configuration manages. It is a plan and apply in destroy mode (`tofu plan -destroy`).
→ See [Module 01 — Introduction to OpenTofu: `tofu destroy`](./modules/01-introduction/01-introduction.md#tofu-destroy)

### `destroy = false`
A `lifecycle` setting (OpenTofu 1.12+) that makes OpenTofu forget a resource instead of destroying it when it is removed or destroyed. Also used inside `removed` blocks.
→ See [Module 03 — Providers & Resources: `destroy = false`](./modules/03-providers-and-resources/03-providers-and-resources.md#destroy--false-112) · [Module 12 — Advanced Patterns: `destroy = false` in practice](./modules/12-advanced-patterns/12-advanced-patterns.md#destroy--false-112)

### `-detailed-exitcode`
A `tofu plan` flag that makes the exit code meaningful: 0 means no changes, 1 an error, 2 changes present. Used for drift jobs and CI gates.
→ See [Module 10 — CI/CD Integration: `-detailed-exitcode` and `set -e`](./modules/10-cicd-integration/10-cicd-integration.md#-detailed-exitcode-and-set--e)

### Drift
The difference between the real infrastructure and the state or configuration, caused by changes made outside OpenTofu. Find it with `tofu plan -refresh-only` or a scheduled plan.
→ See [Module 05 — State Management: State drift](./modules/05-state-management/05-state-management.md#state-drift) · [Module 10 — CI/CD Integration: Drift detection jobs](./modules/10-cicd-integration/10-cicd-integration.md#drift-detection-jobs)

### Dynamic Block
A construct that generates repeated nested blocks from a collection with `dynamic "name" { for_each = ... content { ... } }`.
→ See [Module 08 — Functions & Expressions: Dynamic blocks](./modules/08-functions-and-expressions/08-functions-and-expressions.md#dynamic-blocks) · [Module 12 — Advanced Patterns: Dynamic blocks in depth](./modules/12-advanced-patterns/12-advanced-patterns.md#dynamic-blocks-in-depth)

[↑ Back to TOC](#table-of-contents)

---

## E

### Early Evaluation
Using variables and locals in places evaluated before state is read: the `backend` block, module `source` and `version`, and the `encryption` block (OpenTofu 1.8+). Only values known without state are allowed. See also **`const` variable**.
→ See [Module 04 — Variables & Outputs: Early evaluation](./modules/04-variables-and-outputs/04-variables-and-outputs.md#early-evaluation) · [Module 06 — Modules: Dynamic module sources](./modules/06-modules/06-modules.md#dynamic-sources-and-early-evaluation)

### `enabled` (lifecycle)
A `lifecycle` argument (OpenTofu 1.11+) that turns a resource on or off with a boolean. A disabled resource has no instance, and the resource reference evaluates to `null`. It replaces the `count = var.x ? 1 : 0` idiom.
→ See [Module 03 — Providers & Resources: `enabled`](./modules/03-providers-and-resources/03-providers-and-resources.md#enabled-111) · [Module 12 — Advanced Patterns: `enabled` in practice](./modules/12-advanced-patterns/12-advanced-patterns.md#enabled-111)

### Encryption (State and Plan)
OpenTofu can encrypt state and plan files before they are written (OpenTofu 1.7+), configured in `terraform { encryption { } }` or the `TF_ENCRYPTION` environment variable. See **key provider**, **method**, **`enforced`** and **`fallback`**.
→ See [Module 09 — Backends & Remote State: State encryption basics](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#state-encryption-basics-opentofu-17) · [Module 15 — Security & Policy as Code: Encryption in depth](./modules/15-security-and-policy/15-security-and-policy.md#state-and-plan-encryption-in-depth)

### `enforced`
An option on the `state`, `plan` and `remote_state_data_sources` encryption blocks. When `true`, OpenTofu refuses to read or write unencrypted data, so it blocks accidental plaintext.
→ See [Module 15 — Security & Policy as Code: `enforced` and `fallback`](./modules/15-security-and-policy/15-security-and-policy.md#enforced-and-fallback)

### Enhanced Backend
A backend that also runs operations remotely, such as the `remote` or `cloud` backend of HCP Terraform. OpenTofu's own backends store state only.
→ See [Module 09 — Backends & Remote State: Choosing a backend](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#choosing-a-backend)

### Ephemeral Resource
A resource declared with `ephemeral "type" "name" { }` (OpenTofu 1.11+) that is opened during a run and closed afterwards. Its values are never written to state or plan. Used for short-lived secrets.
→ See [Module 04 — Variables & Outputs: Ephemeral resources](./modules/04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-resources) · [Module 12 — Advanced Patterns: Ephemeral values and write-only attributes](./modules/12-advanced-patterns/12-advanced-patterns.md#ephemeral-values-and-write-only-attributes)

### Ephemeral Value
A value that exists only for the duration of one run and is never stored in state or plan. Variables and outputs can be marked `ephemeral = true` (OpenTofu 1.11+). Use `ephemeralasnull()` to strip an ephemeral value when needed.
→ See [Module 04 — Variables & Outputs: Ephemeral variables and outputs](./modules/04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-variables-and-outputs) · [Module 08 — Functions & Expressions: Sensitive and ephemeral values](./modules/08-functions-and-expressions/08-functions-and-expressions.md#sensitive-and-ephemeral-values)

### `errored.tfstate`
A partial state file that OpenTofu 1.13 writes when it panics, or when it cannot save state to the backend after an apply. Review it and push it back with `tofu state push`.
→ See [Module 14 — Troubleshooting: Crash during apply](./modules/14-troubleshooting/14-troubleshooting.md#crash-during-apply)

### `-exclude`
A plan and apply flag (OpenTofu 1.9+) that plans everything except the given resource and its dependents. The mirror image of `-target`. `-exclude-file` reads addresses from a file (1.10+).
→ See [Module 05 — State Management: Targeting and excluding resources](./modules/05-state-management/05-state-management.md#targeting-and-excluding-resources) · [Module 17 — What's New & Upgrading OpenTofu: Try it: `-exclude`](./modules/17-whats-new-and-upgrades/17-whats-new-and-upgrades.md#try-it--exclude)

### `expect_failures`
A `run` block argument in `tofu test` that lists the checkable objects (variables, checks, conditions) expected to fail. The test passes only if they do.
→ See [Module 11 — Testing: Testing failures with `expect_failures`](./modules/11-testing/11-testing.md#testing-failures-with-expect_failures)

### Expression
A combination of values, references, operators and functions that evaluates to a single value.
→ See [Module 08 — Functions & Expressions: Expression types](./modules/08-functions-and-expressions/08-functions-and-expressions.md#expression-types)

[↑ Back to TOC](#table-of-contents)

---

## F

### `fallback`
An encryption option that lists a method used to decrypt data when the main method fails. It is how you migrate to encryption (fall back to `unencrypted`), rotate keys, or migrate out.
→ See [Module 15 — Security & Policy as Code: `enforced` and `fallback`](./modules/15-security-and-policy/15-security-and-policy.md#enforced-and-fallback) · [Module 09 — Backends & Remote State: Encrypting existing state](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#encrypting-existing-state)

### `for` Expression
An expression that transforms a collection into a list or map, with an optional `if` filter, for example `[for s in var.names : upper(s)]`.
→ See [Module 08 — Functions & Expressions: `for` expressions](./modules/08-functions-and-expressions/08-functions-and-expressions.md#for-expression--list-form)

### Force-Unlock
The `tofu force-unlock <lock-id>` command that releases a stuck state lock. Use it only when you are sure no other run is active.
→ See [Module 05 — State Management: Force-unlock](./modules/05-state-management/05-state-management.md#force-unlock) · [Module 14 — Troubleshooting: Stuck state lock](./modules/14-troubleshooting/14-troubleshooting.md#stuck-state-lock)

### `for_each`
A meta-argument that creates one instance per element of a map or set, addressed `type.name["key"]`. Also works on modules and, since 1.9, on providers.
→ See [Module 03 — Providers & Resources: `for_each`](./modules/03-providers-and-resources/03-providers-and-resources.md#for_each--keyed-instances) · [Module 06 — Modules: `for_each` on modules](./modules/06-modules/06-modules.md#for_each-and-count-on-modules)

[↑ Back to TOC](#table-of-contents)

---

## G

### GitOps
A model where Git holds the desired configuration and changes happen through pull requests and merges. Plan on the pull request, apply on merge.
→ See [Module 10 — CI/CD Integration: CI/CD principles for IaC](./modules/10-cicd-integration/10-cicd-integration.md#cicd-principles-for-iac)

### gRPC
The protocol OpenTofu core uses to talk to provider plugin processes.
→ See [Module 01 — Introduction to OpenTofu: The provider protocol](./modules/01-introduction/01-introduction.md#the-provider-protocol-grpc)

[↑ Back to TOC](#table-of-contents)

---

## H

### HCL (HashiCorp Configuration Language)
The configuration language of OpenTofu. Readable, supports expressions and functions, and has a JSON variant (`*.tf.json`).
→ See [Module 01 — Introduction to OpenTofu: HCL primer](./modules/01-introduction/01-introduction.md#hcl-primer)

### Heredoc
A multi-line string written `<<EOT ... EOT`, or `<<-EOT` to strip leading indentation.
→ See [Module 08 — Functions & Expressions: Directives and heredocs](./modules/08-functions-and-expressions/08-functions-and-expressions.md#directives-in-ordinary-strings-and-heredocs)

[↑ Back to TOC](#table-of-contents)

---

## I

### Idempotency
Running the same operation again changes nothing. A second `tofu apply` with no changes does nothing.
→ See [Module 01 — Introduction to OpenTofu: The everyday loop](./modules/01-introduction/01-introduction.md#the-everyday-loop)

### Import Block
A configuration block (`import { to = ... id = ... }`) that brings an existing object into state during plan and apply. It supports `for_each` (OpenTofu 1.7+) and `-generate-config-out` to write the matching resource code.
→ See [Module 05 — State Management: The `import` block](./modules/05-state-management/05-state-management.md#the-import-block) · [Module 12 — Advanced Patterns: Import at scale](./modules/12-advanced-patterns/12-advanced-patterns.md#import-at-scale)

### Init
The command `tofu init` that prepares a directory: installs providers and modules, configures the backend and writes the **lock file**.
→ See [Module 02 — Installation & Setup: What `tofu init` does](./modules/02-installation/02-installation.md#what-tofu-init-does)

### Input Variable
A `variable` block that accepts a value from a `.tfvars` file, `-var`, a `TF_VAR_` environment variable or a calling module.
→ See [Module 04 — Variables & Outputs: Input variables](./modules/04-variables-and-outputs/04-variables-and-outputs.md#input-variables)

[↑ Back to TOC](#table-of-contents)

---

## J

### JSON Configuration
OpenTofu also reads `*.tf.json` files. `jsonencode()` and `jsondecode()` convert between values and JSON strings.
→ See [Module 08 — Functions & Expressions: Encoding functions](./modules/08-functions-and-expressions/08-functions-and-expressions.md#encoding-functions)

[↑ Back to TOC](#table-of-contents)

---

## K

### Keeper
An argument on `random_*` resources. When a keeper value changes, the random value is regenerated.
→ See [Module 03 — Providers & Resources: Keepers](./modules/03-providers-and-resources/03-providers-and-resources.md#keepers--controlling-regeneration)

### Key Provider
An `encryption` block (`key_provider "type" "name" { }`) that supplies the key material: `pbkdf2` (passphrase), `aws_kms`, `gcp_kms`, `openbao`, `external` (1.10+) and `azure_vault` (1.11+). A **method** uses its output.
→ See [Module 15 — Security & Policy as Code: Key providers](./modules/15-security-and-policy/15-security-and-policy.md#key-providers)

[↑ Back to TOC](#table-of-contents)

---

## L

### Label
An identifier after the block type. `resource "local_file" "example"` has the labels `"local_file"` and `"example"`.
→ See [Module 01 — Introduction to OpenTofu: Block types](./modules/01-introduction/01-introduction.md#block-types)

### Language Block (`language`)
A top-level block (OpenTofu 1.12+) that declares which OpenTofu versions a configuration supports: `language { compatible_with { opentofu = ">= 1.13.0" } }`. It replaces `required_version`, which OpenTofu ignores in `.tf` files since 1.12.
→ See [Module 02 — Installation & Setup: Declaring the OpenTofu version](./modules/02-installation/02-installation.md#declaring-the-opentofu-version) · [Module 17 — What's New & Upgrading OpenTofu: Try it: `const` and the `language` block](./modules/17-whats-new-and-upgrades/17-whats-new-and-upgrades.md#try-it-const-and-the-language-block)

### `lifecycle` Block
A block inside a resource that customises create, update and destroy. Arguments: `create_before_destroy`, `prevent_destroy`, `ignore_changes`, `replace_triggered_by`, `enabled`, `destroy`, `precondition` and `postcondition`.
→ See [Module 03 — Providers & Resources: Lifecycle meta-argument](./modules/03-providers-and-resources/03-providers-and-resources.md#lifecycle-meta-argument) · [Module 12 — Advanced Patterns: Advanced lifecycle control](./modules/12-advanced-patterns/12-advanced-patterns.md#advanced-lifecycle-control)

### Lineage
A UUID in the state file that identifies one state's history. OpenTofu compares it to stop you mixing up two unrelated states.
→ See [Module 05 — State Management: The `serial` and `lineage` fields](./modules/05-state-management/05-state-management.md#the-serial-and-lineage-fields)

### Local Value (`locals`)
A named expression in a `locals` block, scoped to one module.
→ See [Module 04 — Variables & Outputs: Local values](./modules/04-variables-and-outputs/04-variables-and-outputs.md#local-values)

### Lock File Remap
Since OpenTofu 1.10, entries for `registry.terraform.io` in a Terraform-written lock file are read as `registry.opentofu.org` entries, so a Terraform lock file keeps working. Avoid switching tools back and forth ("lock file ping-pong").
→ See [Module 16 — Migrating from Terraform: The dependency lock file](./modules/16-migrating-from-terraform/16-migrating-from-terraform.md#the-dependency-lock-file) · [Module 16 — Migrating from Terraform: Lock file ping-pong](./modules/16-migrating-from-terraform/16-migrating-from-terraform.md#lock-file-ping-pong)

### Lock File (`.terraform.lock.hcl`)
The file `tofu init` writes with the exact provider versions and checksums chosen. Commit it. Since 1.12 init records checksums for all platforms.
→ See [Module 02 — Installation & Setup: The lock file](./modules/02-installation/02-installation.md#terraformlockhcl--the-lock-file) · [Module 02 — Installation & Setup: Lock files across platforms](./modules/02-installation/02-installation.md#lock-files-across-platforms)

[↑ Back to TOC](#table-of-contents)

---

## M

### Managed Resource
A resource whose full lifecycle OpenTofu handles through a provider. Declared with `resource`.
→ See [Module 03 — Providers & Resources: Resources and meta-arguments](./modules/03-providers-and-resources/03-providers-and-resources.md#resource-meta-arguments)

### Meta-argument
An argument every resource or module accepts: `depends_on`, `count`, `for_each`, `provider` and `lifecycle`. Modules accept `providers` instead of `provider`.
→ See [Module 03 — Providers & Resources: Meta-arguments](./modules/03-providers-and-resources/03-providers-and-resources.md#resource-meta-arguments) · [Module 06 — Modules: Meta-arguments on modules](./modules/06-modules/06-modules.md#for_each-and-count-on-modules)

### Method (Encryption)
An `encryption` block (`method "type" "name" { }`) that says how data is encrypted: `aes_gcm`, `unencrypted` (for migration), or `external`. A method takes its keys from a **key provider**.
→ See [Module 15 — Security & Policy as Code: Methods](./modules/15-security-and-policy/15-security-and-policy.md#methods)

### Mock Provider (`mock_provider`)
A `tofu test` block (OpenTofu 1.8+) that replaces a real provider with generated values, so a test runs without creating anything. Also `mock_resource` and `mock_data` for defaults.
→ See [Module 11 — Testing: `mock_provider`](./modules/11-testing/11-testing.md#mock_provider-with-defaults) · [Module 11 — Testing: Mocks and overrides](./modules/11-testing/11-testing.md#mocks-and-overrides)

### Module
A directory of configuration files used as a unit, with inputs, outputs and resources. The main way to reuse code.
→ See [Module 06 — Modules: What a module is](./modules/06-modules/06-modules.md#what-a-module-is)

### Module Registry
A service that hosts versioned modules. The default is `registry.opentofu.org`, searchable at search.opentofu.org.
→ See [Module 06 — Modules: Registry sources](./modules/06-modules/06-modules.md#registry-sources) · [Module 06 — Modules: Public OpenTofu registry](./modules/06-modules/06-modules.md#public-opentofu-registry)

### `moved` Block
A block that records a rename or move, so OpenTofu updates state instead of destroying and recreating. Since 1.10 it can move between resource types.
→ See [Module 05 — State Management: The `moved` block](./modules/05-state-management/05-state-management.md#the-moved-block) · [Module 12 — Advanced Patterns: Moving between resource types](./modules/12-advanced-patterns/12-advanced-patterns.md#moving-between-resource-types-110)

[↑ Back to TOC](#table-of-contents)

---

## N

### `null_resource` (legacy)
A resource from the `null` provider with no real-world counterpart. Replaced by the built-in **`terraform_data`**. The course uses it only as a legacy example.
→ See [Module 03 — Providers & Resources: Legacy `null_resource`](./modules/03-providers-and-resources/03-providers-and-resources.md#legacy-null_resource) · [Module 16 — Migrating from Terraform: Migration lab](./modules/16-migrating-from-terraform/16-migrating-from-terraform.md#hands-on-migration-lab)

[↑ Back to TOC](#table-of-contents)

---

## O

### OCI Registry
A container-style registry (`oci://`) that can serve **modules** (OpenTofu 1.10+) and, through `oci_mirror` in the CLI configuration, **provider** mirrors. Supports pinning by digest.
→ See [Module 06 — Modules: OCI module sources](./modules/06-modules/06-modules.md#oci-registries-opentofu-110) · [Module 15 — Security & Policy as Code: OCI registry mirrors](./modules/15-security-and-policy/15-security-and-policy.md#oci-registry-mirrors)

### OIDC (OpenID Connect)
A protocol that lets a CI job exchange a short-lived identity token for cloud credentials, so no long-lived secret is stored. GitHub Actions uses `id-token: write`; GitLab uses `id_tokens`.
→ See [Module 10 — CI/CD Integration: Credentials and OIDC](./modules/10-cicd-integration/10-cicd-integration.md#credentials-and-oidc) · [Module 10 — CI/CD Integration: OIDC on GitHub Actions](./modules/10-cicd-integration/10-cicd-integration.md#oidc-on-github-actions)

### OpenTofu
The open-source Infrastructure as Code tool forked from Terraform in 2023 after HashiCorp changed its license, now governed by the Linux Foundation.
→ See [Module 01 — Introduction to OpenTofu: OpenTofu vs Terraform](./modules/01-introduction/01-introduction.md#opentofu-vs-terraform--the-full-story)

### Output Value
A value exposed by a module through an `output` block. Root outputs are printed after apply; child outputs go to the caller. Outputs can be `sensitive`, `ephemeral` or `deprecated`.
→ See [Module 04 — Variables & Outputs: Output values](./modules/04-variables-and-outputs/04-variables-and-outputs.md#output-values)

[↑ Back to TOC](#table-of-contents)

---

## P

### Partial Configuration
A backend block with some settings left out, supplied at `tofu init` with `-backend-config`, so secrets stay out of the code.
→ See [Module 09 — Backends & Remote State: Partial configuration](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#partial-configuration-and-credentials)

### Plan
The command `tofu plan` that compares configuration, state and real infrastructure and shows the changes. It changes nothing.
→ See [Module 01 — Introduction to OpenTofu: `tofu plan`](./modules/01-introduction/01-introduction.md#tofu-plan) · [Module 05 — State Management: The plan/refresh cycle](./modules/05-state-management/05-state-management.md#the-planrefresh-cycle-in-detail)

### Plan File (Saved Plan)
A file written by `tofu plan -out=FILE`. `tofu apply FILE` applies exactly that plan. A saved plan goes stale when state changes after it was made.
→ See [Module 10 — CI/CD Integration: Saved plans](./modules/10-cicd-integration/10-cicd-integration.md#saved-plans-whats-inside-and-why-they-go-stale) · [Module 14 — Troubleshooting: Saved plan is stale](./modules/14-troubleshooting/14-troubleshooting.md#saved-plan-is-stale)

### Plugin Binary
The executable that implements a provider. Installed in `.terraform/providers/` and spoken to over gRPC.
→ See [Module 01 — Introduction to OpenTofu: The provider protocol](./modules/01-introduction/01-introduction.md#the-provider-protocol-grpc) · [Module 02 — Installation & Setup: `.terraform/` directory contents](./modules/02-installation/02-installation.md#terraform-directory-contents)

### Plugin Cache
A directory (`TF_PLUGIN_CACHE_DIR` or `plugin_cache_dir`) where `init` keeps downloaded providers so they are shared between configurations.
→ See [Module 02 — Installation & Setup: Provider plugin cache](./modules/02-installation/02-installation.md#provider-plugin-cache) · [Module 10 — CI/CD Integration: Plugin cache in CI](./modules/10-cicd-integration/10-cicd-integration.md#provider-plugin-cache)

### Policy as Code
Rules about infrastructure written as code and tested like code, for example OPA **Rego** policies run by **Conftest** against the JSON plan, before apply.
→ See [Module 11 — Testing: Policy as code](./modules/11-testing/11-testing.md#policy-as-code) · [Module 10 — CI/CD Integration: Policy checks in CI](./modules/10-cicd-integration/10-cicd-integration.md#policy-security-and-cost-checks)

### `postcondition`
A condition inside a resource, data source or output that is checked after it is created or read. A failure is an error. Failing conditions can be tested with `expect_failures`.
→ See [Module 03 — Providers & Resources: Custom conditions](./modules/03-providers-and-resources/03-providers-and-resources.md#custom-conditions-preview) · [Module 11 — Testing: Pre- and postconditions](./modules/11-testing/11-testing.md#pre--and-postconditions)

### `precondition`
A condition checked before a resource, data source or output is evaluated. A failure is an error. Use it to guard inputs.
→ See [Module 03 — Providers & Resources: Custom conditions](./modules/03-providers-and-resources/03-providers-and-resources.md#custom-conditions-preview) · [Module 04 — Variables & Outputs: `precondition` for outputs](./modules/04-variables-and-outputs/04-variables-and-outputs.md#precondition-for-outputs)

### `prevent_destroy`
A `lifecycle` argument that makes any plan that would destroy the resource fail. Since 1.12 it can be a dynamic expression, for example based on the workspace.
→ See [Module 03 — Providers & Resources: `prevent_destroy`](./modules/03-providers-and-resources/03-providers-and-resources.md#prevent_destroy) · [Module 07 — Workspaces: Dynamic `prevent_destroy`](./modules/07-workspaces/07-workspaces.md#protecting-an-environment-dynamic-prevent_destroy)

### Provider
A plugin that connects OpenTofu to an API and supplies resource types, data sources and functions.
→ See [Module 03 — Providers & Resources: What is a provider?](./modules/03-providers-and-resources/03-providers-and-resources.md#what-is-a-provider)

### Provider Alias
An extra configuration of one provider, selected with `provider = type.alias`.
→ See [Module 03 — Providers & Resources: Provider aliases](./modules/03-providers-and-resources/03-providers-and-resources.md#provider-aliases)

### Provider `for_each`
Creates several configurations of one provider from a map or set, using `for_each` in the provider block (OpenTofu 1.9+). Resources pick an instance with `provider = type.alias[key]`.
→ See [Module 03 — Providers & Resources: Provider `for_each`](./modules/03-providers-and-resources/03-providers-and-resources.md#provider-for_each-19) · [Module 17 — What's New & Upgrading OpenTofu: Try it: provider `for_each`](./modules/17-whats-new-and-upgrades/17-whats-new-and-upgrades.md#try-it-provider-for_each)

### Provider Protocol
The versioned gRPC interface between core and providers (protocol versions 5 and 6).
→ See [Module 01 — Introduction to OpenTofu: The provider protocol](./modules/01-introduction/01-introduction.md#the-provider-protocol-grpc)

### Provider-Defined Function
A function supplied by a provider and called as `provider::name::function()` (OpenTofu 1.7+), for example `provider::local::direxists()`.
→ See [Module 03 — Providers & Resources: Provider-defined functions](./modules/03-providers-and-resources/03-providers-and-resources.md#provider-defined-functions) · [Module 08 — Functions & Expressions: In expressions](./modules/08-functions-and-expressions/08-functions-and-expressions.md#provider-defined-functions)

[↑ Back to TOC](#table-of-contents)

---

## R

### Reconciliation
Comparing desired and actual state and changing the real world to match. What `tofu apply` does.
→ See [Module 01 — Introduction to OpenTofu: Declarative vs imperative](./modules/01-introduction/01-introduction.md#declarative-vs-imperative)

### `refresh`
Reading the real state of each resource and updating state. It runs as part of plan and apply. `-refresh-only` shows and records only that, `-refresh=false` skips it.
→ See [Module 05 — State Management: Phase 1: Refresh](./modules/05-state-management/05-state-management.md#phase-1-refresh) · [Module 05 — State Management: Detecting drift](./modules/05-state-management/05-state-management.md#detecting-drift)

### Refresh-Only Plan
A plan mode (`tofu plan -refresh-only`, `tofu apply -refresh-only`) that only updates state to match reality and proposes no resource changes. The recommended way to accept or detect drift.
→ See [Module 10 — CI/CD Integration: Refresh-only plan vs full plan](./modules/10-cicd-integration/10-cicd-integration.md#refresh-only-plan-vs-full-plan) · [Module 05 — State Management: Remediating drift](./modules/05-state-management/05-state-management.md#remediating-drift)

### Remote State
State kept in a remote backend, which allows locking and teamwork. Another configuration can read its outputs with `terraform_remote_state`.
→ See [Module 09 — Backends & Remote State: Sharing data between configurations](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#sharing-data-between-configurations)

### `removed` Block
A block (OpenTofu 1.7+) that records that a resource left the configuration. With `lifecycle { destroy = false }` it removes the resource from state without destroying it.
→ See [Module 05 — State Management: The `removed` block](./modules/05-state-management/05-state-management.md#the-removed-block) · [Module 12 — Advanced Patterns: `moved` and `removed`](./modules/12-advanced-patterns/12-advanced-patterns.md#refactoring-with-moved-and-removed)

### `-replace`
A plan and apply flag (`-replace=ADDR`) that forces replacement of one resource. It is the replacement for `tofu taint`.
→ See [Module 05 — State Management: Forcing replacement](./modules/05-state-management/05-state-management.md#forcing-replacement)

### `replace-provider`
The command `tofu state replace-provider OLD NEW` that rewrites the provider address of resources in state, for example after a provider moves namespace.
→ See [Module 05 — State Management: `tofu state replace-provider`](./modules/05-state-management/05-state-management.md#tofu-state-replace-provider) · [Module 16 — Migrating from Terraform: Registry remap](./modules/16-migrating-from-terraform/16-migrating-from-terraform.md#providers-and-the-registry-remap)

### `replace_triggered_by`
A `lifecycle` argument that replaces a resource when another resource or attribute changes or is replaced.
→ See [Module 03 — Providers & Resources: `replace_triggered_by`](./modules/03-providers-and-resources/03-providers-and-resources.md#create_before_destroy-and-replace_triggered_by) · [Module 12 — Advanced Patterns: In depth](./modules/12-advanced-patterns/12-advanced-patterns.md#replace_triggered_by)

### Resource
A block that declares one real-world object, such as a file, a server or a DNS record. Declared with `resource`.
→ See [Module 03 — Providers & Resources: Resources and meta-arguments](./modules/03-providers-and-resources/03-providers-and-resources.md#resource-meta-arguments)

### Root Module
The directory where you run `tofu init` and `tofu apply`. It may call child modules.
→ See [Module 06 — Modules: Root module vs child modules](./modules/06-modules/06-modules.md#root-module-vs-child-modules)

[↑ Back to TOC](#table-of-contents)

---

## S

### Sensitive Value
A value marked `sensitive = true` on a variable or output, which OpenTofu hides in output. It is still stored in plain text in state and plan files unless they are encrypted.
→ See [Module 04 — Variables & Outputs: Sensitive values](./modules/04-variables-and-outputs/04-variables-and-outputs.md#sensitive-values) · [Module 12 — Advanced Patterns: What sensitive does and does not protect](./modules/12-advanced-patterns/12-advanced-patterns.md#sensitive-values-what-they-do-and-do-not-protect)

### Serial
A number in the state file that increases every time the state changes. It detects stale or conflicting state writes.
→ See [Module 05 — State Management: The `serial` and `lineage` fields](./modules/05-state-management/05-state-management.md#the-serial-and-lineage-fields)

### Speculative Plan
A plan that is never applied, for example the plan on a pull request.
→ See [Module 10 — CI/CD Integration: Pipeline anatomy](./modules/10-cicd-integration/10-cicd-integration.md#pipeline-anatomy)

### Splat Expression
A shortcut `resource.name[*].attr` that collects an attribute from every instance.
→ See [Module 08 — Functions & Expressions: Splat expressions](./modules/08-functions-and-expressions/08-functions-and-expressions.md#splat-expressions)

### State
The record (a JSON file) that maps resource addresses in your code to real objects and their last known attributes.
→ See [Module 05 — State Management: What is state](./modules/05-state-management/05-state-management.md#what-is-state-and-why-it-exists)

### State Encryption
See **Encryption (State and Plan)**.
→ See [Module 09 — Backends & Remote State: State encryption basics](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#state-encryption-basics-opentofu-17)

### State Lock
A lock that stops two operations from writing the same state. The S3 backend can lock with a lock file next to the state (`use_lockfile`).
→ See [Module 05 — State Management: State locking](./modules/05-state-management/05-state-management.md#state-locking) · [Module 09 — Backends & Remote State: `use_lockfile`](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#locking-with-use_lockfile)

[↑ Back to TOC](#table-of-contents)

---

## T

### Tainted
A resource marked as needing replacement. The command `tofu taint` does this but is deprecated in favour of `-replace`.
→ See [Module 05 — State Management: Forcing replacement](./modules/05-state-management/05-state-management.md#forcing-replacement)

### `templatefile()`
A function that renders a template file with a map of variables.
→ See [Module 08 — Functions & Expressions: `templatefile()` deep-dive](./modules/08-functions-and-expressions/08-functions-and-expressions.md#templatefile-deep-dive)

### `terraform_data`
A resource built into OpenTofu (provider `terraform.io/builtin/terraform`) that stores an `input`, can force replacement with `triggers_replace`, and hosts provisioners. It replaces `null_resource` and needs no provider download.
→ See [Module 03 — Providers & Resources: The `terraform_data` resource](./modules/03-providers-and-resources/03-providers-and-resources.md#the-terraform_data-resource)

### `terraform_remote_state`
A data source that reads the root outputs of another configuration's state.
→ See [Module 09 — Backends & Remote State: `terraform_remote_state`](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#terraform_remote_state)

### Test File (`.tftest.hcl`)
A file with `run` blocks that `tofu test` executes. Each `run` applies or plans the configuration and checks `assert` blocks. Overrides and mocks keep tests offline.
→ See [Module 11 — Testing: Test file anatomy](./modules/11-testing/11-testing.md#test-file-anatomy) · [Module 11 — Testing: How `tofu test` works](./modules/11-testing/11-testing.md#how-tofu-test-works)

### `TF_ENCRYPTION`
An environment variable holding encryption configuration (the same blocks as `terraform { encryption { } }`, without the wrapper). It is merged with the code, and the environment wins. Keeps keys out of the repository.
→ See [Module 15 — Security & Policy as Code: `TF_ENCRYPTION`](./modules/15-security-and-policy/15-security-and-policy.md#tf_encryption-keeping-keys-out-of-the-code)

### `TF_IN_AUTOMATION`
An environment variable that makes output less verbose and drops hints about commands to run next. It does **not** disable prompts; use `-input=false` or `TF_INPUT=0` for that.
→ See [Module 10 — CI/CD Integration: Running OpenTofu non-interactively](./modules/10-cicd-integration/10-cicd-integration.md#running-opentofu-non-interactively) · [Module 02 — Installation & Setup: Core variables](./modules/02-installation/02-installation.md#core-variables)

### `TF_LOG`
An environment variable that sets the log level (`TRACE`, `DEBUG`, `INFO`, `WARN`, `ERROR`). `TF_LOG_PATH` writes the log to a file.
→ See [Module 14 — Troubleshooting: Detailed logs](./modules/14-troubleshooting/14-troubleshooting.md#detailed-logs-tf_log) · [Module 02 — Installation & Setup: Log levels](./modules/02-installation/02-installation.md#log-levels)

### `TF_VAR_name`
Environment variables that set input variables, for example `TF_VAR_region=eu`.
→ See [Module 04 — Variables & Outputs: Environment variables](./modules/04-variables-and-outputs/04-variables-and-outputs.md#environment-variables) · [Module 04 — Variables & Outputs: Variable value precedence](./modules/04-variables-and-outputs/04-variables-and-outputs.md#variable-value-precedence)

### `tofu console`
An interactive prompt to evaluate expressions against your configuration and state.
→ See [Module 08 — Functions & Expressions: `tofu console`](./modules/08-functions-and-expressions/08-functions-and-expressions.md#tofu-console-as-a-function-playground)

### `.tofu` Files
Files with the extension `.tofu` that are used instead of a `.tf` file of the same name (OpenTofu 1.8+). They let a module use OpenTofu-only features while Terraform still reads the `.tf` file.
→ See [Module 01 — Introduction to OpenTofu: `.tf` vs `.tofu`](./modules/01-introduction/01-introduction.md#tf-vs-tofu-extensions) · [Module 06 — Modules: `.tofu` files in modules](./modules/06-modules/06-modules.md#use-tofu-files-for-opentofu-only-features)

### `tofu test`
The built-in test runner. See **Test File**, **Mock Provider** and **`expect_failures`**.
→ See [Module 11 — Testing: Running tests](./modules/11-testing/11-testing.md#running-tests)

### `try()`
A function that returns the first expression that does not fail.
→ See [Module 08 — Functions & Expressions: `try()`](./modules/08-functions-and-expressions/08-functions-and-expressions.md#try--first-successful-expression)

[↑ Back to TOC](#table-of-contents)

---

## U

### Unknown Value
A value that cannot be known until apply, shown as `(known after apply)`. It cannot be used in `count` or `for_each`.
→ See [Module 03 — Providers & Resources: When is a data source read?](./modules/03-providers-and-resources/03-providers-and-resources.md#when-is-a-data-source-read) · [Module 14 — Troubleshooting: Error reference](./modules/14-troubleshooting/14-troubleshooting.md#error--cause--fix-reference)

### Use Lockfile (`use_lockfile`)
An S3 backend setting (OpenTofu 1.10+) that locks state with a lock file in the bucket and needs no DynamoDB table. This is the preferred locking method. DynamoDB locking still works in OpenTofu.
→ See [Module 09 — Backends & Remote State: `use_lockfile`](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#locking-with-use_lockfile) · [Module 09 — Backends & Remote State: Moving off DynamoDB locking](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#moving-off-dynamodb-locking)

[↑ Back to TOC](#table-of-contents)

---

## V

### Validate
The command `tofu validate` that checks syntax and internal consistency. It needs `tofu init` first, but contacts no provider and reads no state.
→ See [Module 13 — Healthcheck: Built-in healthcheck commands](./modules/13-healthcheck/13-healthcheck.md#built-in-healthcheck-commands)

### Variable File (`.tfvars`)
A file with variable values. `terraform.tfvars` and `*.auto.tfvars` load automatically; others need `-var-file`.
→ See [Module 04 — Variables & Outputs: `.tfvars` files](./modules/04-variables-and-outputs/04-variables-and-outputs.md#tfvars-files)

### Version Constraint
A string such as `~> 2.5` or `>= 1.13.0` that limits acceptable versions of providers, modules or OpenTofu itself.
→ See [Module 02 — Installation & Setup: Version constraint operators](./modules/02-installation/02-installation.md#version-constraint-operators)

[↑ Back to TOC](#table-of-contents)

---

## W

### Working Directory
The directory with the root module, where you run the `tofu` commands.
→ See [Module 02 — Installation & Setup: Initialising a project](./modules/02-installation/02-installation.md#initialising-a-project)

### Workspace
A named state within one backend configuration. The default is `default`. Read the name with `terraform.workspace`.
→ See [Module 07 — Workspaces: What workspaces are](./modules/07-workspaces/07-workspaces.md#what-workspaces-are-and-arent)

### Write-Only Attribute
A resource argument (usually named `*_wo`, with a `*_wo_version` companion) that is sent to the provider but never stored in state or plan (OpenTofu 1.11+). It accepts ephemeral values.
→ See [Module 04 — Variables & Outputs: Write-only attributes](./modules/04-variables-and-outputs/04-variables-and-outputs.md#write-only-attributes) · [Module 12 — Advanced Patterns: Ephemeral values and write-only attributes](./modules/12-advanced-patterns/12-advanced-patterns.md#ephemeral-values-and-write-only-attributes)

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
