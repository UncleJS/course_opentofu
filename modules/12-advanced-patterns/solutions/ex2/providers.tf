# ── Provider for_each (OpenTofu 1.9+) ─────────────────────────────────────
# One aliased provider configuration, several instances. In a cloud setup the
# key would be a region or account; random has no settings, which keeps the
# demo offline while the addressing rules stay the same.
provider "random" {
  alias = "by_peer"
  # A superset of the resource keys: a provider instance must outlive its
  # resources by one plan/apply round, so a peer being retired stays here
  # until its random_pet has been destroyed.
  for_each = setunion(var.peer_environments, var.retiring_peers)
}

resource "random_pet" "peer" {
  for_each = var.peer_environments

  # Pick the provider instance with the same key as the resource instance.
  provider = random.by_peer[each.key]

  prefix = each.key
  length = 2
}
