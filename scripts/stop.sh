#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
# Stop the course check service (if running).
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
case "${1:-}" in
  -h|--help) echo "Usage: scripts/stop.sh
Stops $SERVICE.service and clears its failed state."; exit 0 ;;
esac
require_systemd_user
systemctl --user stop "$SERVICE.service" 2>/dev/null || true
systemctl --user reset-failed "$SERVICE.service" 2>/dev/null || true
log "Stopped $SERVICE.service"
