#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
# Check prerequisites, build the image, install the Quadlet units.
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
case "${1:-}" in
  -h|--help) echo "Usage: scripts/install.sh
Builds the image and copies quadlet/* to $UNIT_DIR, then runs daemon-reload."; exit 0 ;;
esac
require_podman
require_systemd_user
"$REPO_ROOT/scripts/build.sh"
mkdir -p "$UNIT_DIR"
# Escape characters that are special in a sed replacement.
root_esc="$(printf '%s' "$REPO_ROOT" | sed -e 's/[\\|&]/\\&/g')"
for f in "${QUADLET_FILES[@]}"; do
  sed "s|@REPO_ROOT@|$root_esc|g" "quadlet/$f" > "$UNIT_DIR/$f"
  log "Installed $UNIT_DIR/$f"
done
systemctl --user daemon-reload
log "Installed. Run scripts/start.sh to run the course checks."
