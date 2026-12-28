import QtQuick
import QtQuick.Window
import Quickshell

ShellRoot {
    Window {
        id: win
        title: "DuxChat synthetic keyboard fixture"
        width: 820; height: 600; visible: true
        ChatPanel { id: panel; anchors.fill: parent }
        property var list: null
        property int step: 0

        function findItem(item, test) {
            if (test(item)) return item
            const children = item.children || []
            for (let i = 0; i < children.length; i++) {
                const result = findItem(children[i], test)
                if (result) return result
            }
            return null
        }

        Component.onCompleted: panel.selectMode("demo", "")
        Timer {
            interval: 35; repeat: true; running: true
            onTriggered: {
                if (win.step === 0 && !panel.busy && panel.chats.length === 2) {
                    const refresh = win.findItem(panel, item => item.text === "Refresh" && !!item.clicked)
                    win.list = win.findItem(panel, item => item.count === 2 && !!item.positionViewAtIndex)
                    if (!refresh || !win.list) return
                    refresh.forceActiveFocus()
                    console.info("DUXCHAT_KEY_READY"); win.step++
                } else if (win.step === 1 && win.list.activeFocus) {
                    console.info("DUXCHAT_KEY_LIST"); win.step++
                } else if (win.step === 2 && win.list.currentIndex === 1 && !panel.selectedChat) {
                    console.info("DUXCHAT_KEY_SECOND"); win.step++
                } else if (win.step === 3 && !panel.busy && panel.selectedChat === panel.chats[1].jid && panel.loadedPages === 1) {
                    console.info("DUXCHAT_KEY_OPEN_SECOND"); win.step++
                } else if (win.step === 4 && win.list.currentIndex === 0 && panel.selectedChat === panel.chats[1].jid) {
                    console.info("DUXCHAT_KEY_FIRST"); win.step++
                } else if (win.step === 5 && !panel.busy && panel.selectedChat === panel.chats[0].jid && panel.messages.length === 2) {
                    console.info("DUXCHAT_KEY_OPEN_FIRST"); win.step++
                } else if (win.step === 6 && !win.list.activeFocus && win.activeFocusItem) {
                    const row = win.list.itemAtIndex(1)
                    const point = row.mapToItem(win.contentItem, row.width / 2, row.height / 2)
                    console.info("DUXCHAT_MOUSE_POINT", Math.round(point.x), Math.round(point.y))
                    win.step++
                } else if (win.step === 7 && !panel.busy && panel.selectedChat === panel.chats[1].jid && panel.loadedPages === 1) {
                    console.info("DUXCHAT_KEY_PASS Tab, arrows, Return, Space, exit and independent mouse click; two demo conversations")
                    Qt.exit(0)
                }
            }
        }
    }
}
