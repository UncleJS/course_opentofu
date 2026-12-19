# Test-only fixture: pure computation, no resources.

language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

variable "text" {
  description = "Text to summarise."
  type        = string
}

output "line_count" {
  value = length(compact(split("\n", var.text)))
}
