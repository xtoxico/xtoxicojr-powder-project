#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${1:-0.8.0}"
OUT_DIR="$PROJECT_DIR/builds/release"
STAGE="$OUT_DIR/xtoxicojr-powder-v${VERSION}-linux-x86_64"
TARBALL="$OUT_DIR/xtoxicojr-powder-linux-x86_64.tar.gz"

mkdir -p "$OUT_DIR"
rm -rf "$STAGE" "$TARBALL"
mkdir -p "$STAGE"

cp -f "$PROJECT_DIR/builds/linux/xtoxicojr-powder.x86_64" "$STAGE/"
cp -f "$PROJECT_DIR/builds/linux/xtoxicojr-powder.pck" "$STAGE/"
cp -f "$PROJECT_DIR/native/bin/libpowder_native.linux.x86_64.so" "$STAGE/"
cp -f "$PROJECT_DIR/icon.svg" "$STAGE/"
cp -f "$PROJECT_DIR/assets/team_logo.png" "$STAGE/"
cp -f "$PROJECT_DIR/tools/install_linux.sh" "$STAGE/install.sh"
chmod +x "$STAGE/xtoxicojr-powder.x86_64" "$STAGE/install.sh"

tar -czf "$TARBALL" -C "$OUT_DIR" "$(basename "$STAGE")"
(cd "$OUT_DIR" && sha256sum "$(basename "$TARBALL")" > SHA256SUMS)
rm -rf "$STAGE"

echo "Paquete de release generado:"
ls -lh "$TARBALL" "$OUT_DIR/SHA256SUMS"
cat "$OUT_DIR/SHA256SUMS"
