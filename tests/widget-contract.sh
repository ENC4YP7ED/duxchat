#!/bin/sh
# QML-shaped test double for the DMS documented widget contract.
# It never starts the real shell or reads production settings.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/config/Common" "$tmp/config/Modules/Plugins" "$tmp/config/DCommon/Widgets"
mkdir -m700 "$tmp/runtime" "$tmp/home"
cp BarWidget.qml "$tmp/config/"
cp -R ui backend "$tmp/config/"
cat > "$tmp/config/Common/qmldir" <<'QML'
module qs.Common
singleton Theme 1.0 Theme.qml
QML
cat > "$tmp/config/Common/Theme.qml" <<'QML'
pragma Singleton
import QtQuick
QtObject { property color surfaceText: "#ededed"; property color widgetIconColor: "#ededed" }
QML
cat > "$tmp/config/DCommon/Widgets/DIcon.qml" <<'QML'
import QtQuick
Item {
    property string name: ""
    property int size: 16
    property color color: "#ededed"
}
QML
cat > "$tmp/config/Modules/Plugins/PluginComponent.qml" <<'QML'
import QtQuick
import Quickshell
Item {
    property string layerNamespacePlugin: ""
    property string pluginId: "duxChat"
    property int iconSize: 16
    property int textSize: 12
    property real popoutWidth: 0
    property real popoutHeight: 0
    property Component horizontalBarPill
    property Component verticalBarPill
    property Component popoutContent
    property var pillRightClickAction
    property var pluginService: QtObject {
        function getPluginPath(id) { return Quickshell.shellDir }
    }
}
QML
cat > "$tmp/config/shell.qml" <<'QML'
import QtQuick
import QtQuick.Window
import Quickshell
ShellRoot {
    Window {
        id: win
        visible: true
        width: 750
        height: 600
        BarWidget { id: widget }
        Item { id: holder; anchors.fill: parent }
        property var panel: null
        property int ticks: 0
        Timer {
            interval: 100; repeat: true; running: true
            onTriggered: {
                win.ticks++
                if (win.ticks > 90) { console.error("DUXCHAT_WIDGET_FAIL timeout"); Qt.exit(1); return }
                if (!win.panel) {
                    const pill = widget.horizontalBarPill.createObject(holder)
                    const vertical = widget.verticalBarPill.createObject(holder)
                    win.panel = widget.popoutContent.createObject(holder)
                    if (!pill || !vertical || pill.name !== "forum" || vertical.name !== "forum" || !win.panel || win.panel.accountMode !== "" || widget.pluginId !== "duxChat") {
                        console.error("DUXCHAT_WIDGET_FAIL contract"); Qt.exit(1); return
                    }
                    win.panel.selectMode("demo","")
                } else if (!win.panel.busy && win.panel.chats.length === 2) {
                    console.info("DUXCHAT_WIDGET_PASS bar pills, popup component, plugin-relative adapter, synthetic read")
                    Qt.exit(0)
                }
            }
        }
    }
}
QML
env -u WAYLAND_DISPLAY -u DISPLAY -u DBUS_SESSION_BUS_ADDRESS \
    HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/runtime" XDG_CONFIG_HOME="$tmp/xdg" \
    XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" \
    QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software timeout 15s qs --no-color --path "$tmp/config/shell.qml" > "$tmp/widget.log" 2>&1 || {
    grep -E 'ERROR:|TypeError:|ReferenceError:|DUXCHAT_WIDGET_FAIL' "$tmp/widget.log" >&2 || true
    exit 1
}
grep 'DUXCHAT_WIDGET_PASS' "$tmp/widget.log"
if grep -Eq 'DUXCHAT_WIDGET_FAIL|TypeError:|ReferenceError:' "$tmp/widget.log"; then exit 1; fi
