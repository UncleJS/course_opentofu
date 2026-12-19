# Module 08 — Functions & Expressions

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-08-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Intermediate-yellow)](.)
[![Time](https://img.shields.io/badge/Time-90%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [Expression Types](#expression-types)
  - [Literals and References](#literals-and-references)
  - [Operators](#operators)
  - [Conditional Expression](#conditional-expression)
  - [`for` Expression — List Form](#for-expression--list-form)
  - [`for` Expression — Map Form](#for-expression--map-form)
  - [Grouping Mode with `...`](#grouping-mode-with-)
  - [Splat Expressions](#splat-expressions)
- [String Functions](#string-functions)
- [Collection Functions](#collection-functions)
- [Numeric Functions](#numeric-functions)
- [Encoding Functions](#encoding-functions)
- [Filesystem Functions](#filesystem-functions)
- [Date and Time Functions](#date-and-time-functions)
  - [Timestamps that do not drift](#timestamps-that-do-not-drift)
- [Hash and Crypto Functions](#hash-and-crypto-functions)
- [IP Network Functions](#ip-network-functions)
- [Type Conversion Functions](#type-conversion-functions)
  - [`assume*` functions (OpenTofu 1.13+)](#assume-functions-opentofu-113)
- [Sensitive and Ephemeral Values](#sensitive-and-ephemeral-values)
- [Provider-Defined Functions](#provider-defined-functions)
- [`templatefile()` Deep-Dive](#templatefile-deep-dive)
  - [Template Syntax](#template-syntax)
  - [Whitespace Control with `~`](#whitespace-control-with-)
  - [Directives in Ordinary Strings and Heredocs](#directives-in-ordinary-strings-and-heredocs)
  - [Passing Complex Objects](#passing-complex-objects)
- [`dynamic` Blocks](#dynamic-blocks)
  - [Basic Syntax](#basic-syntax)
  - [A Runnable Example](#a-runnable-example)
  - [Optional Blocks (Zero or One)](#optional-blocks-zero-or-one)
  - [Nested `dynamic` Blocks](#nested-dynamic-blocks)
  - [When NOT to Use `dynamic`](#when-not-to-use-dynamic)
- [`try()` and `can()` for Defensive Expressions](#try-and-can-for-defensive-expressions)
  - [`try()` — First Successful Expression](#try--first-successful-expression)
  - [`can()` — Test Expression Validity](#can--test-expression-validity)
  - [Combining `try()`, `can()` and Short-Circuit Logic](#combining-try-can-and-short-circuit-logic)
- [`tofu console` as a Function Playground](#tofu-console-as-a-function-playground)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Console Exploration](#exercise-1--easy-console-exploration)
  - [Exercise 2 — Medium: Config Generator](#exercise-2--medium-config-generator)
  - [Exercise 3 — Hard: Transformation Pipeline](#exercise-3--hard-transformation-pipeline)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

HCL's built-in functions and expression syntax turn OpenTofu from a simple resource declaration language into a capable configuration engine. This module is a guided tour of every major function category, with results you can reproduce in `tofu console`.

Every result shown in this module was produced by OpenTofu 1.13 (`tofu console` or `tofu plan`). When a function or behaviour is newer than OpenTofu 1.6, the version that introduced it is stated.

### Learning objectives

By the end of this module you will be able to:
- Use `for` expressions to transform, filter and group collections
- Pick the right function from each category for common tasks
- Generate config files with `templatefile()`, `yamlencode()` and `jsonencode()`
- Use `dynamic` blocks to generate repeated nested blocks
- Write defensive expressions with `try()`, `can()` and short-circuit `&&`/`||`
- Call provider-defined functions with the `provider::<name>::<function>` syntax
- Use `tofu console` to test expressions before you put them in a configuration

### Prerequisites

- Modules 03 (resources) and 04 (variables, locals, outputs)
- OpenTofu 1.13 installed (or the container image from Module 02)

The worked example lives in [`examples/`](examples/). Apply it once, then open `tofu console` in that directory: every local in `examples/main.tf` is there for you to explore.

[↑ Back to TOC](#table-of-contents)

---

## Expression Types

### Literals and References

```hcl
# Literal values
"hello"
42
true
["a", "b", "c"]
{ key = "value" }
null

# References
var.name                     # input variable
local.app_name               # local value
local_file.config.filename   # resource attribute: <type>.<name>.<attribute>
data.local_file.in.content   # data source attribute: data.<type>.<name>.<attribute>
module.name.output_name      # module output
path.module                  # directory of the current module
terraform.workspace          # current workspace name
```

### Operators

```hcl
# Arithmetic
1 + 2       # 3
10 - 3      # 7
2 * 5       # 10
9 / 3       # 3
10 % 3      # 1

# Comparison
a == b      # equal
a != b      # not equal
a < b       # less than
a > b       # greater than
a <= b      # less than or equal
a >= b      # greater than or equal

# Logical
!true          # false
true && false  # false
true || false  # true
```

#### Short-circuit evaluation (OpenTofu 1.10+)

Since OpenTofu 1.10, `&&` and `||` stop as soon as the result is known. The right-hand side is not evaluated when the left-hand side decides the answer, so a null check can guard an attribute access in the same expression:

```hcl
variable "feature" {
  type    = object({ enabled = bool })
  default = null
}

locals {
  # 1.10+: safe. Before 1.10 this failed with "Attempt to get attribute from null value".
  feature_on = var.feature != null && var.feature.enabled   # false
}
```

If your configuration must also run on OpenTofu 1.9 or older (or on Terraform), use `try(var.feature.enabled, false)` or a conditional instead.

### Conditional Expression

```hcl
condition ? true_value : false_value

# Examples
var.environment == "prod" ? 5 : 1
length(var.names) > 0 ? var.names[0] : "default"
var.enable_tls ? "https" : "http"
```

Both result values must be convertible to one common type. OpenTofu converts them for you when it can, which sometimes surprises people:

```hcl
true ? 1 : "two"            # "1"  — the number is converted to a string
true ? { a = 1 } : { b = 2 } # tomap({ "a" = 1 }) — two objects unify into a map
false ? ["a"] : []          # tolist([])
```

A conditional that spans several lines **must be wrapped in parentheses**. Without them the parser ends the expression at the first line break and reports `Argument or block definition required`:

```hcl
locals {
  timeout = (
    can(tonumber(var.custom_timeout)) && tonumber(var.custom_timeout) > 0
    ? tonumber(var.custom_timeout)
    : 30
  )
}
```

### `for` Expression — List Form

```hcl
# Transform each element
[for s in ["alice", "bob", "carol"] : upper(s)]
# ["ALICE", "BOB", "CAROL"]

# Filter elements
[for s in ["Alice", "Bob", "Carol"] : s if length(s) > 3]
# ["Alice", "Carol"]

# Index access
[for i, s in ["Alice", "Bob", "Carol"] : "${i}: ${s}"]
# ["0: Alice", "1: Bob", "2: Carol"]
```

### `for` Expression — Map Form

```hcl
# Transform a list into a map
{ for s in var.names : s => upper(s) }
# { "Alice" = "ALICE", "Bob" = "BOB" }

# Transform a map's values
{ for k, v in var.tags : k => trimspace(v) }

# Filter a map
{ for k, v in { a = 1, b = 2, c = 3 } : k => v * 2 if v > 1 }
# { "b" = 4, "c" = 6 }

# Invert a map (values become keys)
{ for k, v in var.name_to_id : v => k }
```

### Grouping Mode with `...`

A map `for` expression fails if two elements produce the same key. Add `...` after the value to collect duplicates into a list instead:

```hcl
{ for s in ["apple", "avocado", "banana"] : substr(s, 0, 1) => s... }
# { "a" = ["apple", "avocado"], "b" = ["banana"] }
```

The worked example uses this to group services by protocol (`local.services_by_protocol`).

### Splat Expressions

```hcl
# All filenames from a resource that uses count (a list of instances)
local_file.files[*].filename
# equivalent to: [for f in local_file.files : f.filename]

# Nested splat
var.servers[*].interfaces[*].ip_address
```

Splat works on **lists**. A resource that uses `for_each` is a **map** of instances, so `local_file.files[*].filename` fails with `This object does not have an attribute named "filename"`. Convert the map first:

```hcl
values(local_file.files)[*].filename
# or
[for k, f in local_file.files : f.filename]
```

[↑ Back to TOC](#table-of-contents)

---

## String Functions

```hcl
# format — printf-style formatting
format("Hello, %s! You are %d years old.", "Alice", 30)
# "Hello, Alice! You are 30 years old."

# formatlist — format each element of a list
formatlist("server-%02d", [1, 2, 3])
# ["server-01", "server-02", "server-03"]

# join / split
join(", ", ["a", "b", "c"])       # "a, b, c"
split(",", "a,b,c")               # ["a", "b", "c"]
split(",", "  a , b , c  ")       # ["  a ", " b ", " c  "] — note: no trimming

# replace — plain substring, or a regex when the pattern is wrapped in /.../
replace("hello world", "world", "OpenTofu")   # "hello OpenTofu"
replace("abc-123-def", "/\\d+/", "N")         # "abc-N-def"

# regex — the shape of the result depends on the capture groups
regex("^\\w+-.+$", "hello-world")                         # "hello-world" (no groups: the match)
regex("^(\\w+)-(.+)$", "hello-world")                     # ["hello", "world"] (only the captures)
regex("^(?P<first>\\w+)-(?P<rest>.+)$", "hello-world")    # { "first" = "hello", "rest" = "world" }
regexall("\\d+", "abc123def456")                          # ["123", "456"]
can(regex("^\\d+$", var.input))                           # true if var.input is all digits

# Case
upper("hello")          # "HELLO"
lower("HELLO")          # "hello"
title("hello world")    # "Hello World"

# Trimming
trimspace("  hello  ")     # "hello"
trimprefix("!hello", "!")  # "hello"   — removes the prefix (from the start)
trimsuffix("hello!", "!")  # "hello"   — removes the suffix (from the end)
trim("__hello__", "_")     # "hello"   — trims the given characters from both ends
chomp("hello\n")           # "hello"   — removes trailing newlines

# indent — adds spaces to every line EXCEPT the first
indent(4, "line1\nline2")  # "line1\n    line2"
# The caller is expected to place the first line, e.g. in a template:
#   key:
#     ${indent(4, yamlencode(value))}

# Substrings and searching
substr("hello world", 0, 5)     # "hello"
substr("hello world", -5, -1)   # "world" — negative offset counts from the end; length -1 = to the end
startswith("hello", "he")       # true
endswith("hello", "lo")         # true
strcontains("hello world", "wor")  # true

# templatestring — render a template held in a string (OpenTofu 1.7+)
templatestring("Hello, $${name}!", { name = "Alice" })
# "Hello, Alice!"
```

`templatestring()` takes a *reference* to a string as its first argument (in real code usually a local or a data source attribute). In a literal you must escape the interpolation as `$${...}`, otherwise OpenTofu interpolates it before `templatestring()` ever sees it.

[↑ Back to TOC](#table-of-contents)

---

## Collection Functions

```hcl
# Length
length(["a", "b", "c"])    # 3
length({ a = 1, b = 2 })   # 2
length("hello")            # 5

# Keys / Values
keys({ b = 2, a = 1 })     # ["a", "b"] — sorted lexically
values({ b = 2, a = 1 })   # [1, 2]     — values in key-sorted order

# Lookup (map access with default)
lookup({ env = "prod" }, "env", "dev")     # "prod"
lookup({ env = "prod" }, "region", "us")   # "us" (default)

# contains / index
contains(["a", "b", "c"], "b")   # true
contains(["a", "b", "c"], "z")   # false
index(["a", "b", "c"], "b")      # 1 (error if not found)

# element — access a list by a wrapping index
element(["a", "b", "c"], 0)    # "a"
element(["a", "b", "c"], 5)    # "c"  (5 % 3 = 2)
element(["a", "b", "c"], -1)   # "c"  — negative indexes, OpenTofu 1.10+

# flatten — recursively flatten nested lists
flatten([["a", "b"], ["c", ["d", "e"]]])
# ["a", "b", "c", "d", "e"]

# concat — join lists
concat(["a", "b"], ["c", "d"])   # ["a", "b", "c", "d"]

# merge — merge maps (later maps override earlier)
merge({ a = 1 }, { b = 2 }, { a = 99 })
# { a = 99, b = 2 }

# Set operations
setintersection(["a", "b", "c"], ["b", "c", "d"])   # ["b", "c"]
setsubtract(["a", "b", "c"], ["b"])                  # ["a", "c"]
setunion(["a", "b"], ["b", "c"])                     # ["a", "b", "c"]

# setproduct — every combination (great for "env x tier" matrices)
setproduct(["dev", "prod"], ["web", "db"])
# [["dev", "web"], ["dev", "db"], ["prod", "web"], ["prod", "db"]]

# distinct — remove duplicates, keep order
distinct(["a", "b", "a", "c"])   # ["a", "b", "c"]

# compact — remove null and empty strings
compact(["a", "", null, "b"])    # ["a", "b"]

# coalesce / coalescelist — first non-null, non-empty value
coalesce("", "b", "c")               # "b"
coalesce(null, "x")                  # "x"
coalescelist([], ["a"], ["b"])       # ["a"]

# zipmap — create a map from two lists
zipmap(["a", "b", "c"], [1, 2, 3])   # { a = 1, b = 2, c = 3 }

# matchkeys — filter one list by the values of a parallel list
matchkeys(["i-1", "i-2", "i-3"], ["us", "eu", "us"], ["us"])
# ["i-1", "i-3"]

# transpose — invert a map of lists
transpose({ a = ["x", "y"], b = ["x"] })
# { x = ["a", "b"], y = ["a"] }

# chunklist — split a list into chunks
chunklist(["a", "b", "c", "d", "e"], 2)   # [["a", "b"], ["c", "d"], ["e"]]

# slice — sublist [start, end)
slice(["a", "b", "c", "d"], 1, 3)   # ["b", "c"]

# reverse / sort
reverse(["a", "b", "c"])   # ["c", "b", "a"]
sort(["c", "a", "b"])      # ["a", "b", "c"]
sort([10, 9, 100])         # ["10", "100", "9"] — sort is ALWAYS lexical on strings!

# range — generate numbers
range(3)          # [0, 1, 2]
range(1, 10, 3)   # [1, 4, 7]

# sum
sum([1, 2, 3.5])  # 6.5

# alltrue / anytrue
alltrue([true, true, false])   # false
anytrue([false, true, false])  # true
alltrue([])                    # true  (vacuous truth)
anytrue([])                    # false

# one — a single element or null; error if there are 2 or more
one(["value"])   # "value"
one([])          # null
```

`one()` is the idiomatic way to read the single instance of a resource or module that is toggled with `count = var.enabled ? 1 : 0`, for example `one(module.readme[*].file_paths)`.

[↑ Back to TOC](#table-of-contents)

---

## Numeric Functions

```hcl
abs(-5)         # 5
ceil(1.2)       # 2
floor(1.9)      # 1
max(3, 1, 4)    # 4
min(3, 1, 4)    # 1
max([3, 1, 4]...)  # 4 — expand a list into arguments with ...
pow(2, 10)      # 1024
signum(-5)      # -1 (sign: -1, 0, or 1)
log(8, 2)       # 3 (log base 2 of 8)
parseint("ff", 16)  # 255 (parse "ff" in base 16)
```

[↑ Back to TOC](#table-of-contents)

---

## Encoding Functions

```hcl
# Base64
base64encode("Hello, OpenTofu!")           # "SGVsbG8sIE9wZW5Ub2Z1IQ=="
base64decode("SGVsbG8sIE9wZW5Ub2Z1IQ==")   # "Hello, OpenTofu!"

# gzip + base64 (e.g. for cloud-init user data), and the reverse (OpenTofu 1.7+)
base64gunzip(base64gzip("hello"))          # "hello"

# Encode a string in another character set, then base64 (e.g. UTF-16LE for PowerShell)
textencodebase64("hi", "UTF-16LE")         # "aABpAA=="

# JSON — keys are sorted
jsonencode({ name = "Alice", age = 30 })
# "{\"age\":30,\"name\":\"Alice\"}"

jsondecode("{\"name\":\"Alice\",\"age\":30}")
# { age = 30, name = "Alice" }

# YAML — keys are sorted and every string is quoted, there is a trailing newline
yamlencode({ name = "Alice", tags = ["admin", "dev"] })
# "\"name\": \"Alice\"\n\"tags\":\n- \"admin\"\n- \"dev\"\n"

yamldecode("name: Alice\nage: 30\n")
# { age = 30, name = "Alice" }

# URL encoding
urlencode("hello world & more")           # "hello+world+%26+more"
urldecode("hello%20world%20%26%20more")   # "hello world & more" — OpenTofu 1.7+

# CSV — every value is a string
csvdecode("a,b,c\n1,2,3\n4,5,6\n")
# [{ a = "1", b = "2", c = "3" }, { a = "4", b = "5", c = "6" }]
```

The `yamlencode()` output in full, as `tofu console` prints it:

```yaml
"name": "Alice"
"tags":
- "admin"
- "dev"
```

The quoting is valid YAML. If you need hand-styled YAML, write a template with `templatefile()` instead.

> **Upgrade note:** OpenTofu 1.13 changed the exact bytes that `base64gzip()` produces (the decompressed content is the same). A resource argument built with `base64gzip()` can show a one-time diff after upgrading to 1.13. See Module 17.

[↑ Back to TOC](#table-of-contents)

---

## Filesystem Functions

```hcl
# Read a file as a string
file("${path.module}/config/app.conf")

# Read a file as base64 (for binary files)
filebase64("${path.module}/assets/logo.png")

# Check if a file exists (at plan time — see the note below)
fileexists("${path.module}/optional.conf")   # true or false

# List files matching a pattern (returns a set, so the result is sorted)
fileset("${path.module}/configs", "*.json")
# ["app.json", "cache.json", "db.json"]

# Render a template file
templatefile("${path.module}/templates/config.tpl", {
  server_name = var.server_name
  port        = var.port
})

# Path helpers
dirname("/path/to/file.txt")    # "/path/to"
basename("/path/to/file.txt")   # "file.txt"
pathexpand("~/configs")         # "/home/user/configs"
abspath("relative/path")        # "/current/dir/relative/path"
```

All filesystem functions read files **at plan time, from disk, before any resource is created**. `fileexists()` and `file()` therefore cannot see a file that a resource in the same configuration is about to create.

[↑ Back to TOC](#table-of-contents)

---

## Date and Time Functions

```hcl
# Add a duration to a timestamp
timeadd("2026-03-02T10:00:00Z", "24h")     # "2026-03-03T10:00:00Z"
timeadd("2026-03-02T10:00:00Z", "-1h30m")  # "2026-03-02T08:30:00Z"

# Format a timestamp
formatdate("YYYY-MM-DD", "2026-03-02T10:00:00Z")           # "2026-03-02"
formatdate("YYYY-MM-DD hh:mm:ss", "2026-03-02T10:00:00Z")  # "2026-03-02 10:00:00"

# Compare timestamps (-1, 0, or 1)
timecmp("2026-03-01T00:00:00Z", "2026-03-02T00:00:00Z")   # -1 (first is earlier)

# The current time
timestamp()       # unknown during plan, the real time during apply
plantimestamp()   # the time the plan was created, known during plan
```

### Timestamps that do not drift

`timestamp()` returns a **different value on every run** and is unknown until apply. Put it in a resource argument, directly or through a local, and every plan shows a change. Moving it into `locals` does not help: a local is just a named expression and is evaluated on every run too.

`plantimestamp()` is known during plan, which makes plans easier to read, but it also changes on every run. Use one of these when you need a stable "created at" value:

```hcl
# 1. terraform_data: record the time once and ignore later changes
resource "terraform_data" "created_at" {
  input = timestamp()

  lifecycle {
    ignore_changes = [input]
  }
}
# Use terraform_data.created_at.output — it stays the same on every later plan.

# 2. The hashicorp/time provider's time_static resource does the same, and also
#    exposes parsed fields (year, month, unix, ...).
#    resource "time_static" "created" {}

# 3. Pass the time in as a variable from CI (e.g. -var "release_time=...")
#    so it changes only when you want it to.
```

The worked example uses option 3 with a fixed default (`var.release_time`), so its date locals give the same result on every run.

[↑ Back to TOC](#table-of-contents)

---

## Hash and Crypto Functions

```hcl
# File hashes (useful as change triggers)
filemd5("${path.module}/script.sh")           # MD5 hex of the file
filesha256("${path.module}/config.txt")       # SHA-256 hex of the file
filebase64sha256("${path.module}/lambda.zip") # SHA-256, base64-encoded (what many cloud APIs expect)

# String hashes
md5("hello world")         # "5eb63bbbe01eeed093cb22bb8f5acdc3"
sha1("hello world")        # "2aae6c35c94fcfb415dbe95f408b9ce91ee846ed"
sha256("hello world")      # "b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9"
sha512("hello world")      # "309ecc48..."
base64sha256("hello")      # "LPJNul+wow4m6DsqxbninhsWHlwfp0JecwQzYpOLmCQ="

# bcrypt (password hashing) — a new random salt on every run, so it always shows a diff
bcrypt("my-password", 10)   # "$2a$10$..."

# UUID
uuid()                         # random UUID v4 — changes on every call
uuidv5("dns", "example.com")   # "cfbff0d1-9375-5685-968c-48ce8b15ae17" — deterministic
```

[↑ Back to TOC](#table-of-contents)

---

## IP Network Functions

```hcl
# CIDR subnet calculations: cidrsubnet(prefix, newbits, netnum)
cidrsubnet("10.0.0.0/16", 8, 0)   # "10.0.0.0/24"
cidrsubnet("10.0.0.0/16", 8, 1)   # "10.0.1.0/24"
cidrsubnet("10.0.0.0/16", 8, 255) # "10.0.255.0/24"

# Several consecutive subnets of different sizes
cidrsubnets("10.0.0.0/16", 8, 8, 8)
# ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]
cidrsubnets("10.0.0.0/16", 4, 4, 8, 8)
# ["10.0.0.0/20", "10.0.16.0/20", "10.0.32.0/24", "10.0.33.0/24"]

# Host address in a subnet (negative numbers count from the end)
cidrhost("10.0.0.0/24", 1)     # "10.0.0.1"
cidrhost("10.0.0.0/24", 254)   # "10.0.0.254"
cidrhost("10.0.0.0/24", -1)    # "10.0.0.255"

# Subnet mask
cidrnetmask("10.0.0.0/24")     # "255.255.255.0"

# Membership test (OpenTofu 1.7+)
cidrcontains("10.0.0.0/16", "10.0.42.7")     # true
cidrcontains("10.0.0.0/16", "192.168.0.1")   # false
```

The worked example builds one `/24` per service with `cidrsubnet()` and a gateway address with `cidrhost()` (`local.subnets`, `local.gateways`).

[↑ Back to TOC](#table-of-contents)

---

## Type Conversion Functions

```hcl
tostring(42)       # "42"
tonumber("42")     # 42
tobool("true")     # true
tolist(toset(["c", "a", "b"]))   # ["a", "b", "c"] — sets are sorted
toset(["a", "b", "a"])           # ["a", "b"] — deduplicated
tomap({ a = "1", b = "2" })      # { a = "1", b = "2" }

# type — show the type of a value (tofu console only)
type(["a", 1])          # tuple([string, number])
type({ a = 1, b = "x" }) # object({ a: number, b: string })

# convert — convert to ANY type constraint (OpenTofu 1.13+)
convert("5", number)                 # 5
convert(["a", "b"], set(string))     # toset(["a", "b"])
convert({ a = 1 }, map(string))      # tomap({ "a" = "1" })
```

`convert()` accepts the same type constraint syntax as a `variable` block, so it replaces chains such as `tomap(tolist(...))` and works for nested types like `list(object({ name = string }))`.

### `assume*` functions (OpenTofu 1.13+)

During planning, many values are unknown ("known after apply"). The `assume*` functions let you tell OpenTofu what you know about a value that it cannot work out itself. OpenTofu uses the hint during planning, and **checks it during apply**: if the real value breaks the assumption, the apply fails with an error.

| Function | What it asserts |
|---|---|
| `assumenotnull(value)` | The value will not be null |
| `assumeequal(actual, expected)` | The value will equal `expected` (returns `expected`) |
| `assumestringprefix(string, prefix)` | The string will start with `prefix` |
| `assumelistlength(list, min, max)`, `assumelistlengthmin`, `assumelistlengthmax` | Bounds on a list's length |
| `assumesetlength(set, min, max)`, `assumesetlengthmin`, `assumesetlengthmax` | Bounds on a set's length |
| `assumemaplength(map, min, max)`, `assumemaplengthmin`, `assumemaplengthmax` | Bounds on a map's length |

```hcl
output "instance_id" {
  # Callers can rely on this output not being null even during planning
  value = assumenotnull(some_resource.example.id)
}
```

Use them sparingly: they are promises you make on behalf of a provider.

[↑ Back to TOC](#table-of-contents)

---

## Sensitive and Ephemeral Values

```hcl
sensitive("x")                  # (sensitive value) — marks a value as sensitive
issensitive(sensitive("x"))     # true            — OpenTofu 1.7+
nonsensitive(sensitive("x"))    # "x"             — removes the mark (use carefully!)
```

A sensitive value is redacted in plan output and in the CLI, but it is **still stored in state in plain text**. To keep secrets out of state, OpenTofu 1.11 added *ephemeral* values (ephemeral variables, outputs and resources, plus write-only attributes). `ephemeralasnull(value)` (1.11+) turns every ephemeral part of a value into `null`, so you can pass an object that contains an ephemeral attribute to something that only accepts non-ephemeral values. Ephemeral values and state encryption are covered in depth in [Module 15 — Security & Policy](../15-security-and-policy/15-security-and-policy.md).

[↑ Back to TOC](#table-of-contents)

---

## Provider-Defined Functions

Since OpenTofu 1.7, providers can ship their own functions. Call them with a namespaced name:

```text
provider::<provider local name>::<function name>(arguments...)
```

The provider must be listed in `required_providers`; the local name is the key you used there. OpenTofu has a built-in provider named `terraform` with three functions (OpenTofu 1.10+):

```hcl
terraform {
  required_providers {
    terraform = {
      source = "terraform.io/builtin/terraform"
    }
  }
}

locals {
  tfvars  = provider::terraform::encode_tfvars({ name = "web", replicas = 3 })
  decoded = provider::terraform::decode_tfvars("name = \"web\"\nreplicas = 3\n")
  expr    = provider::terraform::encode_expr({ a = [1, 2], b = "x" })
}
```

`tofu plan` shows the results:

```text
  + d  = {
      + name     = "web"
      + replicas = 3
    }
  + e  = <<-EOT
        {
          a = [1, 2]
          b = "x"
        }
    EOT
  + o  = <<-EOT
        name     = "web"
        replicas = 3
    EOT
```

`encode_tfvars` is handy for writing a `.tfvars` file that another configuration (or a later pipeline step) reads with `-var-file`. Without the `required_providers` entry, these calls fail with `BUG: Uninitialized function provider`.

[↑ Back to TOC](#table-of-contents)

---

## `templatefile()` Deep-Dive

`templatefile(path, vars)` reads a file and renders it as a template. Only the variables you pass in are available inside the template: it cannot see `var.*`, `local.*` or resources.

### Template Syntax

```text
# templates/nginx.conf.tpl

server {
  server_name ${server_name};
  listen ${port};

  # Conditional
  %{ if tls_enabled ~}
  ssl_certificate     ${tls_cert};
  ssl_certificate_key ${tls_key};
  %{ endif ~}

  # Loop
  %{ for location in locations ~}
  location ${location.path} {
    proxy_pass ${location.backend};
  }
  %{ endfor ~}
}
```

```hcl
resource "local_file" "nginx_config" {
  filename = "output/nginx.conf"
  content = templatefile("${path.module}/templates/nginx.conf.tpl", {
    server_name = var.server_name
    port        = var.port
    tls_enabled = var.enable_tls
    tls_cert    = var.tls_cert_path
    tls_key     = var.tls_key_path
    locations   = var.proxy_locations
  })
}
```

### Whitespace Control with `~`

A `~` immediately inside `%{` or `}` strips the whitespace (including one newline) on that side of the directive:

```text
%{ for item in items ~}
- ${item}
%{ endfor ~}
```

Without `~` every directive line leaves an empty line in the output. With `~` you get one line per item.

### Directives in Ordinary Strings and Heredocs

The same `%{ }` directives work in any quoted string or heredoc, not only in template files:

```hcl
"%{ for x in ["a", "b"] }<${x}>%{ endfor }"
# "<a><b>"

"Hello, %{ if var.name != "" }${var.name}%{ else }stranger%{ endif }!"
# "Hello, stranger!" when var.name is ""

locals {
  # hosts = { web = "10.0.0.1", db = "10.0.0.2" }
  hosts_file = <<-EOT
    # managed by OpenTofu
    ${join("\n", [for name, ip in var.hosts : "${ip} ${name}"])}
  EOT
}
# "# managed by OpenTofu\n10.0.0.2 db\n10.0.0.1 web\n"
```

`<<-EOT` (with the dash) removes the common leading indentation, so you can indent a heredoc to match the surrounding code. `<<EOT` keeps the text exactly as written.

> **Gotcha:** `%{ for }` directives inside an *indented* `<<-EOT` heredoc keep extra indentation on the generated lines, even with `~`. Inside heredocs prefer a `for` expression with `join()` as above, and keep directive-heavy templates in their own file for `templatefile()`.

### Passing Complex Objects

The worked example's `templates/inventory.tpl`:

```text
[all]
%{ for key, svc in services ~}
${svc.name} ansible_host=localhost ansible_port=${svc.port} protocol=${svc.protocol}
%{ endfor ~}
```

```hcl
resource "local_file" "inventory" {
  filename = "${path.module}/output/inventory.ini"
  content = templatefile("${path.module}/templates/inventory.tpl", {
    services = var.services
  })
}
```

Rendered result (maps are iterated in key order — `api`, `cache`, `web`):

```text
[all]
api-server ansible_host=localhost ansible_port=3000 protocol=https
cache ansible_host=localhost ansible_port=6379 protocol=tcp
web-server ansible_host=localhost ansible_port=8080 protocol=http
```

[↑ Back to TOC](#table-of-contents)

---

## `dynamic` Blocks

A `dynamic` block generates repeated **nested blocks** inside a resource, data source, provider or provisioner from a collection. It does not work for top-level blocks or for meta-argument blocks such as `lifecycle`.

### Basic Syntax

```hcl
dynamic "<nested block type>" {
  for_each = <collection>
  iterator = <name>          # optional; defaults to the block type name
  content {
    # arguments of one nested block; use <name>.key and <name>.value
  }
}
```

### A Runnable Example

The `local` and `random` providers have no nested blocks, so the worked example uses the offline `hashicorp/archive` provider. Its `archive_file` data source takes any number of `source` blocks, one per file to put in the zip:

```hcl
data "archive_file" "service_bundle" {
  type        = "zip"
  output_path = "${path.module}/output/service-bundle.zip"

  dynamic "source" {
    for_each = var.services
    iterator = svc # the default iterator name would be "source"
    content {
      filename = "${svc.key}.env"
      content  = "NAME=${svc.value.name}\nPORT=${svc.value.port}\nSUBNET=${local.subnets[svc.key]}\n"
    }
  }
}
```

With three services this is exactly the same as writing three static `source { ... }` blocks. Add a service to `var.services` and the zip gains a file; the `bundle_sha256` output changes only when the content changes.

### Optional Blocks (Zero or One)

`for_each` over a list of zero or one elements turns a nested block on or off:

```hcl
dynamic "retry" {
  for_each = var.retry_attempts > 0 ? [var.retry_attempts] : []
  content {
    attempts = retry.value
  }
}
```

### Nested `dynamic` Blocks

```hcl
dynamic "environment" {
  for_each = var.environments
  content {
    name = environment.key

    dynamic "variable" {
      for_each = environment.value.vars
      content {
        name  = variable.key
        value = variable.value
      }
    }
  }
}
```

### When NOT to Use `dynamic`

`dynamic` blocks make configurations harder to read. Use them only when:
- The number of nested blocks is driven by input data
- A static list of blocks would require significant repetition

Avoid `dynamic` just to look clever: static blocks are easier to read and review.

[↑ Back to TOC](#table-of-contents)

---

## `try()` and `can()` for Defensive Expressions

### `try()` — First Successful Expression

```hcl
# Safe map key access with default
local.config["optional_key"]                        # ERROR if the key doesn't exist
try(local.config["optional_key"], "default_value")  # safe

# Safe nested attribute access
try(var.server.tls.cert_path, "none")  # "none" when tls is null

# Multiple fallbacks
try(
  var.config.advanced.timeout,
  var.config.timeout,
  30 # final default
)
```

The worked example uses `try(svc.tags["timeout"], "30s")` to give every service a timeout (`local.timeouts` → `{ api = "30s", cache = "30s", web = "10s" }`).

`try()` only catches errors in **its own arguments that can be evaluated now**. It does not hide errors from unknown values, and it should not be used to paper over typos: a misspelled attribute name also silently returns the fallback.

### `can()` — Test Expression Validity

```hcl
# Test if a map key exists
can(var.overrides["specific_key"])   # true or false

# Test a regex match
can(regex("^[a-z]+$", var.name))     # true if name is all lowercase

# Use in validation
validation {
  condition     = can(regex("^[a-z][a-z0-9-]*$", var.resource_name))
  error_message = "Resource name must start with a lowercase letter."
}
```

### Combining `try()`, `can()` and Short-Circuit Logic

```hcl
locals {
  # Use the custom timeout if it is a positive number, otherwise 30.
  # The parentheses are required because the conditional spans several lines.
  timeout = (
    can(tonumber(var.custom_timeout)) && tonumber(var.custom_timeout) > 0
    ? tonumber(var.custom_timeout)
    : 30
  )
}
```

[↑ Back to TOC](#table-of-contents)

---

## `tofu console` as a Function Playground

`tofu console` opens an interactive REPL where you can evaluate expressions against the current configuration and state.

```bash
cd modules/08-functions-and-expressions/examples
tofu init
tofu apply -auto-approve

# Open the REPL
tofu console

# Or evaluate one expression without the REPL
echo 'cidrsubnet("10.0.0.0/16", 8, 2)' | tofu console
```

Inside the console:

```hcl
> upper("hello world")
"HELLO WORLD"

> [for s in ["alice", "bob", "carol"] : upper(s) if length(s) > 3]
[
  "ALICE",
  "CAROL",
]

# Inspect the configuration's locals and state
> local.image_parts
{
  "registry" = "ghcr.io"
  "repository" = "opentofu/opentofu"
  "tag" = "1.13.12"
}

> local.services_by_protocol
{
  "http" = [
    "web",
  ]
  "https" = [
    "api",
  ]
  "tcp" = [
    "cache",
  ]
}

> local_file.inventory.filename
"./output/inventory.ini"

# Exit with exit, Ctrl+C or Ctrl+D
```

Since OpenTofu 1.9 the console accepts **multi-line input**: an expression with an open bracket or brace continues on the next line until it is complete. `plantimestamp()` is not available in the console, because the console does not create a plan.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

### Exercise 1 — Easy: Console Exploration

Apply the worked example in `examples/`, then open `tofu console` in that directory and:

1. Use `keys()`, `values()` and `length()` on `var.services`
2. Test five string functions: `upper()`, `replace()`, `split()`, `join()`, `format()`
3. Write a `for` expression that keeps only services whose port is above 4000
4. Use `jsonencode()` on `local.subnets` and decode it again with `jsondecode()`
5. Use `try()` with a missing map key and confirm it returns the fallback
6. Run `sort([10, 9, 100])` and explain the result

Write down your five most surprising or useful discoveries.

Solution: [`solutions/ex1/`](solutions/ex1/) — the same expressions as outputs, so `tofu plan` prints every answer.

---

### Exercise 2 — Medium: Config Generator

Build a configuration that:

1. Accepts a `map(object({...}))` variable `services`, where each service has `name`, `port`, `protocol`, `environment` and `tags (map(string))`
2. Generates three files:
   - `inventory.ini` in Ansible inventory format, using `templatefile()`
   - `compose.yaml` using `yamlencode()` (no top-level `version:` key)
   - `summary.txt`, a human-readable report, using `templatefile()`
3. Uses `for` expressions and `join()` inside the templates
4. Outputs the path of each generated file

Solution: [`solutions/ex2/`](solutions/ex2/)

---

### Exercise 3 — Hard: Transformation Pipeline

Build a configuration that:

1. Accepts a nested input variable `app_topology`:
   ```hcl
   map(object({
     services = map(object({
       port     = number
       replicas = optional(number, 1)
       env_vars = optional(map(string), {})
     }))
     networks = optional(list(string), [])
   }))
   ```
2. Uses `for` expressions, `flatten()`, `range()`, `distinct()` and `merge()` to derive:
   - A flat list of all service instances (app + service + replica index)
   - A map of `"app/service"` → list of ports (one per replica)
   - A sorted, deduplicated list of all network names across all apps
3. Uses a `dynamic "source"` block in an `archive_file` data source (provider `hashicorp/archive`) to bundle one `.env` file per service instance
4. Adds a `validation` block that uses `alltrue()` over a nested `for` expression to reject ports outside 1–65535
5. Writes a `local_file` for each derived structure (as JSON) and a summary report

Solution: [`solutions/ex3/`](solutions/ex3/)

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. What does `regex("^(\\w+)-(.+)$", "hello-world")` return?
   <details><summary>Answer</summary>

   `["hello", "world"]`. When the pattern has unnamed capture groups, `regex()` returns only the captured values as a list, not the full match. With no groups it returns the matched string; with named groups it returns an object.
   </details>

2. Why does `local_file.files[*].filename` fail when `local_file.files` uses `for_each`?
   <details><summary>Answer</summary>

   A `for_each` resource is a map of instances, and splat expressions work on lists. Use `values(local_file.files)[*].filename` or `[for f in local_file.files : f.filename]`.
   </details>

3. You put `timestamp()` in a `locals` block and use it in a file's content. What happens on the second `tofu plan`, and how do you fix it?
   <details><summary>Answer</summary>

   The file is planned for replacement on every run, because `timestamp()` is re-evaluated on every run no matter where it is written. Record the time once with `terraform_data` + `lifecycle { ignore_changes = [input] }`, use `time_static`, or pass the time in as a variable.
   </details>

4. Which OpenTofu version made `var.x != null && var.x.enabled` safe when `var.x` is null, and why?
   <details><summary>Answer</summary>

   OpenTofu 1.10, which made `&&` and `||` short-circuit: the right-hand side is not evaluated when the left-hand side already decides the result.
   </details>

5. What does `{ for s in ["apple", "avocado", "banana"] : substr(s, 0, 1) => s... }` return, and what happens without the `...`?
   <details><summary>Answer</summary>

   `{ "a" = ["apple", "avocado"], "b" = ["banana"] }`. Without `...` the expression fails with a duplicate key error, because both `apple` and `avocado` produce the key `a`.
   </details>

6. Can you use a `dynamic` block to generate a `lifecycle` block or several `resource` blocks?
   <details><summary>Answer</summary>

   No. `dynamic` only generates nested blocks inside a resource, data source, provider or provisioner. Use `count`/`for_each` to create multiple resources; meta-argument blocks such as `lifecycle` cannot be dynamic.
   </details>

7. How do you call the built-in `encode_tfvars` function, and what must be declared first?
   <details><summary>Answer</summary>

   `provider::terraform::encode_tfvars({...})`. The built-in provider must be listed in `required_providers` as `terraform = { source = "terraform.io/builtin/terraform" }`. Provider-defined functions in general need OpenTofu 1.7+, and the `terraform` provider's functions need 1.10+.
   </details>

8. What does `sort([10, 9, 100])` return?
   <details><summary>Answer</summary>

   `["10", "100", "9"]`. `sort()` converts every element to a string and sorts lexically.
   </details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu Built-in Functions](https://opentofu.org/docs/language/functions/) — Complete function reference
- [`assume*` functions](https://opentofu.org/docs/language/functions/assume_family/) — Planning hints (1.13+)
- [For Expressions](https://opentofu.org/docs/language/expressions/for/) — Full for expression syntax
- [Dynamic Blocks](https://opentofu.org/docs/language/expressions/dynamic-blocks/) — Dynamic block reference
- [String Templates](https://opentofu.org/docs/language/expressions/strings/) — Template directives and heredocs
- [Type Constraints](https://opentofu.org/docs/language/expressions/type-constraints/) — Type system reference
- [tofu console Command](https://opentofu.org/docs/cli/commands/console/) — Console REPL reference

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| `for` expressions | Transform/filter lists and maps; `[...]` for lists, `{...}` for maps, `...` to group |
| Conditionals | Results are unified to one type; wrap multi-line conditionals in parentheses |
| `&&` / `\|\|` | Short-circuit since 1.10 |
| String functions | `format()`, `join()`, `split()`, `replace()`, `regex()` (result shape depends on groups) |
| Collection functions | `flatten()`, `merge()`, `setproduct()`, `coalesce()`, `one()`, `range()` |
| Time | `timestamp()` drifts; capture it once with `terraform_data` + `ignore_changes` |
| `convert()` / `assume*` | 1.13+: convert to any type; give the planner hints that are checked at apply |
| Provider functions | `provider::<name>::<fn>()`; built-in `terraform` provider has tfvars helpers (1.10+) |
| `templatefile()` | Generate files from templates; use `~` for whitespace control |
| `dynamic` blocks | Generate nested blocks from data; use sparingly |
| `try()` / `can()` | Fall back on errors / turn errors into booleans |
| `tofu console` | Interactive REPL; multi-line input since 1.9 |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 09 — Backends & Remote State](../09-backends-and-remote-state/09-backends-and-remote-state.md)**

Configure remote backends, share state across configurations, encrypt state at rest, and migrate state between backends.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
