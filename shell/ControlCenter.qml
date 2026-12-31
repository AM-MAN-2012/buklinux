import QtQuick
import Quickshell
import Quickshell.Bluetooth

Overlay {
    id: control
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
                    color: Sys.ethernet ? Theme.accent : Theme.line
                    Image { anchors.centerIn: parent; width: Sys.ethernet ? 20 : 28; height: width; sourceSize: Qt.size(56, 56); mipmap: true; source: Sys.ethernet ? "icons/ethernet.png" : Sys.wifiIcon }
                }
                Label { x: 60; y: 11; text: Sys.ethernet ? "이더넷" : "Wi-Fi"; font.weight: Font.Bold }
                Label { x: 60; y: 31; width: parent.width - 72; text: Sys.ethernet ? (Sys.wifi ? "연결됨 · Wi-Fi: " + Sys.wifi : "연결됨") : Sys.wifi || "연결 안 됨"; elide: Text.ElideRight; color: Theme.textDim; font.pixelSize: 12 }
                MouseArea { id: wifiArea; anchors.fill: parent; hoverEnabled: true; onClicked: Ui.openSettings(3) }
            }
            Rectangle {
                visible: Sys.vpn !== ""
                width: parent.width; height: 60; radius: 12
                color: vpnArea.containsMouse ? Theme.line : Theme.raised
                Rectangle {
                    x: 12; y: 12; width: 36; height: 36; radius: 18
                    color: Theme.accent
                    Label { anchors.centerIn: parent; text: "VPN"; font.pixelSize: 11; font.weight: Font.Bold }
                }
                Label { x: 60; y: 11; text: "VPN"; font.weight: Font.Bold }
                Label { x: 60; y: 31; width: parent.width - 72; elide: Text.ElideRight; text: "연결 중 · " + Sys.vpn; color: Theme.textDim; font.pixelSize: 12 }
                MouseArea { id: vpnArea; anchors.fill: parent; hoverEnabled: true; onClicked: Ui.openSettings(3) }
            }
            Rectangle {
                id: bt
                readonly property var adapter: Bluetooth.defaultAdapter
                readonly property bool on: adapter !== null && adapter.enabled
                readonly property var linked: adapter ? Array.from(adapter.devices.values).filter(d => d.connected) : []
                width: parent.width; height: 60; radius: 12
                color: btArea.containsMouse ? Theme.line : Theme.raised
                MouseArea { id: btArea; anchors.fill: parent; hoverEnabled: true; onClicked: Ui.openSettings(4) }
                Rectangle {
                    x: 12; y: 12; width: 36; height: 36; radius: 18
                    color: Theme.line
                    Image { anchors.centerIn: parent; width: 28; height: 28; sourceSize: Qt.size(56, 56); mipmap: true; source: "icons/bluetooth.png"; opacity: bt.on ? 1 : 0.35 }
                    // 동그라미를 누르면 켜고 끔
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (!bt.adapter) { Ui.openSettings(4); return }
                            if (bt.on) { bt.adapter.enabled = false; return }
                            Quickshell.execDetached(["rfkill", "unblock", "bluetooth"])
                            power.restart()
                        }
                    }
                }
                Timer { id: power; interval: 500; onTriggered: bt.adapter.enabled = true }
                Label { x: 60; y: 11; text: "블루투스"; font.weight: Font.Bold }
                Label {
                    x: 60; y: 31; width: parent.width - 72; color: Theme.textDim; font.pixelSize: 12
                    text: !bt.adapter ? "사용할 수 없음" : !bt.on ? "꺼짐" : bt.linked.length ? bt.linked.map(d => d.name).join(", ") : "켜짐"
                }
            }
            Column {
                width: parent.width; spacing: 8
                Toggle { label: "전원 모드"; note: Power.state; checked: Power.on; onChanged: v => Power.toggle(v) }
                PowerModes { visible: Power.on }
                Label { visible: Power.message !== ""; width: parent.width; wrapMode: Text.Wrap; text: Power.message; color: Theme.textDim; font.pixelSize: 11 }
            }
            SliderRow { width: parent.width; label: Sys.muted ? "소리 (음소거)" : "소리"; value: Sys.volume; onMoved: v => Sys.setVolume(v) }
            OutputList { width: parent.width }
            SliderRow { width: parent.width; visible: Sys.brightness >= 0; label: "밝기"; value: Math.max(0, Sys.brightness); onMoved: v => Sys.setBrightness(v) }
            MediaCard { width: parent.width; live: control.visible }
        }
    }
}
