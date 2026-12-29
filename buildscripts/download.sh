#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
case "${1:-}" in
    --sources-only) ;;
    "") ./include/download-sdk.sh ;;
    *) echo "Usage: $0 [--sources-only]" >&2; exit 2 ;;
esac
./include/download-deps.sh
