# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Generated files and their directories must give "others" no access at all
# (last octal digit 0). The local provider defaults to 0777, so a missing
# attribute counts as a violation.
# Input: the JSON from `tofu show -json <planfile>`.
package main

file_types := {"local_file", "local_sensitive_file"}

perm_attrs := ["file_permission", "directory_permission"]

others_have_access(mode) if substring(mode, count(mode) - 1, 1) != "0"

deny contains msg if {
	rc := input.resource_changes[_]
	rc.type in file_types
	some action in rc.change.actions
	action in {"create", "update"}
	some attr in perm_attrs
	mode := object.get(rc.change.after, attr, "0777")
	others_have_access(mode)
	msg := sprintf("%s: %s %q gives others access; use 0640/0750 or stricter", [rc.address, attr, mode])
}
