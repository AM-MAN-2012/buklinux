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
    Item {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: 44; height: 24
        Image { anchors.fill: parent; sourceSize: Qt.size(88, 48); mipmap: true; source: "icons/toggle-off.png"; opacity: toggle.checked ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 120 } } }
        Image { anchors.fill: parent; sourceSize: Qt.size(88, 48); mipmap: true; source: "icons/toggle-on.png"; opacity: toggle.checked ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
        MouseArea { anchors.fill: parent; onClicked: toggle.changed(!toggle.checked) }
    }
}
