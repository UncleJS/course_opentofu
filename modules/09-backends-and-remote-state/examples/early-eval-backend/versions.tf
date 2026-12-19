language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  # Since OpenTofu 1.8 the backend block may use variables and locals
  # (early evaluation). One configuration, one state file per environment:
  #   tofu init -var env=dev
  #   tofu init -reconfigure -var env=prod   # switch to the prod state
  backend "local" {
    path = "state/${var.env}.tfstate"
  }
}
