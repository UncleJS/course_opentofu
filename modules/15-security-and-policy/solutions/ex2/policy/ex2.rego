# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Module 15, Exercise 2 solution.
package main

# 1. Generated passwords must be at least 16 characters.
deny contains msg if {
	rc := input.resource_changes[_]
	rc.type == "random_password"
	"create" in rc.change.actions
	rc.change.after.length < 16
	msg := sprintf("%s: length %d is below the minimum of 16", [rc.address, rc.change.after.length])
}

# 2. Key material must not be written with local_file (its content is shown
#    in plans and stored as a normal attribute); use local_sensitive_file.
key_suffixes := {".pem", ".key", ".p12"}

deny contains msg if {
	rc := input.resource_changes[_]
	rc.type == "local_file"
	"create" in rc.change.actions
	some suffix in key_suffixes
	endswith(rc.change.after.filename, suffix)
	msg := sprintf("%s: %s looks like key material; use local_sensitive_file", [rc.address, rc.change.after.filename])
}

# 3. Replacements are allowed but must be visible in review.
warn contains msg if {
	rc := input.resource_changes[_]
	"delete" in rc.change.actions
	"create" in rc.change.actions
	msg := sprintf("%s will be replaced (destroyed and re-created)", [rc.address])
}
