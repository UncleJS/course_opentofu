<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: validate -->
<!-- expected-error: The argument "filename" is required -->

# Bug 11 — Missing Required Argument

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20validate-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/11-missing-argument
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu validate` (OpenTofu 1.13.12 output):

```text
╷
│ Error: Missing required argument
│ 
│   on main.tf line 9, in resource "local_file" "notes":
│    9: resource "local_file" "notes" {
│ 
│ The argument "filename" is required, but no definition was found.
╵
```

**What's wrong:** the `local_file` schema marks `filename` as required. OpenTofu loads the provider schema during `validate` and reports every missing required argument against the opening line of the block.

**Fix:** add the argument:

```hcl
resource "local_file" "notes" {
  filename        = "/tmp/tofu-broken-11/notes.txt"
  content         = "remember to set the filename\n"
  file_permission = "0644"
}
```

**Lesson:** the line number points at the block, not at a specific attribute — the problem is something that **isn't** there. Check the provider docs or `tofu providers schema -json` for which arguments are `required`. The related `Unsupported argument` error is the opposite case: an argument the schema doesn't know (often a typo or an argument removed in a newer provider version).


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
