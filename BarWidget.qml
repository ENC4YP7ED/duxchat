import QtQuick
import Quickshell
import qs.Common
import qs.Modules.Plugins
import "ui" as Chat

PluginComponent {
    id: root
    layerNamespacePlugin: "duxchat"
    popoutWidth: 700
    popoutHeight: 540

    function openWindow() {
        const folder = root.pluginService ? root.pluginService.getPluginPath(root.pluginId) : ""
        if (!folder) return
        const path = folder + "/ui/shell.qml"
        Quickshell.execDetached(["qs", "--no-duplicate", "--path", path])
    }

    horizontalBarPill: Component {
        Row {
            spacing: 6
            Text { text: "◉"; color: Theme.surfaceText; font.pixelSize: root.iconSize }
            Text { text: "Chat"; color: Theme.surfaceText; font.pixelSize: root.textSize }
        }
    }
    verticalBarPill: Component {
        Text { text: "◉"; color: Theme.surfaceText; font.pixelSize: root.iconSize }
    }
    popoutContent: Component {
        Chat.ChatPanel {
            width: parent ? parent.width : root.popoutWidth
            implicitHeight: root.popoutHeight
            height: implicitHeight
            backendPath: root.pluginService ? root.pluginService.getPluginPath(root.pluginId) + "/backend/adapter.py" : ""
            onExpandRequested: root.openWindow()
        }
    }
    pillRightClickAction: function() { root.openWindow() }
}

