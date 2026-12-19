<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: validate -->
<!-- expected-error: Provider configuration not present -->

# Bug 09 — Missing Provider Alias

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20validate-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/09-missing-provider-alias
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu validate` (OpenTofu 1.13.12 output):

```text
╷
│ Error: Provider configuration not present
│ 
│ To work with local_file.backup its original provider configuration at
│ provider["registry.opentofu.org/hashicorp/local"].backup is required, but
│ it has been removed. This occurs when a provider configuration is removed
│ while objects created by that provider still exist in the state. Re-add the
│ provider configuration to destroy local_file.backup, after which you can
│ remove the provider configuration again.
╵
```

**What's wrong:** `local_file.backup` sets `provider = local.backup`, but no `provider "local"` block has `alias = "backup"`. The message speaks about "removed" configurations and state because that is its most common cause — someone deleted a provider block while the state still holds resources created through it. Here the alias was simply never declared, and there is no state at all.

**Fix:** declare the alias:

```hcl
provider "local" {
  alias = "backup"
}
```

or delete the `provider = local.backup` line so the resource uses the default `local` configuration.

**Lesson:** when this error appears after you **removed** a provider block, don't delete resources from state. Put the provider block back, let `tofu apply` destroy (or `moved`/`removed` blocks re-home) the resources that still use it, then remove the block. Inside child modules, aliases come in through `configuration_aliases` and the caller's `providers = { … }` map — see [Module 06](../../../../06-modules/06-modules.md).


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
