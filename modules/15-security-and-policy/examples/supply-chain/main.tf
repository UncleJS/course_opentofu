# ============================================================
# Module 15 — supply chain: lock file, mirrors, air-gapped init
# airgap-demo.sh mirrors these two providers into a directory and then
# initialises a fresh copy with a CLI config that forbids direct downloads.
# ============================================================

resource "random_pet" "server" {
  length = 2
}

resource "local_file" "inventory" {
  filename        = "${path.module}/out/inventory.txt"
  file_permission = "0644"
  content         = "server = ${random_pet.server.id}\n"
}

output "server" {
  description = "The generated server name."
  value       = random_pet.server.id
}
