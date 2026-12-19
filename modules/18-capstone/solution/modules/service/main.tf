# ============================================================
# Module 18 — capstone: one service of the platform fleet.
# Renders <output_dir>/<name>/service.conf and records a
# deployment marker that is replaced on every new release or
# config change.
# ============================================================

locals {
  service_dir = "${var.output_dir}/${var.name}"
  is_prod     = var.environment == "prod"
}

# Stable identity of the service. Losing it would break every consumer that
# stored the id, so in prod it may never be destroyed (dynamic prevent_destroy,
# OpenTofu 1.12+, Module 07/12).
resource "random_id" "service" {
  byte_length = 4
  prefix      = "${var.name}-"

  lifecycle {
    prevent_destroy = local.is_prod
  }
}

resource "local_file" "config" {
  filename             = "${local.service_dir}/service.conf"
  file_permission      = "0640"
  directory_permission = "0750"
  content = templatefile("${path.module}/templates/service.conf.tftpl", {
    name        = var.name
    environment = var.environment
    service_id  = random_id.service.hex
    spec        = var.spec
    labels      = var.labels
  })

  lifecycle {
    precondition {
      condition     = !local.is_prod || var.spec.replicas >= 2
      error_message = "Service \"${var.name}\": prod needs at least 2 replicas (got ${var.spec.replicas})."
    }

    precondition {
      condition     = !(local.is_prod && var.spec.log_level == "debug")
      error_message = "Service \"${var.name}\": debug logging is not allowed in prod."
    }

    # Postconditions test what the provider returns, not the disk (Module 12).
    postcondition {
      condition     = length(regexall("(?m)^port\\s*=\\s*${var.spec.port}$", self.content)) == 1
      error_message = "Rendered config for \"${var.name}\" must contain exactly one port line."
    }
  }
}

# A marker for "this config was rolled out in this release". A real platform
# would attach a provisioner or a deploy job here.
resource "terraform_data" "deployment" {
  input = {
    service = var.name
    release = var.release
    config  = local_file.config.content_sha256
  }

  # New release -> new deployment.
  triggers_replace = [var.release]

  lifecycle {
    # Config file replaced (any content change) -> new deployment.
    replace_triggered_by = [local_file.config]
  }
}

# Warn (do not fail) when a non-prod service is sized like prod.
check "non_prod_is_small" {
  assert {
    condition     = local.is_prod || var.spec.replicas <= 3
    error_message = "Service \"${var.name}\" runs ${var.spec.replicas} replicas in ${var.environment}; non-prod should need at most 3."
  }
}
