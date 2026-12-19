#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
# Remove everything the repo created for running the course checks.
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
PURGE=0; RMQ=0
usage() { echo "Usage: scripts/uninstall.sh [--purge] [--remove-quadlets]
  (default)          stop service, remove containers, images, build cache, base images
  --purge            also remove the plugin cache volume $VOLUME
  --remove-quadlets  also remove the Quadlet units from $UNIT_DIR"; }
for a in "$@"; do
  case "$a" in
    -h|--help) usage; exit 0 ;;
    --purge) PURGE=1 ;;
    --remove-quadlets) RMQ=1 ;;
    *) usage >&2; exit 2 ;;
  esac
done
require_podman
have_systemd=1; systemctl --user show-environment >/dev/null 2>&1 || have_systemd=0

if [[ $have_systemd -eq 1 ]]; then
  for u in "$SERVICE.service" "$SERVICE-build.service" "$VOLUME-volume.service"; do
    systemctl --user stop "$u" 2>/dev/null || true
    systemctl --user reset-failed "$u" 2>/dev/null || true
  done
fi

log "Removing containers"
podman ps -a -q --filter "label=$LABEL_KEY=$LABEL_VAL" | xargs -r podman rm -f >/dev/null 2>&1 || true
podman rm -f "$CONTAINER" >/dev/null 2>&1 || true

log "Removing images"
podman image rm -f "$IMAGE" >/dev/null 2>&1 || true
podman images -q --filter "label=$LABEL_KEY=$LABEL_VAL" | xargs -r podman image rm -f >/dev/null 2>&1 || true
podman image prune -f --filter "label=$LABEL_KEY=$LABEL_VAL" >/dev/null 2>&1 || true
# Build stages carry the same label, so the filtered prune above also clears
# this repo's dangling build layers without touching other projects' images.

remove_base() {  # $1 = image reference
  local img="$1" users
  users="$(podman ps -a -q --filter "ancestor=$img" | wc -l)"
  if [[ "$users" -gt 0 ]]; then
    log "SKIPPED base image $img: $users other container(s) still use it"
  else
    if podman image rm "$img" >/dev/null 2>&1; then log "Removed base image $img"
    else log "Base image $img not present or in use; kept"; fi
  fi
}
while read -r ref; do
  [[ -n "$ref" ]] && remove_base "$ref"
done < <(podman images --format '{{.Repository}}:{{.Tag}}' | grep -E "^$BASE_TOFU_REPO:.*minimal$" || true)
remove_base "$BASE_ALPINE"

if [[ $PURGE -eq 1 ]]; then
  log "Removing volume $VOLUME"
  podman volume rm -f "$VOLUME" >/dev/null 2>&1 || true
else
  log "Kept volume $VOLUME (use --purge to remove)"
fi
if [[ $RMQ -eq 1 ]]; then
  for f in "${QUADLET_FILES[@]}"; do rm -f "$UNIT_DIR/$f"; done
  if [[ $have_systemd -eq 1 ]]; then
    systemctl --user daemon-reload
    systemctl --user reset-failed "$SERVICE.service" 2>/dev/null || true
  fi
  log "Removed Quadlet units from $UNIT_DIR"
else
  log "Kept Quadlet units in $UNIT_DIR (use --remove-quadlets to remove)"
fi

# ── leftover check ──
left=0
report() { if [[ -n "$2" ]]; then echo "LEFTOVER $1:"; echo "$2"; left=1; fi; }
report containers "$(podman ps -a --format '{{.Names}}' --filter "label=$LABEL_KEY=$LABEL_VAL")"
report pods "$(podman pod ls --format '{{.Name}}' | grep -E '^course-opentofu-(check|plugincache)' || true)"
report images "$(podman images --format '{{.Repository}}:{{.Tag}}' | grep -E 'course-opentofu-check' || true)"
report networks "$(podman network ls --format '{{.Name}}' | grep -E '^course-opentofu-(check|plugincache)' || true)"
report secrets "$(podman secret ls --format '{{.Name}}' | grep -E '^course-opentofu-(check|plugincache)' || true)"
if [[ $PURGE -eq 1 ]]; then
  report volumes "$(podman volume ls --format '{{.Name}}' | grep -E '^course-opentofu-plugincache' || true)"
fi
if [[ $RMQ -eq 1 ]]; then
  report quadlets "$(find "$UNIT_DIR" -maxdepth 1 -name '*course-opentofu*' 2>/dev/null)"
  report units "$(systemctl --user list-units --all --no-legend 'course-opentofu-check*' 'course-opentofu-plugincache*' 2>/dev/null || true)"
fi
if [[ $left -ne 0 ]]; then die "leftovers remain (see above)"; fi
log "Clean: no leftovers found"
