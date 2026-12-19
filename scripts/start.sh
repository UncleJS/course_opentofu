#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
# Run the course checks through the systemd user service and show the result.
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
case "${1:-}" in
  -h|--help) echo "Usage: scripts/start.sh
Starts $SERVICE.service (oneshot), prints the run output and exit status.
Exits non-zero if any check failed. Run scripts/install.sh first."; exit 0 ;;
esac
require_podman
require_systemd_user
[[ -f "$UNIT_DIR/$SERVICE.container" ]] || die "units not installed; run scripts/install.sh"
rc=0
systemctl --user start "$SERVICE.service" || rc=$?
# The checker keeps its full output in the plugin cache volume; the user
# journal is often not persistent, so read the log from the volume.
if ! podman run --rm -v "$VOLUME:/cache" --entrypoint cat "$IMAGE" /cache/last-run.log 2>/dev/null; then
  systemctl --user status "$SERVICE.service" -n 200 --no-pager -l || true
fi
result="$(systemctl --user show "$SERVICE.service" -p Result --value 2>/dev/null || true)"
status="$(systemctl --user show "$SERVICE.service" -p ExecMainStatus --value 2>/dev/null || true)"
log "Service result: ${result:-unknown}, exit status: ${status:-unknown}"
if [[ $rc -ne 0 ]]; then log "Course checks FAILED"; exit "$rc"; fi
log "Course checks PASSED"
