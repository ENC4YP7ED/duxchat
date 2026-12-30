//@ pragma UseQApplication
import QtQuick
import QtQuick.Window
import Quickshell
import qs.Common
import qs.Services
import qs.DCommon.Common as DC

ShellRoot {
    Component.onCompleted: {
        DC.Style.theme = Theme; DC.Style.settings = SettingsData
        DC.I18n.backend = I18n; DC.Paths.backend = Paths; DC.Log.backend = Log
    }
    Window {
        id: win
        title: "DuxChat synthetic review focus fixture"
        width: 820; height: 600; visible: true
        Item { id: holder; anchors.fill: parent }
        property var widget: null
        property var panel: null
        property var composer: null
        property var previewButton: null
        property var editButton: null
        property var simulateButton: null
        property int stage: 0
        property int ticks: 0
        readonly property string fixtureDraft: "Local synthetic draft"
        readonly property int initialCaret: 6
        readonly property string typedDraft: fixtureDraft.slice(0,initialCaret) + "x" + fixtureDraft.slice(initialCaret)
        function findItem(item, test) {
            if (test(item)) return item
            const children = item.children || []
            for (let i=0; i<children.length; i++) {
                const child = findItem(children[i], test)
                if (child) return child
            }
            return null
        }
        function fail(reason) { console.error("REVIEW_FOCUS_FAIL " + reason); Qt.exit(1) }
        function locateButtons() {
            composer = findItem(panel, i => i.placeholderText === "Write a draft (local only)" && i.cursorPosition !== undefined)
            previewButton = findItem(panel, i => i.text === "Preview" && !!i.clicked)
            editButton = findItem(panel, i => i.text === "Edit" && !!i.clicked)
            simulateButton = findItem(panel, i => i.text === "Simulate send" && !!i.clicked)
            return !!composer && !!previewButton && !!editButton && !!simulateButton
        }
        function focusLabel() {
            return composer.activeFocus ? "composer" : previewButton.activeFocus ? "preview" :
                   editButton.activeFocus ? "edit" : simulateButton.activeFocus ? "simulate" :
                   win.activeFocusItem ? "other" : "none"
        }
        Timer {
            interval: 60; repeat: true; running: true
            onTriggered: {
                if (++win.ticks > 180) { win.fail("timeout state " + win.stage); return }
                if (win.stage === 0) {
                    const p = PluginService.availablePlugins["duxChat"]
                    if (!p || !ShellVersionService.semverVersion) return
                    if (p.version !== Quickshell.env("DUXCHAT_FIXTURE_VERSION") || p.icon !== "forum" ||
                        p.source !== "user" || !PluginService.checkPluginCompatibility(p.requires_dms) ||
                        !PluginService.enablePlugin("duxChat")) { win.fail("native loader"); return }
                    win.widget = PluginService.getWidgetComponents()["duxChat"].createObject(holder,{pluginId:"duxChat",pluginService:PluginService})
                    const panelHost = Qt.createQmlObject('import QtQuick; Item { x: 30; y: 30; width: 700; height: 540 }',holder)
                    win.panel = win.widget.popoutContent.createObject(panelHost)
                    if (!win.panel || win.panel.accountMode || !win.locateButtons()) { win.fail("panel"); return }
                    win.panel.selectMode("demo",""); win.stage++
                } else if (win.stage === 1 && !win.panel.busy && win.panel.chats.length === 2) {
                    win.panel.selectedChat = win.panel.chats[0].jid
                    win.panel.selectedTitle = win.panel.chats[0].name
                    win.panel.execute("messages",win.panel.selectedChat); win.stage++
                } else if (win.stage === 2 && !win.panel.busy && win.panel.messages.length === 2) {
                    win.panel.draftText = win.fixtureDraft
                    win.composer.cursorPosition = win.initialCaret
                    win.previewButton.forceActiveFocus(); win.stage++
                } else if (win.stage === 3 && win.previewButton.activeFocus) {
                    console.info("REVIEW_FOCUS_READY preview button"); win.stage++
                } else if (win.stage === 4 && win.panel.preview) {
                    console.info("REVIEW_FOCUS_AFTER_PREVIEW " + win.focusLabel())
                    if (!win.editButton.activeFocus || win.simulateButton.activeFocus || win.panel.preview.body !== win.fixtureDraft) {
                        win.fail("keyboard preview does not hand focus to safe Edit action"); return
                    }
                    console.info("REVIEW_FOCUS_EDIT_READY"); win.stage++
                } else if (win.stage === 5 && !win.panel.preview) {
                    console.info("REVIEW_FOCUS_AFTER_EDIT " + win.focusLabel())
                    if (!win.composer.activeFocus || win.composer.cursorPosition !== win.initialCaret ||
                        win.panel.draftText !== win.fixtureDraft || win.panel.messages.length !== 2) {
                        win.fail("Edit did not restore composer/caret"); return
                    }
                    console.info("REVIEW_FOCUS_CARET_READY"); win.stage++
                } else if (win.stage === 6 && win.panel.draftText === win.typedDraft) {
                    if (!win.composer.activeFocus || win.composer.cursorPosition !== win.initialCaret+1) {
                        win.fail("continued typing/caret"); return
                    }
                    win.previewButton.forceActiveFocus(); win.stage++
                } else if (win.stage === 7 && win.previewButton.activeFocus) {
                    console.info("REVIEW_FOCUS_REOPEN_READY"); win.stage++
                } else if (win.stage === 8 && win.panel.preview) {
                    if (!win.editButton.activeFocus || win.panel.preview.body !== win.typedDraft) { win.fail("reopened review focus"); return }
                    console.info("REVIEW_FOCUS_SAFE_REOPEN"); win.stage++
                } else if (win.stage === 9 && win.simulateButton.activeFocus) {
                    console.info("REVIEW_FOCUS_CONFIRM_READY"); win.stage++
                } else if (win.stage === 10 && !win.panel.preview && win.panel.messages.length === 3) {
                    console.info("REVIEW_FOCUS_AFTER_SIMULATION " + win.focusLabel())
                    if (!win.composer.activeFocus || win.composer.cursorPosition !== 0 ||
                        win.panel.draftText || win.panel.messages[2].body !== win.typedDraft || win.panel.simulateSend()) {
                        win.fail("focus or state after synthetic confirmation"); return
                    }
                    console.info("REVIEW_FOCUS_PASS keyboard Preview, Edit, type at caret, re-preview, Tab to Simulate, next draft focus")
                    Qt.exit(0)
                }
            }
        }
    }
}
