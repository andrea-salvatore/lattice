#!/bin/sh
# Per-user installer for the LATTICE unified launcher and terminal desktop entry.
# No sudo, no system package installation, no Python. Preserves backups of
# replaced per-user files and never commits machine-specific paths.

set -eu

SELF="$0"
while [ -L "$SELF" ]; do
    target=$(readlink "$SELF")
    case "$target" in
        /*) SELF="$target" ;;
        *) SELF="$(dirname -- "$SELF")/$target" ;;
    esac
done
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$SELF")" && pwd -P)
if [ -f "$SCRIPT_DIR/../MODULE.bazel" ] && [ -f "$SCRIPT_DIR/../app/src/lib.rt" ]; then
    ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd -P)
else
    ROOT=$(CDPATH= cd -- "${LATTICE_ROOT:-$(pwd)}" && pwd -P)
fi

[ -f "$ROOT/bin/lattice" ] || {
    printf 'error: bin/lattice not found under %s\n' "$ROOT" >&2
    exit 1
}
chmod +x "$ROOT/bin/lattice" 2>/dev/null || true

HOME_DIR="${HOME:?HOME is required}"
BIN_DIR="${LATTICE_BIN_DIR:-$HOME_DIR/.local/bin}"
XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME_DIR/.local/share}"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME_DIR/.config}"
APPLICATION_DIR="$XDG_DATA_HOME/applications"
CONFIG_DIR="$XDG_CONFIG_HOME/lattice"
CONFIG_FILE="${LATTICE_CONFIG_FILE:-$CONFIG_DIR/config.json}"
TARGET="$BIN_DIR/lattice"
STAMP=$(date -u +%Y%m%dT%H%M%SZ)

mkdir -p "$BIN_DIR" "$APPLICATION_DIR"

if [ -L "$TARGET" ] || [ -f "$TARGET" ]; then
    existing=$(readlink "$TARGET" 2>/dev/null || true)
    if [ "$existing" != "$ROOT/bin/lattice" ]; then
        if [ -e "$TARGET" ] && [ ! -L "$TARGET" ]; then
            cp -p "$TARGET" "$TARGET.bak.$STAMP" 2>/dev/null || true
            printf 'Backed up existing launcher file to %s\n' "$TARGET.bak.$STAMP"
        else
            rm -f "$TARGET"
        fi
    fi
fi
ln -sfn "$ROOT/bin/lattice" "$TARGET"
printf 'Installed launcher: %s -> %s\n' "$TARGET" "$ROOT/bin/lattice"

# Migrate legacy Python/GUI configuration (if present) to a clean Rattle-only
# settings file after preserving a private backup.
if [ -f "$CONFIG_FILE" ]; then
    if ! grep -q '"lattice.config.v1"' "$CONFIG_FILE" 2>/dev/null; then
        backup="$CONFIG_FILE.legacy.bak.$STAMP"
        cp -p "$CONFIG_FILE" "$backup" 2>/dev/null || true
        chmod 600 "$backup" 2>/dev/null || true
        mkdir -p "$(dirname -- "$CONFIG_FILE")"
        printf '{\n  "schema_version": "lattice.config.v1"\n}\n' >"$CONFIG_FILE"
        chmod 600 "$CONFIG_FILE" 2>/dev/null || true
        printf 'Migrated legacy configuration: backup at %s; wrote clean Rattle-only config %s\n' "$backup" "$CONFIG_FILE"
    fi
else
    mkdir -p "$(dirname -- "$CONFIG_FILE")"
    printf '{\n  "schema_version": "lattice.config.v1"\n}\n' >"$CONFIG_FILE"
    chmod 600 "$CONFIG_FILE" 2>/dev/null || true
fi

# Install a terminal desktop entry (no GUI, no browser backend).
TEMPLATE="$ROOT/packaging/lattice.desktop.in"
DESKTOP_FILE="$APPLICATION_DIR/lattice.desktop"
if [ -f "$TEMPLATE" ]; then
    tmp_desktop="$DESKTOP_FILE.tmp.$$"
    exec_path="$TARGET"
    sed \
        -e "s|@EXEC@|$exec_path|g" \
        -e "s|@PROJECT_ROOT@|$ROOT|g" \
        -e "s|@ICON@|utilities-terminal|g" \
        "$TEMPLATE" >"$tmp_desktop"
    mv -f "$tmp_desktop" "$DESKTOP_FILE"
    chmod 644 "$DESKTOP_FILE" 2>/dev/null || true
    if command -v desktop-file-validate >/dev/null 2>&1; then
        if desktop-file-validate "$DESKTOP_FILE" >/dev/null 2>&1; then
            printf 'Desktop entry installed and validated: %s\n' "$DESKTOP_FILE"
        else
            printf 'warning: desktop-file-validate reported issues for %s\n' "$DESKTOP_FILE" >&2
        fi
    else
        printf 'Desktop entry installed: %s\n' "$DESKTOP_FILE"
    fi
fi

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) printf 'Note: %s is not in PATH; add it to use the bare "lattice" command.\n' "$BIN_DIR" ;;
esac
printf 'Per-user installation complete (no sudo, no Python). Run: lattice --help\n'
