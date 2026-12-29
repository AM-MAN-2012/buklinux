import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    WlrLayershell.namespace: "torii-bar"
    color: Theme.panel

    readonly property var active: ToplevelManager.activeToplevel
    readonly property var activeEntry: active ? Apps.find(active.appId) : null
    readonly property var battery: UPower.displayDevice

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Row {
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4
        BarButton {
            active: Ui.panel === "menu"
            onClicked: Ui.toggle("menu")
            Image { source: "icons/emblem.png"; width: 22; height: 18; fillMode: Image.PreserveAspectFit; mipmap: true }
        }
        Label {
            height: 24
            width: Math.min(implicitWidth, 420)
            font.weight: Font.Bold
            text: !bar.active ? "데스크탑" : bar.activeEntry ? bar.activeEntry.name : (bar.active.appId || bar.active.title)
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        BarButton {
            onClicked: Quickshell.execDetached(["fcitx5-remote", "-t"])
            Label { width: 16; horizontalAlignment: Text.AlignHCenter; font.weight: Font.Bold; text: Sys.hangul ? "한" : "A" }
        }
        BarButton {
            visible: bar.battery && bar.battery.isLaptopBattery
            enabled: false
            Label { text: bar.battery ? Math.round(bar.battery.percentage * 100) + "%" : "" }
            Item {
                width: 25; height: 18
                Rectangle {
                    y: 3; width: 22; height: 12; radius: 3.5
                    color: "transparent"; border.color: Theme.textDim
                    Rectangle {
                        x: 2; y: 2; height: 8; radius: 2
                        width: Math.max(2, 18 * (bar.battery ? bar.battery.percentage : 0))
                        color: bar.battery && bar.battery.state === UPowerDeviceState.Charging ? "#6ee7a0"
                             : bar.battery && bar.battery.percentage <= 0.15 ? "#ff7a85" : Theme.text
                    }
                }
                Rectangle { x: 23; y: 7; width: 2; height: 4; radius: 1; color: Theme.textDim }
            }
        }
        BarButton {
            onClicked: Ui.toggle("launcher")
            Image { source: "icons/search.svg"; width: 16; height: 16; sourceSize: Qt.size(32, 32) }
        }
        BarButton {
            active: Ui.panel === "control"
            onClicked: Ui.toggle("control")
            Image { source: "icons/wifi.svg"; width: 17; height: 17; sourceSize: Qt.size(34, 34); opacity: Sys.wifi ? 1 : 0.4 }
            Image { source: "icons/control.svg"; width: 17; height: 17; sourceSize: Qt.size(34, 34) }
        }
        Label {
            height: 24
            leftPadding: 6; rightPadding: 6
            text: clock.date.toLocaleString(Qt.locale("ko_KR"), "M월 d일 (ddd)  AP h:mm")
        }
    }
}
