# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Deny plans that destroy (or replace) resources of protected types.
# A replacement shows up as actions ["delete","create"] or ["create","delete"].
package main

protected_types := {"local_file", "local_sensitive_file", "terraform_data"}

deny contains msg if {
	rc := input.resource_changes[_]
	rc.type in protected_types
	"delete" in rc.change.actions
	kind := action_kind(rc.change.actions)
	msg := sprintf("%s: plan would %s it; deletions need an approved exception", [rc.address, kind])
}

action_kind(actions) := "destroy" if actions == ["delete"]

action_kind(actions) := "replace" if count(actions) == 2
