# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
#
# Course checker image: runs fmt/validate/plan/test, shellcheck, actionlint,
# conftest and lychee over the whole course. Entrypoint: scripts/check-course.sh

FROM ghcr.io/opentofu/opentofu:1.13.12-minimal AS tofu
LABEL io.course-opentofu.project="course-opentofu"

# ── Pinned release binaries with checksums ───────────────────────────────────
FROM docker.io/library/alpine:3.25 AS tools
LABEL io.course-opentofu.project="course-opentofu"
ARG TARGETARCH
ARG CONFTEST_VERSION=0.71.1
ARG LYCHEE_VERSION=0.24.2
ARG CONFTEST_SHA256_AMD64=c3f6b2a753bd56e377a1e51a95ae3e057f926f2e9139f7d5b5dfbbaf810f7985
ARG CONFTEST_SHA256_ARM64=218c682e110ae7e826dc14a746a6f9b43eb782643dbe730b771fd305634e3f47
ARG LYCHEE_SHA256_AMD64=73657a111819a30c47c08352896796f23d64e4eb2b3ed39b6d32149241566fc5
ARG LYCHEE_SHA256_ARM64=5d0b0e3aeab240f41920c633a6eaf97599be6eedda034b36e858ede7dba5e535
RUN apk add --no-cache curl ca-certificates tar
RUN set -eu; \
    arch="${TARGETARCH:-$(uname -m)}"; \
    case "$arch" in \
      amd64|x86_64)  c_arch=x86_64; l_arch=x86_64;  c_sha="$CONFTEST_SHA256_AMD64"; l_sha="$LYCHEE_SHA256_AMD64" ;; \
      arm64|aarch64) c_arch=arm64;  l_arch=aarch64; c_sha="$CONFTEST_SHA256_ARM64"; l_sha="$LYCHEE_SHA256_ARM64" ;; \
      *) echo "unsupported arch: $arch" >&2; exit 1 ;; \
    esac; \
    mkdir -p /out /dl; cd /dl; \
    curl -fsSL -o conftest.tgz "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/conftest_${CONFTEST_VERSION}_Linux_${c_arch}.tar.gz"; \
    echo "${c_sha}  conftest.tgz" | sha256sum -c -; \
    tar -xzf conftest.tgz conftest; mv conftest /out/conftest; \
    curl -fsSL -o lychee.tgz "https://github.com/lycheeverse/lychee/releases/download/lychee-v${LYCHEE_VERSION}/lychee-${l_arch}-unknown-linux-musl.tar.gz"; \
    echo "${l_sha}  lychee.tgz" | sha256sum -c -; \
    tar -xzf lychee.tgz; \
    find . -name lychee -type f -exec mv {} /out/lychee \; ; \
    chmod +x /out/*; /out/conftest --version; /out/lychee --version

# ── Final image ──────────────────────────────────────────────────────────────
FROM docker.io/library/alpine:3.25
LABEL io.course-opentofu.project="course-opentofu"
RUN apk add --no-cache bash git jq curl ca-certificates shellcheck actionlint diffutils
COPY --from=tofu  /usr/local/bin/tofu /usr/local/bin/tofu
COPY --from=tools /out/conftest /usr/local/bin/conftest
COPY --from=tools /out/lychee   /usr/local/bin/lychee
ENV TF_IN_AUTOMATION=1 TF_INPUT=0 TF_PLUGIN_CACHE_DIR=/cache/plugins CHECKPOINT_DISABLE=1
RUN mkdir -p /cache/plugins
COPY . /course
WORKDIR /course
ENTRYPOINT ["/course/scripts/check-course.sh"]
