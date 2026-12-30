// 창 배치 고르기 (Super+Z)
import QtQuick
import Quickshell

Overlay {
    id: panel
    name: "snap"
    // [이름, x, y, 너비, 높이] 비율
    readonly property var layouts: [
        [["left", 0, 0, .5, 1], ["right", .5, 0, .5, 1]],
        [["wide", 0, 0, .667, 1], ["narrow", .667, 0, .333, 1]],
        [["third1", 0, 0, .333, 1], ["third2", .333, 0, .333, 1], ["third3", .667, 0, .333, 1]],
        [["topleft", 0, 0, .5, .5], ["topright", .5, 0, .5, .5], ["bottomleft", 0, .5, .5, .5], ["bottomright", .5, .5, .5, .5]],
        [["max", 0, 0, 1, 1]]
    ]
    function pick(zone) {
        Ui.close()
        Quickshell.execDetached(["sh", "-c", "sleep 0.15; exec torii-wm eval \"torii.snapmarked('$1')\"", "sh", zone])
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.barHeight + 12
        width: row.width + 24; height: row.height + 46
        radius: Theme.radius + 4
        color: Theme.panel; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Label { x: 12; y: 8; text: "창 배치"; font.weight: Font.Bold }
        Row {
            id: row
            x: 12; y: 34; spacing: 12
            Repeater {
                model: panel.layouts
                Item {
                    id: layout
                    required property var modelData
                    width: 108; height: 70
                    Repeater {
                        model: layout.modelData
                        Rectangle {
                            required property var modelData
                            x: modelData[1] * layout.width + 1; y: modelData[2] * layout.height + 1
                            width: modelData[3] * layout.width - 2; height: modelData[4] * layout.height - 2
                            radius: 4
                            color: area.containsMouse ? Theme.accent : Theme.raised
                            border.color: Theme.line
                            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: panel.pick(parent.modelData[0]) }
                        }
                    }
                }
            }
        }
    }
}
