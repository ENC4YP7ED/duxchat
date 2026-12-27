import QtQuick
import QtQuick.Window
import Quickshell

ShellRoot {
    Window {
        title: "DuxChat"
        width: 940
        height: 650
        minimumWidth: 600
        minimumHeight: 440
        visible: true
        color: "#101010"
        ChatPanel { anchors.fill: parent; canExpand: false }
        onClosing: Qt.quit()
    }
}

