#!/bin/bash

# Demark Example App Runner
# This script builds and runs the Demark example application

set -e

usage() {
    echo "Usage: ./run-example.sh [--help | --version]"
    echo "Build and run the Demark macOS example."
}

if (( $# > 0 )); then
    case "$1" in
        -h|--help) usage ;;
        --version) cat "$(dirname "$0")/VERSION" ;;
        *) usage >&2; exit 2 ;;
    esac
    exit 0
fi

echo "🚀 Building and running Demark Example App..."
echo

# Change to the Example directory
cd "$(dirname "$0")/Example"

# Build and run the example
swift run DemarkExample

echo
echo "✨ Thanks for trying Demark!"