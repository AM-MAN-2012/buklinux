// 메모장
import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    visible: false
    title: "메모장"
    implicitWidth: 720; implicitHeight: 520
    minimumSize: Qt.size(420, 300)
    color: Theme.background

    property string path: ""
    property string encoding: "utf-8"
    property string newline: "lf"
    property string saved: ""
    property string message: ""
    property string next: ""        // 저장 안 한 글이 있을 때 다음에 할 일
    property bool asking: false
    property int size: 14
    readonly property bool dirty: edit.text !== saved
    readonly property string name: path ? path.split("/").pop() : "새 메모"

    function open(where) {
        visible = false
        Qt.callLater(() => {
            visible = true
            if (where && where !== path) request("open:" + where)
            edit.forceActiveFocus()
        })
    }
    // 새 글·열기 전에 저장 안 한 내용이 있으면 먼저 물어봄
    function request(action) {
        next = action
        if (dirty) asking = true; else proceed()
    }
    function proceed() {
        const action = next
        next = ""; asking = false; message = ""
        if (action === "new") { path = ""; encoding = "utf-8"; newline = "lf"; saved = ""; edit.text = "" }
        else if (action === "pick") { if (!picker.running) { picker.saving = false; picker.running = true } }
        else if (action.startsWith("open:")) { load.command = ["torii-text", "read", action.slice(5)]; load.running = true }
    }
    function save() {
        if (writer.running) return
        if (!path) { saveAs(); return }
        writer.content = edit.text
        writer.command = ["torii-text", "write", path, encoding, newline]
        writer.stdinEnabled = true
        writer.running = true
    }
    function saveAs() { if (!picker.running) { picker.saving = true; picker.running = true } }

    Process {
        id: load
        stdout: StdioCollector {
            onStreamFinished: {
                let d
                try { d = JSON.parse(text) } catch (e) { return }
                if (d.error) { win.message = d.error; return }
                win.path = d.path; win.encoding = d.encoding; win.newline = d.newline
                edit.text = d.text; win.saved = edit.text
                edit.cursorPosition = 0; flick.contentY = 0
            }
        }
    }
    Process {
        id: writer
        property string content: ""
        onStarted: { write(content); stdinEnabled = false }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (code !== 0) { win.message = errors.text.trim().split("\n").pop(); win.next = ""; return }
            win.saved = content; win.message = "저장했어요."
            if (win.next) win.proceed()
        }
    }
    Process {
        id: picker
        property bool saving: false
        command: ["zenity", "--file-selection", "--title=" + (saving ? "다른 이름으로 저장" : "열기"),
                  "--filename=" + (win.path || Quickshell.env("HOME") + "/" + (saving ? "메모.txt" : ""))].concat(saving ? ["--save"] : [])
        stdout: StdioCollector { id: picked }
        onExited: code => {
            const p = picked.text.replace(/\n$/, "")
            if (code !== 0 || !p) { win.next = ""; return }
            if (saving) { win.path = p; win.save() }
            else { win.next = "open:" + p; win.proceed() }
        }
    }

    Row {
        id: tools
        x: 10; y: 8; spacing: 6
        PillButton { text: "새 메모"; onClicked: win.request("new") }
        PillButton { text: "열기"; onClicked: win.request("pick") }
        PillButton { text: "저장"; primary: win.dirty; onClicked: win.save() }
        PillButton { text: "다른 이름으로"; onClicked: win.saveAs() }
        PillButton { text: "가"; onClicked: win.size = Math.max(10, win.size - 2) }
        PillButton { text: "가+"; onClicked: win.size = Math.min(32, win.size + 2) }
    }

    Flickable {
        id: flick
        anchors { left: parent.left; right: parent.right; top: tools.bottom; bottom: status.top; margins: 10 }
        contentWidth: width; contentHeight: Math.max(height, edit.contentHeight + 8)
        clip: true; boundsBehavior: Flickable.StopAtBounds
        function follow(r) {
            if (r.y < contentY) contentY = r.y
            else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height
        }
        TextEdit {
            id: edit
            width: flick.width; height: flick.contentHeight
            color: Theme.text; font.family: Theme.font; font.pixelSize: win.size
            wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText
            selectByMouse: true; selectionColor: Theme.accent; selectedTextColor: "#17122a"
            persistentSelection: true
            onCursorRectangleChanged: flick.follow(cursorRectangle)
            Keys.onPressed: e => {
                if (!(e.modifiers & Qt.ControlModifier)) return
                if (e.key === Qt.Key_S) { if (e.modifiers & Qt.ShiftModifier) win.saveAs(); else win.save() }
                else if (e.key === Qt.Key_O) win.request("pick")
                else if (e.key === Qt.Key_N) win.request("new")
                else return
                e.accepted = true
            }
        }
    }

    Item {
        id: status
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12; rightMargin: 12 }
        height: 26
        Label { height: 26; width: parent.width - 180; color: Theme.textDim; font.pixelSize: 11; text: (win.dirty ? "● " : "") + win.name + (win.message ? "  —  " + win.message : "") }
        Label { anchors.right: parent.right; height: 26; color: Theme.textDim; font.pixelSize: 11; text: edit.length + "자 · " + (win.encoding === "cp949" ? "CP949" : "UTF-8") }
    }

    Rectangle {
        visible: win.asking
        anchors.centerIn: parent
        width: 340; height: 100; radius: 14
        color: Theme.background; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Label { x: 16; y: 14; height: 22; width: parent.width - 32; font.weight: Font.Bold; text: "“" + win.name + "” 을(를) 저장할까요?" }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 16; y: 56; spacing: 8
            PillButton { text: "취소"; onClicked: { win.asking = false; win.next = "" } }
            PillButton { text: "저장 안 함"; onClicked: { win.saved = edit.text; win.proceed() } }
            PillButton { text: "저장"; primary: true; onClicked: { win.asking = false; win.save() } }
        }
    }
}
