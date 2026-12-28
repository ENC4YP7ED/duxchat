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
        title: "DuxChat synthetic layout fixture"
        width: 900; height: 650; visible: true
        Item { id: holder; anchors.fill: parent }
        property var widget: null
        property var panel: null
        property var panelHost: null
        property int stage: 0
        property int ticks: 0
        property int failures: 0
        readonly property string fixtureDraft: "Synthetic preview content only. No account data.\n".repeat(34)
        property var reviewScroll: null

        function findItem(item, test) {
            if (test(item)) return item
            const children = item.children || []
            for (let i=0; i<children.length; i++) {
                const child = findItem(children[i], test)
                if (child) return child
            }
            return null
        }
        function bounds(item) {
            if (!item || !item.visible) return null
            const p = item.mapToItem(panel,0,0)
            return [Math.round(p.x), Math.round(p.y), Math.round(p.x+item.width), Math.round(p.y+item.height)]
        }
        function check(label, preview) {
            const footer = findItem(panel, i => i.text === "Remote sends and read receipts are disabled.")
            const edit = findItem(panel, i => i.text === "Edit" && !!i.clicked)
            const confirm = findItem(panel, i => i.text === "Simulate send" && !!i.clicked)
            const messages = findItem(panel, i => !!i.positionViewAtIndex && i.model && i.model.length && !!i.model[0].body)
            const footerRect = bounds(footer)
            const editRect = bounds(edit)
            const confirmRect = bounds(confirm)
            const msgRect = bounds(messages)
            const body = preview ? findItem(panel, i => i.readOnly === true && i.text === panel.preview.body) : null
            const scroll = preview ? findItem(panel, i => i.visible && i.contentItem && i.contentItem.contentY !== undefined &&
                                              i.contentHeight > 0 && i.availableHeight > 0 && i.contentWidth > 0) : null
            const scrollRect = bounds(scroll)
            const fits = rect => rect && rect[0] >= 0 && rect[1] >= 0 && rect[2] <= panel.width && rect[3] <= panel.height
            console.info("LAYOUT_MEASURE", label, panel.width, panel.height, JSON.stringify({footer:footerRect,edit:editRect,confirm:confirmRect,messages:msgRect,scroll:scrollRect,scrollContent:scroll ? scroll.contentHeight : 0}))
            if (!fits(footerRect) || (preview && (!fits(editRect) || !fits(confirmRect) || !fits(scrollRect) ||
                    !body || !scroll || scroll.availableHeight < 28 || scroll.contentHeight <= scroll.availableHeight ||
                    panel.preview.body !== panel.draftText)) ||
                (!preview && (!fits(msgRect) || messages.height < 30))) {
                failures++
                console.error("LAYOUT_FAILURE " + label)
            }
        }
        function clickPoint(label, name) {
            const button = findItem(panel, i => i.text === name && !!i.clicked)
            const p = button.mapToItem(win.contentItem, button.width/2, button.height/2)
            console.info(label + " " + Math.round(p.x) + " " + Math.round(p.y))
        }
        function loadDemo() { panel.selectMode("demo","") }
        function selectDemo() {
            panel.selectedChat = panel.chats[0].jid
            panel.selectedTitle = panel.chats[0].name
            panel.execute("messages",panel.selectedChat)
        }
        Timer {
            interval: 70; repeat: true; running: true
            onTriggered: {
                if (++win.ticks > 160) { console.error("LAYOUT_TIMEOUT " + win.stage); Qt.exit(2); return }
                if (win.stage === 0) {
                    const p = PluginService.availablePlugins["duxChat"]
                    if (!p || !ShellVersionService.semverVersion) return
                    if (p.version !== Quickshell.env("DUXCHAT_FIXTURE_VERSION") || p.icon !== "forum" || p.source !== "user" || !PluginService.checkPluginCompatibility(p.requires_dms) ||
                        !PluginService.enablePlugin("duxChat")) { console.error("LAYOUT_LOADER_FAIL"); Qt.exit(2); return }
                    win.widget = PluginService.getWidgetComponents()["duxChat"].createObject(holder,{pluginId:"duxChat",pluginService:PluginService})
                    win.panelHost = Qt.createQmlObject('import QtQuick; Item { x: 30; y: 30; width: 700; height: 540 }',holder)
                    win.panel = win.widget.popoutContent.createObject(win.panelHost)
                    if (!win.panel || win.panel.accountMode || win.panel.width !== 700 || win.panel.height !== 540) { Qt.exit(2); return }
                    win.loadDemo(); win.stage++
                } else if (win.stage === 1 && !win.panel.busy && win.panel.chats.length === 2) {
                    win.selectDemo(); win.stage++
                } else if (win.stage === 2 && !win.panel.busy && win.panel.messages.length === 2) {
                    win.check("popout compose", false)
                    win.panel.draftText = win.fixtureDraft
                    if (!win.panel.previewDraft()) { Qt.exit(2); return }
                    win.stage++
                } else if (win.stage === 3) {
                    win.check("popout preview", true)
                    win.panel.destroy()
                    win.panelHost.width = 600; win.panelHost.height = 440
                    const comp = Qt.createComponent("file:///fixture/config/dms/plugins/duxChat/ui/ChatPanel.qml",Component.PreferSynchronous)
                    if (comp.status !== Component.Ready) { console.error(comp.errorString()); Qt.exit(2); return }
                    win.panel = comp.createObject(win.panelHost,{width:600,height:440,canExpand:false,backendPath:"/fixture/config/dms/plugins/duxChat/backend/adapter.py"})
                    if (!win.panel || win.panel.accountMode || win.panel.width !== 600 || win.panel.height !== 440) { Qt.exit(2); return }
                    win.loadDemo(); win.stage++
                } else if (win.stage === 4 && !win.panel.busy && win.panel.chats.length === 2) {
                    win.selectDemo(); win.stage++
                } else if (win.stage === 5 && !win.panel.busy && win.panel.messages.length === 2) {
                    win.check("minimum window compose", false)
                    win.panel.draftText = win.fixtureDraft
                    if (!win.panel.previewDraft()) { Qt.exit(2); return }
                    win.stage++
                } else if (win.stage === 6) {
                    win.check("minimum window preview", true)
                    if (win.failures > 0) {
                        console.info("LAYOUT_DONE " + win.failures)
                        Qt.exit(1); return
                    }
                    win.reviewScroll = win.findItem(win.panel, i => i.visible && i.contentItem &&
                        i.contentItem.contentY !== undefined && i.contentHeight > i.availableHeight)
                    win.reviewScroll.contentItem.contentY = win.reviewScroll.contentHeight - win.reviewScroll.availableHeight
                    win.stage++
                } else if (win.stage === 7) {
                    const lastOffset = win.reviewScroll.contentHeight - win.reviewScroll.availableHeight
                    if (Math.abs(win.reviewScroll.contentItem.contentY - lastOffset) > 2) {
                        console.error("LAYOUT_FAILURE cannot scroll full draft"); Qt.exit(2); return
                    }
                    win.check("minimum preview scrolled to end", true)
                    win.clickPoint("LAYOUT_EDIT_POINT","Edit"); win.stage++
                } else if (win.stage === 8 && !win.panel.preview) {
                    if (win.panel.draftText !== win.fixtureDraft || win.panel.messages.length !== 2 ||
                        win.panel.selectedChat !== win.panel.chats[0].jid) { console.error("LAYOUT_FAILURE edit did not preserve draft"); Qt.exit(2); return }
                    win.check("minimum compose after Edit", false)
                    if (!win.panel.previewDraft()) { Qt.exit(2); return }
                    win.stage++
                } else if (win.stage === 9) {
                    win.clickPoint("LAYOUT_CONFIRM_POINT","Simulate send"); win.stage++
                } else if (win.stage === 10 && !win.panel.preview && win.panel.messages.length === 3) {
                    if (win.panel.messages[2].body !== win.fixtureDraft || win.panel.draftText ||
                        win.panel.simulateSend()) { console.error("LAYOUT_FAILURE local confirmation"); Qt.exit(2); return }
                    console.info("LAYOUT_CLICK_PASS actual Edit and synthetic confirm; no duplicate")
                    console.info("LAYOUT_DONE " + win.failures)
                    Qt.exit(win.failures > 0 ? 1 : 0)
                }
            }
        }
    }
}
