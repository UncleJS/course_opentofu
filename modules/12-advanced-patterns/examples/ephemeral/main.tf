# ============================================================
# Module 12 — ephemeral values and write-only attributes (OpenTofu 1.11+)
#
# Nothing marked ephemeral ends up in the state or a saved plan:
#  - var.deploy_token           ephemeral input variable
#  - ephemeral.tls_private_key  ephemeral resource (a CA key)
#  - ephemeral.random_password  ephemeral resource (a one-run password)
#  - private_key_pem_wo         write-only attribute (always null in state)
# Check: after apply, grep the state for "PRIVATE KEY" — zero matches.
# ============================================================

variable "deploy_token" {
  description = "A token used during this run only. Never written to state."
  type        = string
  default     = "dev-only-token"
  ephemeral   = true
}

# Generated in memory, opened again on every plan and apply.
ephemeral "tls_private_key" "ca" {
  algorithm = "ED25519"
}

ephemeral "random_password" "db" {
  length = 20
}

# The key goes in through a write-only attribute. The provider uses it to
# sign the certificate; state records only null for private_key_pem_wo.
# Bump private_key_pem_wo_version to make the provider use a new key value.
resource "tls_self_signed_cert" "ca" {
  private_key_pem_wo         = ephemeral.tls_private_key.ca.private_key_pem
  private_key_pem_wo_version = 1

  validity_period_hours = 24
  is_ca_certificate     = true
  allowed_uses          = ["cert_signing", "crl_signing"]

  subject {
    common_name = "course-demo-ca"
  }
}

# The public certificate is not secret and is stored normally.
resource "local_file" "ca_cert" {
  filename        = "${path.module}/out/ca.pem"
  file_permission = "0644"
  content         = tls_self_signed_cert.ca.cert_pem
}

# Provisioners are one of the places that may use ephemeral values.
# OpenTofu suppresses the command output because the values are sensitive.
resource "terraform_data" "bootstrap" {
  provisioner "local-exec" {
    command = "test -n \"$TOKEN\" && test -n \"$DB_PASSWORD\" && echo bootstrap ok"
    environment = {
      TOKEN       = var.deploy_token
      DB_PASSWORD = ephemeral.random_password.db.result
    }
  }
}

# A root module output cannot be ephemeral. ephemeralasnull() strips the
# ephemeral value (to null) so the rest of the structure can be output.
output "bootstrap_info" {
  description = "Shape of the bootstrap inputs; the ephemeral token is replaced by null."
  value = ephemeralasnull({
    token      = var.deploy_token
    token_kind = "deploy"
  })
}

output "ca_cert_path" {
  description = "Path to the CA certificate."
  value       = local_file.ca_cert.filename
}
