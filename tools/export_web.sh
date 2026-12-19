#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-$HOME/.local/bin/godot}"

mkdir -p "$PROJECT_DIR/builds/web"
touch "$PROJECT_DIR/builds/.gdignore"
"$GODOT_BIN" --headless --path "$PROJECT_DIR" --export-release "Web" "$PROJECT_DIR/builds/web/index.html"
echo "Web build exported to $PROJECT_DIR/builds/web/index.html"
