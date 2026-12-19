# Module 07 — one configuration, one state per workspace.
#
#   tofu init
#   tofu workspace new dev
#   tofu apply -var-file=envs/dev.tfvars
#   tofu workspace new prod
#   tofu apply -var-file=envs/prod.tfvars
#   tofu destroy -var-file=envs/prod.tfvars   # refused: prevent_destroy is true in prod

locals {
  env_config = {
    dev = {
      replicas  = 1
      log_level = "debug"
      files = {
        config = "dev config — debug mode ON"
        notes  = "dev notes"
      }
    }
    staging = {
      replicas  = 2
      log_level = "info"
      files = {
        config = "staging config — mirrors production"
        notes  = "staging notes"
      }
    }
    prod = {
      replicas  = 5
      log_level = "warn"
      files = {
        config  = "prod config — hardened"
        notes   = "prod notes"
        runbook = "prod on-call runbook"
      }
    }
  }

  # Unknown workspaces (including "default") fall back to the dev settings
  config = lookup(local.env_config, terraform.workspace, local.env_config["dev"])

  log_level = coalesce(var.log_level, local.config.log_level)

  # OpenTofu 1.12+: prevent_destroy may refer to variables and locals
  protected = coalesce(var.protect, terraform.workspace == "prod")
}

resource "local_file" "workspace_files" {
  for_each = local.config.files

  filename = "${path.module}/output/${terraform.workspace}/${each.key}.txt"
  content  = <<-EOT
    ${each.value}

    workspace : ${terraform.workspace}
    replicas  : ${local.config.replicas}
    log_level : ${local.log_level}
  EOT

  file_permission = "0644"

  lifecycle {
    prevent_destroy = local.protected
  }
}

output "workspace" {
  value = terraform.workspace
}

output "replica_count" {
  value = local.config.replicas
}

output "protected" {
  value = local.protected
}

output "file_paths" {
  value = { for k, v in local_file.workspace_files : k => v.filename }
}
