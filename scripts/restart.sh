#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
# Stop, then start.
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
case "${1:-}" in
  -h|--help) echo "Usage: scripts/restart.sh
Runs scripts/stop.sh then scripts/start.sh."; exit 0 ;;
esac
"$REPO_ROOT/scripts/stop.sh"
"$REPO_ROOT/scripts/start.sh"
