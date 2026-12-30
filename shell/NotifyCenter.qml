// 알림 센터: 상단바의 시계를 누르면 열림
import QtQuick
import Quickshell

Overlay {
    id: center
    name: "notify"

    Rectangle {
        anchors.right: parent.right; anchors.rightMargin: 8
        y: Theme.barHeight + 8
        width: 360; height: Math.min(parent.height - y - 100, head.height + list.height + 36)
        radius: Theme.radius + 4
        color: Theme.panel; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Column {
            id: head
            x: 12; y: 12; width: parent.width - 24; spacing: 8
            Label { text: "알림"; font.weight: Font.Bold; font.pixelSize: 16 }
            Toggle { label: "방해 금지"; note: "급한 알림만 팝업으로 보여요"; checked: Theme.dnd; onChanged: v => Theme.set("dnd", v) }
            Row {
                spacing: 8
                PillButton { visible: Notify.count > 0; text: "모두 지우기"; onClicked: Notify.clear() }
                Label { visible: Notify.count === 0; text: "새 알림이 없어요."; color: Theme.textDim }
            }
        }
        Flickable {
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: 12 }
            contentHeight: list.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: list
                width: parent.width; spacing: 8
                Repeater {
                    model: ScriptModel { values: Notify.all.slice().reverse() }
                    NoteCard {
                        required property var modelData
                        note: modelData
                        width: list.width; color: Theme.raised
                    }
                }
            }
        }
    }
}
