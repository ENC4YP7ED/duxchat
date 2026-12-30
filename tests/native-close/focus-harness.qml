//@ pragma UseQApplication
import QtQuick
import QtQuick.Window
import QtQuick.Controls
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
        Button { id: outside; text: "Outside fixture"; anchors.bottom: parent.bottom; visible: true }
        property var pop: null
        property var wrapper: null
        property int closed: 0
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
                    win.pop = win.findItem(win.widget, i => i.pluginContent !== undefined && i.popoutClosed !== undefined)
                    if (!win.pop || win.pop.screen !== null) { win.fail("native PluginPopout fallback unavailable"); return }
                    win.pop.popoutClosed.connect(function() { win.closed++ })
                    win.pop.shouldBeVisible = true
                    win.wrapper = win.pop.content.createObject(panelHost)
                    win.wrapper.width = 700
                    win.panel = win.findItem(win.wrapper, i => i.accountMode !== undefined && i.selectMode !== undefined)
                    if (!win.panel) { win.fail("native wrapper loader not ready"); return }
                    if (win.panel.accountMode || !win.locateButtons()) { win.fail("panel"); return }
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
                } else if (win.stage === 5 && win.closed === 1) {
                    if (win.pop.shouldBeVisible || win.panel.messages.length !== 2 ||
                        win.panel.draftText !== win.fixtureDraft) { win.fail("Escape altered draft/messages or did not close"); return }
                    console.info("REVIEW_CLOSE_ESCAPE_PASS native PluginPopout fallback close; draft and rows unchanged")
                    win.wrapper.visible = false
                    outside.forceActiveFocus()
                    win.stage++
                } else if (win.stage === 6 && outside.activeFocus) {
                    if (win.simulateButton.activeFocus || win.composer.activeFocus || win.panel.messages.length !== 2) {
                        win.fail("closed content stole outside focus"); return
                    }
                    console.info("REVIEW_CLOSE_OUTSIDE_PASS controlled outside focus retained")
                    win.wrapper.visible = true
                    win.pop.shouldBeVisible = true
                    win.stage++
                } else if (win.stage === 7 && win.wrapper.activeFocus) {
                    if (win.simulateButton.activeFocus || win.panel.messages.length !== 2) {
                        win.fail("reopened wrapper selected Simulate"); return
                    }
                    console.info("REVIEW_CLOSE_REOPEN_READY actual native wrapper active focus")
                    win.stage++
                } else if (win.stage === 8 && win.closed === 2) {
                    if (win.pop.shouldBeVisible || win.panel.messages.length !== 2 || win.panel.draftText !== win.fixtureDraft) {
                        win.fail("second Escape changed state"); return
                    }
                    console.info("REVIEW_CLOSE_PASS two native fallback closes; zero synthetic sends")
                    Qt.exit(0)
                }
            }
        }
    }
}
