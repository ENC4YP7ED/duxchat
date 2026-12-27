import QtQuick
import QtQuick.Window
import Quickshell

ShellRoot {
    Window {
        id: win
        visible: true
        width: 820
        height: 560
        ChatPanel { id: panel; anchors.fill: parent }
        property int step: 0
        property int attempts: 0
        Timer {
            interval: 100; repeat: true; running: true
            onTriggered: {
                win.attempts++
                if (win.attempts > 100) {
                    console.error("DUXCHAT_UI_FAIL timeout step " + win.step + " " + panel.notice)
                    Qt.exit(1)
                    return
                }
                if (win.step === 0) {
                    if (panel.chats.length !== 0 || panel.accountMode !== "") { console.error("DUXCHAT_UI_FAIL default state"); Qt.exit(1); return }
                    panel.selectMode("demo", "")
                    win.step = 1
                } else if (win.step === 1 && !panel.busy && panel.chats.length === 2) {
                    panel.selectedChat = panel.chats[0].jid
                    panel.selectedTitle = panel.chats[0].name
                    panel.execute("messages", panel.selectedChat)
                    win.step = 2
                } else if (win.step === 2 && !panel.busy && panel.messages.length === 2) {
                    if (panel.messages[0].body !== "A clean start for DuxChat." || panel.messages[1].mine !== true) { console.error("DUXCHAT_UI_FAIL bad data"); Qt.exit(1); return }
                    panel.clearArchive()
                    if (panel.chats.length !== 0 || panel.messages.length !== 0 || panel.selectedChat !== "") { console.error("DUXCHAT_UI_FAIL stale data"); Qt.exit(1); return }
                    console.info("DUXCHAT_UI_PASS empty initial state, native panel, demo chat list, two messages, clear")
                    Qt.exit(0)
                }
            }
        }
    }
}

