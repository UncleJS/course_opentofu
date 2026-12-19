# Module 09 — a backend configured from a variable (early evaluation, 1.8+).

variable "env" {
  type        = string
  description = "Environment; selects the state file at init time"
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be dev, staging or prod."
  }
}

resource "terraform_data" "marker" {
  input = "state for ${var.env}"
}

output "marker" {
  value = terraform_data.marker.output
}
