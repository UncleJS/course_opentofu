# ============================================================
# Module 15 — sensitive vs ephemeral, side by side (OpenTofu 1.11+)
#
# random_password.stored   sensitive  -> hidden in output, PLAINTEXT in state
# ephemeral.random_password ephemeral -> never in state or plan files
# ephemeral.local_command   stands in for "read a secret from a vault CLI"
# module.token              a child module with an ephemeral output
#
# Check after apply:  tofu state pull | grep -c course-demo   -> 0
# ============================================================

variable "deploy_token" {
  description = "Token used during this run only. Pass it with TF_VAR_deploy_token."
  type        = string
  ephemeral   = true
  default     = "course-demo-deploy-token-NOT-A-SECRET"
}

# Sensitive, but stored in state: compare with the ephemeral one below.
resource "random_password" "stored" {
  length  = 20
  special = false
}

# Opened on every plan and apply; nothing is written to state.
ephemeral "random_password" "one_run" {
  length  = 20
  special = false
}

# An ephemeral resource that runs a local program and captures stdout.
# In real life: `vault kv get -field=…`, `bao read …`, `pass show …`.
ephemeral "local_command" "vault_cli" {
  command   = "printf"
  arguments = ["%s", "course-demo-db-password-NOT-A-SECRET"]
}

module "token" {
  source = "./modules/token"
  prefix = "course-demo"
}

# A local derived from ephemeral values is itself ephemeral.
locals {
  bootstrap_env = {
    DEPLOY_TOKEN = var.deploy_token
    DB_PASSWORD  = ephemeral.local_command.vault_cli.stdout
    ONE_RUN      = ephemeral.random_password.one_run.result
    SESSION      = module.token.session
  }
}

# Provisioners (and provider blocks, and write-only attributes) may use
# ephemeral values. Managed-resource arguments may not.
resource "terraform_data" "bootstrap" {
  provisioner "local-exec" {
    command     = "for v in DEPLOY_TOKEN DB_PASSWORD ONE_RUN SESSION; do test -n \"$(printenv \"$v\")\" || exit 1; done; echo bootstrap ok"
    environment = local.bootstrap_env
  }
}

# Root outputs cannot be ephemeral. ephemeralasnull() turns every
# ephemeral leaf into null so the rest of the structure can be output.
output "bootstrap_env_names" {
  description = "Which variables the bootstrap step received (names only)."
  value       = sort(keys(ephemeralasnull(local.bootstrap_env)))
}

output "stored_password_length" {
  description = "The stored password exists in state; only its length is shown."
  value       = nonsensitive(length(random_password.stored.result))
}
