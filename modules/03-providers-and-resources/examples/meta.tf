# ── count ──────────────────────────────────────────────────────────────────────
# Instances are addressed by number: local_file.note[0], local_file.note[1], ...
resource "local_file" "note" {
  count = var.note_count

  filename        = "${var.output_dir}/notes/note-${count.index}.txt"
  content         = "I am note number ${count.index}\n"
  file_permission = "0644"
}

# ── lifecycle ──────────────────────────────────────────────────────────────────
resource "local_file" "release_notes" {
  filename        = "${var.output_dir}/release-notes.txt"
  content         = "Release ${var.build_version}\n"
  file_permission = "0644"

  lifecycle {
    # Write the replacement before removing the old object.
    create_before_destroy = true

    # Replace this file whenever terraform_data.build is replaced,
    # even though none of this file's own arguments refer to it.
    replace_triggered_by = [terraform_data.build]
  }
}

# ── provider meta-argument ─────────────────────────────────────────────────────
# Uses the aliased configuration declared in versions.tf.
resource "local_file" "mirror" {
  provider = local.mirror

  filename        = "${var.output_dir}/mirror/index-copy.txt"
  content         = local_file.index.content
  file_permission = "0644"
}

# Provider for_each: each instance picks the provider instance with the same key.
# The resource iterates over a *subset* of the provider keys, so an environment
# can later be dropped from var.marker_environments (destroying its marker)
# while its provider instance still exists to perform the destroy.
resource "local_file" "per_env_marker" {
  for_each = toset(var.marker_environments)
  provider = local.per_env[each.key]

  filename        = "${var.output_dir}/markers/${each.key}.marker"
  content         = "written by local.per_env[\"${each.key}\"]\n"
  file_permission = "0644"
}
