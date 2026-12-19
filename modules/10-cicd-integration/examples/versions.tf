language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # ------------------------------------------------------------------
  # Local backend: kept ONLY so this example runs offline on a laptop
  # or in the course container. A CI runner is thrown away after every
  # job, so a local state file there is lost (and has no shared lock).
  # In a real pipeline, replace this block with a remote backend, for
  # example one of these (partial configuration: the rest is passed at
  # `tofu init -backend-config=...` time or via environment variables):
  #
  #   # S3 (or any S3-compatible store). Native locking with a lock
  #   # object next to the state, OpenTofu 1.10+; no DynamoDB table.
  #   backend "s3" {
  #     key          = "cicd-demo/terraform.tfstate"
  #     use_lockfile = true
  #   }
  #
  #   # HTTP, e.g. GitLab-managed state. Address, lock address and
  #   # credentials come from TF_HTTP_ADDRESS, TF_HTTP_LOCK_ADDRESS,
  #   # TF_HTTP_UNLOCK_ADDRESS, TF_HTTP_USERNAME and TF_HTTP_PASSWORD.
  #   backend "http" {}
  # ------------------------------------------------------------------
  backend "local" {
    path = "terraform.tfstate"
  }
}
