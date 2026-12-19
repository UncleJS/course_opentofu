# Module 09 — Exercise 2 solution: the consumer reads the producer's outputs
# from the http backend instead of a local file.

data "terraform_remote_state" "producer" {
  backend = "http"

  # The same settings the producer uses in its backend block. The password
  # comes from TF_HTTP_PASSWORD, exactly as for the backend.
  config = {
    address  = "http://127.0.0.1:8080/state/producer"
    username = "tofu"
  }

  # Used for any output missing from the producer's state (for example an
  # output the producer team has not added yet). Not used when the state
  # file itself does not exist.
  defaults = {
    app_name = "producer-not-applied-yet"
    settings = {
      environment = "unknown"
      log_level   = "info"
      port        = 8080
    }
  }
}

locals {
  producer = data.terraform_remote_state.producer.outputs
}

resource "local_file" "client_config" {
  filename = "${path.module}/output/client.ini"
  content  = <<-EOT
    [upstream]
    name        = ${local.producer.app_name}
    environment = ${local.producer.settings.environment}
    url         = http://${local.producer.app_name}.internal:${local.producer.settings.port}
  EOT

  file_permission = "0644"
}

output "upstream" {
  value = {
    name = local.producer.app_name
    port = local.producer.settings.port
  }
}
