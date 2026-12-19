# Exercise 3 solution — sensitive and ephemeral handling.
#
# What `sensitive` protects: values are redacted in plan/apply output and in
# `tofu output` (shown as <sensitive>). Anything derived from them is
# redacted too, and outputs must opt in with sensitive = true.
# What it does NOT protect: the value is stored in plaintext in the state
# file and in saved plan files; `tofu output -raw/-json` and
# `tofu state pull` print it. Protect state (access control, encryption)
# or keep secrets out of state with ephemeral values, which are never
# written to state or plan files.

variable "services" {
  type = map(object({
    port   = number
    config = optional(map(string), {})
  }))
  default = {
    api = {
      port   = 8080
      config = { log_level = "info" }
    }
    worker = {
      port = 9090
    }
  }
}

variable "api_keys" {
  type        = map(string)
  sensitive   = true
  description = "API key per service, keyed like var.services"
  default = {
    api    = "example-api-key"
    worker = "example-worker-key"
  }

  validation {
    condition     = alltrue([for name in keys(var.services) : contains(keys(var.api_keys), name)])
    error_message = "Every service in var.services needs an entry in var.api_keys."
  }
}

variable "deploy_token" {
  type      = string
  default   = null
  ephemeral = true
}

# for_each over the NON-sensitive map; for_each = var.api_keys would fail with
# "Invalid for_each argument ... Sensitive values ... cannot be used as for_each arguments".
resource "local_file" "service_config" {
  for_each = var.services

  filename = "${path.module}/output/${each.key}.json"
  content = jsonencode({
    name   = each.key
    port   = each.value.port
    config = each.value.config
  })
}

resource "local_sensitive_file" "api_key_hash" {
  for_each = var.services

  filename        = "${path.module}/output/${each.key}.key.sha256"
  content         = sha256(var.api_keys[each.key])
  file_permission = "0600"
}

resource "local_file" "summary" {
  filename = "${path.module}/output/services.txt"
  content  = join("", [for name, svc in var.services : "${name}: ${svc.port}\n"])
}

resource "terraform_data" "deploy" {
  triggers_replace = [local_file.summary.content]

  provisioner "local-exec" {
    command = "echo \"deploying $COUNT services (token supplied: $HAS_TOKEN)\""
    environment = {
      COUNT     = length(var.services)
      HAS_TOKEN = var.deploy_token == null ? "no" : "yes"
    }
  }
}

output "service_ports" {
  value = { for name, svc in var.services : name => svc.port }
}

output "service_count" {
  value = length(var.services)
}

# Without sensitive = true this output fails with
# "Error: Output refers to sensitive values".
output "api_keys" {
  value     = var.api_keys
  sensitive = true
}
