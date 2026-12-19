# ── FIXED: a sensitive value used as for_each ───────────────────────────────
# Error: Invalid for_each argument — "... has a sensitive value"
#
# Instance keys are printed in plans, state addresses and logs, so OpenTofu
# refuses to build them from a sensitive value.
#
# FIX: iterate over the non-sensitive KEYS and look the value up inside:
#      for_each = toset(nonsensitive(keys(var.api_tokens)))
#      content  = var.api_tokens[each.key]
#      (keys are not secret here; never call nonsensitive() on the values)

variable "api_tokens" {
  description = "Per-service tokens (demo values only)."
  type        = map(string)
  sensitive   = true
  default = {
    alpha = "tok-alpha"
    beta  = "tok-beta"
  }
}

resource "local_sensitive_file" "token" {
  # FIXED ↓ — iterate over the (non-secret) keys; values stay sensitive
  for_each = toset(nonsensitive(keys(var.api_tokens)))

  filename = "/tmp/tofu-broken-08/${each.key}.txt"
  content  = var.api_tokens[each.key]
}
