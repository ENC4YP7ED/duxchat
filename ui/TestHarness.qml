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
                    panel.discoverAccounts(true)
                    win.step = 4
                } else if (win.step === 4 && !panel.busy && panel.accounts.length === 2) {
                    if (panel.accountMode !== "" || panel.chats.length !== 0 || !panel.accounts[0].default) {
                        console.error("DUXCHAT_UI_FAIL auto account selection"); Qt.exit(1); return
                    }
                    panel.selectMode("demo", "")
                    win.step = 1
                } else if (win.step === 1 && !panel.busy && panel.chats.length === 2) {
                    panel.selectedChat = panel.chats[0].jid
                    panel.selectedTitle = panel.chats[0].name
                    panel.execute("messages", panel.selectedChat)
                    win.step = 2
                } else if (win.step === 2 && !panel.busy && panel.messages.length === 2) {
                    if (panel.messages[0].body !== "A clean start for DuxChat." || panel.messages[1].mine !== true) { console.error("DUXCHAT_UI_FAIL bad data"); Qt.exit(1); return }
                    if (!panel.nextCursor || !panel.more || panel.loadedPages !== 1) {
                        console.error("DUXCHAT_UI_FAIL first cursor"); Qt.exit(1); return
                    }
                    panel.execute("older",panel.selectedChat)
                    win.step = 3
                } else if (win.step === 3 && !panel.busy && panel.messages.length === 3) {
                    if (panel.more || panel.nextCursor || panel.loadedPages !== 2 ||
                        panel.messages[0].body !== "Earlier: the design notes are ready.") {
                        console.error("DUXCHAT_UI_FAIL continuation"); Qt.exit(1); return
                    }
                    panel.filterText = "earlier"
                    if (panel.visibleMessages.length !== 1 || panel.visibleMessages[0].body !== panel.messages[0].body) {
                        console.error("DUXCHAT_UI_FAIL loaded filter"); Qt.exit(1); return
                    }
                    panel.filterText = ""
                    panel.draftText = "Synthetic draft <plain text>"
                    if (!panel.previewDraft() || panel.preview.jid !== panel.selectedChat ||
                        !panel.simulateSend() || panel.simulateSend() || panel.messages.length !== 4 ||
                        panel.messages[3].body !== "Synthetic draft <plain text>") {
                        console.error("DUXCHAT_UI_FAIL preview confirmation"); Qt.exit(1); return
                    }
                    panel.draftText = "Wrong recipient guard"; panel.previewDraft()
                    panel.selectedChat = panel.chats[1].jid
                    if (panel.preview || panel.draftText || panel.simulateSend()) {
                        console.error("DUXCHAT_UI_FAIL stale recipient"); Qt.exit(1); return
                    }
                    panel.accountMode = "named"
                    panel.activeAccount = "fixture"
                    panel.draftText = "Draft only"; panel.previewDraft()
                    if (panel.canSimulate || panel.simulateSend()) {
                        console.error("DUXCHAT_UI_FAIL non-demo send"); Qt.exit(1); return
                    }
                    panel.messages = [{author:"fixture",body:"old"}]
                    panel.nextCursor = "synthetic-token"
                    panel.seenCursors = ["synthetic-token"]
                    panel.operation = "older"
                    panel.accept(JSON.stringify({ok:true,data:{rows:[],has_more:true,next_cursor:"synthetic-token"}}))
                    if (panel.messages.length || panel.nextCursor || panel.loadedPages) {
                        console.error("DUXCHAT_UI_FAIL cursor loop retained partial pages"); Qt.exit(1); return
                    }
                    panel.clearArchive()
                    if (panel.chats.length !== 0 || panel.messages.length !== 0 || panel.selectedChat !== "") { console.error("DUXCHAT_UI_FAIL stale data"); Qt.exit(1); return }
                    panel.selectMode("telegram-demo", "")
                    win.step = 5
                } else if (win.step === 5 && !panel.busy && panel.chats.length === 2) {
                    if (panel.chats[0].name !== "Telegram design lab" || panel.selectedChat !== "" ||
                        panel.canCompose || panel.canSimulate || panel.accounts.length !== 0) {
                        console.error("DUXCHAT_UI_FAIL Telegram separation"); Qt.exit(1); return
                    }
                    panel.selectedChat = panel.chats[0].jid
                    panel.selectedTitle = panel.chats[0].name
                    panel.execute("messages", panel.selectedChat)
                    win.step = 6
                } else if (win.step === 6 && !panel.busy && panel.messages.length === 2) {
                    if (panel.messages[0].body !== "Synthetic Telegram preview. No connection made." ||
                        panel.canCompose || panel.more || panel.canSimulate) {
                        console.error("DUXCHAT_UI_FAIL Telegram preview"); Qt.exit(1); return
                    }
                    panel.clearArchive()
                    console.info("DUXCHAT_UI_PASS empty initial state, native panel, explicit synthetic accounts, demo chat list, two message pages, exact in-memory filter, stale cursor discard, one synthetic confirmed draft, duplicate and cross-account rejection, separate Telegram synthetic reads, clear")
                    Qt.exit(0)
                }
            }
        }
    }
}

