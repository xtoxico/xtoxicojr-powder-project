#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$SCRIPT_DIR/bin"

g++ -std=c++20 -O3 -march=native -ffast-math -fopenmp -shared -fPIC \
    -Wall -Wextra -Wno-unused-parameter \
    "$SCRIPT_DIR/powder_native.cpp" \
    -o "$SCRIPT_DIR/bin/libpowder_native.linux.x86_64.so"

ls -lh "$SCRIPT_DIR/bin/libpowder_native.linux.x86_64.so"
