variable "name" {
  description = "Application name."
  type        = string
}

variable "labels" {
  description = "Labels to attach to everything this module creates."
  type        = map(string)
}

resource "terraform_data" "app" {
  input = {
    name   = var.name
    labels = var.labels
  }
}

output "name" {
  description = "The application name."
  value       = terraform_data.app.output.name
}
