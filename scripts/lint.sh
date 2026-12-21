#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."

failed=0
./scripts/swiftformat.sh --check || failed=1
./scripts/swiftlint.sh || failed=1
exit "$failed"
