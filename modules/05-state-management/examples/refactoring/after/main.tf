# Refactoring lab — AFTER
# 1. Rename:  random_pet.server        -> random_pet.web       (moved)
#             local_file.readme        -> local_file.docs["readme"] (moved into for_each)
# 2. Forget:  local_file.handover      (removed, destroy = false -> file stays on disk)
# 3. Adopt:   random_id.build          (import block with a known ID)

resource "random_pet" "web" {
  length = 2
}

moved {
  from = random_pet.server
  to   = random_pet.web
}

resource "local_file" "docs" {
  for_each = toset(["readme"])

  filename = "${path.module}/output/README.txt"
  content  = "Server name: ${random_pet.web.id}\n"
}

moved {
  from = local_file.readme
  to   = local_file.docs["readme"]
}

removed {
  from = local_file.handover

  lifecycle {
    destroy = false
  }
}

# random_id supports import: the ID is the base64url form of the bytes.
import {
  to = random_id.build
  id = "p-9hUg"
}

resource "random_id" "build" {
  byte_length = 4
}

output "build_id_hex" {
  value = random_id.build.hex
}
