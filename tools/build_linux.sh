#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-$HOME/.local/bin/godot}"

echo "[1/3] Compilando acelerador nativo C++20 + OpenMP (Ryzen 9 5950X)..."
"$PROJECT_DIR/native/build.sh"

echo "[2/3] Refrescando caché de clases y exportando binario Linux x86_64..."
mkdir -p "$PROJECT_DIR/builds/linux"
touch "$PROJECT_DIR/builds/.gdignore"
"$GODOT_BIN" --headless --path "$PROJECT_DIR" --import
"$GODOT_BIN" --headless --path "$PROJECT_DIR" --export-release "Linux" "$PROJECT_DIR/builds/linux/xtoxicojr-powder.x86_64"
chmod +x "$PROJECT_DIR/builds/linux/xtoxicojr-powder.x86_64"

echo "[3/3] ¡Listo! Binario nativo generado en:"
ls -lh "$PROJECT_DIR/builds/linux/"
