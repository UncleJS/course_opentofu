# Module 09 — Exercise 1 solution: the configuration after the state moved.

variable "servers" {
  type    = list(string)
  default = ["web-1", "web-2"]
}

resource "local_file" "inventory" {
  filename        = "${path.module}/output/inventory.txt"
  content         = join("\n", concat(["[web]"], var.servers, [""]))
  file_permission = "0644"
}

output "inventory_path" {
  value = local_file.inventory.filename
}
