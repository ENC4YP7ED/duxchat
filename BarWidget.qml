import QtQuick
import Quickshell
import qs.Common
import qs.Modules.Plugins
import qs.DCommon.Widgets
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
        DIcon {
            name: "forum"
            size: root.iconSize
            color: Theme.widgetIconColor
        }
    }
    verticalBarPill: Component {
        DIcon {
            name: "forum"
            size: root.iconSize
            color: Theme.widgetIconColor
        }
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

