# ============================================================
# tests/contract.tftest.hcl
#
# Contract tests: pin the *shape* of the outputs that callers
# depend on. A real contract checks types, keys and formats,
# not just "the output exists" (can(output.x) is always true
# for a declared output, so it proves nothing).
# Mocked apply: computed values (random_id.hex) are known, yet
# nothing touches disk, so it is fast enough for every commit.
# ============================================================

mock_provider "local" {}
mock_provider "random" {
  # Generated mock strings are random text, which would (rightly) trip the
  # random_id postcondition. Give the mock a realistic value instead.
  mock_resource "random_id" {
    defaults = {
      hex = "a1b2c3d4e5f60718"
    }
  }
}

variables {
  project_name = "contract-test"
  environment  = "staging"
  output_dir   = "/tmp/tofu-test-module11-contract"
  file_count   = 2
}

run "output_contract" {
  command = apply # mocked: nothing touches disk

  # project_id: a 16-character lowercase hex string
  assert {
    condition     = can(regex("^[0-9a-f]{16}$", output.project_id))
    error_message = "project_id must be 16 lowercase hex characters"
  }

  # service_paths: map(string) keyed svc-01..svc-NN, paths under output_dir/environment
  assert {
    condition     = keys(output.service_paths) == ["svc-01", "svc-02"]
    error_message = "service_paths keys must be svc-01, svc-02 (sorted)"
  }

  assert {
    condition = alltrue([
      for p in values(output.service_paths) :
      startswith(p, "/tmp/tofu-test-module11-contract/staging/") && endswith(p, ".json")
    ])
    error_message = "every service path must be <output_dir>/<environment>/*.json"
  }

  # service_count: a whole number equal to the number of paths
  assert {
    condition     = output.service_count == length(output.service_paths) && floor(output.service_count) == output.service_count
    error_message = "service_count must be a whole number matching service_paths"
  }

  # environment / project_name echo the inputs unchanged
  assert {
    condition     = output.environment == var.environment && output.project_name == var.project_name
    error_message = "environment and project_name outputs must echo the inputs"
  }
}
