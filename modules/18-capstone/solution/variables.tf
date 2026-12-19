variable "environment" {
  description = "Target environment. Selects the state file, so it must be known without state."
  type        = string
  # Defaults to the least dangerous environment so that `tofu validate`
  # (which reads no -var-file in older tooling) still works.
  default = "dev"
  # OpenTofu 1.12+: guaranteed usable in the backend block (early evaluation).
  const = true

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "state_passphrase" {
  description = "Passphrase for state/plan encryption (16+ characters). Set TF_VAR_state_passphrase; never commit it."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.state_passphrase) >= 16
    error_message = "state_passphrase must be at least 16 characters."
  }
}

variable "release" {
  description = "Platform release, e.g. 2026.12.1. A new release replaces every deployment marker."
  type        = string

  validation {
    condition     = can(regex("^\\d{4}\\.\\d{1,2}\\.\\d+$", var.release))
    error_message = "release must look like YYYY.M.N, e.g. 2026.12.1."
  }
}

variable "labels" {
  description = "Labels written into every config. Policy requires owner and cost_center."
  type        = map(string)
  default     = {}
}

variable "services" {
  description = "The fleet: service name => spec. Only port is required."
  type = map(object({
    port      = number
    replicas  = optional(number, 1)
    image_tag = optional(string, "1.0.0")
    public    = optional(bool, false)
    log_level = optional(string, "info")
    env_vars  = optional(map(string), {})
  }))

  validation {
    condition     = length(var.services) > 0
    error_message = "Define at least one service."
  }

  validation {
    condition     = length(distinct([for s in values(var.services) : s.port])) == length(var.services)
    error_message = "Every service needs its own port; two or more services share one."
  }
}

variable "output_root" {
  description = "Directory that receives output/<environment>/... (relative to the working directory)."
  type        = string
  default     = "output"
}

variable "debug" {
  description = "Write a debug dump of the resolved fleet (uses lifecycle.enabled, OpenTofu 1.11+)."
  type        = bool
  default     = false
}
