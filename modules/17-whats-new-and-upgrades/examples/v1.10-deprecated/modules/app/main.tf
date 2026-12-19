variable "name" {
  type    = string
  default = "demo"
}

variable "log_format" {
  type       = string
  default    = null
  deprecated = "log_format is ignored since v2 of this module; remove it."
}

resource "terraform_data" "app" {
  input = "https://${var.name}.example.internal"
}

output "endpoint" {
  value = terraform_data.app.output
}

output "url" {
  value      = terraform_data.app.output
  deprecated = "Use the endpoint output instead; url will be removed in v3."
}
