#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."

case "${1:-}" in
    --fix|--autocorrect) exec swiftlint --fix --config .swiftlint.yml ;;
    *) exec swiftlint lint --config .swiftlint.yml ;;
esac
