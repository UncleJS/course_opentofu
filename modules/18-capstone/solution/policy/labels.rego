# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Every environment must say who owns it and who pays for it.
package main

required_labels := {"owner", "cost_center"}

deny contains msg if {
	labels := object.get(input, ["variables", "labels", "value"], {})
	missing := required_labels - {k | labels[k] != ""}
	count(missing) > 0
	msg := sprintf("var.labels is missing required keys: %v", [sort(missing)])
}
