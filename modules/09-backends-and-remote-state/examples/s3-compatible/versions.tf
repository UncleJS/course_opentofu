language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  # Needs the SeaweedFS S3 server from README.md on 127.0.0.1:8333 and the
  # tofu-state bucket. Credentials come from AWS_ACCESS_KEY_ID and
  # AWS_SECRET_ACCESS_KEY in the environment, never from this file.
  backend "s3" {
    bucket = "tofu-state"
    key    = "module-09/terraform.tfstate"
    region = "us-east-1" # any value; SeaweedFS ignores it

    endpoints = {
      s3 = "http://127.0.0.1:8333"
    }
    use_path_style              = true # http://host/bucket/key, not bucket.host
    skip_credentials_validation = true # no AWS STS
    skip_requesting_account_id  = true # no AWS IAM/STS
    skip_metadata_api_check     = true # no EC2 metadata service
    skip_region_validation      = true
    skip_s3_checksum            = true # S3-compatible stores may not support the newer checksums

    use_lockfile = true # lock with <key>.tflock in the bucket (1.10+), no DynamoDB
  }
}
