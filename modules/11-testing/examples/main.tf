# ============================================================
# Module 11 — Testing: worked example
#
# A deliberately simple configuration with:
#  - Multiple input variables (each with validation blocks)
#  - A for_each resource (tests the count assertions)
#  - A resource postcondition and a check block
#  - Outputs that the .tftest.hcl files assert against
# ============================================================

resource "random_id" "project" {
  byte_length = 8 # 8 bytes -> 16 hex characters
  keepers = {
    project     = var.project_name
    environment = var.environment
  }

  lifecycle {
    # Guarantee for consumers: the ID is always 16 lowercase hex characters.
    # tests/mocks.tftest.hcl breaks this on purpose with override_resource
    # and uses expect_failures to prove the postcondition fires.
    postcondition {
      condition     = can(regex("^[0-9a-f]{16}$", self.hex))
      error_message = "random_id.project.hex must be 16 lowercase hex characters, got: ${self.hex}"
    }
  }
}

locals {
  services = {
    for i in range(var.file_count) :
    format("svc-%02d", i + 1) => {
      index = i + 1
      path  = "${var.output_dir}/${var.environment}/svc-${format("%02d", i + 1)}.json"
    }
  }
}

resource "local_file" "env_marker" {
  filename        = "${var.output_dir}/${var.environment}/.keep"
  content         = "# managed by OpenTofu\n"
  file_permission = "0644"
}

resource "local_file" "service_config" {
  for_each = local.services

  filename        = each.value.path
  file_permission = "0644"

  content = jsonencode(merge(var.tags, {
    service     = each.key
    index       = each.value.index
    project_id  = random_id.project.hex
    environment = var.environment
    project     = var.project_name
  }))

  depends_on = [local_file.env_marker]
}

# A check block never blocks plan/apply: a failing assertion is only a
# warning. tests/basic.tftest.hcl expects it to fail with expect_failures.
check "prod_redundancy" {
  assert {
    condition     = var.environment != "prod" || var.file_count >= 2
    error_message = "prod should run at least 2 services for redundancy (file_count = ${var.file_count})."
  }
}
