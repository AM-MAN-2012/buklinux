// 한 줄 입력칸
import QtQuick

Rectangle {
    id: field
    property string hint: ""
    property bool secret: false
    property alias text: input.text
    signal accepted()
    width: 220; height: 32; radius: 6; color: Theme.raised; border.color: Theme.line
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.text
        font { family: Theme.font; pixelSize: 13 }
        echoMode: field.secret ? TextInput.Password : TextInput.Normal
        activeFocusOnTab: true
        onAccepted: field.accepted()
    }
    Label { x: 10; height: 32; width: parent.width - 20; visible: !input.text && !input.preeditText; text: field.hint; color: Theme.textDim }
}
