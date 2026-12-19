# ============================================================
# Module 12 — Advanced Patterns: Exercise 3 solution (based on ../../examples)
#
# Demonstrates (all offline: local, random, archive, null, terraform_data):
#  - dynamic blocks: for_each over a list of objects, a custom iterator,
#    and a conditional single block (archive_file.bundle)
#  - lifecycle: create_before_destroy, replace_triggered_by,
#    dynamic prevent_destroy (1.12), enabled (1.11), precondition
#  - check block with an assertion (checks.tf)
#  - provider for_each (1.9) (providers.tf)
#  - a legacy resource pair that Exercise 2 refactors with `moved`
# ============================================================

resource "random_id" "project" {
  byte_length = 8
  keepers = {
    project     = var.project_name
    environment = var.environment
  }
}

locals {
  env_dir = "${var.output_dir}/${var.environment}"

  sections = [
    for i in range(var.section_count) : {
      name    = "section-${i + 1}"
      enabled = i % 2 == 0 # even-indexed sections are enabled
      weight  = (i + 1) * 10
    }
  ]

  # Only enabled services
  active_services = {
    for name, svc in var.services :
    name => svc
    if svc.enabled
  }
}

# ── Dynamic blocks ────────────────────────────────────────────────────────
# archive_file accepts any number of nested `source` blocks. Instead of
# writing one block per file by hand, two dynamic blocks generate them.
resource "archive_file" "bundle" {
  type        = "zip"
  output_path = "${local.env_dir}/bundle.zip"

  # One `source` block per section. `iterator = section` renames the
  # temporary variable (default would be `source`). No quotes around it.
  dynamic "source" {
    for_each = local.sections
    iterator = section

    content {
      filename = "${section.value.name}.json"
      content = jsonencode({
        index   = section.key # list index: 0, 1, 2, ...
        enabled = section.value.enabled
        weight  = section.value.weight
      })
    }
  }

  # Conditional single block: a one-element list when true, empty when false.
  dynamic "source" {
    for_each = var.include_readme ? [1] : []

    content {
      filename = "README.txt"
      content  = "Bundle for ${var.project_name} (${var.environment})\n"
    }
  }

  # Exercise 3: guard rails on the bundle.
  lifecycle {
    # Checked during plan: all inputs are known before anything is created.
    precondition {
      condition = alltrue([
        for name, svc in local.active_services : svc.port > 0
      ])
      error_message = "Every enabled service needs a port > 0 before it can be bundled."
    }

    # output_size is computed by the provider. On the first plan it is
    # unknown, so OpenTofu checks this after apply; on later plans the
    # value from state is known and the check runs at plan time.
    postcondition {
      condition     = self.output_size <= var.max_bundle_bytes
      error_message = "Bundle is ${self.output_size} bytes, above the ${var.max_bundle_bytes}-byte limit."
    }
  }
}

# ── Lifecycle ─────────────────────────────────────────────────────────────
# replace_triggered_by only accepts resource references, so a plain value
# (var.config_revision) is wrapped in terraform_data first.
resource "terraform_data" "config_revision" {
  input = var.config_revision
}

resource "local_file" "dynamic_config" {
  filename        = "${local.env_dir}/dynamic-config.json"
  file_permission = "0644"

  content = jsonencode({
    project     = var.project_name
    project_id  = random_id.project.hex
    environment = var.environment
    sections    = local.sections
    services    = local.active_services
  })

  lifecycle {
    # Create the new file before deleting the old one on replacement.
    create_before_destroy = true

    # Replace this file whenever terraform_data.config_revision changes.
    replace_triggered_by = [terraform_data.config_revision]

    # OpenTofu 1.12+: prevent_destroy may refer to variables and locals.
    prevent_destroy = var.protect_config

    # Plan-time guard: prod deployments require an approver.
    precondition {
      condition     = var.environment != "prod" || var.approved_by != ""
      error_message = "Production deployments require 'approved_by' to be set. Pass -var=\"approved_by=<name>\"."
    }
  }
}

# OpenTofu 1.11+: zero-or-one instance without count. When var.debug is
# false the resource is not created and local_file.debug_dump is null.
resource "local_file" "debug_dump" {
  filename        = "${local.env_dir}/debug.json"
  file_permission = "0644"
  content         = jsonencode(var.services)

  lifecycle {
    enabled = var.debug
  }
}

# ── Service manifest (complex object type) ────────────────────────────────
resource "local_file" "service_manifest" {
  filename        = "${local.env_dir}/services.json"
  file_permission = "0644"

  content = jsonencode({
    active_services = {
      for name, svc in local.active_services : name => {
        port     = svc.port
        protocol = svc.protocol
        replicas = svc.replicas
        tags     = svc.tags
      }
    }
    disabled_services = [
      for name, svc in var.services :
      name
      if !svc.enabled
    ]
  })
}

# ── Refactoring targets for Exercise 2 ────────────────────────────────────
# Exercise 2 renames local_file.legacy_report to local_file.app_report and
# migrates null_resource.post_deploy to terraform_data.post_deploy, both
# with `moved` blocks so nothing is destroyed. The final state is in
# ../solutions/ex2/.

resource "local_file" "legacy_report" {
  filename        = "${local.env_dir}/report.json"
  file_permission = "0644"
  content = jsonencode({
    project_id    = random_id.project.hex
    environment   = var.environment
    section_count = var.section_count
  })
}

# Kept as null_resource on purpose: Exercise 2 moves it to terraform_data.
# depends_on is needed because nothing in this block references the files.
resource "null_resource" "post_deploy" {
  triggers = {
    config_id   = random_id.project.hex
    environment = var.environment
  }

  provisioner "local-exec" {
    command = "echo '[post-deploy] project=${var.project_name} env=${var.environment} id=${random_id.project.hex}'"
  }

  depends_on = [
    local_file.dynamic_config,
    local_file.service_manifest,
    local_file.legacy_report,
  ]
}
