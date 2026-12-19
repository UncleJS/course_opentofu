# Module 16 Examples — Migrating from Terraform

[![Module](https://img.shields.io/badge/module-16%20of%2018-blue?style=flat-square)](../16-migrating-from-terraform.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

Offline migration lab for [Module 16](../16-migrating-from-terraform.md). Nothing here needs a cloud account: the "infrastructure" is `random_*` values and a `null_resource`, so you can migrate, break and roll back as often as you like.

| Path | What it is |
|---|---|
| `terraform-project/` | A Terraform 1.5-style project: `hashicorp/random`, `hashicorp/null`, a `null_resource`, a Terraform `required_version` |
| `terraform-project/legacy-state.json` | A real state file written by **Terraform 1.5.7** (`"terraform_version": "1.5.7"`, provider addresses on `registry.terraform.io`) |
| `terraform-project/.terraform.lock.hcl` | The lock file Terraform 1.5.7 wrote (`registry.terraform.io/...` entries, HashiCorp hashes) |
| `terraform-project-dual/` | The same project made safe for **both** tools: `versions.tf` for Terraform, `versions.tofu` for OpenTofu |

The state is shipped as `legacy-state.json` because the repository ignores `*.tfstate`. The lab copies it into place.

Every output below is real, produced with OpenTofu 1.13.12, `hashicorp/random` 3.9.1 and `hashicorp/null` 3.3.2. Terraform 1.5.7 ran from the official `docker.io/hashicorp/terraform:1.5.7` image under rootless Podman.

## Lab

Work on a copy, so the repository files (especially the lock file, which `tofu init` rewrites) stay as shipped:

```bash
LAB="$(mktemp -d)/lab"
cp -r terraform-project "$LAB"
cd "$LAB"
cp legacy-state.json terraform.tfstate   # "the current state"
cp terraform.tfstate pre-tofu.tfstate.json   # step 0: back up the state
cp .terraform.lock.hcl terraform-lock.hcl.orig   # and Terraform's lock file
```

### Step 1 — `tofu init` with a Terraform lock file

```bash
tofu init
```

```
Initializing provider plugins...
- Reusing previous version of hashicorp/null from the dependency lock file
- Reusing previous version of hashicorp/random from the dependency lock file
...
Warning: Dependency lock file entries automatically updated

OpenTofu automatically rewrote some entries in your dependency lock file:
  - registry.terraform.io/hashicorp/null => registry.opentofu.org/hashicorp/null
  - registry.terraform.io/hashicorp/random => registry.opentofu.org/hashicorp/random

The version selections were preserved, but the hashes were not because the
OpenTofu project's provider releases are not byte-for-byte identical.
```

The versions (null 3.3.2, random 3.9.1) are kept; the hosts and hashes change. Commit the rewritten lock file as part of the migration change.

### Step 2 — `tofu plan` must show no changes

```bash
tofu plan
```

```
random_id.suffix: Refreshing state... [id=MLcHbw]
random_pet.app: Refreshing state... [id=shop-becoming-ringtail]
null_resource.release: Refreshing state... [id=2093461834254994226]

No changes. Your infrastructure matches the configuration.
```

If you see anything else, stop: do not apply.

### Step 3 — the no-op apply

```bash
tofu apply
head -5 terraform.tfstate
grep '"provider"' terraform.tfstate
```

```
Apply complete! Resources: 0 added, 0 changed, 0 destroyed.
...
{
  "version": 4,
  "terraform_version": "1.13.12",
  "serial": 5,
  "lineage": "c4296fd9-d438-d3c9-3644-0099e4421fbc",
      "provider": "provider[\"registry.opentofu.org/hashicorp/null\"]",
      "provider": "provider[\"registry.opentofu.org/hashicorp/random\"]",
      "provider": "provider[\"registry.opentofu.org/hashicorp/random\"]",
```

Nothing in the "infrastructure" changed, but the state did: same lineage, a new serial, `terraform_version` is now OpenTofu's version, and every provider address points at `registry.opentofu.org`.

### Step 4 — rollback rehearsal (optional, needs Podman)

Run Terraform 1.5.7 against the state OpenTofu just wrote. No bind mounts: create a container, copy the files in, run, then remove it.

```bash
podman create --name tf157 --entrypoint sh docker.io/hashicorp/terraform:1.5.7 -c 'sleep 3600'
podman start tf157
podman exec tf157 mkdir -p /tmp/work
for f in *.tf; do podman cp "$f" tf157:/tmp/work/; done
podman cp terraform-lock.hcl.orig tf157:/tmp/work/.terraform.lock.hcl
podman cp pre-tofu.tfstate.json tf157:/tmp/work/pre-tofu.tfstate.json
podman cp terraform.tfstate tf157:/tmp/work/terraform.tfstate
podman exec -w /tmp/work tf157 terraform init
podman exec -w /tmp/work tf157 terraform plan
```

Terraform gets its **original** lock file, not the one OpenTofu rewrote. It still fails, on the OpenTofu provider addresses in the state:

```
Error: Failed to load plugin schemas

Error while loading schemas for plugin components: 2 problems:

- Failed to obtain provider schema: Could not load the schema for provider
registry.opentofu.org/hashicorp/null: failed to instantiate provider
"registry.opentofu.org/hashicorp/null" to obtain schema: unavailable provider
"registry.opentofu.org/hashicorp/null".
...
```

Two ways back. Either restore the backup (`cp pre-tofu.tfstate.json terraform.tfstate`; anything changed since is lost), or keep the newer state and point its provider addresses back at Terraform's registry:

```bash
podman exec -w /tmp/work tf157 terraform state replace-provider -auto-approve \
  registry.opentofu.org/hashicorp/null registry.terraform.io/hashicorp/null
podman exec -w /tmp/work tf157 terraform state replace-provider -auto-approve \
  registry.opentofu.org/hashicorp/random registry.terraform.io/hashicorp/random
podman exec -w /tmp/work tf157 terraform plan
```

```
Successfully replaced provider for 2 resources.
...
No changes. Your infrastructure matches the configuration.
```

Keep the `tf157` container if you plan to do Step 6. Otherwise clean up now with `podman rm -f tf157` and `podman rmi docker.io/hashicorp/terraform:1.5.7`.

### Step 5 — refactor `null_resource` to `terraform_data`

This is [Exercise 2](../16-migrating-from-terraform.md#exercise-2--medium-retire-null_resource-with-moved). Replace the `null_resource` with the configuration in [`../solutions/ex2/`](../solutions/ex2/) (copy `main.tf`, `outputs.tf` and `versions.tf` over yours), then:

```bash
tofu init
tofu plan
```

```
OpenTofu will perform the following actions:

  # null_resource.release has moved to terraform_data.release
    resource "terraform_data" "release" {
        id               = "2093461834254994226"
        # (1 unchanged attribute hidden)
    }

Plan: 0 to add, 0 to change, 0 to destroy.
```

The object keeps its ID; nothing is replaced. Apply it, and `hashicorp/null` disappears from the lock file at the next `tofu init`.

### Step 6 — encryption, the point of no return

This is [Exercise 3](../16-migrating-from-terraform.md#exercise-3--hard-the-point-of-no-return). Copy [`../solutions/ex3/encryption.tofu`](../solutions/ex3/encryption.tofu) in and apply with a passphrase:

```bash
export TF_VAR_state_passphrase='correct-horse-battery-staple'
tofu apply
head -c 120 terraform.tfstate; echo
```

```
Warning: Unencrypted method configured
...
Apply complete! Resources: 0 added, 0 changed, 0 destroyed.
...
{"serial":6,"lineage":"c4296fd9-d438-d3c9-3644-0099e4421fbc","meta":{"key_provider.pbkdf2.lab":"eyJzYWx0Ijoi...
```

Terraform 1.5.7 now cannot read the state at all. Copy the encrypted state into the Step 4 container (if you removed it, run the `podman create`/`podman start`/`podman cp` commands from Step 4 again first) and plan:

```bash
podman cp terraform.tfstate tf157:/tmp/work/terraform.tfstate
podman exec -w /tmp/work tf157 terraform plan
```

```
Error: Error acquiring the state lock

Error message: Unsupported state file format: The state file does not have a
"version" attribute, which is required to identify the format version.
```

Now remove the Terraform container and image: `podman rm -f tf157` and `podman rmi docker.io/hashicorp/terraform:1.5.7`.

## Clean up

```bash
cd / && rm -rf "$(dirname "$LAB")"
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
