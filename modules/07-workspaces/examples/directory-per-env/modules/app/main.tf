# Shared module: every environment directory calls this.

variable "environment" {
  type = string
}

variable "replicas" {
  type = number
}

variable "files" {
  type = map(string)
}

variable "output_dir" {
  type = string
}

variable "protect" {
  description = "prevent_destroy for the generated files (OpenTofu 1.12+ allows a variable here)"
  type        = bool
  default     = false
}

resource "local_file" "this" {
  for_each = var.files

  filename = "${var.output_dir}/${each.key}.txt"
  content  = <<-EOT
    ${each.value}

    environment : ${var.environment}
    replicas    : ${var.replicas}
  EOT

  lifecycle {
    prevent_destroy = var.protect
  }
}

output "file_paths" {
  value = { for k, f in local_file.this : k => f.filename }
}
