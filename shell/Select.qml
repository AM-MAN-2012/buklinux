// 윈도우 설정 같은 드롭다운 (목록은 바로 아래에 펼쳐짐)
import QtQuick

Column {
    id: select
    property var options: []      // [[값, 이름], ...]
    property string value: ""
    property bool open: false
    signal chosen(string value)
    width: 220
    spacing: 4
    onVisibleChanged: open = false

    Rectangle {
        width: parent.width; height: 32; radius: 6
        color: head.containsMouse ? Theme.line : Theme.raised
        border.color: Theme.line
        Label {
            x: 12; height: 32; width: parent.width - 40
            text: { const o = select.options.find(o => o[0] === select.value); return o ? o[1] : "선택" }
        }
        Label { anchors.right: parent.right; anchors.rightMargin: 12; height: 32; text: select.open ? "▴" : "▾" }
        MouseArea { id: head; anchors.fill: parent; hoverEnabled: true; onClicked: select.open = !select.open }
    }
    Rectangle {
        visible: select.open
        width: parent.width; height: list.height + 8; radius: 8
        color: Theme.raised; border.color: Theme.line
        Column {
            id: list
            x: 4; y: 4; width: parent.width - 8
            Repeater {
                model: select.options
                Rectangle {
                    required property var modelData
                    width: list.width; height: 30; radius: 5
                    color: area.containsMouse ? Theme.line : "transparent"
                    Label { x: 8; height: 30; text: parent.modelData[1]; color: parent.modelData[0] === select.value ? Theme.accent : Theme.text }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { select.open = false; select.chosen(parent.modelData[0]) } }
                }
            }
        }
    }
}
