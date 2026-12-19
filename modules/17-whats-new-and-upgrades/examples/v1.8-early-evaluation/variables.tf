variable "environment" {
  description = "Environment name. Selects the state file, so pass it to init too."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "module_variant" {
  description = "Which local module to use: v1 or v2. Used in the module source."
  type        = string
  default     = "v2"
  const       = true
}

variable "state_passphrase" {
  description = "Demo passphrase (at least 16 characters). Use a real secret store outside the course."
  type        = string
  default     = "course-demo-passphrase-change-me"
}
