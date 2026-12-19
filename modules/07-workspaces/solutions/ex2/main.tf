# Module 07 — Exercise 2 solution: workspace-aware files with dynamic prevent_destroy.

language {
  compatible_with {
    opentofu = ">= 1.13.0" # dynamic prevent_destroy needs 1.12+
  }
}

terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "allow_prod_destroy" {
  description = "Break-glass switch: set to true to allow destroying prod"
  type        = bool
  default     = false
}

locals {
  file_counts = {
    dev     = 1
    staging = 2
    prod    = 3
  }

  workspace = terraform.workspace
  replicas  = lookup(local.file_counts, local.workspace, 1)
  is_prod   = local.workspace == "prod"
}

resource "local_file" "replica" {
  count = local.replicas

  filename = "${path.module}/output/${local.workspace}/replica-${count.index}.txt"
  content  = "replica ${count.index + 1} of ${local.replicas} in ${local.workspace}\n"

  lifecycle {
    # OpenTofu 1.12+: an expression, evaluated per workspace
    prevent_destroy = local.is_prod && !var.allow_prod_destroy
  }
}

output "workspace" {
  value = local.workspace
}

output "replica_count" {
  value = local.replicas
}

output "files" {
  value = local_file.replica[*].filename
}
