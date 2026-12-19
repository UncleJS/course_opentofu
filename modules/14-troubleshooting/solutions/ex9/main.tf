# ── FIXED: resource points at a provider alias that is not configured ───────
# Error: Provider configuration not present
#
# The message talks about "objects ... still exist in the state", because the
# same error appears when you delete a provider block that state still needs.
# Here the alias was simply never declared.
#
# FIX: declare the alias, e.g.
#      provider "local" {
#        alias = "backup"
#      }
#      or remove the `provider =` line to use the default configuration.

provider "local" {}

# FIXED ↓ — the alias the resource below asks for
provider "local" {
  alias = "backup"
}

resource "local_file" "primary" {
  filename = "/tmp/tofu-broken-09/primary.txt"
  content  = "primary\n"
}

resource "local_file" "backup" {
  provider = local.backup

  filename = "/tmp/tofu-broken-09/backup.txt"
  content  = "backup\n"
}
