# Module 17 — provider for_each (OpenTofu 1.9+)
#
# One aliased provider configuration per environment. The local provider takes
# no arguments, so the instances are identical here; with a cloud provider each
# instance would get its own region or account (see Module 03 and Module 06).

variable "environments" {
  description = "One provider instance and one file per environment."
  type        = set(string)
  default     = ["dev", "prod"]
}

provider "local" {
  alias    = "by_env"
  for_each = var.environments
}

resource "local_file" "marker" {
  for_each = var.environments
  provider = local.by_env[each.key]

  filename        = "${path.module}/output/${each.key}.txt"
  content         = "written through local.by_env[\"${each.key}\"]\n"
  file_permission = "0644"
}

output "files" {
  value = { for env, f in local_file.marker : env => f.filename }
}
