# After the cutover the repository is OpenTofu-only, so the course convention
# applies: the OpenTofu constraint lives in a language block (1.12+), and the
# hashicorp/null provider is gone because terraform_data is built in.
language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}
