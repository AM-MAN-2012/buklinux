// Super+P: 화면 전환 메뉴
import QtQuick

Overlay {
    id: menu
    name: "project"
    onVisibleChanged: if (visible) { Display.refresh(); modes.cursor = -1 }

    Rectangle {
        anchors { right: parent.right; rightMargin: 8 }
        y: Theme.barHeight + 6
        width: 300; height: column.height + 28
        radius: Theme.radius + 4
        color: Theme.panel; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Column {
            id: column
            x: 14; y: 14; width: parent.width - 28; spacing: 10
            Label { text: "다른 화면에 표시"; font.weight: Font.Bold }
            ModeList {
                id: modes
                width: parent.width
                focus: true
                Keys.onUpPressed: cursor = cursor <= 0 ? 3 : cursor - 1
                Keys.onDownPressed: cursor = (cursor + 1) % 4
                Keys.onReturnPressed: if (cursor >= 0) pick(cursor)
                onChosen: Ui.close()
            }
            Label { visible: !Display.external; text: "연결된 외부 모니터가 없어요."; color: Theme.textDim }
        }
    }
}
