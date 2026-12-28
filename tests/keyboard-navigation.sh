#!/bin/sh
# Exercise real Qt key events on a fresh, private X server, never the user's display.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT HUP INT TERM
mkdir -m 700 "$tmp/home" "$tmp/runtime"
mkdir -p "$tmp/fixture/ui" "$tmp/fixture/backend"
cp ui/ChatPanel.qml tests/KeyboardHarness.qml "$tmp/fixture/ui/"
cp backend/adapter.py "$tmp/fixture/backend/"
env -i PATH="$PATH" HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/runtime" \
    XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" \
    XDG_DATA_HOME="$tmp/data" QT_QPA_PLATFORM=xcb QT_QUICK_BACKEND=software \
    timeout 18s xvfb-run -a -s '-screen 0 1024x768x24 -nolisten tcp' \
    sh -eu -c '
        root=$1; log=$2
        qs --no-color --path "$root/ui/KeyboardHarness.qml" >"$log" 2>&1 &
        pid=$!
        trap "kill $pid 2>/dev/null || true" EXIT
        marker() {
            n=0
            until grep -Fq "$1" "$log"; do
                if ! kill -0 "$pid" 2>/dev/null || [ "$n" -ge 60 ]; then
                    printf "%s\n" "DUXCHAT_KEY_FAIL missing $1" >&2
                    grep -E "DUXCHAT_KEY_|ERROR:|TypeError:|ReferenceError:" "$log" >&2 || true
                    exit 1
                fi
                n=$((n+1)); sleep .05
            done
        }
        marker DUXCHAT_KEY_READY
        wid=$(xdotool search --onlyvisible --name "^DuxChat synthetic keyboard fixture$" | head -n 1)
        test -n "$wid"
        xdotool windowfocus --sync "$wid"
        xdotool key Tab; marker DUXCHAT_KEY_LIST
        xdotool key Down; marker DUXCHAT_KEY_SECOND
        xdotool key Return; marker DUXCHAT_KEY_OPEN_SECOND
        xdotool key Up; marker DUXCHAT_KEY_FIRST
        xdotool key space; marker DUXCHAT_KEY_OPEN_FIRST
        xdotool key Tab; marker DUXCHAT_MOUSE_POINT
        coords=$(sed -n "s/.*DUXCHAT_MOUSE_POINT \([0-9][0-9]*\) \([0-9][0-9]*\)$/\1 \2/p" "$log")
        set -- $coords; test "$#" -eq 2
        xdotool mousemove --window "$wid" "$1" "$2" click 1
        marker DUXCHAT_KEY_PASS
        wait "$pid"
        trap - EXIT
        grep "DUXCHAT_KEY_PASS" "$log"
        ! grep -Eq "TypeError:|ReferenceError:" "$log"
    ' fixture "$tmp/fixture" "$tmp/keys.log"
