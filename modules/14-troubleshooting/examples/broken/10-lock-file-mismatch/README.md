<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: init -->
<!-- expected-error: Failed to resolve provider packages -->

# Bug 10 — Lock File Does Not Match the Version Constraint

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20init-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/10-lock-file-mismatch
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu init` (OpenTofu 1.13.12 output):

```text
╷
│ Error: Failed to resolve provider packages
│ 
│ Could not resolve provider hashicorp/random: locked provider
│ registry.opentofu.org/hashicorp/random 3.6.0 does not match configured
│ version constraint ~> 3.7; must use tofu init -upgrade to allow selection
│ of new versions
╵
```

If the directory was already initialised before the constraint changed, `tofu plan` fails the same way with `Error: Inconsistent dependency lock file`.

**What's wrong:** the committed `.terraform.lock.hcl` selects `hashicorp/random` **3.6.0**. Someone raised the constraint in `versions.tf` to `~> 3.7` but didn't update the lock file. A plain `tofu init` always honours the lock file, and 3.6.0 doesn't satisfy `~> 3.7`.

**Fix:**

```bash
tofu init -upgrade             # selects the newest version matching ~> 3.7
git diff .terraform.lock.hcl   # review the new version and checksums
git add .terraform.lock.hcl    # commit it together with the versions.tf change
```

**Lesson:** the lock file is the source of truth for provider versions and checksums. Commit it, change it only with `tofu init -upgrade` (or `tofu providers lock`), and review the diff like code. Don't delete it to "fix" errors: that throws away the checksums that protect you from a tampered or unexpected provider build. On OpenTofu 1.12+ `init` records checksums for all platforms, so teams on Linux and macOS share one lock file. See [Module 02](../../../../02-installation/02-installation.md) for `tofu providers lock -platform=…`.


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
