# ── BUG: circular dependency via depends_on ───────────────────────────────
# terraform_data.a depends_on b, and terraform_data.b depends_on a → cycle
# Error: Cycle: terraform_data.b, terraform_data.a  (order may vary)
#
# FIX: remove the depends_on from terraform_data.a (line 21) — it is unnecessary

resource "local_file" "shared" {
  filename        = "/tmp/tofu-broken-02/shared.txt"
  content         = "shared resource\n"
  file_permission = "0644"
}

resource "terraform_data" "a" {
  triggers_replace = [local_file.shared.id]

  provisioner "local-exec" {
    command = "echo 'resource A'"
  }

  # BUG IS HERE ↓ — this explicit depends_on creates the second edge of the cycle
  depends_on = [terraform_data.b]
}

resource "terraform_data" "b" {
  triggers_replace = [local_file.shared.id]

  provisioner "local-exec" {
    command = "echo 'resource B'"
  }

  depends_on = [terraform_data.a]
}
