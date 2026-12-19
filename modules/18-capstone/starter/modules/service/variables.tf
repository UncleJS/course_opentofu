variable "name" {
  description = "Service name."
  type        = string

  # TODO (Milestone 2): validate ^[a-z][a-z0-9-]{1,30}$.
}

variable "output_dir" {
  description = "Directory the service's files are written to."
  type        = string
}

# TODO (Milestone 2): environment, release, labels, and
# spec = object({ port = number, replicas = optional(number, 1), ... })
# with validations for port (1024-65535), replicas (1-10) and log_level.
