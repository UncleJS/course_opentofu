# Module 17 — -json-into (OpenTofu 1.12+)
#
#   tofu plan -json-into=plan-log.jsonl
# prints the normal human-readable plan AND writes the machine-readable
# (-json) stream to plan-log.jsonl.

resource "terraform_data" "release" {
  input = {
    name    = "course-17"
    channel = "stable"
  }
}

output "release" {
  value = terraform_data.release.output
}
