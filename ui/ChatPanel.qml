import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Rectangle {
    id: root
    color: "#101010"
    implicitHeight: 540
    property string backendPath: Quickshell.shellDir + "/../backend/adapter.py"
    property bool canExpand: true
    signal expandRequested()
    property string accountMode: ""
    property string activeAccount: ""
    property string selectedChat: ""
    property string selectedTitle: ""
    property string operation: ""
    property var chats: []
    property var messages: []
    property string notice: "Choose an account or explore the synthetic preview."
    property bool busy: bridge.running
    property string themeText: "#ededed"
    property string muted: "#a3a3a3"
    property string borderColor: "#292929"
    property string highlight: "#303030"
    property string panel: "#171717"
    property string lastSync: ""
    property bool more: false

    component DuxButton: Button {
        id: button
        padding: 9
        horizontalPadding: 13
        font.pixelSize: 12
        contentItem: Text {
            text: button.text
            color: button.enabled ? "#ededed" : "#6f6f6f"
            font: button.font
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
        }
        background: Rectangle {
            radius: 8
            color: !button.enabled ? "#191919" : button.down ? "#404040" : button.hovered ? "#303030" : "#242424"
            border.color: button.activeFocus ? "#bdbdbd" : "#383838"
            border.width: 1
        }
    }

    function clearArchive() {
        chats = []; messages = []; selectedChat = ""; selectedTitle = ""; lastSync = ""; more = false
    }
    function selectMode(mode, name) {
        if (busy) return
        clearArchive()
        accountMode = mode
        activeAccount = name || ""
        execute("chats", "")
    }
    function execute(kind, jid) {
        if (busy || !accountMode) return
        operation = kind
        if (kind === "messages") { messages = []; lastSync = ""; more = false }
        notice = "Reading " + (kind === "status" ? "local status" : kind) + "…"
        if (!backendPath) { notice = "Adapter path unavailable."; return }
        const adapter = backendPath
        let argv = ["python3", adapter, kind]
        if (accountMode === "demo") argv.push("--demo")
        else if (accountMode === "named") argv.push("--account", activeAccount)
        else argv.push("--default")
        if (kind === "messages") argv.push("--chat", jid)
        bridge.command = argv
        bridge.running = true
    }
    function accept(raw) {
        try {
            const response = JSON.parse(raw)
            if (!response.ok) {
                notice = String(response.error || "Local archive unavailable.")
                if (operation === "chats") clearArchive()
                return
            }
            const data = response.data
            if (operation === "chats") {
                chats = data.rows
                messages = []; selectedChat = ""; selectedTitle = ""
                notice = chats.length ? "" : "No conversations in the retained archive."
            } else if (operation === "messages") {
                messages = data.rows
                lastSync = data.last_sync_at || ""
                more = data.has_more
                notice = messages.length ? "" : "No retained messages for this conversation."
                Qt.callLater(function() { messageList.positionViewAtEnd() })
            } else {
                notice = (data.authenticated ? "Linked" : "Not linked") + " · " +
                         (data.archive_available ? "Archive available" : "Archive unavailable") +
                         " · " + data.state
            }
        } catch (_) {
            notice = "The local adapter returned an invalid response."
            if (operation === "chats") clearArchive()
        }
    }

    Process {
        id: bridge
        stdout: StdioCollector {
            onStreamFinished: root.accept(text)
        }
        stderr: StdioCollector { }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: "DUXCHAT"; color: root.themeText; font.pixelSize: 20; font.bold: true; font.letterSpacing: 3 }
                Text { text: "LOCAL ARCHIVE   /   READ ONLY"; color: root.muted; font.pixelSize: 10; font.letterSpacing: 2 }
            }
            DuxButton { text: "↗ Window"; visible: root.canExpand; onClicked: root.expandRequested() }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            TextField {
                id: account
                placeholderText: "Named account"
                Layout.fillWidth: true
                enabled: !root.busy
                maximumLength: 63
                selectByMouse: true
                color: "#ededed"
                placeholderTextColor: "#919191"
                selectionColor: "#bdbdbd"
                selectedTextColor: "#101010"
                padding: 10
                background: Rectangle {
                    radius: 8
                    color: "#181818"
                    border.color: account.activeFocus ? "#bdbdbd" : "#383838"
                }
                onAccepted: if (text.trim()) root.selectMode("named", text.trim())
            }
            DuxButton { text: "Load"; enabled: !root.busy && account.text.trim().length > 0; onClicked: root.selectMode("named", account.text.trim()) }
            DuxButton { text: "Default"; enabled: !root.busy; onClicked: root.selectMode("default", "") }
            DuxButton { text: "Demo"; enabled: !root.busy; onClicked: root.selectMode("demo", "") }
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: !root.accountMode ? "No selected account" : root.accountMode === "demo" ? "Synthetic preview" :
                      root.accountMode === "named" ? "Account: " + root.activeAccount : "Explicit default account"
                color: root.muted
                font.pixelSize: 11
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }
            DuxButton { text: "Status"; enabled: root.accountMode.length > 0 && !root.busy; onClicked: root.execute("status", "") }
            DuxButton { text: "Refresh"; enabled: root.accountMode.length > 0 && !root.busy; onClicked: root.execute(root.selectedChat ? "messages" : "chats", root.selectedChat) }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }
        Text {
            visible: root.notice !== ""
            Layout.fillWidth: true
            text: root.notice
            textFormat: Text.PlainText
            color: root.muted
            wrapMode: Text.Wrap
            font.pixelSize: 12
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10
            Rectangle {
                Layout.preferredWidth: Math.max(160, root.width * 0.32)
                Layout.fillHeight: true
                radius: 12
                color: root.panel
                border.color: root.borderColor
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    Text { text: "CONVERSATIONS"; color: root.muted; font.pixelSize: 10; font.letterSpacing: 1.5 }
                    ListView {
                        id: chatList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: root.chats
                        spacing: 3
                        delegate: Rectangle {
                            required property var modelData
                            width: chatList.width
                            height: 58
                            radius: 7
                            color: modelData.jid === root.selectedChat ? root.highlight : "transparent"
                            RowLayout {
                                anchors.fill: parent; anchors.margins: 8; spacing: 6
                                Rectangle {
                                    width: 30; height: 30; radius: 15; color: "#343434"
                                    Text { anchors.centerIn: parent; text: modelData.name.slice(0,1).toUpperCase(); color: root.themeText; font.bold: true; textFormat: Text.PlainText }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 3
                                    Text { Layout.fillWidth: true; text: modelData.name; textFormat: Text.PlainText; color: root.themeText; elide: Text.ElideRight; font.pixelSize: 13 }
                                    Text { text: modelData.pinned ? "Pinned" : modelData.kind; color: root.muted; font.pixelSize: 10; textFormat: Text.PlainText }
                                }
                                Text { visible: modelData.unread; text: modelData.unread_count > 0 ? String(modelData.unread_count) : "•"; color: "#d9d9d9"; font.pixelSize: 12 }
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.selectedChat = modelData.jid
                                    root.selectedTitle = modelData.name
                                    root.execute("messages", modelData.jid)
                                }
                            }
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: root.panel
                border.color: root.borderColor
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 9
                    Text { Layout.fillWidth: true; text: root.selectedTitle || "Select a conversation"; textFormat: Text.PlainText; color: root.themeText; font.pixelSize: 16; font.bold: true; elide: Text.ElideRight }
                    Text { visible: root.lastSync !== ""; Layout.fillWidth: true; text: "Last recorded sync: " + root.lastSync; color: root.muted; textFormat: Text.PlainText; font.pixelSize: 10; elide: Text.ElideRight }
                    Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }
                    ListView {
                        id: messageList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: root.messages
                        spacing: 8
                        delegate: Item {
                            required property var modelData
                            width: messageList.width
                            height: bubble.height + 5
                            Rectangle {
                                id: bubble
                                width: Math.min(parent.width * 0.90, 460)
                                height: bubbleLayout.implicitHeight + 20
                                anchors.right: modelData.mine ? parent.right : undefined
                                anchors.left: modelData.mine ? undefined : parent.left
                                radius: 12
                                color: modelData.mine ? "#303030" : "#232323"
                                ColumnLayout {
                                    id: bubbleLayout
                                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                    anchors.margins: 10
                                    spacing: 5
                                    Text { Layout.fillWidth: true; text: modelData.author; color: root.muted; font.pixelSize: 10; textFormat: Text.PlainText; elide: Text.ElideRight }
                                    Text { Layout.fillWidth: true; text: modelData.body; color: root.themeText; textFormat: Text.PlainText; wrapMode: Text.Wrap; font.pixelSize: 13 }
                                }
                            }
                        }
                    }
                    Text { visible: root.more; Layout.fillWidth: true; text: "More local history exists. Pagination is not yet available."; font.pixelSize: 10; color: root.muted; wrapMode: Text.Wrap }
                    Text { Layout.fillWidth: true; text: "Sending and read receipts are disabled in this preview."; color: root.muted; font.pixelSize: 10; wrapMode: Text.Wrap }
                }
            }
        }
    }
}

