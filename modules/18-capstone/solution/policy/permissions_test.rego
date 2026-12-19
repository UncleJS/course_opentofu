# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
package main

file_change(after) := {"resource_changes": [{
	"address": "module.service[\"api\"].local_file.config",
	"type": "local_file",
	"change": {"actions": ["create"], "after": after},
}]}

# Only this file's rule: the other rules see the same input.
perm_denials := {m | some m in deny; contains(m, "gives others access")}

test_0640_and_0750_are_allowed if {
	count(perm_denials) == 0 with input as file_change({"file_permission": "0640", "directory_permission": "0750"})
}

test_0644_file_is_denied if {
	perm_denials == {"module.service[\"api\"].local_file.config: file_permission \"0644\" gives others access; use 0640/0750 or stricter"} with input as file_change({"file_permission": "0644", "directory_permission": "0750"})
}

test_missing_directory_permission_means_0777 if {
	count(perm_denials) == 1 with input as file_change({"file_permission": "0600"})
}

test_delete_is_ignored if {
	inp := {"resource_changes": [{
		"address": "local_file.old",
		"type": "local_file",
		"change": {"actions": ["delete"], "after": null},
	}]}
	count(perm_denials) == 0 with input as inp
}
