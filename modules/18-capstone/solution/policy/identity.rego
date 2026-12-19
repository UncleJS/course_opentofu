# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Service ids are handed out to other systems: a plan must never destroy or
# replace one. Refactors use `moved`; retiring uses `removed` (a "forget").
package main

deny contains msg if {
	rc := input.resource_changes[_]
	rc.type == "random_id"
	"delete" in rc.change.actions
	msg := sprintf("%s: plan would destroy a service identity; use a moved or removed block instead", [rc.address])
}
