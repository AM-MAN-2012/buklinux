// 클립보드 기록 (Super+V). 누르면 다시 복사됨
import QtQuick
import Quickshell
import Quickshell.Io

Overlay {
    id: panel
    name: "clip"
    property var items: []
    readonly property var shown: items.filter(i => i.toLowerCase().includes(search.text.toLowerCase()))

    function reload() { list.running = false; list.running = true }
    function pick(line) {
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | cliphist decode | wl-copy", "sh", line])
        Ui.close()
    }
    function remove(line) {
        edit.command = ["sh", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "sh", line]
        edit.running = true
    }
    onVisibleChanged: if (visible) { search.text = ""; reload(); search.forceActiveFocus() }

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector { onStreamFinished: panel.items = text.split("\n").filter(l => l !== "").slice(0, 100) }
    }
    Process { id: edit; onExited: panel.reload() }

    Rectangle {
        anchors.centerIn: parent
        width: 460; height: 480
        radius: Theme.radius + 4
        color: Theme.panel; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Column {
            x: 14; y: 14; width: parent.width - 28; spacing: 10
            Label { text: "클립보드"; font.weight: Font.Bold; font.pixelSize: 16 }
            Toggle { label: "복사한 것 기록하기"; note: "암호를 복사했다면 모두 지우기를 눌러 주세요"; checked: Theme.clipHistory; onChanged: v => Theme.set("clipHistory", v) }
            Rectangle {
                width: parent.width; height: 32; radius: 8; color: Theme.raised
                TextInput {
                    id: search
                    x: 10; width: parent.width - 20; height: parent.height; clip: true
                    verticalAlignment: TextInput.AlignVCenter; color: Theme.text
                    font { family: Theme.font; pixelSize: 13 }
                    onAccepted: if (panel.shown.length) panel.pick(panel.shown[0])
                    Label { anchors.fill: parent; visible: search.text === "" && search.preeditText === ""; text: "검색"; color: Theme.textDim }
                }
            }
        }
        ListView {
            id: view
            anchors { fill: parent; topMargin: 142; leftMargin: 14; rightMargin: 14; bottomMargin: 52 }
            clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
            model: panel.shown
            delegate: Rectangle {
                id: entry
                required property string modelData
                readonly property string preview: modelData.slice(modelData.indexOf("\t") + 1)
                width: view.width; height: 40; radius: 8
                color: hover.containsMouse ? Theme.line : Theme.raised
                MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: panel.pick(entry.modelData) }
                Label {
                    x: 10; height: 40; width: parent.width - 44; elide: Text.ElideRight; textFormat: Text.PlainText
                    text: entry.preview.startsWith("[[ binary data") ? "🖼 그림 " + entry.preview.replace(/^\[\[ binary data |\]\]$/g, "") : entry.preview
                }
                Label {
                    anchors { right: parent.right; rightMargin: 12 }
                    height: 40; text: "✕"; color: Theme.textDim
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: panel.remove(entry.modelData) }
                }
            }
        }
        Label { anchors.centerIn: view; visible: panel.shown.length === 0; text: "기록이 없어요."; color: Theme.textDim }
        PillButton {
            anchors { right: parent.right; bottom: parent.bottom; margins: 14 }
            text: "모두 지우기"
            onClicked: { edit.command = ["cliphist", "wipe"]; edit.running = true }
        }
    }
}
