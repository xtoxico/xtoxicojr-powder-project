#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Instalador Linux (KDE Plasma & GNOME) para "xtoxicojr powder project"
# XtoxicoJr & Xtoxico Team Developer
#
# Uso:
#   ./install_linux.sh              # Instala (usa archivos locales o descarga release de GitHub)
#   ./install_linux.sh --desktop    # Además crea acceso directo en ~/Desktop o ~/Escritorio
#   ./install_linux.sh --uninstall  # Desinstala completamente la aplicación y el lanzador
# ==============================================================================

APP_ID="xtoxicojr-powder"
APP_NAME="xtoxicojr powder project"
GITHUB_REPO="xtoxico/xtoxicojr-powder-project"
ASSET_NAME="xtoxicojr-powder-linux-x86_64.tar.gz"

INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_ID"
BIN_DIR="$HOME/.local/bin"
APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICON_SVG_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps"
ICON_PNG_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps"

CREATE_DESKTOP_SHORTCUT=0
DO_UNINSTALL=0

for arg in "$@"; do
    case "$arg" in
        --desktop) CREATE_DESKTOP_SHORTCUT=1 ;;
        --uninstall) DO_UNINSTALL=1 ;;
        -h|--help)
            echo "Instalador de $APP_NAME (KDE & GNOME)"
            echo "Opciones:"
            echo "  --desktop     Crear también acceso directo en el Escritorio"
            echo "  --uninstall   Desinstalar aplicación y lanzadores"
            exit 0
            ;;
    esac
done

refresh_desktop_caches() {
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$APPS_DIR" 2>/dev/null || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -f -t "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor" 2>/dev/null || true
    fi
    if command -v kbuildsycoca6 >/dev/null 2>&1; then
        kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
    elif command -v kbuildsycoca5 >/dev/null 2>&1; then
        kbuildsycoca5 --noincremental >/dev/null 2>&1 || true
    fi
}

if [ "$DO_UNINSTALL" -eq 1 ]; then
    echo "Desinstalando $APP_NAME..."
    rm -rf "$INSTALL_DIR"
    rm -f "$BIN_DIR/$APP_ID"
    rm -f "$APPS_DIR/$APP_ID.desktop"
    rm -f "$ICON_SVG_DIR/$APP_ID.svg"
    rm -f "$ICON_PNG_DIR/$APP_ID.png"
    rm -f "$HOME/Desktop/$APP_ID.desktop" "$HOME/Escritorio/$APP_ID.desktop" 2>/dev/null || true
    refresh_desktop_caches
    echo "Listo: $APP_NAME desinstalado correctamente."
    exit 0
fi

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
SCRIPT_DIR=""
if [ -n "$SCRIPT_PATH" ] && [ -f "$SCRIPT_PATH" ]; then
    SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
fi
SRC_DIR=""
TMP_DL=""

# 1. Buscar binarios locales (junto al script o en builds/linux/)
if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/xtoxicojr-powder.x86_64" ]; then
    SRC_DIR="$SCRIPT_DIR"
