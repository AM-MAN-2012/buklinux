// 왼쪽 설명, 오른쪽 드롭다운
import QtQuick

Item {
    id: choice
    property string label: ""
    property var options: []
    property string value: ""
    signal chosen(string value)
    width: parent ? parent.width : 300
    height: Math.max(32, select.height)
    z: select.open ? 2 : 0
    Label { height: 32; width: parent.width - 240; text: choice.label }
    Select { id: select; anchors.right: parent.right; options: choice.options; value: choice.value; onChosen: v => choice.chosen(v) }
}
