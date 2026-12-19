# ── FIXED: backend "local" path points to a directory ───────────────────────
# The local backend expects `path` to be a FILE path where the state JSON is
# written. Here it points at /tmp, which is a directory.
#
# `tofu init` configures the backend, then fails reading the "state file":
#   Error: Error refreshing state
#   Failed to read state file: ... read /tmp: is a directory
#
# FIX: change `path` to a proper .tfstate file path (line 29), e.g.
#   path = "/tmp/tofu-broken-06/terraform.tfstate"
# then re-run `tofu init -reconfigure`.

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
  }

  backend "local" {
    # FIXED ↓ — a file path, not a directory
    path = "/tmp/tofu-broken-06/terraform.tfstate"
  }
}
