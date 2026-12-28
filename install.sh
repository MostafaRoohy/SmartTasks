#!/bin/sh
# Install or upgrade SmartTasks for the current user.
#
# Usage: ./install.sh [--no-restart]

set -eu

PLASMOID_ID="org.kde.plasma.smarttasks"
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PACKAGE_DIR="$SCRIPT_DIR/package"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
INSTALL_DIR="$DATA_HOME/plasma/plasmoids/$PLASMOID_ID"
RESTART_PLASMA=1

usage() {
    cat <<EOF
Usage: $0 [--no-restart]

Installs or upgrades SmartTasks ($PLASMOID_ID) for the current user and
restarts plasmashell so the change takes effect.

Options:
  --no-restart   Install files only; restart plasmashell yourself.
  -h, --help     Show this help.
EOF
}

restart_plasmashell() {
    if command -v systemctl >/dev/null 2>&1 \
        && systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
        systemctl --user restart plasma-plasmashell.service
        echo "plasmashell restarted."
    elif command -v kquitapp6 >/dev/null 2>&1 && command -v kstart >/dev/null 2>&1; then
        kquitapp6 plasmashell >/dev/null 2>&1 || true
        kstart plasmashell >/dev/null 2>&1 &
        echo "plasmashell restarted."
    else
        echo "Restart plasmashell or log out and back in to load SmartTasks."
    fi
}

for arg in "$@"; do
    case "$arg" in
        --no-restart)
            RESTART_PLASMA=0
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "error: unknown option: $arg" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [ ! -f "$PACKAGE_DIR/metadata.json" ]; then
    echo "error: package not found at $PACKAGE_DIR" >&2
    exit 1
fi

BRIDGE_LIB="$PACKAGE_DIR/contents/ui/bridge/libsmarttasksbridge.so"
if [ ! -f "$BRIDGE_LIB" ]; then
    echo "Bridge library is missing; building it from source..."
    "$SCRIPT_DIR/bridge/build.sh"
fi

mkdir -p "$(dirname "$INSTALL_DIR")"

if command -v kpackagetool6 >/dev/null 2>&1; then
    if [ -d "$INSTALL_DIR" ]; then
        kpackagetool6 --type Plasma/Applet --upgrade "$PACKAGE_DIR" >/dev/null 2>&1 \
            || kpackagetool6 --type Plasma/Applet --install "$PACKAGE_DIR" >/dev/null 2>&1 \
            || true
    else
        kpackagetool6 --type Plasma/Applet --install "$PACKAGE_DIR" >/dev/null 2>&1 || true
    fi
fi

# Verify the package landed intact; fall back to a plain copy if kpackagetool6
# was unavailable or did not install it.
if [ ! -f "$INSTALL_DIR/metadata.json" ] \
    || [ ! -f "$INSTALL_DIR/contents/ui/bridge/libsmarttasksbridge.so" ]; then
    rm -rf "$INSTALL_DIR"
    cp -R "$PACKAGE_DIR" "$INSTALL_DIR"
fi

echo "SmartTasks installed to $INSTALL_DIR"

if [ "$RESTART_PLASMA" -eq 1 ]; then
    restart_plasmashell
else
    echo "Restart plasmashell (systemctl --user restart plasma-plasmashell.service) or log out and back in to load SmartTasks."
fi

echo "Add it from the panel: right-click the panel -> Enter Edit Mode -> Add Widgets -> Smart Tasks."
