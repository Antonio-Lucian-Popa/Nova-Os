#!/usr/bin/env bash
# Nova OS — build entry point.
# Builds the whole ISO inside a throw-away, privileged Ubuntu 24.04 container,
# so nothing is installed on (or mounted into) your host system.
#
#   ./build.sh                 -> out/nova-<version>-amd64.iso
#   NOVA_VERSION=0.2 ./build.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
VERSION="${NOVA_VERSION:-0.1}"
mkdir -p "$ROOT/out"

command -v docker >/dev/null || { echo "docker is required"; exit 1; }

echo "==> Building Nova OS $VERSION (this takes 20-60 minutes)"
exec docker run --rm --privileged \
  --name "nova-build-$$" \
  -v "$ROOT:/nova:ro" \
  -v "$ROOT/out:/out" \
  -e NOVA_VERSION="$VERSION" \
  -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
  ubuntu:24.04 bash /nova/build/inside.sh
