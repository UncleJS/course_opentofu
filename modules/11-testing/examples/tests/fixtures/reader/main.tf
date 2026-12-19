# Test-only fixture: reads a file and summarises it with a child module.
# Used by tests/module_file_generator.tftest.hcl and tests/fixtures.tftest.hcl.

language {
  compatible_with {
    opentofu = ">= 1.13.0"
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

variable "path" {
  description = "File to read."
  type        = string
}

data "local_file" "input" {
  filename = var.path
}

module "stats" {
  source = "../stats"
  text   = data.local_file.input.content
}

output "content" {
  value = data.local_file.input.content
}

output "line_count" {
  value = module.stats.line_count
}
