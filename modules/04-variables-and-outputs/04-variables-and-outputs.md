# Module 04 — Variables & Outputs

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-04-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Beginner-green)](.)
[![Time](https://img.shields.io/badge/Time-90%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
- [Input Variables](#input-variables)
  - [Basic Variable Declaration](#basic-variable-declaration)
  - [All Type Constraints](#all-type-constraints)
  - [Reserved Variable Names](#reserved-variable-names)
  - [`nullable` Argument](#nullable-argument)
  - [Validation Rules](#validation-rules)
  - [Cross-Variable Validation (1.9+)](#cross-variable-validation-19)
  - [`optional()` in Object Types](#optional-in-object-types)
- [Variable Value Precedence](#variable-value-precedence)
  - [`.tfvars` Files](#tfvars-files)
  - [Environment Variables](#environment-variables)
  - [Variable Files Format](#variable-files-format)
- [Output Values](#output-values)
  - [Basic Output](#basic-output)
  - [`sensitive` Output](#sensitive-output)
  - [`depends_on` for Outputs](#depends_on-for-outputs)
  - [`precondition` for Outputs](#precondition-for-outputs)
  - [Accessing Outputs](#accessing-outputs)
- [Local Values](#local-values)
  - [When to Use Locals](#when-to-use-locals)
  - [Locals Referencing Other Locals](#locals-referencing-other-locals)
- [Sensitive Values](#sensitive-values)
  - [Marking Variables as Sensitive](#marking-variables-as-sensitive)
  - [Sensitive Propagation](#sensitive-propagation)
  - [The State File Warning](#the-state-file-warning)
  - [Sensitive Values and `for_each`](#sensitive-values-and-for_each)
  - [Secrets Management Patterns](#secrets-management-patterns)
- [Ephemeral Values and Write-Only Attributes](#ephemeral-values-and-write-only-attributes)
  - [Ephemeral Variables and Outputs](#ephemeral-variables-and-outputs)
  - [Ephemeral Resources](#ephemeral-resources)
  - [Write-Only Attributes](#write-only-attributes)
- [Variable Lifecycle Arguments: deprecated and const](#variable-lifecycle-arguments-deprecated-and-const)
  - [`deprecated` (1.10+)](#deprecated-110)
  - [`const` (1.12+)](#const-112)
- [Early Evaluation](#early-evaluation)
- [Complex Variable Patterns](#complex-variable-patterns)
  - [`map(object(...))` for Per-Environment Configuration](#mapobject-for-per-environment-configuration)
  - [Merging Maps for Default Override](#merging-maps-for-default-override)
  - [Defaults for Optional Object Attributes](#defaults-for-optional-object-attributes)
  - [`templatefile()` for Rendered Summaries](#templatefile-for-rendered-summaries)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Typed Variables and Outputs](#exercise-1--easy-typed-variables-and-outputs)
  - [Exercise 2 — Medium: Complex Object Variable with Validation](#exercise-2--medium-complex-object-variable-with-validation)
  - [Exercise 3 — Hard: Variable Schema with Sensitive and Ephemeral Handling](#exercise-3--hard-variable-schema-with-sensitive-and-ephemeral-handling)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Variables and outputs are the public interface of any OpenTofu module. Input variables accept values from the caller; output values expose results to the caller or terminal. Local values reduce repetition within a module.

Getting variables right is critical: well-typed, validated variables prevent entire categories of runtime errors and make modules self-documenting.

**Learning objectives.** By the end of this module you will be able to:
- Declare variables with every HCL type constraint, including `optional()` attributes with defaults
- Use every variable argument: `type`, `default`, `description`, `validation`, `sensitive`, `nullable`, `ephemeral`, `deprecated` and `const`
- Write validation rules with interpolated error messages and cross-variable checks (1.9+)
- Explain the exact order in which variable values are resolved
- Write outputs with `sensitive`, `precondition` and `depends_on`, and read them with `tofu output`
- Use local values to name expressions and avoid repetition
- Explain what `sensitive` does and does not protect, and keep secrets out of state with ephemeral values (1.11+)
- Use variables in backend and module source configuration (early evaluation, 1.8+)

**Prerequisites:**
- Modules 01–03 completed
- OpenTofu 1.13 installed

The worked example is in [`examples/`](examples/) (see [`examples/README.md`](examples/README.md)); solutions are in [`solutions/`](solutions/).

[↑ Back to TOC](#table-of-contents)

---

## Input Variables

Input variables parameterise your configuration. They are declared with `variable` blocks and referenced as `var.<name>`.

### Basic Variable Declaration

```hcl
# variables.tf
variable "environment" {
  type        = string
  description = "The deployment environment (dev, staging, prod)"
  default     = "dev"
}

variable "instance_count" {
  type        = number
  description = "Number of instances to create"
  default     = 1
}

variable "enable_logging" {
  type        = bool
  description = "Whether to enable detailed logging"
  default     = false
}
```

### All Type Constraints

```hcl
# Primitive types
variable "name"     { type = string }
variable "replicas" { type = number }
variable "enabled"  { type = bool   }

# Collection types (elements must be the same type)
variable "names"  { type = list(string)        }
variable "tags"   { type = map(string)         }
variable "ids"    { type = set(string)         }

# Structural types (elements can be different types)
variable "server" {
  type = object({
    name    = string
    port    = number
    enabled = bool
    tags    = map(string)
  })
}

variable "coordinates" {
  type = tuple([string, number, bool])
  # Fixed-length, ordered, mixed types: ["hostname", 8080, true]
}

# any — accepts any type (avoid in validated code; use for generic modules)
variable "config" { type = any }
```

> Single-line blocks like these are fine for illustration; `tofu fmt` expands them in real files.

### Reserved Variable Names

Some names are reserved because they are meta-arguments of `module` blocks: `source`, `version`, `providers`, `count`, `for_each`, `lifecycle`, `depends_on` and `locals`. Declaring one is an error (real output):

```
Error: Invalid variable name

The variable name "count" is reserved due to its special meaning inside module blocks.
```

Use a descriptive name such as `replicas` or `instance_count` instead.

### `nullable` Argument

Controls whether the variable can be `null` inside the module. **The default is `nullable = true`**, so a caller can pass `null` explicitly and your code must cope with it.

```hcl
variable "optional_name" {
  type    = string
  default = null    # optional: null means "not set"
}

variable "port" {
  type     = number
  default  = 8080
  nullable = false  # a caller passing null gets the default (8080) instead
}

variable "required_name" {
  type     = string
  nullable = false  # no default: passing null is an error
}
```

### Validation Rules

Add `validation` blocks to enforce invariants on variable values:

```hcl
variable "environment" {
  type        = string
  description = "Deployment environment"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "port" {
  type        = number
  description = "Application port"

  validation {
    condition     = var.port >= 1024 && var.port <= 65535
    error_message = "Port must be between 1024 and 65535 (inclusive)."
  }
}

variable "name" {
  type        = string
  description = "Resource name"

  validation {
    condition     = length(var.name) >= 3 && length(var.name) <= 63
    error_message = "Name must be between 3 and 63 characters."
  }

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*[a-z0-9]$", var.name))
    error_message = "Name must start with a letter, end with a letter or digit, and contain only lowercase letters, digits, and hyphens."
  }
}
```

Multiple `validation` blocks are evaluated independently — all must pass. The `condition` must evaluate to `true`.

`error_message` may use interpolation, which makes errors far easier to act on. From this module's example (real output for `-var 'app={name="my-app",environment="test"}'`):

```hcl
  validation {
    condition     = contains(["dev", "staging", "prod"], var.app.environment)
    error_message = "Environment must be one of: dev, staging, prod. Got \"${var.app.environment}\"."
  }
```

```
Error: Invalid value for variable

  on variables.tf line 1:
   1: variable "app" {
    ├────────────────
    │ var.app.environment is "test"

Environment must be one of: dev, staging, prod. Got "test".

This was checked by the validation rule at variables.tf:22,3-13.
```

### Cross-Variable Validation (1.9+)

Since OpenTofu 1.9 a validation rule may refer to **other** variables (and to locals and data sources), not only to itself:

```hcl
variable "max_replicas" {
  type    = number
  default = 10

  validation {
    condition     = var.max_replicas >= var.app.replicas
    error_message = "max_replicas (${var.max_replicas}) must be at least app.replicas (${var.app.replicas})."
  }
}
```

```
Error: Invalid value for variable

  on variables.tf line 38:
  38: variable "max_replicas" {
    ├────────────────
    │ var.app.replicas is 1
    │ var.max_replicas is 0

max_replicas (0) must be at least app.replicas (1).
```

### `optional()` in Object Types

`optional()` is a **type modifier** (not a function you can call elsewhere): inside an `object()` type constraint it allows certain object attributes to be omitted, with an optional default value:

```hcl
variable "server_config" {
  type = object({
    name    = string
    port    = optional(number, 8080)      # defaults to 8080 if omitted
    enabled = optional(bool, true)         # defaults to true if omitted
    tags    = optional(map(string), {})    # defaults to empty map if omitted
    tls = optional(object({
      cert_path = string
      key_path  = string
    }))   # defaults to null if omitted
  })
  default = {
    name = "default-server"
  }
}
```

With `optional()`, callers only need to provide `name`; everything else has a sensible default.

[↑ Back to TOC](#table-of-contents)

---

## Variable Value Precedence

OpenTofu resolves variable values from multiple sources. When the same variable is set in several places, **later sources override earlier ones**:

| Priority | Source | Example |
|---|---|---|
| 1 (lowest) | Default value in the `variable` block | `default = "dev"` |
| 2 | `TF_VAR_<name>` environment variables | `TF_VAR_environment=prod` |
| 3 | `terraform.tfvars` (auto-loaded) | `environment = "staging"` |
| 4 | `terraform.tfvars.json` (auto-loaded) | `{"environment": "staging"}` |
| 5 | `*.auto.tfvars` and `*.auto.tfvars.json`, in lexical order of file name | `prod.auto.tfvars` |
| 6 (highest) | `-var` and `-var-file` on the command line, **in the order given** | `-var-file=prod.tfvars -var="environment=qa"` |

```mermaid
flowchart LR
    D[default] --> E[TF_VAR_*] --> T[terraform.tfvars] --> J[terraform.tfvars.json] --> A["*.auto.tfvars(.json)<br/>lexical order"] --> C["-var / -var-file<br/>command-line order"]
```

Each of these was verified with OpenTofu 1.13.12. Two consequences surprise people:

- A `terraform.tfvars` in the directory **beats** an exported `TF_VAR_...`. Environment variables are the lowest-priority way to set a value, not the highest.
- `-var` and `-var-file` have the same priority; whichever comes **last** on the command line wins. `tofu plan -var="env=a" -var-file=prod.tfvars` uses the value from `prod.tfvars`.

For map and object variables the last value **replaces** earlier ones entirely; they are not merged.

If a variable without a default gets no value at all, OpenTofu prompts for it interactively (or fails with `-input=false`, which is what CI should use).

### `.tfvars` Files

```hcl
# terraform.tfvars — auto-loaded
environment    = "staging"
instance_count = 3
enable_logging = true
```

```hcl
# prod.auto.tfvars — auto-loaded (*.auto.tfvars)
environment    = "prod"
instance_count = 10
```

```hcl
# custom.tfvars — only loaded with -var-file=custom.tfvars
instance_count = 5
```

### Environment Variables

```bash
# Set a string variable
export TF_VAR_environment="prod"

# Set a complex variable (JSON syntax)
export TF_VAR_server_config='{"name":"web","port":443}'

# Apply with env var
tofu apply
```

### Variable Files Format

`.tfvars` files support both HCL and JSON:

`prod.tfvars.json` (JSON allows no comments):

```json
{
  "environment": "prod",
  "instance_count": 10,
  "tags": {
    "team": "platform",
    "cost-centre": "engineering"
  }
}
```

[↑ Back to TOC](#table-of-contents)

---

## Output Values

Output values expose information from a module after apply. In the root module, they are printed to the terminal. In child modules, they are accessible to the calling module.

### Basic Output

```hcl
# outputs.tf
output "file_path" {
  description = "The path of the created file"
  value       = local_file.config.filename
}

output "all_file_paths" {
  description = "Paths of all created files"
  value       = { for k, v in local_file.configs : k => v.filename }
}
```

### `sensitive` Output

```hcl
output "api_key" {
  description = "The generated API key (sensitive)"
  value       = random_password.api_key.result
  sensitive   = true
  # Value is redacted in terminal output:
  # api_key = <sensitive>
  # But IS stored in state in plaintext
}
```

An output **must** be marked `sensitive = true` if its value is derived from a sensitive value; otherwise `tofu plan` fails with "Output refers to sensitive values". `tofu output -raw api_key` or `tofu output -json` prints the real value — the redaction is only for casual display.

### `depends_on` for Outputs

Rarely needed, but useful when an output's value is correct but the resource it describes
has a side effect that must complete first:

```hcl
output "app_url" {
  value      = "http://localhost:${var.port}"
  depends_on = [terraform_data.start_app]
}
```

### `precondition` for Outputs

A `precondition` on an output checks an assumption before the value is exposed. Preconditions are evaluated **during plan too**, whenever their inputs are known, so they must only test things that are true at plan time. From the example:

```hcl
output "config_path" {
  value = abspath(local_file.app_config.filename)

  precondition {
    condition     = endswith(local_file.app_config.filename, ".json")
    error_message = "The app config must be written as a .json file."
  }
}
```

A common mistake is testing for the file itself with `fileexists()`. On the very first plan the file does not exist yet, so the plan fails before anything is created (real output):

```
Error: Module output value precondition failed

  on main.tf line 20, in output "p":
  20:     condition     = fileexists(local_file.single.filename)
    ├────────────────
    │ local_file.single.filename is "./out/single.txt"

Config file was not created at the expected path.
```

Resource-level `precondition`/`postcondition` and `check` blocks are introduced in [Module 03](../03-providers-and-resources/03-providers-and-resources.md#custom-conditions-preview) and covered in depth in [Module 12](../12-advanced-patterns/12-advanced-patterns.md).

### Accessing Outputs

```bash
# Print all outputs
tofu output

# Print a specific output (raw value, no quotes)
tofu output -raw file_path

# Print outputs as JSON
tofu output -json

# Print a specific output as JSON
tofu output -json all_file_paths
```

Real `tofu output` from the example (run in `/w/e`; your absolute path differs). Note `db_password = <sensitive>`:

```
app_summary = "App 'my-app' deployed to 'dev' with 1 replica(s)"
config_path = "/w/e/output/my-app-dev.json"
db_password = <sensitive>
effective_replicas = 1
is_production = false
summary_path = "output/my-app-summary.txt"
tags = {
  "app" = "my-app"
  "environment" = "dev"
  "managed_by" = "opentofu"
  "team" = "platform"
}
```

[↑ Back to TOC](#table-of-contents)

---

## Local Values

Local values (`locals`) are named expressions scoped to the current module. Unlike variables, they cannot be overridden from outside the module.

### When to Use Locals

Use locals when:
- An expression appears more than once
- A complex expression benefits from a readable name
- You want to compute a value from multiple variables

```hcl
locals {
  # Combine multiple variables into a derived value
  app_name = "${var.project}-${var.environment}"

  # Avoid repeating a long expression
  common_tags = {
    project     = var.project
    environment = var.environment
    managed_by  = "opentofu"
  }

  # Conditional logic
  is_production = var.environment == "prod"
  replica_count = local.is_production ? 3 : 1

  # Complex transformations
  instance_names = [
    for i in range(local.replica_count) :
    "${local.app_name}-${i}"
  ]
}

resource "local_file" "config" {
  filename = "output/${local.app_name}/config.txt"
  content  = "replicas: ${local.replica_count}"
}
```

### Locals Referencing Other Locals

Locals can reference other locals. OpenTofu resolves them in dependency order:

```hcl
locals {
  base_name    = "${var.project}-${var.environment}"
  full_name    = "${local.base_name}-${var.region}"
  config_path  = "configs/${local.full_name}"
}
```

Circular references between locals are not allowed and will cause an error.

> **Avoid `timestamp()` in locals, tags and file contents.** It returns the current time on every run, so every plan shows a change and resources are updated forever. Use a fixed value, a variable, `plantimestamp()` only where a per-plan value is really wanted, or `ignore_changes` on that attribute.

[↑ Back to TOC](#table-of-contents)

---

## Sensitive Values

Handling sensitive data (passwords, API keys, tokens) correctly is critical.

### Marking Variables as Sensitive

```hcl
variable "db_password" {
  type        = string
  description = "Database password"
  sensitive   = true
}
```

When a variable is sensitive:
- Its value is **redacted** from plan/apply CLI output: `(sensitive value)`
- The redaction **propagates** — any resource attribute or output that uses the sensitive value is also redacted
- The value is **still stored in plaintext** in the state file

### Sensitive Propagation

```hcl
variable "api_key" {
  type      = string
  sensitive = true
}

locals {
  # This local is automatically sensitive because it references a sensitive variable
  auth_header = "Bearer ${var.api_key}"
}

resource "local_sensitive_file" "auth_config" {
  filename = "${path.module}/output/auth.txt"
  content  = local.auth_header   # shown as (sensitive value) in plans
}

output "config_preview" {
  value     = local_file.auth_config.content
  sensitive = true   # must explicitly mark output as sensitive
}
```

### The State File Warning

**The most important caveat about sensitive values:**

Sensitive marking in OpenTofu only affects **CLI output redaction**. The actual value is stored in plaintext in `terraform.tfstate`:

```json
{
  "resources": [{
    "instances": [{
      "attributes": {
        "content": "Bearer sk-actual-secret-api-key-here"
      }
    }]
  }]
}
```

In the example, `local_sensitive_file.db_credentials` is planned like this (real output):

```
  # local_sensitive_file.db_credentials will be created
  + resource "local_sensitive_file" "db_credentials" {
      + content              = (sensitive value)
      ...
      + file_permission      = "0600"
      + filename             = "output/my-app-db.env"
```

### Sensitive Values and `for_each`

A sensitive value cannot be used as `for_each` (the keys would appear in resource addresses). Real output:

```
Error: Invalid for_each argument

  ... var.keys has a sensitive value

Sensitive values, or values derived from sensitive values, cannot be used as
for_each arguments. If used, the sensitive value could be exposed as a
resource instance key.
```

Keep the non-secret structure (names, ports) in one variable and the secrets in another, then look the secret up by key inside the resource: `for_each = var.services` and `content = var.api_keys[each.key]`. `nonsensitive()` exists, but only use it on values that are genuinely not secret (such as a hash).

**Mitigations:**
- Use remote state backends with encryption at rest (Module 09)
- Restrict access to the state file
- Use OpenTofu 1.7+ state and plan encryption ([Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md))
- Use `random_password` (not `random_string`) for generated secrets; its `result` is sensitive
- Use `local_sensitive_file` for files with secret content
- Never commit state or saved plan files to Git
- Best of all: keep the secret out of state entirely with [ephemeral values](#ephemeral-values-and-write-only-attributes)

### Secrets Management Patterns

For production use, avoid putting secrets in variables entirely. Instead:

1. **Environment variables at runtime** — inject secrets as `TF_VAR_*` from a secrets manager in CI/CD, into an `ephemeral` variable
2. **Ephemeral resources** — fetch secrets from Vault/OpenBao or a cloud secret store during the run only (1.11+)
3. **Write-only attributes** — send the secret to the provider without storing it (1.11+)
4. **Data sources** — read secrets from secret stores (note: data source results *are* stored in state)

[↑ Back to TOC](#table-of-contents)

---

## Ephemeral Values and Write-Only Attributes

`sensitive` hides values from the screen; **ephemeral** values (OpenTofu 1.11+) are never written to the state or to saved plan files at all.

### Ephemeral Variables and Outputs

```hcl
variable "deploy_token" {
  type      = string
  default   = null
  ephemeral = true
}
```

An ephemeral value may only be used where OpenTofu does not need to remember it: provider configuration, provisioners and `connection` blocks, other ephemeral variables, locals and outputs, ephemeral resources, and write-only attributes. Anything that depends on it is ephemeral too.

The example passes the token to a provisioner's environment:

```hcl
resource "terraform_data" "deploy_hook" {
  triggers_replace = [local_file.app_config.content]

  provisioner "local-exec" {
    command = "echo \"deploy hook ran (token supplied: $HAS_TOKEN)\""
    environment = {
      HAS_TOKEN = var.deploy_token == null ? "no" : "yes"
    }
  }
}
```

```bash
TF_VAR_deploy_token=abc123 tofu apply
grep -c abc123 terraform.tfstate   # 0 — the token is not in state
```

Ephemeral values are rejected where they would be stored. Real errors:

```
Error: Ephemeral value used in non-ephemeral context

Attribute ".input" is referencing an ephemeral value but ephemeral values can
be referenced only by other ephemeral attributes or by write-only ones.
```

```
Error: Output does not allow ephemeral value

The value that was generated for the output is ephemeral, but it is not
configured to allow one.
```

A child module output can be declared `ephemeral = true` to pass an ephemeral value to its caller; root module outputs cannot be ephemeral. `ephemeralasnull(value)` turns ephemeral parts of a value into `null` when you need the non-secret remainder.

### Ephemeral Resources

An `ephemeral` block is like a data source that is opened during the run and closed afterwards, never stored:

```hcl
ephemeral "random_password" "bootstrap" {
  length = 20
}
```

The plan shows `ephemeral.random_password.bootstrap: Opening...` / `Closing...` instead of a stored resource. In real projects the source is a secret store (Vault, AWS Secrets Manager, …).

### Write-Only Attributes

A **write-only** attribute accepts a value (ephemeral or not) and passes it to the provider, but the provider never returns it and OpenTofu never stores it. Write-only attributes usually end in `_wo` and come with a version argument that you bump to trigger an update. Illustrative only (the `local` and `random` providers have none):

```hcl
ephemeral "random_password" "db" {
  length = 24
}

resource "aws_db_instance" "main" {
  # ...
  password_wo         = ephemeral.random_password.db.result
  password_wo_version = 1 # increment to rotate the password
}
```

Encryption of state, ephemeral patterns for real secret stores and supply-chain security are covered in [Module 15 — Security and Policy](../15-security-and-policy/15-security-and-policy.md).

[↑ Back to TOC](#table-of-contents)

---

## Variable Lifecycle Arguments: deprecated and const

### `deprecated` (1.10+)

Mark a variable (or output) that callers should stop using. Anyone who sets it gets a warning with your message:

```hcl
variable "log_format" {
  type       = string
  default    = null
  deprecated = "log_format is ignored; set app.log_level instead. It will be removed in the next major version of this example."
}
```

Real output for `tofu plan -var log_format=json`:

```
Warning: Deprecated variable used from the root module

  on variables.tf line 75:
  75: variable "log_format" {

The root variable "log_format" is deprecated with the following message:
log_format is ignored; set app.log_level instead. It will be removed in the
next major version of this example.
```

`tofu plan -deprecation=module:local` (or `module:none`) hides deprecation warnings raised by remote modules, keeping only those from local modules (see `tofu plan -help`).

### `const` (1.12+)

`const = true` declares that the variable's value must be computable without access to state, so it can always be used for [early evaluation](#early-evaluation) (backend configuration and module `source`/`version`). `const = false` forbids such use. If you omit `const`, OpenTofu decides from how the variable is used.

```hcl
variable "module_version" {
  type    = string
  default = "v2"
  const   = true
}
```

Use `const = true` on variables that select modules or backends, so that the intent is documented and checked.

[↑ Back to TOC](#table-of-contents)

---

## Early Evaluation

Since OpenTofu 1.8, variables and locals can be used in places that are evaluated **before** any state is read: the `backend` block, module `source` and `version`, and the `encryption` block. Only values known without state are allowed: variables, locals built from them, and functions — not resource attributes or data sources.

This works with OpenTofu 1.13.12 (verified):

```hcl
variable "module_version" {
  type    = string
  default = "v2"
  const   = true
}

variable "state_path" {
  type    = string
  default = "state/dev.tfstate"
}

terraform {
  backend "local" {
    path = var.state_path
  }
}

module "files" {
  source = "./modules/files-${var.module_version}"
}
```

Notes:
- `tofu init` needs the values, so pass `-var`/`-var-file` to `init` too when they differ from the defaults (`init -var` exists since 1.9).
- Sensitive values are not allowed in backend configuration or module sources (1.9+), because they would be exposed while initialising.
- In Terraform these places only accept literal values; early evaluation is an OpenTofu feature ([Module 16](../16-migrating-from-terraform/16-migrating-from-terraform.md)). Remote backends are covered in [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md).

[↑ Back to TOC](#table-of-contents)

---

## Complex Variable Patterns

### `map(object(...))` for Per-Environment Configuration

A powerful pattern for multi-environment configs:

```hcl
variable "environments" {
  type = map(object({
    replica_count  = number
    debug_enabled  = bool
    allowed_ips    = list(string)
    extra_config   = optional(map(string), {})
  }))

  default = {
    dev = {
      replica_count = 1
      debug_enabled = true
      allowed_ips   = ["0.0.0.0/0"]
    }
    staging = {
      replica_count = 2
      debug_enabled = false
      allowed_ips   = ["10.0.0.0/8"]
    }
    prod = {
      replica_count = 5
      debug_enabled = false
      allowed_ips   = ["10.0.0.0/8", "172.16.0.0/12"]
    }
  }

  validation {
    condition     = alltrue([for env, cfg in var.environments : cfg.replica_count > 0])
    error_message = "All environments must have at least one replica."
  }
}

resource "local_file" "env_configs" {
  for_each = var.environments

  filename = "output/${each.key}-config.json"
  content  = jsonencode({
    environment   = each.key
    replicas      = each.value.replica_count
    debug         = each.value.debug_enabled
    allowed_ips   = each.value.allowed_ips
    extra         = each.value.extra_config
  })
}
```

### Merging Maps for Default Override

```hcl
variable "custom_tags" {
  type    = map(string)
  default = {}
}

locals {
  default_tags = {
    managed_by  = "opentofu"
    environment = var.environment
  }

  # Custom tags override defaults
  final_tags = merge(local.default_tags, var.custom_tags)
}
```

### Defaults for Optional Object Attributes

To give optional object attributes default values, pass the default as the **second argument to
`optional()`** directly in the type constraint. OpenTofu fills in any omitted attribute with that
default — including nested objects — so you don't need a separate merge step.

```hcl
variable "server" {
  type = object({
    name = string
    port = optional(number, 8080)
    tls = optional(object({
      enabled     = optional(bool, false)
      min_version = optional(string, "TLS1.2")
    }), {}) # the trailing {} makes the whole tls object optional and lets its own defaults apply
  })
}

# Given input { name = "web" }, var.server resolves to:
#   { name = "web", port = 8080, tls = { enabled = false, min_version = "TLS1.2" } }
```

> **Note:** Older Terraform exposed a `defaults()` function for this, but it was an experiment that
> was removed once optional attributes went GA. Use the two-argument `optional(type, default)` form
> shown above — it is the supported approach in OpenTofu.

### `templatefile()` for Rendered Summaries

Combine variables and outputs to generate human-readable summaries:

```hcl
# templates/summary.tpl
Deployment Summary
==================
Environment : ${environment}
App Name    : ${app_name}
Replicas    : ${replicas}
Files Created:
%{ for f in files ~}
  - ${f}
%{ endfor ~}

# main.tf
resource "local_file" "deployment_summary" {
  filename = "output/deployment-summary.txt"
  content  = templatefile("${path.module}/templates/summary.tpl", {
    environment = var.environment
    app_name    = local.app_name
    replicas    = local.replica_count
    files       = [for f in local_file.env_configs : f.filename]
  })
}
```

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/).

### Exercise 1 — Easy: Typed Variables and Outputs

In a new directory, build a small configuration with a proper variable interface:

1. Add `variable "files"` of type `map(string)` (keys = filenames, values = content)
2. Add `variable "output_dir"` of type `string` with default `"output"`
3. Add `variable "file_permission"` of type `string` with default `"0644"` and a validation that it matches the pattern `^0[0-7]{3}$`
4. Use `for_each` on `var.files` to create the files in `var.output_dir`
5. Add an output `file_map` that outputs `map(string)` of filename → absolute path (use `abspath()`: `local_file` paths are relative to the working directory)
6. Add an output `file_count` that outputs the number of files created

---

### Exercise 2 — Medium: Complex Object Variable with Validation

Design a configuration for a "simulated app deployment":

1. Create a variable `app` of type `object({...})` with:
   - `name` (string, required, validation: 3–63 chars, lowercase alphanumeric + hyphens)
   - `environment` (string, required, validation: must be dev/staging/prod)
   - `replicas` (number, optional, default: 1, validation: 1–20)
   - `feature_flags` (map(bool), optional, default: `{}`)
   - `log_level` (string, optional, default: `"info"`, validation: must be trace/debug/info/warn/error)

2. Use `templatefile()` to generate an `output/app-config.json` file with all settings rendered

3. Create an output `app_summary` that is a human-readable string (not sensitive) describing the deployment

4. Demonstrate that passing invalid values (e.g., `environment = "test"`) produces clear validation error messages that include the offending value
5. Add a `terraform.tfvars` for dev and a `prod.tfvars`, and show which value wins for `tofu plan -var-file=prod.tfvars` with `TF_VAR_app` also exported

---

### Exercise 3 — Hard: Variable Schema with Sensitive and Ephemeral Handling

Build a configuration that simulates a secrets-aware deployment:

1. Create a `map(object(...))` variable `services` (not sensitive) where each service has:
   - `port` (number)
   - `config` (map(string), optional, default `{}`)

2. Create a separate variable `api_keys` of type `map(string)` with `sensitive = true`, keyed by service name. Add a validation that every key of `var.services` has an API key (cross-variable validation).

3. For each service, create:
   - A `local_file` containing non-sensitive configuration (name, port, config)
   - A `local_sensitive_file` containing only a hash of the API key: `sha256(var.api_keys[each.key])`
   - One `local_file` summary that lists all services with their ports (no API keys)

4. Add outputs:
   - `service_ports` — map of service name → port (not sensitive)
   - `service_count` — number of services
   - Try to output `var.api_keys` without `sensitive = true` and read the error

5. Try `for_each = var.api_keys` and read the error. Explain why the structure in step 1–2 avoids it.

6. Add an ephemeral variable `deploy_token` used only in a `local-exec` provisioner's `environment`, apply with `TF_VAR_deploy_token=...`, and show that the token is not in `terraform.tfstate`.

7. Write a comment explaining what `sensitive` does AND does NOT protect, and how ephemeral values change that.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. `TF_VAR_env=prod` is exported and `terraform.tfvars` sets `env = "dev"`. Which value is used by `tofu plan`?
   <details><summary>Answer</summary><code>"dev"</code>. <code>terraform.tfvars</code> has higher priority than environment variables. Only <code>*.auto.tfvars</code> files and <code>-var</code>/<code>-var-file</code> beat it.</details>

2. What happens with `tofu plan -var="env=a" -var-file=b.tfvars` if `b.tfvars` sets `env = "b"`?
   <details><summary>Answer</summary><code>env</code> is <code>"b"</code>: <code>-var</code> and <code>-var-file</code> are processed in command-line order and the last one wins.</details>

3. Why can't you declare `variable "count"`?
   <details><summary>Answer</summary><code>count</code> is reserved because it is a meta-argument of <code>module</code> blocks. The same applies to <code>source</code>, <code>version</code>, <code>providers</code>, <code>for_each</code>, <code>lifecycle</code>, <code>depends_on</code> and <code>locals</code>.</details>

4. A variable has `sensitive = true`. Is its value safe in the state file?
   <details><summary>Answer</summary>No. <code>sensitive</code> only redacts CLI output. The value is stored in plaintext in state and saved plans. To keep it out of state, make it <code>ephemeral = true</code> (1.11+) and use it only in ephemeral contexts or write-only attributes.</details>

5. Why does `precondition { condition = fileexists(local_file.x.filename) }` on an output break the first plan?
   <details><summary>Answer</summary>Output preconditions are checked during plan when their inputs are known. The filename is known, but the file is only created during apply, so <code>fileexists()</code> is false on the first plan.</details>

6. What is wrong with `tags = { created = timestamp() }`?
   <details><summary>Answer</summary><code>timestamp()</code> changes on every run, so every plan shows a change to every resource using it.</details>

7. Can a validation block for `var.max` refer to `var.min`?
   <details><summary>Answer</summary>Yes, since OpenTofu 1.9. Before that, validation rules could only refer to the variable being validated.</details>

8. Which of these can use a variable through early evaluation: a `backend` block, a module `source`, a resource's `count`?
   <details><summary>Answer</summary>All three can use variables, but only the backend block and module <code>source</code>/<code>version</code> (and <code>encryption</code>) are early-evaluated — before state is read. <code>count</code> is evaluated during normal planning. Mark such variables <code>const = true</code> (1.12+) to make the intent explicit.</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu Input Variables](https://opentofu.org/docs/language/values/variables/) — Full variable reference including all arguments
- [OpenTofu Output Values](https://opentofu.org/docs/language/values/outputs/) — Output value reference
- [OpenTofu Local Values](https://opentofu.org/docs/language/values/locals/) — Locals reference
- [Type Constraints](https://opentofu.org/docs/language/expressions/type-constraints/) — Complete type system documentation
- [Sensitive Data in State](https://opentofu.org/docs/language/state/sensitive-data/) — Implications of sensitive values in state
- [Variable Validation](https://opentofu.org/docs/language/expressions/custom-conditions/#input-variable-validation) — Validation rule syntax and best practices
- [Ephemerality](https://opentofu.org/docs/language/ephemerality/) — Ephemeral variables, outputs, resources and write-only attributes
- [Early evaluation](https://opentofu.org/docs/language/values/variables/) — Variables in backend and module source configuration

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| Type constraints | Always type your variables; use `object({})` with `optional()` for structured configs |
| Reserved names | `source`, `version`, `providers`, `count`, `for_each`, `lifecycle`, `depends_on`, `locals` |
| Validation | Catch errors at plan time; `error_message` can interpolate; cross-variable checks since 1.9 |
| Resolution order | default < `TF_VAR_*` < `terraform.tfvars` < `terraform.tfvars.json` < `*.auto.tfvars` < `-var`/`-var-file` (last wins) |
| Outputs | The public interface of a module; use `sensitive` for secret values |
| Locals | Reduce repetition; not overridable from outside; can reference other locals |
| Sensitive values | Redacted in CLI output but stored in plaintext in state — protect state access |
| Ephemeral values | Never stored in state or plan (1.11+); usable only in ephemeral contexts and write-only attributes |
| `deprecated` / `const` | Warn callers about retiring inputs (1.10+); mark inputs for early evaluation (1.12+) |
| Early evaluation | Variables in backend, module source/version and encryption (1.8+) |
| `optional()` | Type modifier allowing partial objects with defaults |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 05 — State Management](../05-state-management/05-state-management.md)**

Deep-dive into the state file format, state operations, `moved`/`removed`/`import`, forcing replacement, targeting and drift detection.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)