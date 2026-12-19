variable "environment" {
  type    = string
  default = "dev"
}

variable "output_dir" {
  type    = string
  default = "output"
}

resource "local_file" "greeting" {
  filename        = "${var.output_dir}/greeting-${var.environment}.txt"
  content         = "Hello from greeting-v2 in ${var.environment}\n"
  file_permission = "0644"
}

output "filename" {
  value = local_file.greeting.filename
}
