# ============================================================
# tests/integration.tftest.hcl — real providers (Module 11).
#
# Writes real files under /tmp/capstone-it/, checks them, then
# `tofu test` destroys everything again.
# ============================================================

variables {
  # Fake demo value: tests never touch a real state file.
  state_passphrase = "course-demo-passphrase-NOT-A-SECRET"
  environment      = "staging"
  release          = "2026.12.1"
  output_root      = "/tmp/capstone-it"
  labels           = { owner = "test", cost_center = "cc-test" }
  services = {
    api = { port = 8080, replicas = 2 }
    web = { port = 8081, public = true }
  }
}

run "apply_staging" {
  command = apply

  assert {
    condition     = can(regex("^api-[0-9a-f]{8}$", output.service_ids["api"]))
    error_message = "service ids must be <name>-<8 hex digits>"
  }

  assert {
    # The real file on disk, read back after apply.
    condition     = yamldecode(file(output.inventory_path)).services.api.replicas == 2
    error_message = "inventory.yaml on disk must list api with 2 replicas"
  }

  assert {
    condition     = strcontains(file(module.service["api"].config_path), "port      = 8080")
    error_message = "service.conf on disk must contain the port"
  }
}

run "new_release_replaces_deployments_but_keeps_ids" {
  command = apply

  variables {
    release = "2026.12.2"
    # Test-only variables: run.<name> may be used in variables, not in assert.
    previous_deployment_ids = run.apply_staging.deployment_ids
    previous_service_ids    = run.apply_staging.service_ids
  }

  assert {
    condition     = output.deployment_ids["api"] != var.previous_deployment_ids["api"]
    error_message = "a new release must replace the deployment marker"
  }

  assert {
    condition     = output.service_ids == var.previous_service_ids
    error_message = "service ids must survive a release"
  }
}
