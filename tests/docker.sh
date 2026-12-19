#!/bin/bash
# Runs the end-to-end test in a throwaway Linux container. Usage: bash tests/docker.sh [ubuntu:24.04|fedora:40]
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
docker run --rm -e CI=1 -v "$REPO":/src:ro "${1:-ubuntu:24.04}" bash -c 'cp -R /src /tmp/kit && bash /tmp/kit/tests/e2e.sh'
