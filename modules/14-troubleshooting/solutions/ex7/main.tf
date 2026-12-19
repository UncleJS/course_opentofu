# ── FIXED: for_each keys that are unknown until apply ───────────────────────
# Error: Invalid for_each argument (at plan time)
#
# The set of keys is built from random_pet IDs, which only exist after apply.
# OpenTofu must know every instance key at plan time.
#
# FIX: key the map by static values and put apply-time values in the VALUES,
#      e.g. for_each = { for i, p in random_pet.name : "pet-${i}" => p.id }
#      (or apply in two steps with -exclude / -target as a last resort).

resource "random_pet" "name" {
  count = 2
}

resource "local_file" "per_pet" {
  # FIXED ↓ — static keys (pet-0, pet-1); apply-time IDs are only values
  for_each = { for i, p in random_pet.name : "pet-${i}" => p.id }

  filename = "/tmp/tofu-broken-07/${each.key}.txt"
  content  = "hello ${each.value}\n"
}
