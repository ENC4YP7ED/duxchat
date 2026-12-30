import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io

Rectangle {
    id: root
    color: "#101010"
    implicitHeight: 540
    readonly property bool compactLayout: height < implicitHeight
    readonly property bool reviewing: !!preview
    property string backendPath: Quickshell.shellDir + "/../backend/adapter.py"
    readonly property string telegramBackendPath: backendPath.replace(/adapter\.py$/, "telegram_reader.py")
    property bool canExpand: true
    signal expandRequested()
    property string accountMode: ""
    property string activeAccount: ""
    property string selectedChat: ""
    property string selectedTitle: ""
    property string operation: ""
    property var accounts: []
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
    property string nextCursor: ""
    property var seenCursors: []
    property int loadedPages: 0
    readonly property int pageBudget: 5
    property string filterText: ""
    readonly property var visibleMessages: {
        const query = filterText.trim().toLowerCase()
        if (!query) return messages
        return messages.filter(function(row) {
            return row.body.toLowerCase().includes(query) || row.author.toLowerCase().includes(query)
        })
    }
    function clearHistory() {
        messages = []; lastSync = ""; more = false
        nextCursor = ""; seenCursors = []; loadedPages = 0
    }
    function invalidateHistory() {
        clearHistory(); clearDraft()
        notice = "Local history changed or continuation unavailable. Refresh to restart; partial pages were discarded."
    }
    property string draftText: ""
    property var preview: null
    property int reviewCursorPosition: 0
    property bool canCompose: !!selectedChat && !!accountMode && accountMode !== "telegram-demo" && !busy
    property bool canSimulate: !!preview && !busy && accountMode === "demo" &&
                               preview.mode === accountMode && preview.account === activeAccount &&
                               preview.jid === selectedChat && preview.body === draftText

    onSelectedChatChanged: {
        clearDraft(); clearHistory(); filterText = ""
    }
    onActiveAccountChanged: clearDraft()
    onAccountModeChanged: clearDraft()
    onDraftTextChanged: preview = null

    function clearDraft() {
        draftText = ""; preview = null
    }
    function previewDraft() {
        if (!canCompose || !draftText.trim() || draftText.length > 2000) return false
        reviewCursorPosition = composer.cursorPosition
        // Every preview is bound to the exact selected account, recipient and draft.
        preview = { mode: accountMode, account: activeAccount, jid: selectedChat,
                    title: selectedTitle, body: draftText }
        return true
    }
    function simulateSend() {
        if (!canSimulate) return false
        const confirmed = preview
        // Consume before updating the display; repeated confirmation is a no-op.
        clearDraft()
        messages = messages.concat([{author: "You · simulation", body: confirmed.body,
                                    mine: true, at: ""}])
        notice = "Synthetic message added locally. Nothing was sent."
        Qt.callLater(function() { messageList.positionViewAtEnd() })
        return true
    }

    // Transfer focus only during the explicit in-window action; never from an invalidation or a delayed callback.
    function focusVisibleControl(control, hostWindow) {
        if (!hostWindow || root.Window.window !== hostWindow || !root.Window.active ||
            !root.visible || !control.visible || !control.enabled) return false
        control.forceActiveFocus()
        return control.activeFocus
    }
    function focusComposer(position, hostWindow) {
        if (!reviewing && canCompose && focusVisibleControl(composer, hostWindow))
            composer.cursorPosition = Math.max(0, Math.min(position, composer.length))
    }

    component DuxButton: Button {
        id: button
        padding: root.compactLayout ? 6 : 9
        horizontalPadding: root.compactLayout ? 11 : 13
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

    function discoverAccounts(synthetic) {
        if (busy) return
        clearArchive()
        accounts = []
        accountMode = ""; activeAccount = ""
        operation = "accounts"
        notice = "Reading configured account names…"
        if (!backendPath) { notice = "Adapter path unavailable."; return }
        let argv = ["python3", backendPath, "accounts"]
        if (synthetic) argv.push("--demo")
        bridge.command = argv
        bridge.running = true
    }
    function clearArchive() {
        clearDraft()
        clearHistory(); filterText = ""
        chats = []; selectedChat = ""; selectedTitle = ""
    }
    function selectMode(mode, name) {
        if (busy) return
        clearArchive()
        if (mode === "telegram-demo") { accounts = []; account.text = "" }
        accountMode = mode
        activeAccount = name || ""
        execute("chats", "")
    }
    function execute(kind, jid) {
        if (busy || !accountMode) return
        if (kind === "older" && (!nextCursor || loadedPages >= pageBudget || jid !== selectedChat ||
                seenCursors.includes(nextCursor))) return
        operation = kind
        if (kind === "messages") { preview = null; clearHistory() }
        if (kind === "older") preview = null
        notice = "Reading " + (kind === "status" ? "local status" : kind) + "…"
        if (!backendPath) { notice = "Adapter path unavailable."; return }
        const adapter = backendPath
        let argv = ["python3", adapter, kind === "older" ? "messages" : kind]
        if (accountMode === "telegram-demo") {
            if (kind === "older") return
            argv = ["python3", telegramBackendPath, kind, "--demo"]
            if (kind === "messages") argv.push("--peer", jid)
            bridge.command = argv
            bridge.running = true
            return
        }
        if (accountMode === "demo") argv.push("--demo")
        else if (accountMode === "named") argv.push("--account", activeAccount)
        else argv.push("--default")
        if (kind === "messages" || kind === "older") argv.push("--chat", jid)
        if (kind === "older") {
            argv.push("--cursor", nextCursor)
            seenCursors = seenCursors.concat([nextCursor])
        }
        bridge.command = argv
        bridge.running = true
    }
    function accept(raw) {
        try {
            const response = JSON.parse(raw)
            if (!response.ok) {
                notice = String(response.error || "Local archive unavailable.")
                if (operation === "chats") clearArchive()
                if (operation === "older") invalidateHistory()
                return
            }
            const data = response.data
            if (operation === "accounts") {
                accounts = data.rows
                notice = accounts.length ? "Choose a named account below. No archive has been opened." :
                        "No named accounts configured. Use the explicit Default option for a legacy local store."
            } else if (operation === "chats") {
                if (accountMode === "telegram-demo") {
                    if (data.scope !== "telegram_demo") throw new Error("wrong preview scope")
                    chats = data.rows.map(function(row) {
                        return {jid: row.peer, name: row.name, kind: row.kind,
                                unread_count: row.unread_count, unread: row.unread_count > 0, pinned: false}
                    })
                } else chats = data.rows
                messages = []; selectedChat = ""; selectedTitle = ""
                notice = chats.length ? "" : "No conversations in the retained archive."
            } else if (operation === "messages" || operation === "older") {
                if (accountMode === "telegram-demo" && data.scope !== "telegram_demo")
                    throw new Error("wrong preview scope")
                const continuation = data.next_cursor || ""
                if (continuation && seenCursors.includes(continuation)) {
                    invalidateHistory(); return
                }
                const appendOlder = operation === "older"
                const count = data.rows.length
                messages = appendOlder ? data.rows.concat(messages) : data.rows
                loadedPages++
                lastSync = data.last_sync_at || ""
                more = data.has_more === true
                nextCursor = continuation
                notice = messages.length ? "" : "No retained messages for this conversation."
                if (appendOlder && !filterText) {
                    Qt.callLater(function() { messageList.positionViewAtIndex(count, ListView.Beginning) })
                } else if (!appendOlder) Qt.callLater(function() { messageList.positionViewAtEnd() })
            } else {
                if (accountMode === "telegram-demo") {
                    notice = "Telegram synthetic preview · no connection or account access"
                    return
                }
                notice = (data.authenticated ? "Linked" : "Not linked") + " · " +
                         (data.archive_available ? "Archive available" : "Archive unavailable") +
                         " · " + data.state
            }
        } catch (_) {
            notice = "The local adapter returned an invalid response."
            if (operation === "chats") clearArchive()
            if (operation === "older") invalidateHistory()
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
        anchors.margins: root.compactLayout ? 10 : 16
        spacing: root.compactLayout ? 7 : 12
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
            visible: root.accountMode !== "telegram-demo"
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
                padding: root.compactLayout ? 7 : 10
                background: Rectangle {
                    radius: 8
                    color: "#181818"
                    border.color: account.activeFocus ? "#bdbdbd" : "#383838"
                }
                onAccepted: if (text.trim()) root.selectMode("named", text.trim())
            }
            DuxButton { text: "Accounts"; enabled: !root.busy; onClicked: root.discoverAccounts(false) }
            DuxButton { text: "Load"; enabled: !root.busy && account.text.trim().length > 0; onClicked: root.selectMode("named", account.text.trim()) }
            DuxButton { text: "Default"; enabled: !root.busy; onClicked: root.selectMode("default", "") }
            DuxButton { text: "Demo"; enabled: !root.busy; onClicked: root.selectMode("demo", "") }
        }
        RowLayout {
            visible: root.accounts.length > 0
            Layout.fillWidth: true
            ComboBox {
                id: chooser
                Layout.fillWidth: true
                enabled: !root.busy
                model: root.accounts
                textRole: "name"
                currentIndex: -1
                displayText: currentIndex < 0 ? "Choose named account" : root.accounts[currentIndex].name +
                             (root.accounts[currentIndex].default ? " (configured default)" : "")
                onActivated: account.text = root.accounts[index].name
                font.pixelSize: 12
            }
            Text { text: "Selection does not open the archive"; color: root.muted; font.pixelSize: 10 }
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: !root.accountMode ? "No selected account" : root.accountMode === "demo" ? "WhatsApp synthetic preview" : root.accountMode === "telegram-demo" ? "Telegram synthetic preview" :
                      root.accountMode === "named" ? "Account: " + root.activeAccount : "Explicit default account"
                color: root.muted
                font.pixelSize: 11
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }
            DuxButton { text: root.accountMode === "telegram-demo" ? "WhatsApp demo" : "Telegram demo"; enabled: !root.busy; onClicked: root.selectMode(root.accountMode === "telegram-demo" ? "demo" : "telegram-demo", "") }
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
                        activeFocusOnTab: count > 0
                        keyNavigationEnabled: true
                        Accessible.name: "Conversations"

                        function openCurrentChat() {
                            if (root.busy || currentIndex < 0 || currentIndex >= count) return
                            const chat = root.chats[currentIndex]
                            root.selectedChat = chat.jid
                            root.selectedTitle = chat.name
                            root.execute("messages", chat.jid)
                        }

                        Keys.onReturnPressed: event => { if (!event.isAutoRepeat) openCurrentChat() }
                        Keys.onEnterPressed: event => { if (!event.isAutoRepeat) openCurrentChat() }
                        Keys.onSpacePressed: event => { if (!event.isAutoRepeat) openCurrentChat() }
                        spacing: 3
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: chatList.width
                            height: 58
                            radius: 7
                            color: modelData.jid === root.selectedChat ? root.highlight : "transparent"
                            border.width: chatList.activeFocus && ListView.isCurrentItem ? 1 : 0
                            border.color: root.themeText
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
                                    chatList.currentIndex = index
                                    chatList.openCurrentChat()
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
                    anchors.fill: parent
                    anchors.margins: root.compactLayout ? 8 : 12
                    spacing: root.compactLayout ? 6 : 9
                    Text { Layout.fillWidth: true; text: root.selectedTitle || "Select a conversation"; textFormat: Text.PlainText; color: root.themeText; font.pixelSize: 16; font.bold: true; elide: Text.ElideRight }
                    Text { visible: root.lastSync !== ""; Layout.fillWidth: true; text: "Last recorded sync: " + root.lastSync; color: root.muted; textFormat: Text.PlainText; font.pixelSize: 10; elide: Text.ElideRight }
                    Rectangle { Layout.fillWidth: true; height: 1; color: root.borderColor }
                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.selectedChat !== "" && !root.reviewing
                        TextField {
                            id: filterField
                            Layout.fillWidth: true
                            placeholderText: "Filter loaded messages"
                            maximumLength: 160
                            color: root.themeText
                            placeholderTextColor: root.muted
                            onTextChanged: if (text !== root.filterText) root.filterText = text
                            Connections {
                                target: root
                                function onFilterTextChanged() {
                                    if (filterField.text !== root.filterText) filterField.text = root.filterText
                                }
                            }
                            background: Rectangle { radius: 8; color: "#202020"; border.color: "#383838" }
                        }
                        Text {
                            text: root.visibleMessages.length + " / " + root.messages.length
                            color: root.muted; font.pixelSize: 10
                        }
                    }
                    ListView {
                        id: messageList
                        visible: !root.reviewing
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: root.visibleMessages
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
                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.more && !root.reviewing
                        Text {
                            Layout.fillWidth: true
                            text: root.loadedPages >= root.pageBudget ? "Loaded page limit reached." :
                                  !root.nextCursor ? "More history; this archive cannot provide a continuation." :
                                  "More retained local history is available."
                            font.pixelSize: 10; color: root.muted; wrapMode: Text.Wrap
                        }
                        DuxButton {
                            text: "Older"
                            enabled: !root.busy && !!root.nextCursor && root.loadedPages < root.pageBudget
                            onClicked: root.execute("older", root.selectedChat)
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: root.selectedChat !== "" && root.accountMode !== "telegram-demo" && !root.reviewing
                        spacing: 6
                        TextArea {
                            id: composer
                            Layout.fillWidth: true
                            Layout.preferredHeight: root.compactLayout ? 44 : 64
                            enabled: root.canCompose && !root.preview
                            placeholderText: "Write a draft (local only)"
                            textFormat: TextEdit.PlainText
                            wrapMode: TextEdit.Wrap
                            color: root.themeText
                            font.pixelSize: 13
                            selectByMouse: true
                            onTextChanged: if (text !== root.draftText) {
                                root.draftText = text.slice(0,2000)
                                if (text !== root.draftText) text = root.draftText
                            }
                            Connections {
                                target: root
                                function onDraftTextChanged() {
                                    if (composer.text !== root.draftText) composer.text = root.draftText
                                }
                            }
                            background: Rectangle { radius: 8; color: "#202020"; border.color: "#383838" }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Text { Layout.fillWidth: true; text: root.draftText.length + " / 2000"; color: root.muted; font.pixelSize: 10 }
                            DuxButton {
                                text: "Preview"
                                enabled: root.canCompose && !!root.draftText.trim() && !root.preview
                                onClicked: {
                                    const hostWindow = root.Window.window
                                    if (root.previewDraft() && root.reviewing)
                                        root.focusVisibleControl(reviewEdit, hostWindow)
                                }
                            }
                            DuxButton { text: "Clear"; enabled: !root.busy && !!root.draftText; onClicked: root.clearDraft() }
                        }
                    }
                    Rectangle {
                        visible: root.reviewing
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 0
                        radius: 8; color: "#242424"; border.color: "#515151"
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: root.compactLayout ? 6 : 8
                            spacing: 6
                            ScrollView {
                                id: reviewScroll
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                contentWidth: availableWidth
                                contentHeight: reviewDetails.implicitHeight
                                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                                ColumnLayout {
                                    id: reviewDetails
                                    width: reviewScroll.availableWidth
                                    height: implicitHeight
                                    spacing: 5
                                    Text { Layout.fillWidth: true; text: root.preview ? "Account: " + (root.preview.mode === "demo" ? "Synthetic" : root.preview.account || "Default") : ""; color: root.muted; textFormat: Text.PlainText; font.pixelSize: 11; wrapMode: Text.Wrap }
                                    Text { Layout.fillWidth: true; text: root.preview ? "To: " + root.preview.title + " (" + root.preview.jid + ")" : ""; color: root.themeText; textFormat: Text.PlainText; font.pixelSize: 11; wrapMode: Text.Wrap }
                                    TextArea {
                                        Layout.fillWidth: true
                                        text: root.preview ? root.preview.body : ""
                                        readOnly: true
                                        textFormat: TextEdit.PlainText
                                        wrapMode: TextEdit.Wrap
                                        color: root.themeText
                                        font.pixelSize: 12
                                        selectByMouse: true
                                    }
                                }
                            }
                            Text { Layout.fillWidth: true; text: "Preview only; remote sending is not available."; color: root.muted; font.pixelSize: 10; wrapMode: Text.Wrap }
                            RowLayout {
                                Layout.fillWidth: true
                                DuxButton {
                                    id: reviewEdit
                                    text: "Edit"
                                    enabled: !root.busy
                                    onClicked: {
                                        if (!root.reviewing) return
                                        const hostWindow = root.Window.window
                                        root.preview = null
                                        root.focusComposer(root.reviewCursorPosition, hostWindow)
                                    }
                                }
                                DuxButton {
                                    text: "Simulate send"
                                    visible: root.accountMode === "demo"
                                    enabled: root.canSimulate
                                    onClicked: {
                                        const hostWindow = root.Window.window
                                        if (root.simulateSend()) root.focusComposer(0, hostWindow)
                                    }
                                }
                            }
                        }
                    }
                    Text { Layout.fillWidth: true; text: "Remote sends and read receipts are disabled."; color: root.muted; font.pixelSize: 10; wrapMode: Text.Wrap }
                }
            }
        }
    }
}

