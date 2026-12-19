#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
# Build (or rebuild) the course checker image.
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
case "${1:-}" in
  -h|--help) echo "Usage: scripts/build.sh [extra podman build args]
Builds $IMAGE from the Containerfile at the repo root."; exit 0 ;;
esac
require_podman
log "Building $IMAGE"
podman build --label "$LABEL_KEY=$LABEL_VAL" -t "$IMAGE" -f Containerfile "$@" .
log "Built $IMAGE"
