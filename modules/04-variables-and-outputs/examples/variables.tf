variable "app" {
  type = object({
    name          = string
    environment   = string
    replicas      = optional(number, 1)
    feature_flags = optional(map(bool), {})
    log_level     = optional(string, "info")
  })

  default = {
    name        = "my-app"
    environment = "dev"
  }

  description = "Application deployment configuration"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,61}[a-z0-9]$", var.app.name))
    error_message = "App name must be 3-63 chars, lowercase alphanumeric and hyphens, start with a letter. Got \"${var.app.name}\"."
  }

  validation {
    condition     = contains(["dev", "staging", "prod"], var.app.environment)
    error_message = "Environment must be one of: dev, staging, prod. Got \"${var.app.environment}\"."
  }

  validation {
    condition     = var.app.replicas >= 1 && var.app.replicas <= 20
    error_message = "Replicas must be between 1 and 20."
  }

  validation {
    condition     = contains(["trace", "debug", "info", "warn", "error"], var.app.log_level)
    error_message = "Log level must be one of: trace, debug, info, warn, error."
  }
}

variable "max_replicas" {
  type        = number
  default     = 10
  description = "Upper bound for app.replicas. Validated against another variable (OpenTofu 1.9+)."

  validation {
    condition     = var.max_replicas >= var.app.replicas
    error_message = "max_replicas (${var.max_replicas}) must be at least app.replicas (${var.app.replicas})."
  }
}

variable "output_dir" {
  type        = string
  default     = "output"
  description = "Directory (relative to the working directory) to write output files into"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Extra tags merged over the default tags"
}

variable "db_password" {
  type        = string
  default     = null
  sensitive   = true
  description = "Database password. Leave unset to have OpenTofu generate one with random_password."
}

variable "deploy_token" {
  type        = string
  default     = null
  ephemeral   = true
  description = "Short-lived token used only while applying (OpenTofu 1.11+). Never written to state or plan files."
}

variable "log_format" {
  type        = string
  default     = null
  deprecated  = "log_format is ignored; set app.log_level instead. It will be removed in the next major version of this example."
  description = "Deprecated input kept for backwards compatibility (OpenTofu 1.10+)."
}
