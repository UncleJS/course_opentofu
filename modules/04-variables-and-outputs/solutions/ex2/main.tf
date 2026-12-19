variable "app" {
  type = object({
    name          = string
    environment   = string
    replicas      = optional(number, 1)
    feature_flags = optional(map(bool), {})
    log_level     = optional(string, "info")
  })

  validation {
    condition     = can(regex("^[a-z0-9-]{3,63}$", var.app.name))
    error_message = "app.name must be 3-63 characters of lowercase letters, digits and hyphens. Got \"${var.app.name}\"."
  }

  validation {
    condition     = contains(["dev", "staging", "prod"], var.app.environment)
    error_message = "app.environment must be dev, staging or prod. Got \"${var.app.environment}\"."
  }

  validation {
    condition     = var.app.replicas >= 1 && var.app.replicas <= 20
    error_message = "app.replicas must be between 1 and 20. Got ${var.app.replicas}."
  }

  validation {
    condition     = contains(["trace", "debug", "info", "warn", "error"], var.app.log_level)
    error_message = "app.log_level must be trace, debug, info, warn or error. Got \"${var.app.log_level}\"."
  }
}

resource "local_file" "app_config" {
  filename = "${path.module}/output/app-config.json"
  content = templatefile("${path.module}/templates/app-config.json.tftpl", {
    app = var.app
  })
  file_permission = "0644"
}

output "app_summary" {
  description = "Human-readable description of the deployment"
  value = format(
    "%s (%s): %d replica(s), log level %s, %d feature flag(s) enabled",
    var.app.name, var.app.environment, var.app.replicas, var.app.log_level,
    length([for k, v in var.app.feature_flags : k if v]),
  )
}
