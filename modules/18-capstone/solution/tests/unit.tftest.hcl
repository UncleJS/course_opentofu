# ============================================================
# tests/unit.tftest.hcl — fast unit tests (Module 11).
#
# Both providers are mocked: nothing is written to disk, nothing
# is random. Runs in well under a second.
# ============================================================

mock_provider "local" {}

mock_provider "random" {
  mock_resource "random_id" {
    defaults = {
      hex = "svc-00000000"
    }
  }
}

variables {
  # Fake demo value: tests never touch a real state file.
  state_passphrase = "course-demo-passphrase-NOT-A-SECRET"
  environment      = "dev"
  release          = "2026.12.1"
  output_root      = "/tmp/capstone-unit"
  labels           = { owner = "test", cost_center = "cc-test" }
  services = {
    api = { port = 8080 }
    web = { port = 8081, public = true, replicas = 2 }
  }
}

run "renders_one_module_instance_per_service" {
  command = plan

  assert {
    condition     = toset(keys(module.service)) == toset(["api", "web"])
    error_message = "expected exactly the services api and web"
  }

  assert {
    condition     = output.endpoints["web"] == "http://web.dev.internal:8081"
    error_message = "endpoint must be http://<name>.<env>.internal:<port>"
  }

  assert {
    condition     = local_file.fleet_inventory.filename == "/tmp/capstone-unit/dev/inventory.yaml"
    error_message = "inventory must live in <output_root>/<environment>/"
  }
}

run "optional_attributes_get_defaults" {
  command = apply # against the mocks

  assert {
    condition     = module.service["api"].summary.image_tag == "1.0.0"
    error_message = "image_tag must default to 1.0.0"
  }

  assert {
    condition     = module.service["api"].summary.replicas == 1
    error_message = "replicas must default to 1"
  }

  assert {
    condition     = yamldecode(local_file.fleet_inventory.content).services.web.replicas == 2
    error_message = "the inventory must show web with 2 replicas"
  }
}

run "override_pins_one_service_id" {
  command = apply

  override_resource {
    target = module.service["web"].random_id.service
    values = {
      hex = "web-cafe0001"
    }
  }

  assert {
    condition     = output.service_ids["web"] == "web-cafe0001"
    error_message = "the override must reach the output"
  }

  assert {
    condition     = strcontains(local_file.fleet_inventory.content, "id: web-cafe0001")
    error_message = "the inventory must contain the overridden id"
  }
}

run "debug_dump_is_disabled_by_default" {
  command = plan

  assert {
    condition     = output.debug_dump_path == null
    error_message = "debug_dump must not exist unless debug = true"
  }
}

run "debug_dump_can_be_enabled" {
  command = plan

  variables {
    debug = true
  }

  assert {
    condition     = output.debug_dump_path == "/tmp/capstone-unit/dev/debug.json"
    error_message = "debug = true must create debug.json"
  }
}

run "duplicate_ports_are_rejected" {
  command = plan

  variables {
    services = {
      api = { port = 8080 }
      web = { port = 8080 }
    }
  }

  expect_failures = [var.services]
}

run "unknown_environment_is_rejected" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}

# expect_failures only accepts objects of the module under test, so the
# precondition inside the child module is tested by running that module.
run "prod_service_needs_two_replicas" {
  command = plan

  module {
    source = "./modules/service"
  }

  variables {
    name        = "api"
    environment = "prod"
    spec        = { port = 8080, replicas = 1 }
    output_dir  = "/tmp/capstone-unit/prod"
  }

  expect_failures = [local_file.config]
}

run "service_name_is_validated" {
  command = plan

  module {
    source = "./modules/service"
  }

  variables {
    name        = "Bad_Name"
    environment = "dev"
    spec        = { port = 8080 }
    output_dir  = "/tmp/capstone-unit/dev"
  }

  expect_failures = [var.name]
}

run "oversized_dev_fleet_only_warns" {
  command = plan

  variables {
    services = {
      api = { port = 8080, replicas = 3 }
      web = { port = 8081, replicas = 3 }
      job = { port = 8082, replicas = 3 }
    }
  }

  expect_failures = [check.fleet_capacity]
}
