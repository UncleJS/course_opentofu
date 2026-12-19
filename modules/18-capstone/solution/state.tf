# One state file per environment, chosen by an early-evaluated variable
# (OpenTofu 1.8+, Modules 07 and 09). The environment is explicit on every
# command: `tofu init -reconfigure -var-file=env/prod.tfvars`.
#
# For a team, swap this for a remote backend with locking, for example
#   backend "s3" { key = "platform/${var.environment}.tfstate" ... }
terraform {
  backend "local" {
    path = "state/${var.environment}.tfstate"
  }
}
