# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
package main

with_labels(labels) := {"variables": {"labels": {"value": labels}}}

label_denials := {m | some m in deny; contains(m, "var.labels")}

test_owner_and_cost_center_pass if {
	count(label_denials) == 0 with input as with_labels({"owner": "platform-team", "cost_center": "cc-1001"})
}

test_missing_cost_center_is_denied if {
	label_denials == {"var.labels is missing required keys: [\"cost_center\"]"} with input as with_labels({"owner": "platform-team"})
}

test_empty_value_counts_as_missing if {
	label_denials == {"var.labels is missing required keys: [\"owner\"]"} with input as with_labels({"owner": "", "cost_center": "cc-1"})
}

test_no_labels_variable_is_denied if {
	label_denials == {"var.labels is missing required keys: [\"cost_center\", \"owner\"]"} with input as {}
}
