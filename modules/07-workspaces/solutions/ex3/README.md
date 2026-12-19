# Module 07 — Exercise 3 solution

[![Module](https://img.shields.io/badge/module-07%20of%2018-blue?style=flat-square)](../../07-workspaces.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Both approaches are already in this module's examples:

| | Approach A: workspaces | Approach B: directory per environment |
|---|---|---|
| Code | [`examples/`](../../examples/) | [`examples/directory-per-env/`](../../examples/directory-per-env/) |
| Environment selection | `tofu workspace select prod` + `-var-file=envs/prod.tfvars` | `cd envs/prod` |
| State | One backend, one state per workspace | One backend config and state per directory |
| Prod-only differences | Lookups and conditionals on `terraform.workspace` | Plain arguments in `envs/prod/main.tf` |

Measure the HCL yourself:

```bash
cd modules/07-workspaces/examples
wc -l *.tf envs/*.tfvars
wc -l directory-per-env/modules/app/*.tf directory-per-env/envs/*/*.tf
```

**Applying one change to all environments.** A: one commit, then select each workspace and apply. B: one commit to `modules/app`, then apply in each directory (a CI matrix or a wrapper such as Terragrunt helps). In both cases, promote the *code* through the environments; do not reuse a plan file across environments.

**Per-team access.** Workspaces share one backend configuration, so access control comes from the backend: for example an S3 bucket policy on the `env:/prod/` prefix (`workspace_key_prefix`), or separate credentials that only some people have. With directories, each environment can use a different bucket, account and role, and the pipeline for `envs/prod` can run with prod-only credentials. Neither approach is a security boundary by itself.

**Decision guide.**

- Choose **workspaces** when the environments have the same shape, the same people operate all of them, and you want short-lived copies (feature branches, per-developer sandboxes).
- Choose **directory per environment** when environments differ in shape, need different credentials or accounts, or must be reviewed and applied separately. This is the usual choice for production.
- Many teams combine both: directories (or separate backends) for dev/staging/prod, workspaces inside dev for temporary copies.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
