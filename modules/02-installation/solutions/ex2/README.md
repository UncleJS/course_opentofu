# Module 02 — Exercise 2 solution: tofuenv and version constraints

[![Module](https://img.shields.io/badge/module-02%20of%2018-blue?style=flat-square)](../../02-installation.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

## Table of Contents

- [How to run](#how-to-run)
- [Steps 6 and 7: what you should see](#steps-6-and-7-what-you-should-see)
- [Step 8: why enforce a version](#step-8-why-enforce-a-version)

`versions.tf` here requires OpenTofu `>= 1.13.0` with a `language` block, and `.opentofu-version` pins 1.13.12 for tofuenv, so this directory works.

## How to run

```bash
tofuenv install 1.13.12
tofu version      # OpenTofu v1.13.12 (picked from .opentofu-version)
tofu init
tofu plan         # No changes: the configuration declares no resources
```

[↑ Back to TOC](#table-of-contents)

## Steps 6 and 7: what you should see

Pin `1.12.14` in `.opentofu-version` and run `tofu init`. The `language` block (understood by 1.12+) rejects it with `Error: Incompatible module` and `This module is not compatible with OpenTofu v1.12.14.`. For reference, this is the real error from OpenTofu 1.13.12 against `opentofu = ">= 1.14.0"`:

```
Error: Incompatible module

  on versions.tf line 3, in language:
   3:     opentofu = ">= 1.14.0"

This module is not compatible with OpenTofu v1.13.12.

To proceed, either choose another supported OpenTofu version or update this
version constraint. Version constraints are normally set for good reason, so
updating the constraint may lead to other errors or unexpected behavior.
```

Step 7: with `terraform { required_version = ">= 1.13.0" }` in `versions.tf` instead, `tofu init` on 1.12.14 **succeeds**. Since 1.12, OpenTofu ignores `required_version` in `.tf` files and treats it as a Terraform constraint. (Checked on 1.13.12: `required_version = ">= 1.14.0"` in `versions.tf` prints `OpenTofu has been successfully initialized!`.) Moving the same block into `versions.tofu` makes OpenTofu enforce it again.

[↑ Back to TOC](#table-of-contents)

## Step 8: why enforce a version

A constraint stops an older binary from misreading newer syntax, from silently skipping features the configuration relies on, and from writing state that a newer team member's binary has already upgraded. Without it, the failure shows up later and less clearly: a parse error, a plan that differs between machines, or a state file that one machine can no longer read.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
