# Module 06 — Exercise 3 solution: two-layer module composition.

variable "environments" {
  type = map(map(string))
  default = {
    dev     = { config = "debug = true" }
    staging = { config = "debug = false" }
    prod    = { config = "debug = false", sla = "99.9%" }
  }
}

variable "manifest_filename" {
  description = "Override to test the precondition, e.g. \"Manifest File.JSON\""
  type        = string
  default     = "environment-manifest.json"
}

module "environment" {
  source   = "./modules/environment"
  for_each = var.environments

  name              = each.key
  output_dir        = "${path.root}/output/${each.key}"
  files             = each.value
  manifest_filename = var.manifest_filename
}

output "environment_manifests" {
  description = "Environment name => manifest path"
  value       = { for env, m in module.environment : env => m.manifest_path }
}