elif [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/../builds/linux/xtoxicojr-powder.x86_64" ]; then
    SRC_DIR="$(cd "$SCRIPT_DIR/../builds/linux" && pwd)"
fi

# 2. Si no hay binarios locales, descargar última release desde GitHub
if [ -z "$SRC_DIR" ]; then
    echo "Descargando última versión desde GitHub ($GITHUB_REPO)..."
    TMP_DL="$(mktemp -d)"
    trap 'rm -rf "$TMP_DL"' EXIT
    DL_URL="https://github.com/$GITHUB_REPO/releases/latest/download/$ASSET_NAME"
    if command -v curl >/dev/null 2>&1; then
        curl -fL --progress-bar "$DL_URL" -o "$TMP_DL/$ASSET_NAME"
    elif command -v wget >/dev/null 2>&1; then
        wget -O "$TMP_DL/$ASSET_NAME" "$DL_URL"
    else
        echo "Error: se necesita curl o wget para descargar la release." >&2
        exit 1
    fi
    tar -xzf "$TMP_DL/$ASSET_NAME" -C "$TMP_DL"
    SRC_DIR="$(dirname "$(find "$TMP_DL" -maxdepth 3 -name 'xtoxicojr-powder.x86_64' | head -n 1)")"
fi

if [ -z "$SRC_DIR" ] || [ ! -f "$SRC_DIR/xtoxicojr-powder.x86_64" ]; then
    echo "Error: no se encontró xtoxicojr-powder.x86_64 para instalar." >&2
    exit 1
fi

echo "================================================================"
echo " Instalando $APP_NAME"
echo " XtoxicoJr & Xtoxico Team Developer"
echo "================================================================"

mkdir -p "$INSTALL_DIR" "$BIN_DIR" "$APPS_DIR" "$ICON_SVG_DIR" "$ICON_PNG_DIR"

# Copiar binarios de forma atómica
for fname in xtoxicojr-powder.x86_64 xtoxicojr-powder.pck libpowder_native.linux.x86_64.so; do
    if [ -f "$SRC_DIR/$fname" ]; then
        cp -f "$SRC_DIR/$fname" "$INSTALL_DIR/$fname.new"
        mv -f "$INSTALL_DIR/$fname.new" "$INSTALL_DIR/$fname"
    fi
done
chmod +x "$INSTALL_DIR/xtoxicojr-powder.x86_64"

# Copiar iconos (SVG para menú y PNG opcional del equipo)
ICON_SRC=""
if [ -f "$SRC_DIR/icon.svg" ]; then
    ICON_SRC="$SRC_DIR/icon.svg"
elif [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/../icon.svg" ]; then
    ICON_SRC="$SCRIPT_DIR/../icon.svg"
fi
if [ -n "$ICON_SRC" ]; then
    cp -f "$ICON_SRC" "$INSTALL_DIR/icon.svg"
    cp -f "$ICON_SRC" "$ICON_SVG_DIR/$APP_ID.svg"
fi

TEAM_LOGO_SRC=""
if [ -f "$SRC_DIR/team_logo.png" ]; then
    TEAM_LOGO_SRC="$SRC_DIR/team_logo.png"
elif [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/../assets/team_logo.png" ]; then
    TEAM_LOGO_SRC="$SCRIPT_DIR/../assets/team_logo.png"
fi
if [ -n "$TEAM_LOGO_SRC" ]; then
    cp -f "$TEAM_LOGO_SRC" "$INSTALL_DIR/team_logo.png"
fi

# Copiar script de desinstalación local (funciona también cuando se ejecuta vía curl | bash)
if [ -n "$SCRIPT_PATH" ] && [ -f "$SCRIPT_PATH" ]; then
    cp -f "$SCRIPT_PATH" "$INSTALL_DIR/install_linux.sh" 2>/dev/null || true
elif [ -f "$SRC_DIR/install.sh" ]; then
    cp -f "$SRC_DIR/install.sh" "$INSTALL_DIR/install_linux.sh" 2>/dev/null || true
fi
chmod +x "$INSTALL_DIR/install_linux.sh" 2>/dev/null || true

# Enlace simbólico en ~/.local/bin
ln -sf "$INSTALL_DIR/xtoxicojr-powder.x86_64" "$BIN_DIR/$APP_ID"

# Lanzador estándar FreeDesktop (.desktop compatible con KDE Plasma y GNOME)
DESKTOP_FILE="$APPS_DIR/$APP_ID.desktop"
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=xtoxicojr powder project
GenericName=Sandbox 3D de Físicas y Química
Comment=Sandbox 3D de partículas, química y electrónica — XtoxicoJr & Xtoxico Team Developer
Exec=$INSTALL_DIR/xtoxicojr-powder.x86_64
Path=$INSTALL_DIR
Icon=$APP_ID
Terminal=false
Categories=Game;Simulation;Education;Science;
Keywords=powder;sandbox;physics;chemistry;voxel;godot;xtoxicojr;
StartupNotify=true
StartupWMClass=xtoxicojr powder project
EOF
chmod 644 "$DESKTOP_FILE"

if [ "$CREATE_DESKTOP_SHORTCUT" -eq 1 ]; then
    for ddir in "$HOME/Desktop" "$HOME/Escritorio"; do
        if [ -d "$ddir" ]; then
            cp -f "$DESKTOP_FILE" "$ddir/$APP_ID.desktop"
            chmod +x "$ddir/$APP_ID.desktop"
            # Marcar como confiable en GNOME si gio está disponible
            if command -v gio >/dev/null 2>&1; then
                gio set "$ddir/$APP_ID.desktop" metadata::trusted true 2>/dev/null || true
            fi
            echo "[OK] Acceso directo creado en: $ddir/$APP_ID.desktop"
        fi
    done
fi

refresh_desktop_caches

echo ""
echo "[OK] Instalado en: $INSTALL_DIR"
echo "[OK] Lanzador creado (KDE/GNOME): $DESKTOP_FILE"
echo "[OK] Comando de terminal: $BIN_DIR/$APP_ID"
echo ""
echo "Ya puedes abrir '$APP_NAME' desde el menú de aplicaciones de KDE o GNOME,"
echo "o ejecutando: xtoxicojr-powder"
echo "(Para desinstalar: $INSTALL_DIR/install_linux.sh --uninstall)"
