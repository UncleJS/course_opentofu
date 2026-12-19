# ============================================================
# Module 15 — external key provider + pbkdf2 chain (OpenTofu 1.10+)
#
# key-program.sh stands in for "ask my secret manager / HSM / company KMS
# CLI for a key". OpenTofu runs it, reads a key from its stdout, and the
# pbkdf2 provider stretches that key into the AES-GCM key (chain).
# Only terraform_data is used, so no provider download is needed.
# ============================================================

resource "terraform_data" "release" {
  input = {
    app     = "course-demo"
    version = "1.4.2"
  }
}

output "release" {
  description = "What was stored (encrypted) in the state."
  value       = terraform_data.release.output
}
