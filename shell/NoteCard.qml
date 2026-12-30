// 알림 한 개
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
    id: card
    required property var note
    readonly property bool hovered: area.containsMouse
    signal closed()
    height: body.height + 20
    radius: Theme.radius
    color: Theme.panel
    border.color: note && note.urgency === NotificationUrgency.Critical ? "#ff7a85" : Theme.line

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            const main = card.note.actions.find(a => a.identifier === "default")
            if (main) main.invoke()
            card.closed()
        }
    }
    Image {
        id: picture
        x: 12; y: 12; width: 36; height: 36
        sourceSize: Qt.size(72, 72); fillMode: Image.PreserveAspectFit
        source: !card.note ? "" : card.note.image !== "" ? card.note.image
              : card.note.appIcon === "" ? "" : card.note.appIcon.startsWith("/") ? Theme.fileUrl(card.note.appIcon)
              : card.note.appIcon.startsWith("file:") ? card.note.appIcon : Quickshell.iconPath(card.note.appIcon, true)
    }
    Column {
        id: body
        x: picture.status === Image.Ready ? 58 : 12; y: 10
        width: card.width - x - 30
        spacing: 3
        Label { width: parent.width; elide: Text.ElideRight; text: card.note ? card.note.appName : ""; color: Theme.textDim; font.pixelSize: 11 }
        Label { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText; text: card.note ? card.note.summary : ""; font.weight: Font.Bold }
        Label {
            visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
            textFormat: Text.PlainText; text: card.note ? card.note.body : ""
        }
        Flow {
            width: parent.width; spacing: 6
            Repeater {
                model: card.note ? card.note.actions.filter(a => a.identifier !== "default") : []
                PillButton {
                    required property var modelData
                    text: modelData.text
                    onClicked: { modelData.invoke(); card.closed() }
                }
            }
        }
    }
    Label {
        anchors { right: parent.right; rightMargin: 10 }
        y: 8; text: "✕"; color: Theme.textDim
        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: if (card.note) card.note.dismiss() }
    }
}
