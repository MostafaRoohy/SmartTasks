#!/bin/sh
# Uninstall SmartTasks for the current user.
#
# Usage: ./uninstall.sh [--no-restart]

set -eu

PLASMOID_ID="org.kde.plasma.smarttasks"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
INSTALL_DIR="$DATA_HOME/plasma/plasmoids/$PLASMOID_ID"
RESTART_PLASMA=1

usage() {
    cat <<EOF
Usage: $0 [--no-restart]

Uninstalls SmartTasks ($PLASMOID_ID) for the current user. Panel entries are
left untouched; remove the widget from your panel in Edit Mode if it is still
shown.

Options:
  --no-restart   Remove files only; restart plasmashell yourself.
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
        echo "Restart plasmashell or log out and back in for the change to take effect."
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

if [ -d "$INSTALL_DIR" ]; then
    removed=0
    if command -v kpackagetool6 >/dev/null 2>&1; then
        if kpackagetool6 --type Plasma/Applet --remove "$PLASMOID_ID" >/dev/null 2>&1; then
            removed=1
        fi
    fi
    if [ "$removed" -eq 0 ] && [ -d "$INSTALL_DIR" ]; then
        rm -rf "$INSTALL_DIR"
    fi
    echo "SmartTasks uninstalled from $INSTALL_DIR"
else
    echo "SmartTasks is not installed in $INSTALL_DIR"
fi

if [ "$RESTART_PLASMA" -eq 1 ]; then
    restart_plasmashell
else
    echo "Restart plasmashell (systemctl --user restart plasma-plasmashell.service) for the change to take effect."
fi

echo "If the widget was on your panel, remove the placeholder in panel Edit Mode."
