#!/bin/sh
set -eu
cd "$(dirname "$0")"
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py'
if [ "${1:-}" = "--ui" ]; then
    tmp=$(mktemp -d)
    trap 'rm -rf -- "$tmp"' EXIT HUP INT TERM
    mkdir -m700 "$tmp/runtime" "$tmp/home"
    env -u WAYLAND_DISPLAY -u DISPLAY -u DBUS_SESSION_BUS_ADDRESS \
        HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/runtime" XDG_CONFIG_HOME="$tmp/config" \
        XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" \
        QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
        timeout 15s qs --no-color --path "$PWD/ui/TestHarness.qml" > "$tmp/ui.log" 2>&1
    # Only emit synthetic test result, not private path or shell diagnostics.
    grep 'DUXCHAT_UI_PASS' "$tmp/ui.log"
    if grep -Eq 'DUXCHAT_UI_FAIL|TypeError:|ReferenceError:' "$tmp/ui.log"; then
        printf '%s\n' 'QML runtime diagnostic detected' >&2
        exit 1
    fi
    sh tests/widget-contract.sh
fi

