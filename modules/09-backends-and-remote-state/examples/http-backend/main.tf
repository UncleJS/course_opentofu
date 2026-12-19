# Module 09 — state stored by the http backend demo server.

resource "terraform_data" "release" {
  input = {
    app     = "demo"
    version = var.app_version
  }
}

variable "app_version" {
  type    = string
  default = "1.0.0"
}

output "release" {
  value = terraform_data.release.output
}
