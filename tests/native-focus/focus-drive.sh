#!/bin/sh
set -eu
qs --no-color --path /usr/share/quickshell/dms/quickshell/shell.qml >/fixture/focus-qt.log 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
marker() {
    label=$1; i=0
    until grep -Fq "$label" /fixture/focus-qt.log; do
        if ! kill -0 "$pid" 2>/dev/null || grep -Fq REVIEW_FOCUS_FAIL /fixture/focus-qt.log; then return 1; fi
        if [ "$i" -ge 120 ]; then return 2; fi
        i=$((i + 1)); sleep .05
    done
}
if marker REVIEW_FOCUS_READY; then
    wid=$(xdotool search --onlyvisible --name '^DuxChat synthetic review focus fixture$' | head -n 1)
    test -n "$wid"
    xdotool windowfocus --sync "$wid"
    xdotool key space
    if marker REVIEW_FOCUS_EDIT_READY; then
        xdotool key space
        marker REVIEW_FOCUS_CARET_READY && xdotool key x
        marker REVIEW_FOCUS_REOPEN_READY && xdotool key space
        marker REVIEW_FOCUS_SAFE_REOPEN && xdotool key Tab
        marker REVIEW_FOCUS_CONFIRM_READY && xdotool key space
    fi
fi
rc=0
wait "$pid" || rc=$?
trap - EXIT
cat /fixture/focus-qt.log
exit "$rc"
