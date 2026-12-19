# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Every module call must pass a `labels` argument, and the root `labels`
# variable must carry the required keys.
package main

required_labels := {"owner", "env"}

deny contains msg if {
	some name, call in input.configuration.root_module.module_calls
	not call.expressions.labels
	msg := sprintf("module.%s: no labels argument; pass labels = var.labels", [name])
}

deny contains msg if {
	labels := input.variables.labels.value
	missing := required_labels - {k | labels[k]}
	count(missing) > 0
	msg := sprintf("var.labels is missing required keys: %v", [sort(missing)])
}

deny contains msg if {
	not input.variables.labels
	msg := "the root module has no labels variable"
}
