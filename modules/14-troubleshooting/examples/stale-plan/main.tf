# ============================================================
# Module 14 — "Saved plan is stale" demo
#
# The configuration itself is valid. demo.sh saves a plan,
# lets a second apply change the state, then tries to apply
# the old plan file. Run it with: ./demo.sh
# ============================================================

variable "pet_count" {
  description = "How many random pet names to generate."
  type        = number
  default     = 1
}

resource "random_pet" "name" {
  count = var.pet_count
}

output "pet_names" {
  description = "Generated pet names."
  value       = random_pet.name[*].id
}
