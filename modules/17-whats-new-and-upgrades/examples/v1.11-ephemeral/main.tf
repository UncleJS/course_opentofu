# Module 17 — ephemeral input variables (OpenTofu 1.11+)
#
# An ephemeral value exists only while OpenTofu runs: it is never written to
# the state or to a saved plan. Here it reaches a local-exec provisioner
# through an environment variable. Module 04 and Module 12 go deeper
# (ephemeral outputs and resources, write-only attributes).

variable "api_token" {
  description = "Demo token. In real use pass it with TF_VAR_api_token."
  type        = string
  ephemeral   = true
  default     = "demo-token-not-real"
}

resource "terraform_data" "deploy" {
  input = "deploy-1"

  provisioner "local-exec" {
    command = "echo \"token has $${#API_TOKEN} characters\""
    environment = {
      API_TOKEN = var.api_token
    }
  }
}
