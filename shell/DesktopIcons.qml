// 바탕화면 아이콘: 바탕화면 폴더의 내용을 오른쪽 위부터 세로로 배치
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: desk
    property string path: ""
    property var entries: []
    property string last: ""
    property string selected: ""
    property string menuFor: ""
    property point menuAt: Qt.point(0, 0)
    readonly property int cellW: 100
    readonly property int cellH: 108
    readonly property int perColumn: Math.max(1, Math.floor(height / cellH))

    function full(name) { return path + "/" + name }
    function open(entry) {
        if (entry[1]) Quickshell.execDetached(["torii-ctl", "files", full(entry[0])])
        else Quickshell.execDetached(["xdg-open", full(entry[0])])
    }

    Process {
        running: true
        command: ["torii-fs", "desktop"]
        stdout: StdioCollector { onStreamFinished: { desk.path = text.trim(); list.running = true } }
    }
    Process {
        id: list
        command: ["torii-fs", "list", desk.path, "0"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === desk.last) return
                try { desk.entries = JSON.parse(text).items; desk.last = text } catch (e) {}
            }
        }
    }
    Process { id: trash; onExited: list.running = true }
    Timer { interval: 1500; running: desk.path !== ""; repeat: true; onTriggered: if (!list.running) list.running = true }

    MouseArea { anchors.fill: parent; onClicked: { desk.selected = ""; desk.menuFor = "" } }

    Repeater {
        model: desk.entries
        Item {
            id: cell
            required property var modelData
            required property int index
            x: desk.width - desk.cellW * (Math.floor(index / desk.perColumn) + 1)
            y: (index % desk.perColumn) * desk.cellH
            width: desk.cellW; height: desk.cellH
            Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 10; color: desk.selected === cell.modelData[0] ? "#55000000" : "transparent" }
            FileIcon { x: (parent.width - 60) / 2; y: 8; width: 60; height: 60; kind: cell.modelData[4]; ext: cell.modelData[5]; path: desk.full(cell.modelData[0]) }
            Text {
                x: 4; y: 72; width: parent.width - 8; height: 32
                text: cell.modelData[0]; color: "white"; style: Text.Outline; styleColor: "#80000000"
                font.pixelSize: 12; wrapMode: Text.WrapAnywhere; maximumLineCount: 2; elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter; textFormat: Text.PlainText
            }
            MouseArea {
                anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => {
                    desk.selected = cell.modelData[0]
                    desk.menuFor = e.button === Qt.RightButton ? cell.modelData[0] : ""
                    desk.menuAt = mapToItem(desk, e.x, e.y)
                }
                onDoubleClicked: e => { if (e.button === Qt.LeftButton) desk.open(cell.modelData) }
            }
        }
    }

    Rectangle {
        visible: desk.menuFor !== ""
        x: Math.min(desk.menuAt.x, desk.width - width); y: Math.min(desk.menuAt.y, desk.height - height)
        width: 150; height: 68; radius: 10; color: Theme.background; border.color: Theme.line
        Column {
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: [["open", "열기"], ["trash", "휴지통으로"]]
                Rectangle {
                    required property var modelData
                    width: parent.width; height: 28; radius: 6; color: hit.containsMouse ? Theme.accent : "transparent"
                    Label { x: 8; height: 28; text: parent.modelData[1]; color: hit.containsMouse ? "#17122a" : Theme.text }
                    MouseArea {
                        id: hit
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            const name = desk.menuFor
                            desk.menuFor = ""
                            if (parent.modelData[0] === "open") desk.open(desk.entries.find(e => e[0] === name))
                            else { trash.command = ["torii-fs", "trash", desk.full(name)]; trash.running = true }
                        }
                    }
                }
            }
        }
    }
}
