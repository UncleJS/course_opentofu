locals {
  # Derived values computed from inputs
  is_production      = var.app.environment == "prod"
  effective_replicas = local.is_production ? max(var.app.replicas, 2) : var.app.replicas

  # Common labels applied to generated files. No timestamp() here: it changes
  # on every run and would make every plan show a diff.
  default_tags = {
    app         = var.app.name
    environment = var.app.environment
    managed_by  = "opentofu"
  }
  tags = merge(local.default_tags, var.tags)

  # Feature flag summary string
  feature_summary = length(var.app.feature_flags) == 0 ? "none" : join(", ", [
    for flag, enabled in var.app.feature_flags : "${flag}=${enabled}"
  ])

  # Use the caller's password if given, otherwise the generated one.
  db_password = coalesce(var.db_password, random_password.db.result)
}

# Generate the app configuration file (local_file creates output_dir itself)
resource "local_file" "app_config" {
  filename = "${var.output_dir}/${var.app.name}-${var.app.environment}.json"

  content = jsonencode({
    name          = var.app.name
    environment   = var.app.environment
    replicas      = local.effective_replicas
    log_level     = var.app.log_level
    feature_flags = var.app.feature_flags
    tags          = local.tags
  })

  file_permission = "0644"
}

# Generate a human-readable deployment summary. The reference to
# local_file.app_config.filename is the dependency; no depends_on needed.
resource "local_file" "deployment_summary" {
  filename = "${var.output_dir}/${var.app.name}-summary.txt"

  content = <<-EOT
    ====================================
    Deployment Summary
    ====================================
    App Name    : ${var.app.name}
    Environment : ${var.app.environment}
    Replicas    : ${local.effective_replicas}${local.is_production ? " (production minimum enforced)" : ""}
    Log Level   : ${var.app.log_level}
    Features    : ${local.feature_summary}
    Config File : ${local_file.app_config.filename}
    ====================================
  EOT

  file_permission = "0644"
}

# ── Sensitive values ─────────────────────────────────────────────────────────
resource "random_password" "db" {
  length  = 24
  special = false
}

# The content is sensitive, so the plan shows (sensitive value). It is still
# stored in plaintext in terraform.tfstate.
resource "local_sensitive_file" "db_credentials" {
  filename        = "${var.output_dir}/${var.app.name}-db.env"
  content         = "DB_PASSWORD=${local.db_password}\n"
  file_permission = "0600"
}

# ── Ephemeral values ─────────────────────────────────────────────────────────
# var.deploy_token is ephemeral: it may be used in provisioners, connection
# blocks, provider configuration, write-only attributes and other ephemeral
# contexts, but never stored. Try: TF_VAR_deploy_token=abc123 tofu apply
resource "terraform_data" "deploy_hook" {
  triggers_replace = [local_file.app_config.content]

  provisioner "local-exec" {
    command = "echo \"deploy hook ran (token supplied: $HAS_TOKEN)\""
    environment = {
      HAS_TOKEN = var.deploy_token == null ? "no" : "yes"
    }
  }
}
