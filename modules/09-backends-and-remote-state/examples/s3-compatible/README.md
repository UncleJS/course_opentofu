# Module 09 — S3-Compatible Backend Example (SeaweedFS)

[![Module](https://img.shields.io/badge/module-09%20of%2018-blue?style=flat-square)](../../09-backends-and-remote-state.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

## Table of Contents

- [1. Start SeaweedFS (rootless podman, named volume)](#1-start-seaweedfs-rootless-podman-named-volume)
- [2. Use it](#2-use-it)
- [What each setting is for](#what-each-setting-is-for)
- [Clean up](#clean-up)

The `s3` backend works with any store that speaks the S3 API. This example uses [SeaweedFS](https://github.com/seaweedfs/seaweedfs), an actively maintained open-source object store. (MinIO's free community container images are no longer published, so the course doesn't use them.)

Locking uses `use_lockfile = true` (OpenTofu 1.10+): a `<key>.tflock` object next to the state, written with a conditional `PutObject`. No DynamoDB table.

## 1. Start SeaweedFS (rootless podman, named volume)

```bash
export AWS_ACCESS_KEY_ID='course-demo-key'
export AWS_SECRET_ACCESS_KEY='course-demo-secret-not-real'   # demo values only

podman volume create tofu-seaweedfs-data
podman run -d --name tofu-seaweedfs \
  -p 127.0.0.1:8333:8333 \
  -v tofu-seaweedfs-data:/data \
  -e AWS_ACCESS_KEY_ID -e AWS_SECRET_ACCESS_KEY \
  docker.io/chrislusf/seaweedfs:4.58 server -dir=/data -s3 -s3.port=8333

# The backend does not create buckets. Wait ~10 seconds, then:
podman exec tofu-seaweedfs sh -c \
  'echo "s3.bucket.create -name tofu-state" | weed shell -master=127.0.0.1:9333'
# created bucket tofu-state
```

SeaweedFS turns the two environment variables into an admin identity (`Added admin identity from AWS environment variables` in `podman logs tofu-seaweedfs`).

[↑ Back to TOC](#table-of-contents)

## 2. Use it

In the same shell (OpenTofu reads the same two variables):

```bash
tofu init
tofu apply
tofu workspace new dev && tofu apply   # stored under env:/dev/module-09/terraform.tfstate
tofu workspace select default
```

List the bucket:

```bash
podman exec tofu-seaweedfs sh -c \
  'echo "fs.ls /buckets/tofu-state" | weed shell -master=127.0.0.1:9333'
# env:
# module-09
```

With a wrong secret, every request fails with `403 ... SignatureDoesNotMatch`. While one apply holds the lock, a second `tofu plan -lock-timeout=1s` fails with `Error acquiring the state lock ... StatusCode: 412 ... PreconditionFailed`: the `.tflock` object already exists.

[↑ Back to TOC](#table-of-contents)

## What each setting is for

| Setting | Why |
|---|---|
| `endpoints = { s3 = "http://127.0.0.1:8333" }` | Talk to SeaweedFS instead of AWS |
| `use_path_style = true` | `host/bucket/key` URLs; no wildcard DNS needed |
| `skip_credentials_validation`, `skip_requesting_account_id`, `skip_metadata_api_check`, `skip_region_validation` | Don't call AWS STS/IAM/EC2 endpoints that don't exist here |
| `skip_s3_checksum = true` | Some S3-compatible stores reject the newer checksum headers |
| `use_lockfile = true` | S3-native locking with `<key>.tflock` |

On real AWS, drop the `endpoints` and `skip_*` lines and give the role `s3:GetObject`, `s3:PutObject` and `s3:DeleteObject` on both `<key>` and `<key>.tflock`, plus `s3:ListBucket` on the bucket.

[↑ Back to TOC](#table-of-contents)

## Clean up

```bash
tofu workspace select dev && tofu destroy && tofu workspace select default && tofu workspace delete dev
tofu destroy
podman rm -f tofu-seaweedfs
podman volume rm tofu-seaweedfs-data
podman rmi docker.io/chrislusf/seaweedfs:4.58
```

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
