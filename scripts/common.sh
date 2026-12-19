#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 UncleJS
# shellcheck disable=SC2034
# Shared names for the course-opentofu tooling. Sourced by the other scripts.

IMAGE="localhost/course-opentofu-check:latest"
SERVICE="course-opentofu-check"
CONTAINER="course-opentofu-check"
VOLUME="course-opentofu-plugincache"
LABEL_KEY="io.course-opentofu.project"
LABEL_VAL="course-opentofu"
BASE_TOFU_REPO="ghcr.io/opentofu/opentofu"
BASE_ALPINE="docker.io/library/alpine:3.25"
UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/containers/systemd"
QUADLET_FILES=(course-opentofu-check.build course-opentofu-check.container course-opentofu-plugincache.volume)

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT" || exit 1

ts() { date '+%Y-%m-%d %H:%M:%S'; }
log() { echo "[$(ts)] $*"; }
die() { echo "[$(ts)] ERROR: $*" >&2; exit 1; }

require_podman() {
  command -v podman >/dev/null || die "podman not found"
  [[ "$(podman info --format '{{.Host.Security.Rootless}}' 2>/dev/null)" == "true" ]] \
    || die "podman is not running rootless"
}
require_systemd_user() {
  command -v systemctl >/dev/null || die "systemctl not found"
  systemctl --user show-environment >/dev/null 2>&1 || die "no systemd user session available"
}
