# ============================================================
# Capstone starter — root variables.
# ============================================================

variable "environment" {
  description = "Target environment: dev, staging or prod."
  type        = string

  # TODO (Milestone 1): add `const = true` once the backend path uses this
  # variable, and a validation block that allows only dev, staging and prod.
}

variable "release" {
  description = "Platform release, e.g. 2026.12.1."
  type        = string

  # TODO (Milestone 4): validate the format YYYY.M.N.
}

variable "labels" {
  description = "Labels written into every config. Policy will require owner and cost_center."
  type        = map(string)
  default     = {}
}

variable "services" {
  description = "The fleet: service name => spec."

  # TODO (Milestone 2): the env files already set replicas, image_tag, public,
  # log_level and env_vars. Add them as optional() attributes with defaults
  # (attributes the type does not declare are silently dropped, with no warning).
  type = map(object({
    port = number
  }))

  # TODO (Milestone 4): at least one service; every port unique.
}

# TODO (Milestone 3): variable "debug" (bool, default false) for the debug dump.
# TODO (Milestone 5): variable "state_passphrase" (sensitive, 16+ characters).
