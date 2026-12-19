<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: validate -->
<!-- expected-error: has a sensitive value -->

# Bug 08 — Sensitive Value Used in `for_each`

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20validate-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/08-sensitive-for-each
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu validate` (OpenTofu 1.13.12 output). The sensitive variable has a default, so `validate` can already see the sensitive map:

```text
╷
│ Error: Invalid for_each argument
│ 
│   on main.tf line 24, in resource "local_sensitive_file" "token":
│   24:   for_each = var.api_tokens
│     ├────────────────
│     │ var.api_tokens has a sensitive value
│ 
│ Sensitive values, or values derived from sensitive values, cannot be used
│ as for_each arguments. If used, the sensitive value could be exposed as a
│ resource instance key.
╵
```

**What's wrong:** instance keys appear in plan output, state addresses and logs (`local_sensitive_file.token["alpha"]`). `var.api_tokens` is marked `sensitive`, which marks its keys as well, so OpenTofu refuses to turn them into addresses.

**Fix:** iterate over the keys only (they are not secret here) and look up each value inside the resource:

```hcl
resource "local_sensitive_file" "token" {
  for_each = toset(nonsensitive(keys(var.api_tokens)))

  filename = "/tmp/tofu-broken-08/${each.key}.txt"
  content  = var.api_tokens[each.key]
}
```

`nonsensitive()` is applied to the **keys** only. The values stay sensitive. If the key names themselves are confidential, restructure the input: pass a non-sensitive list of names plus a separate sensitive map.

**Lesson:** sensitivity follows values through expressions. Unmark only the part you are sure is safe to show, and never call `nonsensitive()` on a secret just to make an error go away.


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
