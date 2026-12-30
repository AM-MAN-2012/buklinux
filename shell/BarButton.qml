import QtQuick

Rectangle {
    id: button
    default property alias content: row.data
    property bool active: false
    signal clicked()
    signal rightClicked()
    implicitWidth: row.implicitWidth + 16
    implicitHeight: 24
    radius: 6
    color: active || area.containsMouse ? Theme.line : "transparent"
    Row { id: row; anchors.centerIn: parent; spacing: 8 }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => { if (e.button === Qt.RightButton) button.rightClicked(); else button.clicked() } }
}
