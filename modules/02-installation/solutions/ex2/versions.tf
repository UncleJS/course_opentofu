# OpenTofu 1.12+ reads the OpenTofu version constraint from a `language` block.
# A `required_version` in a `terraform` block inside a .tf file is ignored.
language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}
