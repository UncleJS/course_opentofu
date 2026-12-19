# Module 17 — short-circuit && and || (OpenTofu 1.10+), negative element()
#
# Before 1.10 both operands were always evaluated, so
#   var.tls != null && var.tls.enabled
# failed with "Attempt to get attribute from null value" when tls was null.

variable "tls" {
  description = "Optional TLS settings; null means no TLS."
  type = object({
    enabled = bool
    port    = number
  })
  default = null
}

variable "releases" {
  type    = list(string)
  default = ["1.11", "1.12", "1.13"]
}

locals {
  tls_enabled = var.tls != null && var.tls.enabled
  port        = var.tls == null || !var.tls.enabled ? 80 : var.tls.port
  latest      = element(var.releases, -1) # negative index: 1.10+
}

resource "terraform_data" "listener" {
  input = {
    tls  = local.tls_enabled
    port = local.port
  }
}

output "tls_enabled" {
  value = local.tls_enabled
}

output "port" {
  value = local.port
}

output "latest_release" {
  value = local.latest
}
