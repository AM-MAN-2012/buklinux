import QtQuick
import Quickshell

Overlay {
    name: "control"
    onVisibleChanged: if (visible) Sys.refresh()

    Rectangle {
        anchors { right: parent.right; rightMargin: 8 }
        y: Theme.barHeight + 6
        width: 310; height: column.height + 28
        radius: Theme.radius + 4
        color: Theme.panel
        border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Column {
            id: column
            x: 14; y: 14; width: parent.width - 28
            spacing: 16
            Rectangle {
                width: parent.width; height: 60; radius: 12
                color: wifiArea.containsMouse ? Theme.line : Theme.raised
                Rectangle {
                    x: 12; y: 12; width: 36; height: 36; radius: 18
                    color: Sys.wifi ? Theme.accent : Theme.line
                    Image { anchors.centerIn: parent; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: "icons/wifi.svg" }
                }
                Label { x: 60; y: 11; text: "Wi-Fi"; font.weight: Font.Bold }
                Label { x: 60; y: 31; width: parent.width - 72; text: Sys.wifi || "연결 안 됨"; color: Theme.textDim; font.pixelSize: 12 }
                MouseArea { id: wifiArea; anchors.fill: parent; hoverEnabled: true; onClicked: { Ui.close(); Quickshell.execDetached(["foot", "nmtui"]) } }
            }
            SliderRow { width: parent.width; label: Sys.muted ? "소리 (음소거)" : "소리"; value: Sys.volume; onMoved: v => Sys.setVolume(v) }
            SliderRow { width: parent.width; visible: Sys.brightness >= 0; label: "밝기"; value: Math.max(0, Sys.brightness); onMoved: v => Sys.setBrightness(v) }
        }
    }
}
