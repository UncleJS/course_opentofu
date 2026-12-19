# ============================================================
# tests/mocks.tftest.hcl
#
# Unit tests with mocked providers (OpenTofu 1.8+):
#  - mock_provider replaces the real local and random providers,
#    so even command = apply writes nothing to disk.
#  - mock_resource defaults set computed attributes.
#  - override_resource pins values for one resource (or, since
#    1.13, one instance or all instances via [*]).
#  - expect_failures proves the random_id postcondition fires.
# ============================================================

variables {
  project_name = "mock-test"
  environment  = "dev"
  output_dir   = "/tmp/tofu-test-module11-mocks"
  file_count   = 3
}

# Every resource of these providers is mocked in this file.
mock_provider "local" {}

mock_provider "random" {
  # mock_resource sets *computed* attributes for every random_id.
  # Arguments from the configuration (byte_length, keepers) can't be mocked.
  mock_resource "random_id" {
    defaults = {
      hex = "0123456789abcdef"
    }
  }
}

# ── Test 1: mocked apply, deterministic project_id ────────────────────────
run "mocked_apply_is_deterministic" {
  command = apply # "applies" against the mocks: nothing is written to disk

  assert {
    condition     = output.project_id == "0123456789abcdef"
    error_message = "project_id should come from the mock_resource default"
  }

  assert {
    condition     = output.service_count == 3
    error_message = "expected 3 mocked service files"
  }

  assert {
    # The JSON content is computed from config, so it is real even when mocked.
    condition     = jsondecode(local_file.service_config["svc-02"].content).project_id == "0123456789abcdef"
    error_message = "service config must embed the (mocked) project_id"
  }
}

# ── Test 2: override one instance (1.13+ instance overrides) ──────────────
run "override_single_instance" {
  command = apply

  override_resource {
    target = local_file.service_config["svc-01"]
    values = {
      id = "fixed-id-for-svc-01"
    }
  }

  assert {
    condition     = local_file.service_config["svc-01"].id == "fixed-id-for-svc-01"
    error_message = "svc-01 should use the overridden id"
  }

  assert {
    condition     = local_file.service_config["svc-02"].id != "fixed-id-for-svc-01"
    error_message = "svc-02 is not targeted and must keep a generated mock id"
  }
}

# ── Test 3: override all instances with a wildcard (1.13+) ────────────────
run "override_all_instances" {
  command = apply

  override_resource {
    target = local_file.service_config[*]
    values = {
      id = "same-for-all"
    }
  }

  assert {
    condition     = alltrue([for f in local_file.service_config : f.id == "same-for-all"])
    error_message = "every service_config instance should use the wildcard override"
  }
}

# ── Test 4: a broken value makes the postcondition fire ───────────────────
run "postcondition_rejects_bad_hex" {
  command = plan

  override_resource {
    target = random_id.project
    values = {
      hex = "not-hex"
    }
  }

  expect_failures = [random_id.project]
}
