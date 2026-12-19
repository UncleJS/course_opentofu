# ============================================================
# Module 12 — import blocks (offline demo)
#
# random_string and random_integer implement import, so they stand in for
# "existing infrastructure": the import ID is the value itself.
# (random_pet does not support import; local_file does not either.)
# ============================================================

# ── import with for_each (OpenTofu 1.7+) ──────────────────────────────────
variable "existing_tokens" {
  description = "Tokens that already exist somewhere and should be adopted, keyed by environment."
  type        = map(string)
  default = {
    dev  = "devtoken01"
    prod = "prodtoken9"
  }
}

import {
  for_each = var.existing_tokens
  to       = random_string.token[each.key]
  id       = each.value
}

# The configuration must match what import reads back. Import fills in the
# provider defaults (special = true, upper = true, ...), so setting
# special = false here would plan a destroy-and-recreate of the import.
resource "random_string" "token" {
  for_each = var.existing_tokens
  length   = 10
}

# ── single import ─────────────────────────────────────────────────────────
# random_integer import ID format: "<result>,<min>,<max>".
import {
  to = random_integer.port
  id = "8080,1024,65535"
}

resource "random_integer" "port" {
  min = 1024
  max = 65535
}

output "tokens" {
  description = "Adopted tokens (the import ID became the value)."
  value       = { for k, t in random_string.token : k => t.result }
}

output "port" {
  description = "Adopted port number."
  value       = random_integer.port.result
}
