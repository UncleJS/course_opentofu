<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: init -->
<!-- expected-error: Failed to read state file -->

# Bug 06 — Bad Backend Path

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20init-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/06-bad-backend
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu init` (OpenTofu 1.13.12 output). The backend block itself is accepted, then reading the "state file" fails:

```text
Successfully configured the backend "local"! OpenTofu will automatically
use this backend unless the backend configuration changes.
╷
│ Error: Error refreshing state
│ 
│ Failed to read state file: The state file could not be read: read /tmp: is
│ a directory
╵
```

**What's wrong:** `backend "local"` sets `path = "/tmp"` (line 29 of `versions.tf`). The local backend expects `path` to be a **file** that holds the state JSON, not a directory.

**Fix:** point `path` at a file and re-initialise:

```hcl
backend "local" {
  path = "/tmp/tofu-broken-06/terraform.tfstate"
}
```

```bash
tofu init -reconfigure
```

`-reconfigure` makes `init` ignore the backend settings it cached in `.terraform/terraform.tfstate`. Use `-migrate-state` instead when existing state must be copied from the old location to the new one.

**Lesson:** backend errors surface at `tofu init`, before any plan. Re-run `init` after every change to a `backend` block. With remote backends the same stage reports access-denied, missing-bucket and lock-table problems — read the error text after "Error:" for the underlying API message.


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
