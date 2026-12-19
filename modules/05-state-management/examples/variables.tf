variable "project_name" {
  description = "Name of the project — used as a namespace for all generated files."
  type        = string
  default     = "state-demo"
}

variable "environment" {
  description = "Deployment environment (dev / staging / prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "output_dir" {
  description = "Base directory (relative to the working directory) for all generated files."
  type        = string
  default     = "output"
}

variable "resource_count" {
  description = "How many numbered config files to create (1–10)."
  type        = number
  default     = 3

  validation {
    condition     = var.resource_count >= 1 && var.resource_count <= 10
    error_message = "resource_count must be between 1 and 10."
  }
}
