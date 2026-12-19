variable "output_dir" {
  description = "Directory to write the files into"
  type        = string

  validation {
    condition     = length(trimspace(var.output_dir)) > 0
    error_message = "output_dir must not be empty."
  }
}

variable "files" {
  description = "Map of file name (without extension) to file content"
  type        = map(string)

  validation {
    condition     = alltrue([for k in keys(var.files) : can(regex("^[a-z0-9][a-z0-9_-]*$", k))])
    error_message = "File keys may only contain lowercase letters, digits, '-' and '_'."
  }
}

variable "file_permission" {
  description = "Unix permissions for every file"
  type        = string
  default     = "0644"

  validation {
    condition     = can(regex("^0[0-7]{3}$", var.file_permission))
    error_message = "file_permission must be a 4-digit octal string such as 0644."
  }
}
