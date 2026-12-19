variable "environments" {
  type = map(string)
  default = {
    dev     = "Development environment — fast iteration, debug enabled"
    staging = "Staging environment — mirrors production"
    prod    = "Production environment — stable, monitored"
  }
  description = "Map of environment name to description"
}

variable "output_dir" {
  type        = string
  default     = "output"
  description = "Directory (relative to the working directory) to write output files into. local_file creates missing parent directories."
}

variable "note_count" {
  type        = number
  default     = 2
  description = "How many numbered note files to create with count"
}

variable "build_version" {
  type        = string
  default     = "v1"
  description = "Bump this to replace terraform_data.build (and everything wired to it with replace_triggered_by)"
}

variable "marker_environments" {
  type        = list(string)
  default     = ["dev", "staging", "prod"]
  description = "Environments that get a marker file written through the per-environment provider instances. Must be keys of var.environments."

  validation {
    condition     = alltrue([for e in var.marker_environments : contains(keys(var.environments), e)])
    error_message = "Every marker environment must be a key of var.environments."
  }
}
