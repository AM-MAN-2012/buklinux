// 왼쪽 설명, 오른쪽 켬/끔 스위치
import QtQuick

Item {
    id: toggle
    property string label: ""
    property string note: ""
    property bool checked: false
    signal changed(bool value)
    width: parent ? parent.width : 300
    height: note ? 44 : 30
    Label { height: toggle.note ? 24 : 30; width: parent.width - 60; text: toggle.label }
    Label { y: 22; height: 18; width: parent.width - 60; text: toggle.note; color: Theme.textDim; font.pixelSize: 11 }
    Rectangle {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: 44; height: 24; radius: 12
        color: toggle.checked ? Theme.accent : Theme.line
        Rectangle { y: 2; x: toggle.checked ? 22 : 2; width: 20; height: 20; radius: 10; color: "white"; Behavior on x { NumberAnimation { duration: 120 } } }
        MouseArea { anchors.fill: parent; onClicked: toggle.changed(!toggle.checked) }
    }
}
