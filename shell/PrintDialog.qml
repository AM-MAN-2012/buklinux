// 인쇄 창: 사진 뷰어와 PDF 보기 위에 덮어서 띄움
import QtQuick
import Quickshell
import Quickshell.Io

Rectangle {
    id: dialog
    anchors.fill: parent
    visible: false
    color: "#b0000000"
    z: 10

    property string file: ""
    property int pages: 1          // PDF 쪽 수 (사진은 1)
    property int current: 1
    property int turn: 0
    property var printers: []
    property string printer: ""
    property int copies: 1
    property string color_: "color"
    property string sides: "one"
    property string range: "all"
    property string message: ""
    property bool loading: false

    function show(path, total, page, rotation) {
        file = path; pages = Math.max(1, total); current = page; turn = rotation
        copies = 1; range = "all"; message = ""; typed.text = ""
        loading = true; visible = true; list.running = true
        forceActiveFocus()
    }
    function sendPrint() {
        if (job.running || !printer) return
        const which = range === "now" ? String(current) : range === "some" ? typed.text.replace(/\s/g, "") : "-"
        if (range === "some" && !which) { message = "쪽 번호를 적어 주세요."; return }
        message = ""
        job.command = ["torii-print", printer, String(copies), color_, sides, which, String(turn), file]
        job.running = true
    }

    Keys.onEscapePressed: visible = false
    // 뒤의 화면이 눌리지 않게 막음
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: e => e.accepted = true }

    Process {
        id: list
        command: ["sh", "-c", "export LC_ALL=C; lpstat -d 2>/dev/null | sed -n 's/^system default destination: //p' | grep . || echo; lpstat -e 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n"), found = l.slice(1).filter(p => p)
                dialog.printers = found
                dialog.printer = found.includes(dialog.printer) ? dialog.printer : found.includes(l[0]) ? l[0] : found[0] || ""
                dialog.loading = false
            }
        }
    }
    Process {
        id: job
        stderr: StdioCollector { id: errors }
        onExited: code => dialog.message = code === 0 ? "인쇄를 보냈어요." : errors.text.trim() || "인쇄를 보내지 못했어요."
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(440, parent.width - 24); height: Math.min(form.implicitHeight + 32, parent.height - 16)
        radius: 12; color: Theme.background; border.color: Theme.line
        Flickable {
            anchors { fill: parent; margins: 16 }
            clip: true; contentHeight: form.implicitHeight; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: form
                width: parent.width; spacing: 10
                Label { text: "인쇄"; font.weight: Font.Bold; font.pixelSize: 16 }
                Label { width: parent.width; elide: Text.ElideMiddle; color: Theme.textDim; text: dialog.file.split("/").pop() }

                Label { visible: !dialog.loading && !dialog.printer; width: parent.width; wrapMode: Text.WordWrap; text: "쓸 수 있는 프린터가 없어요. 설정에서 인쇄 기능을 켜 주세요." }
                PillButton { visible: !dialog.loading && !dialog.printer; text: "프린터 설정 열기"; onClicked: { dialog.visible = false; Ui.openSettings(14) } }

                Column {
                    visible: dialog.printer !== ""
                    width: parent.width; spacing: 8
                    Choice { label: "프린터"; options: dialog.printers.map(p => [p, p]); value: dialog.printer; onChosen: v => dialog.printer = v }
                    Item {
                        width: parent.width; height: 30
                        Label { height: 30; text: "매수" }
                        Row {
                            anchors.right: parent.right; spacing: 10
                            PillButton { text: "−"; onClicked: dialog.copies = Math.max(1, dialog.copies - 1) }
                            Label { width: 30; height: 28; horizontalAlignment: Text.AlignHCenter; text: dialog.copies }
                            PillButton { text: "+"; onClicked: dialog.copies = Math.min(99, dialog.copies + 1) }
                        }
                    }
                    Choice { label: "색"; options: [["color", "컬러"], ["gray", "흑백"]]; value: dialog.color_; onChosen: v => dialog.color_ = v }
                    Choice { visible: dialog.pages > 1; label: "쪽"; options: [["all", "전체 (" + dialog.pages + "쪽)"], ["now", "지금 쪽 (" + dialog.current + ")"], ["some", "직접 적기"]]; value: dialog.range; onChosen: v => dialog.range = v }
                    Rectangle {
                        visible: dialog.pages > 1 && dialog.range === "some"
                        width: parent.width; height: 30; radius: 6; color: Theme.raised
                        TextInput { id: typed; anchors { fill: parent; leftMargin: 10; rightMargin: 10 } verticalAlignment: TextInput.AlignVCenter; color: Theme.text; clip: true; onAccepted: dialog.sendPrint() }
                        Label { x: 10; height: 30; visible: !typed.text; text: "예: 1-3,5"; color: Theme.textDim }
                    }
                    Choice { visible: dialog.pages > 1; label: "양면"; options: [["one", "단면"], ["two", "양면"]]; value: dialog.sides; onChosen: v => dialog.sides = v }
                }
                Label { visible: dialog.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: dialog.message; font.pixelSize: 11 }
                Row {
                    anchors.right: parent.right; spacing: 8
                    PillButton { text: "닫기"; onClicked: dialog.visible = false }
                    PillButton { visible: dialog.printer !== ""; primary: true; text: job.running ? "보내는 중…" : "인쇄"; onClicked: dialog.sendPrint() }
                }
            }
        }
    }
}
