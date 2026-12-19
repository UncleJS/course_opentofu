# Module 08 — Exercise 1 solution: every console experiment as an output.
# Run `tofu init && tofu plan` and read the "Changes to Outputs" section.

language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

variable "services" {
  type = map(object({
    name = string
    port = number
    tags = optional(map(string), {})
  }))
  default = {
    web   = { name = "web-server", port = 8080, tags = { timeout = "10s" } }
    api   = { name = "api-server", port = 3000 }
    cache = { name = "cache", port = 6379 }
  }
}

locals {
  subnets = { for i, k in sort(keys(var.services)) : k => cidrsubnet("10.20.0.0/16", 8, i) }
}

# 1. keys / values / length
output "step1_keys" {
  value = keys(var.services)
}

output "step1_ports" {
  value = [for s in values(var.services) : s.port]
}

output "step1_count" {
  value = length(var.services)
}

# 2. five string functions
output "step2_strings" {
  value = {
    upper   = upper("hello world")
    replace = replace("web-server", "-", "_")
    split   = split(",", "a,b,c")
    join    = join(", ", ["a", "b", "c"])
    format  = format("%s listens on %d", "api", 3000)
  }
}

# 3. filter with a for expression
output "step3_high_ports" {
  value = { for k, s in var.services : k => s.port if s.port > 4000 }
}

# 4. jsonencode / jsondecode round trip
output "step4_json" {
  value = jsonencode(local.subnets)
}

output "step4_roundtrip_equal" {
  value = jsondecode(jsonencode(local.subnets)) == local.subnets
}

# 5. try with a missing key
output "step5_try" {
  value = { for k, s in var.services : k => try(s.tags["timeout"], "30s") }
}

# 6. sort is lexical: ["10", "100", "9"]
output "step6_sort" {
  value = sort([10, 9, 100])
}
