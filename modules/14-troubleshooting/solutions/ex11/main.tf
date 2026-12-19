# ── FIXED: a required resource argument is missing ──────────────────────────
# Error: Missing required argument
#
# local_file needs `filename`. The provider schema marks it as required, so
# `tofu validate` catches it without touching anything.
#
# FIX: add the argument, e.g. filename = "/tmp/tofu-broken-11/notes.txt"

resource "local_file" "notes" {
  # FIXED ↓ — the required argument
  filename        = "/tmp/tofu-broken-11/notes.txt"
  content         = "remember to set the filename\n"
  file_permission = "0644"
}
