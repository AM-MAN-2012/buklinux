// PDF 보기. 보이는 쪽만 poppler 로 그림
import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    visible: false
    title: "PDF"
    implicitWidth: 820; implicitHeight: 720
    minimumSize: Qt.size(420, 320)
    color: "#0f0c1a"

    property string path: ""
    property int pages: 0
    property real zoom: 1
    property real ratio: 1.414      // 높이 ÷ 너비
    property string message: ""
    readonly property string cache: Quickshell.env("XDG_RUNTIME_DIR") + "/torii-pdf"
    readonly property int pageWidth: Math.round(Math.max(200, Math.min(width - 40, 900)) * zoom)

    function open(where) {
        visible = false
        Qt.callLater(() => {
            visible = true
            if (where) show(where)
            else if (!path && !picker.running) picker.running = true
            keys.forceActiveFocus()
        })
    }
    function show(where) {
        printer.visible = false
        path = where; pages = 0; zoom = 1; message = ""
        info.running = false
        info.command = ["pdfinfo", where]
        Qt.callLater(() => info.running = true)
    }
    function pageNow() { return Math.max(1, view.indexAt(view.width / 2, view.contentY + view.height / 2) + 1) }
    function askPrint() { if (pages > 0) printer.show(path, pages, pageNow(), 0) }
    function scale(f) { zoom = Math.max(0.5, Math.min(3, zoom * f)) }

    Process {
        id: info
        environment: ({ "LC_ALL": "C.UTF-8" })
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.match(/^Pages:\s+(\d+)/m)
                const s = text.match(/^Page size:\s+([\d.]+) x ([\d.]+)/m)
                if (s) win.ratio = s[2] / s[1]
                win.pages = n ? Number(n[1]) : 0
                view.positionViewAtBeginning()
            }
        }
        onExited: code => { if (code !== 0) win.message = "PDF를 열 수 없어요. 암호가 걸렸거나 손상된 파일일 수 있어요." }
    }
    Process {
        id: picker
        command: ["sh", "-c", "exec zenity --file-selection --title='PDF 선택' --filename=\"$HOME/\" --file-filter='PDF | *.pdf *.PDF'"]
        stdout: StdioCollector { onStreamFinished: { const p = text.replace(/\n$/, ""); if (p) win.show(p) } }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const step = view.height * 0.85
            if (event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier)) win.askPrint()
            else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) win.scale(1.2)
            else if (event.key === Qt.Key_Minus) win.scale(1 / 1.2)
            else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_Space) view.contentY = Math.min(view.contentY + step, view.originY + Math.max(0, view.contentHeight - view.height))
            else if (event.key === Qt.Key_PageUp) view.contentY = Math.max(view.originY, view.contentY - step)
            else return
            event.accepted = true
        }
        Rectangle {
            id: head
            width: parent.width; height: 40; color: Theme.panel
            Row {
                x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                PillButton { text: "열기"; onClicked: picker.running = true }
                PillButton { text: "−"; onClicked: win.scale(1 / 1.2) }
                PillButton { text: Math.round(win.zoom * 100) + "%"; onClicked: win.zoom = 1 }
                PillButton { text: "+"; onClicked: win.scale(1.2) }
                PillButton { text: "인쇄"; visible: win.pages > 0; onClicked: win.askPrint() }
                Label { height: 28; text: win.pages ? Math.max(1, view.indexAt(view.width / 2, view.contentY + view.height / 2) + 1) + " / " + win.pages + "쪽" : ""; color: Theme.textDim }
                Label { height: 28; width: Math.max(0, win.width - 420); elide: Text.ElideMiddle; text: win.path.split("/").pop() }
            }
        }
        ListView {
            id: view
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom }
            clip: true; spacing: 12; cacheBuffer: 1200
            contentWidth: Math.max(width, win.pageWidth + 20)
            flickableDirection: Flickable.HorizontalAndVerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            model: win.pages
            // ListView 가 x 를 0 으로 두므로, 한 줄 안에서 가운데에 놓음
            delegate: Item {
                required property int index
                width: view.contentWidth; height: sheet.height
                Rectangle {
                id: sheet
                readonly property int index: parent.index
                readonly property string prefix: win.cache + "/" + Qt.md5(win.path) + "-" + index + "-" + win.pageWidth
                property string ready: ""
                width: win.pageWidth; height: Math.round(win.pageWidth * win.ratio)
                anchors.horizontalCenter: parent.horizontalCenter
                color: "white"
                function render() {
                    ready = ""
                    draw.running = false
                    draw.command = ["sh", "-c", "mkdir -p -m 700 \"$1\" && { [ -s \"$2.png\" ] || pdftoppm -f \"$3\" -l \"$3\" -singlefile -png -scale-to-x \"$4\" -scale-to-y -1 \"$5\" \"$2\"; }",
                        "sh", win.cache, prefix, String(index + 1), String(win.pageWidth), win.path]
                    later.restart()
                }
                onPrefixChanged: render()
                Component.onCompleted: render()
                Timer { id: later; interval: 60; onTriggered: draw.running = true }
                Process { id: draw; onExited: code => { if (code === 0) sheet.ready = Theme.fileUrl(sheet.prefix + ".png") } }
                Image { anchors.fill: parent; source: sheet.ready; fillMode: Image.PreserveAspectFit; asynchronous: true }
                }
            }
        }
        Label { anchors.centerIn: parent; visible: win.message !== ""; text: win.message; color: Theme.textDim }
    }

    PrintDialog { id: printer; onVisibleChanged: if (!visible) keys.forceActiveFocus() }
}
