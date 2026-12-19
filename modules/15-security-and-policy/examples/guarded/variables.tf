variable "labels" {
  description = "Labels every module call must receive. Policy requires owner and env."
  type        = map(string)
  default = {
    owner = "platform-team"
    env   = "dev"
  }
}

variable "file_permission" {
  description = "Permission of the rendered config file. Policy forbids world-writable modes."
  type        = string
  default     = "0640"
}

variable "enable_report" {
  description = "Set to false after an apply to see the no-deletions policy fire."
  type        = bool
  default     = true
}
