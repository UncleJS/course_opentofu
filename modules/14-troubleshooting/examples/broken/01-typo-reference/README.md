<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: validate -->
<!-- expected-error: Did you mean "content"? -->

# Bug 01 — Typo in an Attribute Reference

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20validate-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/01-typo-reference
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu validate` (OpenTofu 1.13.12 output):

```text
╷
│ Error: Unsupported attribute
│ 
│   on main.tf line 18, in resource "local_file" "copy":
│   18:   content = local_file.source.contnet
│ 
│ This object has no argument, nested block, or exported attribute named
│ "contnet". Did you mean "content"?
╵
```

**What's wrong:** `contnet` is a typo — the `local_file` attribute is `content`. OpenTofu checks every reference against the provider schema, so the mistake is caught by `validate` before anything is planned.

**Fix:** change line 18 to:

```hcl
content = local_file.source.content
```

**Lesson:** read the "Did you mean …?" hint — OpenTofu suggests the closest valid name. Attribute names are case-sensitive and must match the provider schema exactly. Look them up with `tofu providers schema -json | jq` or the provider docs on [search.opentofu.org](https://search.opentofu.org/), or inspect a real instance with `tofu state show <address>`.


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
