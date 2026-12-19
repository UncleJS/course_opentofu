# Same resource type, new name: a pure state address change.
moved {
  from = local_file.legacy_report
  to   = local_file.app_report
}

# Different resource type (OpenTofu 1.10+): the terraform_data provider
# accepts null_resource state and converts it, so nothing is replaced and
# the provisioner does not run again.
moved {
  from = null_resource.post_deploy
  to   = terraform_data.post_deploy
}
