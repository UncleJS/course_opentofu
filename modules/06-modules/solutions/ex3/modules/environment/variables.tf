variable "name" {
  description = "Environment name"
  type        = string
}

variable "output_dir" {
  description = "Directory for this environment's files"
  type        = string
}

variable "files" {
  description = "Map of file name to content, passed to file-set"
  type        = map(string)
}

variable "manifest_filename" {
  description = "File name of the manifest written next to the files"
  type        = string
  default     = "environment-manifest.json"
}
