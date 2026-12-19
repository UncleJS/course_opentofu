# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
package main

change(actions) := {"resource_changes": [{
	"address": "local_file.report",
	"type": "local_file",
	"change": {"actions": actions, "after": {"file_permission": "0644"}},
}]}

delete_denials := {m | some m in deny; contains(m, "deletions need")}

test_create_is_allowed if {
	count(delete_denials) == 0 with input as change(["create"])
}

test_destroy_is_denied if {
	delete_denials == {"local_file.report: plan would destroy it; deletions need an approved exception"} with input as change(["delete"])
}

test_replace_is_denied if {
	delete_denials == {"local_file.report: plan would replace it; deletions need an approved exception"} with input as change(["delete", "create"])
}

test_create_before_destroy_replace_is_denied if {
	delete_denials == {"local_file.report: plan would replace it; deletions need an approved exception"} with input as change(["create", "delete"])
}

test_unprotected_type_may_be_deleted if {
	inp := {"resource_changes": [{
		"address": "random_pet.x",
		"type": "random_pet",
		"change": {"actions": ["delete"], "after": null},
	}]}
	count(delete_denials) == 0 with input as inp
}
