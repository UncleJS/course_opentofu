variable "log_level" {
  description = "Overrides the per-workspace log level (set in envs/<workspace>.tfvars)"
  type        = string
  default     = null

  validation {
    condition     = var.log_level == null || contains(["debug", "info", "warn", "error"], coalesce(var.log_level, "info"))
    error_message = "log_level must be debug, info, warn or error."
  }
}

variable "protect" {
  description = "Set prevent_destroy on the files. null = protect only in the prod workspace."
  type        = bool
  default     = null
}
