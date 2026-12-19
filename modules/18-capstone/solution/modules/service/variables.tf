variable "name" {
  description = "Service name: lower-case letters, digits and dashes, starting with a letter."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}$", var.name))
    error_message = "name must match ^[a-z][a-z0-9-]{1,30}$ (got \"${var.name}\")."
  }
}

variable "environment" {
  description = "Environment this service instance belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "release" {
  description = "Platform release identifier. A new release replaces the deployment marker."
  type        = string
}

variable "spec" {
  description = "What to run. Only port is required; everything else has a default."
  type = object({
    port      = number
    replicas  = optional(number, 1)
    image_tag = optional(string, "1.0.0")
    public    = optional(bool, false)
    log_level = optional(string, "info")
    env_vars  = optional(map(string), {})
  })

  validation {
    condition     = var.spec.port >= 1024 && var.spec.port <= 65535
    error_message = "spec.port must be an unprivileged port (1024-65535)."
  }

  validation {
    condition     = var.spec.replicas >= 1 && var.spec.replicas <= 10
    error_message = "spec.replicas must be between 1 and 10."
  }

  validation {
    condition     = contains(["debug", "info", "warn", "error"], var.spec.log_level)
    error_message = "spec.log_level must be one of debug, info, warn, error."
  }
}

variable "output_dir" {
  description = "Directory the service's files are written to (one sub-directory per service)."
  type        = string
}

variable "labels" {
  description = "Labels copied into the rendered config."
  type        = map(string)
  default     = {}
}
