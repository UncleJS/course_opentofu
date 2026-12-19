# Exercise 2 solution — rename without destroying.
# Two refactorings of ../../examples, both expressed as moved blocks:
#   local_file.manifest  -> local_file.summary
#   random_id.project    -> random_id.project["main"] (now uses for_each)

moved {
  from = local_file.manifest
  to   = local_file.summary
}

moved {
  from = random_id.project
  to   = random_id.project["main"]
}

locals {
  # Build a map of config-file descriptors so we can use for_each
  configs = {
    for i in range(var.resource_count) :
    format("config-%02d", i + 1) => {
      index    = i + 1
      filename = format("%s/%s/config-%02d.json", var.output_dir, var.environment, i + 1)
    }
  }

  # Fixed metadata baked into every config file. A literal date (not
  # timestamp()) keeps plans deterministic.
  build_metadata = {
    project     = var.project_name
    environment = var.environment
    generated   = "2026-01-01T00:00:00Z"
  }
}

# ── 1. Stable random ID ──────────────────────────────────────────────────────
# Created once, then kept in state. Run `tofu state show random_id.project`.
resource "random_id" "project" {
  for_each = toset(["main"])

  byte_length = 8

  # keepers tie the ID to the project+env; changing either forces a new ID
  keepers = {
    project     = var.project_name
    environment = var.environment
  }
}

# ── 2. Numbered config files (for_each) ──────────────────────────────────────
# Instances are keyed by string: local_file.config["config-01"], ...
# local_file creates the parent directories itself.
resource "local_file" "config" {
  for_each = local.configs

  filename        = each.value.filename
  file_permission = "0644"

  content = jsonencode(merge(local.build_metadata, {
    config_name = each.key
    index       = each.value.index
    project_id  = random_id.project["main"].hex
  }))
}

# ── 3. Summary manifest ──────────────────────────────────────────────────────
# A good target for `tofu state rm` experiments: remove it from state, then
# plan again and watch OpenTofu want to create it (the file is still on disk).
resource "local_file" "summary" {
  filename        = "${var.output_dir}/${var.environment}/manifest.json"
  file_permission = "0644"

  content = jsonencode({
    project_id = random_id.project["main"].hex
    configs    = keys(local.configs)
    count      = var.resource_count
  })
}

# ── 4. Checkpoint ────────────────────────────────────────────────────────────
# terraform_data appends a line to apply.log whenever it is (re)created.
# Use it to practise forced replacement:
#   tofu apply -replace=terraform_data.checkpoint
resource "terraform_data" "checkpoint" {
  triggers_replace = {
    manifest = local_file.summary.content
  }

  provisioner "local-exec" {
    command = "echo '[checkpoint] manifest written for ${var.project_name}' >> ${var.output_dir}/${var.environment}/apply.log"
  }
}
