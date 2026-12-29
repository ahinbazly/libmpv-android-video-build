#!/bin/bash -e
# The default profile owns the configure arguments and per-ABI audit.
exec bash -e ../../flavors/default.sh "$@"
