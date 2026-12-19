variable "prefix" {
  description = "Name prefix (replaces name_prefix)."
  type        = string
  default     = null
}

variable "name_prefix" {
  type       = string
  default    = null
  deprecated = "Use prefix instead; name_prefix will be removed in the next major version."
}

variable "environment" {
  type    = string
  default = "dev"
}

locals {
  # Prefer the new input, fall back to the old one, then to a default.
  prefix = coalesce(var.prefix, var.name_prefix, "app")
}

resource "terraform_data" "name" {
  input = "${local.prefix}-${var.environment}"
}

output "name" {
  value = terraform_data.name.output
}
