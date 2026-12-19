# Module 09 — Exercise 2 Solution: Producer and Consumer on the HTTP Backend

[![Module](https://img.shields.io/badge/module-09%20of%2018-blue?style=flat-square)](../../09-backends-and-remote-state.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

- `producer/` is `examples/producer` with its backend changed to `http` (see `producer/versions.tf`).
- `consumer/` reads the producer's outputs with `terraform_remote_state` and `backend = "http"`.

Both directories contain `.course-check-noplan`: they need the demo server running, so the course's automated check only validates them.

## Steps and real output (OpenTofu 1.13.12)

Start the server as in [examples/http-backend/README.md](../../examples/http-backend/README.md), then:

```bash
mkdir -p ~/m09-ex2 && cp -r ../../examples/producer ../../examples/consumer ~/m09-ex2/
cd ~/m09-ex2/producer
tofu init && tofu apply           # app_name = "climbing-mammal" (yours differs)

cp <course>/modules/09-backends-and-remote-state/solutions/ex2/producer/versions.tf .
export TF_HTTP_PASSWORD='course-demo-password-not-secret'
tofu init -migrate-state          # answer "yes"
tofu plan                         # No changes. Your infrastructure matches the configuration.

curl -s -u "tofu:$TF_HTTP_PASSWORD" http://127.0.0.1:8080/state/producer | jq '{serial, app: .outputs.app_name.value}'
# { "serial": 1, "app": "climbing-mammal" }
```

The server log shows the migration writing the state under the lock:

```
"GET /state/producer HTTP/1.1" 404 -
"LOCK /state/producer HTTP/1.1" 200 -
...
"POST /state/producer?ID=... HTTP/1.1" 200 -
"UNLOCK /state/producer HTTP/1.1" 200 -
```

Consumer:

```bash
cd ../consumer
cp <course>/modules/09-backends-and-remote-state/solutions/ex2/consumer/main.tf .
tofu init && tofu apply
# upstream = {
#   "name" = "climbing-mammal"
#   "port" = 8080
# }
```

`terraform_remote_state` with `backend = "http"` reads `TF_HTTP_PASSWORD` like the backend does, so the password is not in the configuration.

Step 6, without the password:

```bash
unset TF_HTTP_PASSWORD
tofu plan
# Error: HTTP remote state endpoint requires auth
# Error: data.terraform_remote_state.producer: Unable to read remote state
```

## Clean up

```bash
export TF_HTTP_PASSWORD='course-demo-password-not-secret'
(cd ~/m09-ex2/consumer && tofu destroy) && (cd ~/m09-ex2/producer && tofu destroy)
rm -rf ~/m09-ex2
```

Then remove the server, its volume, secret and image as shown in the example README.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
