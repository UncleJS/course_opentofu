# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
package main

good := {
	"variables": {"labels": {"value": {"owner": "platform-team", "env": "dev"}}},
	"configuration": {"root_module": {"module_calls": {
		"app": {"expressions": {"labels": {"references": ["var.labels"]}}},
	}}},
}

test_good_labels_pass if {
	count(deny) == 0 with input as good
}

test_missing_env_is_denied if {
	inp := json.patch(good, [{"op": "replace", "path": "/variables/labels/value", "value": {"owner": "me"}}])
	deny["var.labels is missing required keys: [\"env\"]"] with input as inp
}

test_module_without_labels_is_denied if {
	inp := json.patch(good, [{"op": "add", "path": "/configuration/root_module/module_calls/db", "value": {"expressions": {}}}])
	deny["module.db: no labels argument; pass labels = var.labels"] with input as inp
}

test_no_labels_variable_is_denied if {
	inp := json.patch(good, [{"op": "remove", "path": "/variables"}])
	deny["the root module has no labels variable"] with input as inp
}
