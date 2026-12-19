# Module 16 — Exercise 1 Solution: Dry-Run Migration and Rollback Rehearsal

[![Module](https://img.shields.io/badge/module-16%20of%2018-blue?style=flat-square)](../../16-migrating-from-terraform.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 1](../../16-migrating-from-terraform.md#exercise-1--easy-dry-run-migration-and-rollback-rehearsal). There is no configuration to write: the exercise runs the runbook against [`../../examples/terraform-project/`](../../examples/terraform-project/) and records what changes.

## How to run

```bash
LAB="$(mktemp -d)/lab"
cp -r ../../examples/terraform-project "$LAB" && cd "$LAB"
cp legacy-state.json terraform.tfstate
cp terraform.tfstate pre-tofu.tfstate.json          # backup
cp .terraform.lock.hcl terraform-lock.hcl.orig      # Terraform's lock file

tofu init                 # warning: lock entries rewritten to registry.opentofu.org
diff terraform-lock.hcl.orig .terraform.lock.hcl    # hosts + hashes differ, versions same
tofu plan                 # No changes.
tofu apply                # 0 added, 0 changed, 0 destroyed
diff <(jq -S 'del(.serial)' pre-tofu.tfstate.json) <(jq -S 'del(.serial)' terraform.tfstate)
```

## Answers

1. **Lock file:** both `provider` blocks move from `registry.terraform.io/hashicorp/*` to `registry.opentofu.org/hashicorp/*`. `version` (3.3.2, 3.9.1) and `constraints` stay; the `hashes` are replaced (OpenTofu's builds are not byte-for-byte identical, and since 1.12 `tofu init` records hashes for all platforms).
2. **State:** `terraform_version` goes from `1.5.7` to `1.13.12`, `serial` goes up by one, `lineage` stays the same, and every `provider` address changes to `registry.opentofu.org`. Resource attributes are unchanged.
3. **Rollback, two options:**
   - Restore `pre-tofu.tfstate.json` as the state and the original lock file, then `terraform init` and `terraform plan` (no changes). Safe only if OpenTofu changed nothing real since the backup.
   - Keep the newer state and run `terraform state replace-provider registry.opentofu.org/hashicorp/<name> registry.terraform.io/hashicorp/<name>` for each provider, then `terraform plan`. The lab output for Terraform 1.5.7 is in [`../../examples/README.md`](../../examples/README.md#step-4--rollback-rehearsal-optional-needs-podman).
4. **Rollback stops being easy** after a cross-type `moved` that the old Terraform version rejects (Exercise 2), after enabling state encryption (Exercise 3), or after you adopt any OpenTofu-only language feature.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
