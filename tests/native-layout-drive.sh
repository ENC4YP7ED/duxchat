#!/bin/sh
set -eu
qs --no-color --path /usr/share/quickshell/dms/quickshell/shell.qml >/fixture/layout-qt.log 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
point() {
    label=$1; i=0
    until grep -Fq "$label" /fixture/layout-qt.log; do
        if ! kill -0 "$pid" 2>/dev/null || grep -Fq LAYOUT_DONE /fixture/layout-qt.log; then return 1; fi
        if [ "$i" -ge 120 ]; then return 2; fi
        i=$((i + 1)); sleep .05
    done
    sed -n "s/.*$label \([0-9][0-9]*\) \([0-9][0-9]*\)$/\1 \2/p" /fixture/layout-qt.log
}
if coords=$(point LAYOUT_EDIT_POINT); then
    wid=$(xdotool search --onlyvisible --name '^DuxChat synthetic layout fixture$' | head -n 1)
    test -n "$wid"
    xdotool windowfocus --sync "$wid"
    set -- $coords; test "$#" -eq 2
    xdotool mousemove --window "$wid" "$1" "$2" click 1
    coords=$(point LAYOUT_CONFIRM_POINT)
    set -- $coords; test "$#" -eq 2
    xdotool mousemove --window "$wid" "$1" "$2" click 1
fi
rc=0
wait "$pid" || rc=$?
trap - EXIT
cat /fixture/layout-qt.log
exit "$rc"
