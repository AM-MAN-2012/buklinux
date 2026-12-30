// 이모지 입력 (Super+.). 누르면 쓰던 창에 입력하고 클립보드에도 복사
// 이름: Unicode CLDR 한국어 주석
import QtQuick
import Quickshell
import Quickshell.Io

Overlay {
    id: panel
    name: "emoji"
    property var groups: []
    property int group: 0
    readonly property var shown: {
        const q = search.text.trim().toLowerCase()
        if (!q) return groups.length ? groups[group].items : []
        const out = []
        for (const g of groups) for (const i of g.items) if (i[1].includes(q) || i[0] === q) out.push(i)
        return out
    }
    function pick(c) {
        Ui.close()
        // 패널이 닫혀 원래 창이 다시 입력을 받은 뒤에 넣음
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy; sleep 0.25; wtype -- \"$1\"", "sh", c])
    }
    onVisibleChanged: if (visible) { search.text = ""; search.forceActiveFocus() }

    FileView {
        path: Qt.resolvedUrl("emoji.json").toString().replace("file://", "")
        blockLoading: true
        onLoaded: panel.groups = JSON.parse(text())
    }

    Rectangle {
        anchors.centerIn: parent
        width: 440; height: 440
        radius: Theme.radius + 4
        color: Theme.panel; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Column {
            x: 14; y: 14; width: parent.width - 28; spacing: 8
            Rectangle {
                width: parent.width; height: 32; radius: 8; color: Theme.raised
                TextInput {
                    id: search
                    x: 10; width: parent.width - 20; height: parent.height; clip: true
                    verticalAlignment: TextInput.AlignVCenter; color: Theme.text
                    font { family: Theme.font; pixelSize: 13 }
                    onAccepted: if (panel.shown.length) panel.pick(panel.shown[0][0])
                    Label { anchors.fill: parent; visible: search.text === "" && search.preeditText === ""; text: "이모지 검색 (예: 웃음, 하트, 고양이)"; color: Theme.textDim }
                }
            }
            Row {
                spacing: 2
                Repeater {
                    model: panel.groups
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: 44; height: 26; radius: 6
                        color: panel.group === index && search.text === "" ? Theme.accent : "transparent"
                        Label { anchors.centerIn: parent; text: parent.modelData.name; font.pixelSize: 11; color: panel.group === parent.index && search.text === "" ? "#17122a" : Theme.textDim }
                        MouseArea { anchors.fill: parent; onClicked: { search.text = ""; panel.group = parent.index; view.positionViewAtBeginning() } }
                    }
                }
            }
        }
        GridView {
            id: view
            anchors { fill: parent; topMargin: 90; leftMargin: 16; rightMargin: 8; bottomMargin: 10 }
            clip: true; cellWidth: 41; cellHeight: 41; boundsBehavior: Flickable.StopAtBounds
            model: panel.shown
            delegate: Rectangle {
                required property var modelData
                width: 40; height: 40; radius: 8
                color: hover.containsMouse ? Theme.line : "transparent"
                Text { anchors.centerIn: parent; text: parent.modelData[0]; font.family: "Noto Color Emoji"; font.pixelSize: 24; textFormat: Text.PlainText }
                MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: panel.pick(parent.modelData[0]) }
            }
        }
        Label { anchors.centerIn: view; visible: panel.shown.length === 0; text: "찾는 이모지가 없어요."; color: Theme.textDim }
    }
}
