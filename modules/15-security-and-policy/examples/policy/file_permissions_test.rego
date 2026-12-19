# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
package main

plan_with(perm) := {"resource_changes": [{
	"address": "local_file.config",
	"type": "local_file",
	"change": {"actions": ["create"], "after": {"file_permission": perm}},
}]}

# Only this file's rule: other rules (labels, deletions) see the same input.
perm_denials := {m | some m in deny; contains(m, "world-writable")}

test_0640_is_allowed if {
	count(perm_denials) == 0 with input as plan_with("0640")
}

test_0666_is_denied if {
	perm_denials == {"local_file.config: file_permission \"0666\" is world-writable; use 0644 or stricter"} with input as plan_with("0666")
}

test_0777_is_denied if {
	count(perm_denials) == 1 with input as plan_with("0777")
}

test_missing_permission_means_provider_default_0777 if {
	inp := {"resource_changes": [{
		"address": "local_file.config",
		"type": "local_file",
		"change": {"actions": ["create"], "after": {}},
	}]}
	count(perm_denials) == 1 with input as inp
}

test_delete_is_ignored_by_this_rule if {
	inp := {"resource_changes": [{
		"address": "local_file.old",
		"type": "local_file",
		"change": {"actions": ["delete"], "after": null},
	}]}
	count(perm_denials) == 0 with input as inp
}
