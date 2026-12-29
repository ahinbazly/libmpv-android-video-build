#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
for patch in patches/*/*.patch; do
    pkg=$(basename "$(dirname "$patch")")
    echo "Checking $patch"
    git -C "deps/$pkg" apply --check "$PWD/$patch"
    if [[ ${1:-} != --check ]]; then
        git -C "deps/$pkg" apply "$PWD/$patch"
    fi
done
