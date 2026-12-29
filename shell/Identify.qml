// 식별: 각 화면 왼쪽 아래에 번호를 크게 표시
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: badge
    readonly property int number: Display.ordered.findIndex(m => m.name === badge.screen.name) + 1
    anchors { left: true; bottom: true }
    margins { left: 40; bottom: 40 }
    implicitWidth: 200; implicitHeight: 200
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    visible: Display.identifying && number > 0
    color: "transparent"
    Rectangle {
        anchors.fill: parent; radius: 16
        color: "#e6000000"
        Label { anchors.centerIn: parent; text: badge.number; font.pixelSize: 120; color: "white" }
    }
}
