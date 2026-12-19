# Module 09 — the "consumer" root module.
#
# Reads the outputs of ../producer from its state file. Apply the producer
# first: with no state file at all, plan fails with "Unable to find remote state".

data "terraform_remote_state" "producer" {
  backend = "local"

  config = {
    path = "${path.module}/../producer/terraform.tfstate"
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
