# Module 17 — const variables (OpenTofu 1.12+)
#
# const = true promises that the value is known without state, so it is safe
# for early evaluation (module source/version, backend, encryption).

variable "files_version" {
  description = "Module variant: v1 or v2."
  type        = string
  default     = "v2"
  const       = true
}

module "files" {
  source = "./modules/files-${var.files_version}"
}

output "layout" {
  value = module.files.layout
}
