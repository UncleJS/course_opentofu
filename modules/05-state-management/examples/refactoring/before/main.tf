# Refactoring lab — BEFORE
# Apply this first, then copy terraform.tfstate into ../after and plan there.

resource "random_pet" "server" {
  length = 2
}

resource "local_file" "readme" {
  filename = "${path.module}/output/README.txt"
  content  = "Server name: ${random_pet.server.id}\n"
}

# This file will be "handed over" to another team: in ../after it is removed
# from state with a removed block, but kept on disk.
resource "local_file" "handover" {
  filename = "${path.module}/output/handover.txt"
  content  = "Owned by another configuration from now on.\n"
}
