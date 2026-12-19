variable "project" {
  description = "Project prefix for generated names."
  type        = string
  default     = "shop"
}

variable "release_version" {
  description = "Changing this replaces null_resource.release."
  type        = string
  default     = "1.0.0"
}
