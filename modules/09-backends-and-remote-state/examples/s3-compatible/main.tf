# Module 09 — state in an S3-compatible object store (SeaweedFS).

variable "app_version" {
  type    = string
  default = "1.0.0"
}

resource "terraform_data" "release" {
  input = {
    app     = "demo"
    version = var.app_version
  }
}

output "release" {
  value = terraform_data.release.output
}
