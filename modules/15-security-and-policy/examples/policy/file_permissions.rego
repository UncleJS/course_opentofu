# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Deny local files that anyone on the machine could modify.
# Input: the JSON from `tofu show -json <planfile>`.
package main

file_types := {"local_file", "local_sensitive_file"}

# Octal digit for "others" includes the write bit (2): 2, 3, 6 or 7.
world_writable(mode) if {
	other := substring(mode, count(mode) - 1, 1)
	other in {"2", "3", "6", "7"}
}

deny contains msg if {
	rc := input.resource_changes[_]
	rc.type in file_types
	some action in rc.change.actions
	action in {"create", "update"}
	perm := object.get(rc.change.after, "file_permission", "0777")
	world_writable(perm)
	msg := sprintf("%s: file_permission %q is world-writable; use 0644 or stricter", [rc.address, perm])
}
