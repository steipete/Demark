#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."

case "${1:-}" in
    --check|--lint) exec swiftformat --config .swiftformat --lint . ;;
    *) exec swiftformat --config .swiftformat . ;;
esac
