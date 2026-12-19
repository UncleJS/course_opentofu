# ── FIXED: the dependency lock file disagrees with the version constraint ───
# Error: Failed to resolve provider packages
#        ... locked provider ... 3.6.0 does not match configured version
#        constraint ~> 3.7 ...
#
# .terraform.lock.hcl (committed next to this file) pins hashicorp/random
# 3.6.0, but someone raised the constraint below to "~> 3.7" without
# re-running `tofu init -upgrade`.
#
# FIX: run `tofu init -upgrade` and commit the updated .terraform.lock.hcl
#      (or put the constraint back to one that 3.6.0 satisfies).

language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  required_providers {
    random = {
      source = "hashicorp/random"
      # FIXED: `tofu init -upgrade` refreshed .terraform.lock.hcl to match
      version = "~> 3.7"
    }
  }
}
