# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
package main

id_change(actions) := {"resource_changes": [{
	"address": "module.service[\"api\"].random_id.service",
	"type": "random_id",
	"change": {"actions": actions, "after": null},
}]}

identity_denials := {m | some m in deny; contains(m, "service identity")}

test_create_is_allowed if {
	count(identity_denials) == 0 with input as id_change(["create"])
}

test_destroy_is_denied if {
	count(identity_denials) == 1 with input as id_change(["delete"])
}

test_replace_is_denied if {
	count(identity_denials) == 1 with input as id_change(["delete", "create"])
}

test_forget_is_allowed if {
	count(identity_denials) == 0 with input as id_change(["forget"])
}

test_other_types_may_be_replaced if {
	inp := {"resource_changes": [{
		"address": "module.service[\"api\"].terraform_data.deployment",
		"type": "terraform_data",
		"change": {"actions": ["delete", "create"], "after": {}},
	}]}
	count(identity_denials) == 0 with input as inp
}
