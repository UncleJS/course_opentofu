# Module 17 — -exclude (1.9+) and -exclude-file / -target-file (1.10+)
#
# A three-tier chain: network <- database <- app.
#   tofu plan -exclude=terraform_data.database   skips database AND app
#   tofu plan -exclude-file=excludes.txt          the same, from a file
#   tofu plan -target-file=targets.txt            only network

resource "terraform_data" "network" {
  input = "10.0.0.0/16"
}

resource "terraform_data" "database" {
  input = "db in ${terraform_data.network.output}"
}

resource "terraform_data" "app" {
  input = "app using ${terraform_data.database.output}"
}
