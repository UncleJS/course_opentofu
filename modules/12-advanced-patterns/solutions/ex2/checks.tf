# ── check blocks ──────────────────────────────────────────────────────────
# A failing check is reported as a warning; it never blocks plan or apply.
# Try: tofu plan -var='services={}'

check "has_active_services" {
  assert {
    condition     = length(local.active_services) > 0
    error_message = "No service is enabled: the manifest will be empty."
  }
}
