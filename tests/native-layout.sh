#!/bin/bash
# Optional real DMS 2.1.2 + Qt check; isolated runtime, synthetic adapter fixtures only.
set -euo pipefail
origin=$(cd -- "$(dirname -- "$0")" && pwd)
source_dir=$(cd "$origin/.." && pwd)
dms=/usr/share/quickshell/dms
if [ ! -f "$dms/VERSION" ] || [ "$(cat "$dms/VERSION")" != 2.1.2 ]; then
    echo "Native layout test requires the DMS 2.1.2 installed-source layout at $dms." >&2
    exit 77
fi
for command in bwrap xvfb-run xdotool qs python3; do
    command -v "$command" >/dev/null || { echo "Missing native test dependency: $command" >&2; exit 77; }
done
version=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$source_dir/plugin.json")
umask 077
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$stage"/{home,cache,state,data,runtime,config/dms/plugins/duxChat,config/xdg,plugin/backend,plugin/ui}
chmod 700 "$stage/runtime"
# Mount only known plugin files, not a worktree, account config or originals.
cp "$source_dir"/{plugin.json,BarWidget.qml} "$stage/plugin/"
cp "$source_dir"/backend/{adapter.py,telegram_reader.py} "$stage/plugin/backend/"
cp "$source_dir"/ui/{ChatPanel.qml,shell.qml} "$stage/plugin/ui/"
set +e
timeout 22s bwrap --unshare-all --die-with-parent --new-session --cap-drop ALL \
    --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/sbin /sbin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
    --ro-bind /etc/fonts /etc/fonts --ro-bind /etc/ld.so.cache /etc/ld.so.cache --dir /etc/alternatives --symlink /usr/bin/gawk /etc/alternatives/awk \
    --proc /proc --dev /dev --tmpfs /tmp --dir /run --bind "$stage" /fixture \
    --ro-bind "$stage/plugin" /fixture/config/dms/plugins/duxChat \
    --ro-bind "$origin/NativeLayoutHarness.qml" "$dms/quickshell/shell.qml" \
    --ro-bind "$origin/native-layout-drive.sh" /fixture/layout-drive.sh \
    --clearenv --setenv PATH /usr/bin:/bin --setenv HOME /fixture/home \
    --setenv XDG_RUNTIME_DIR /fixture/runtime --setenv XDG_CONFIG_HOME /fixture/config \
    --setenv XDG_CONFIG_DIRS /fixture/config/xdg --setenv XDG_CACHE_HOME /fixture/cache \
    --setenv XDG_STATE_HOME /fixture/state --setenv XDG_DATA_HOME /fixture/data \
    --setenv XDG_DATA_DIRS /usr/local/share:/usr/share --setenv QT_QPA_PLATFORM xcb \
    --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv QT_QUICK_BACKEND software --setenv LANG C.UTF-8 --setenv DMS_DISABLE_HOT_RELOAD 1 \
    --setenv DUXCHAT_FIXTURE_VERSION "$version" --chdir /fixture \
    sh -c 'test ! -e /home/x && test ! -e /run/user && test ! -e /sys/class && test "$(wc -l < /proc/net/dev)" -eq 3 || exit 77; ulimit -c 0; xvfb-run -a -e /fixture/xvfb.log -s "-screen 0 1024x768x24 -nolisten tcp -extension GLX -extension DRI2 -extension DRI3" sh /fixture/layout-drive.sh' >"$stage/layout.log" 2>&1
rc=$?
set -e
grep -E 'LAYOUT_|TypeError:|ReferenceError:' "$stage/layout.log" || true
if ! grep -Fq 'LAYOUT_DONE 0' "$stage/layout.log" || ! grep -Fq 'LAYOUT_CLICK_PASS' "$stage/layout.log" ||
    grep -Eq 'TypeError:|ReferenceError:|LAYOUT_FAILURE' "$stage/layout.log"; then
    if [ "$rc" -eq 77 ]; then exit 77; fi
    if [ "$rc" -eq 0 ]; then exit 1; fi
    exit "$rc"
fi
exit "$rc"
