# Module 01 — Exercise 1 solution: IaC anti-patterns

[![Module](https://img.shields.io/badge/module-01%20of%2018-blue?style=flat-square)](../../01-introduction.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

Exercise 1 is conceptual, so this is an answer key rather than runnable code. Any five of these, with a reason, is a full answer.

| # | Anti-pattern in `deploy.sh` | Why it is a problem | How IaC fixes it |
|---|---|---|---|
| 1 | **Not idempotent**: `echo PORT=$PORT >> .../env` appends on every run | Each run adds another `PORT=` line; the result depends on how often the script ran | Declare the file content once; OpenTofu converges to it, and a second apply changes nothing |
| 2 | **Hardcoded IP address** `10.0.1.5`, repeated five times | Cannot target another host or environment without editing the script | Inputs come from variables or from other resources' attributes |
| 3 | **No state tracking** | The script has no record of what it created, so it cannot update or remove it later | The state file maps configuration to real objects |
| 4 | **No error handling**: no `set -e`, and `\|\| true` hides a failed start | A failed `scp` or `apt-get` is ignored and the script carries on | OpenTofu stops on errors and reports which resource failed |
| 5 | **Non-deterministic logic**: the port depends on the day of the week | The same script gives a different result on Saturday than on Monday; you cannot reproduce a deployment | The same configuration and inputs always produce the same plan |
| 6 | **No preview step** | You only find out what happens by running it against the live server | `tofu plan` shows every change before anything is touched |
| 7 | **Imperative, step-by-step commands** | It describes *how*, not *what*; drift (someone edited the server by hand) is never detected | Declarative configuration plus refresh detects and corrects drift |
| 8 | **No audit trail or review** | No record of who changed what, or when | Configuration in Git, reviewed through pull requests, with saved plans |
| 9 | **Unpinned dependencies**: `apt-get install -y nodejs npm` | Whatever version the mirror has today gets installed | Version constraints and a dependency lock file (`.terraform.lock.hcl`) |
| 10 | **Undocumented side effects and success**: `nohup ... &`, then `echo "Done! Probably."` | No check that the app actually started; background process is unmanaged | Resources have defined lifecycles; health is checked explicitly (e.g. `check` blocks, postconditions) |

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
