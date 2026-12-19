# Module 02 — Exercise 4 solution: a lock file for every platform

[![Module](https://img.shields.io/badge/module-02%20of%2018-blue?style=flat-square)](../../02-installation.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

`versions.tf` is the same provider set as the examples.

## How to run

```bash
tofu init
grep -c '"h1:' .terraform.lock.hcl
grep -c '"zh:' .terraform.lock.hcl
cp .terraform.lock.hcl /tmp/lock.before
tofu providers lock -platform=linux_amd64 -platform=darwin_arm64 -platform=windows_amd64
diff /tmp/lock.before .terraform.lock.hcl && echo "lock file unchanged"
```

## Answers

**Step 2.** On OpenTofu 1.13.12 each provider gets **15 `h1:` and 15 `zh:` hashes** (30 of each in the file), even though init only downloaded `linux_amd64`. Since 1.12 the registry serves checksums for all platforms and `tofu init` records them.

**Step 3.** The lock file does not change. Real output (trimmed):

```
- Fetching hashicorp/local 2.9.1 for linux_amd64...
- Retrieved hashicorp/local 2.9.1 for linux_amd64 (signed, key ID 0C0AF313E5FD9F80)
...
- Obtained hashicorp/local checksums for darwin_arm64; All checksums for this platform were already tracked in the lock file
- Obtained hashicorp/local checksums for windows_amd64; All checksums for this platform were already tracked in the lock file

Success! OpenTofu has validated the lock file and found no need for changes.
```

**Step 4.** You still need `tofu providers lock` when providers come from a filesystem or network mirror (or an OCI mirror, with `-oci-mirror` since 1.13) rather than the registry, when the lock file was written by OpenTofu older than 1.12, or to confirm in CI that the platforms you support are covered.

**Step 5.** Commit `versions.tf` and `.terraform.lock.hcl`. Ignore the rest:

```gitignore
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
