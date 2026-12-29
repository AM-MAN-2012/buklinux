import QtQuick

Rectangle {
    id: pill
    property string text: ""
    property bool primary: false
    signal clicked()
    implicitWidth: label.implicitWidth + 24
    implicitHeight: 28
    radius: 8
    color: primary ? Theme.accent : area.containsMouse ? Theme.line : Theme.raised
    Label { id: label; anchors.centerIn: parent; text: pill.text; color: pill.primary ? "#17122a" : Theme.text }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: pill.clicked() }
}
