# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Production runs only released images: a plain MAJOR.MINOR.PATCH tag,
# no "latest", no pre-release (-rc.1, -beta) builds.
package main

release_tag := `^[0-9]+\.[0-9]+\.[0-9]+$`

deny contains msg if {
	input.variables.environment.value == "prod"
	some name, svc in input.variables.services.value
	tag := object.get(svc, "image_tag", "")
	not regex.match(release_tag, tag)
	msg := sprintf("services.%s: image_tag %q is not a release tag (MAJOR.MINOR.PATCH) and may not run in prod", [name, tag])
}
