#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
# Build the image and run the course checks once in a throwaway container.
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
case "${1:-}" in
  -h|--help) echo "Usage: scripts/check.sh [check-course.sh args, e.g. --only fmt --module 05]
Builds $IMAGE and runs it once with the named volume $VOLUME as plugin cache.
Does not need the Quadlet units. Exit code is the checker's exit code."; exit 0 ;;
esac
require_podman
"$REPO_ROOT/scripts/build.sh"
podman volume exists "$VOLUME" || podman volume create --label "$LABEL_KEY=$LABEL_VAL" "$VOLUME" >/dev/null
exec podman run --rm --label "$LABEL_KEY=$LABEL_VAL" -v "$VOLUME:/cache" "$IMAGE" "$@"
