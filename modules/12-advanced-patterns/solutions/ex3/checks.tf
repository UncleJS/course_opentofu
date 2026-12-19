# ── check blocks ──────────────────────────────────────────────────────────
# A failing check is reported as a warning; it never blocks plan or apply.
# Try: tofu plan -var='services={}'

check "has_active_services" {
  assert {
    condition     = length(local.active_services) > 0
    error_message = "No service is enabled: the manifest will be empty."
  }
}

# Exercise 3: read the rendered config back from disk and check it.
# The data source is scoped to the check: nothing outside it can reference
# it, and a read failure is a warning too, not an error. The path is built
# from locals, not from local_file.dynamic_config.filename: a reference would
# make the read wait for that resource and defer the check to apply time.
check "config_on_disk" {
  data "local_file" "rendered" {
    filename = "${local.env_dir}/dynamic-config.json"
  }

  assert {
    condition     = jsondecode(data.local_file.rendered.content).environment == var.environment
    error_message = "${local_file.dynamic_config.filename} on disk does not match environment ${var.environment}."
  }
}
