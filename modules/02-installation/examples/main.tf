# A random two-word name, so every learner gets a different greeting.
resource "random_pet" "name" {
  length = 2
}

# Write the greeting to a local file. local_file creates missing parent directories.
resource "local_file" "hello" {
  filename        = "${var.output_dir}/hello.txt"
  content         = "Hello, OpenTofu! Greetings from ${random_pet.name.id}.\n"
  file_permission = "0644"
}
