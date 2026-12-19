# Module 17 Example — -json-into (1.12+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-112). Human-readable output on the terminal and the `-json` event stream in a file, from one run.

## How to run

```bash
tofu init
tofu plan -json-into=plan-log.jsonl
jq -r .type plan-log.jsonl | sort | uniq -c
jq -c 'select(.type=="change_summary") | .changes' plan-log.jsonl
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
