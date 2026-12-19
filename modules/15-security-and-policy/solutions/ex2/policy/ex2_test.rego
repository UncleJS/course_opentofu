# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
package main

rc(type, actions, after) := {"resource_changes": [{
	"address": sprintf("%s.x", [type]),
	"type": type,
	"change": {"actions": actions, "after": after},
}]}

test_long_password_passes if {
	count(deny) == 0 with input as rc("random_password", ["create"], {"length": 24})
}

test_short_password_is_denied if {
	deny["random_password.x: length 8 is below the minimum of 16"] with input as rc("random_password", ["create"], {"length": 8})
}

test_pem_in_local_file_is_denied if {
	count(deny) == 1 with input as rc("local_file", ["create"], {"filename": "out/key.pem"})
}

test_pem_in_local_sensitive_file_passes if {
	count(deny) == 0 with input as rc("local_sensitive_file", ["create"], {"filename": "out/key.pem"})
}

test_txt_in_local_file_passes if {
	count(deny) == 0 with input as rc("local_file", ["create"], {"filename": "out/readme.txt"})
}

test_replace_warns if {
	warn["local_file.x will be replaced (destroyed and re-created)"] with input as rc("local_file", ["delete", "create"], {"filename": "a.txt"})
}

test_create_does_not_warn if {
	count(warn) == 0 with input as rc("local_file", ["create"], {"filename": "a.txt"})
}
