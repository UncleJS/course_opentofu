# Module 09 — HTTP Backend Example

[![Module](https://img.shields.io/badge/module-09%20of%2018-blue?style=flat-square)](../../09-backends-and-remote-state.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

## Table of Contents

- [1. Start the server (rootless podman, named volume)](#1-start-the-server-rootless-podman-named-volume)
- [2. Use it](#2-use-it)
- [3. See locking](#3-see-locking)
- [4. Workspaces are not supported](#4-workspaces-are-not-supported)
- [Clean up](#clean-up)

The `http` backend stores state with plain HTTP requests. `server/` contains a ~150-line Python state server that speaks the protocol and logs every request, so you can watch what OpenTofu sends. It is a teaching tool: no TLS, one password, no state history.

| Request | Sent by OpenTofu when | Server answer |
|---|---|---|
| `GET /state/module-09` | Reading state | `200` + state, or `404` if none yet |
| `POST /state/module-09?ID=<lock id>` | Writing state (`update_method`, default `POST`) | `200` |
| `LOCK /state/module-09` | Taking the lock (`lock_method`, default `LOCK`), body = lock info JSON | `200`, or `423 Locked` + the current holder's lock info |
| `UNLOCK /state/module-09` | Releasing the lock (`unlock_method`, default `UNLOCK`) | `200` |
| `DELETE /state/module-09` | Deleting state (only for workspaces, which this backend doesn't support) | `200` |

## 1. Start the server (rootless podman, named volume)

```bash
cd server
podman build -t localhost/tofu-http-backend:demo .

# Use a password of your own. A podman secret keeps it out of `podman inspect`.
printf '%s' 'course-demo-password-not-secret' | podman secret create tofu-http-backend-password -
podman volume create tofu-http-backend-state

podman run -d --name tofu-http-backend \
  -p 127.0.0.1:8080:8080 \
  -v tofu-http-backend-state:/data \
  --secret tofu-http-backend-password,type=env,target=BACKEND_PASSWORD \
  localhost/tofu-http-backend:demo

podman logs -f tofu-http-backend     # in a second terminal: watch the requests
```

If port 8080 is taken, publish another host port (`-p 127.0.0.1:18080:8080`) and change the three addresses in `versions.tf`.

[↑ Back to TOC](#table-of-contents)

## 2. Use it

```bash
cd ..                                            # back to http-backend/
export TF_HTTP_PASSWORD='course-demo-password-not-secret'
tofu init
tofu apply
tofu state pull | jq '.serial'
```

Without `TF_HTTP_PASSWORD` the server answers `401` and `tofu init` fails with `HTTP remote state endpoint requires auth`.

[↑ Back to TOC](#table-of-contents)

## 3. See locking

Take the lock by hand, as if a colleague's apply were running:

```bash
curl -u "tofu:$TF_HTTP_PASSWORD" -X LOCK \
  --data '{"ID":"manual-1234","Operation":"OperationTypeApply","Who":"alice@laptop"}' \
  http://127.0.0.1:8080/state/module-09

tofu plan -lock-timeout=5s
# Error: Error acquiring the state lock
# Error message: HTTP remote state already locked: ID=manual-1234
# Lock Info:
#   ID:        manual-1234
#   Operation: OperationTypeApply
#   Who:       alice@laptop

tofu force-unlock -force manual-1234
# OpenTofu state has been successfully unlocked!
```

`-lock-timeout=5s` keeps retrying for five seconds before giving up. Only use `force-unlock` when you are sure the holder is gone.

[↑ Back to TOC](#table-of-contents)

## 4. Workspaces are not supported

```bash
tofu workspace new dev
# Error: Error getting existing workspaces
# Failed listing workspaces: workspaces not supported
```

[↑ Back to TOC](#table-of-contents)

## Clean up

```bash
tofu destroy
podman rm -f tofu-http-backend
podman volume rm tofu-http-backend-state
podman secret rm tofu-http-backend-password
podman rmi localhost/tofu-http-backend:demo docker.io/library/python:3.13-alpine
```

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
