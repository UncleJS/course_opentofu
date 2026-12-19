# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
package main

fleet(env, tag) := {"variables": {
	"environment": {"value": env},
	"services": {"value": {"api": {"port": 8080, "image_tag": tag}}},
}}

release_denials := {m | some m in deny; contains(m, "not a release tag")}

test_release_tag_in_prod_passes if {
	count(release_denials) == 0 with input as fleet("prod", "1.3.2")
}

test_release_candidate_in_prod_is_denied if {
	release_denials == {"services.api: image_tag \"1.4.0-rc.1\" is not a release tag (MAJOR.MINOR.PATCH) and may not run in prod"} with input as fleet("prod", "1.4.0-rc.1")
}

test_latest_in_prod_is_denied if {
	count(release_denials) == 1 with input as fleet("prod", "latest")
}

test_release_candidate_in_dev_is_allowed if {
	count(release_denials) == 0 with input as fleet("dev", "1.4.0-rc.1")
}
