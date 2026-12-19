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
    # archive_file has a repeatable nested `source` block, so it is the
    # offline-friendly target for the `dynamic` block demo.
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
    }
    # Only needed by null_resource.post_deploy, which Exercise 2 migrates to
    # terraform_data. Remove this entry once no state refers to null_resource.
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}
