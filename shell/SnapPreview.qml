// 창을 끌어 가장자리에 댔을 때 붙을 자리를 미리 보여줌 (Hyprland)
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Scope {
    id: root
    property string monitor: ""
    property rect box: Qt.rect(0, 0, 0, 0)

    IpcHandler {
        target: "preview"
        function draw(monitor: string, x: int, y: int, w: int, h: int): void { root.box = Qt.rect(x, y, w, h); root.monitor = monitor }
        function clear(): void { root.monitor = "" }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.monitor === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "buk-preview"
            color: "transparent"
            mask: Region {}
            Rectangle {
                x: root.box.x; y: root.box.y; width: root.box.width; height: root.box.height
                radius: 12
                color: Qt.alpha(Theme.accent, 0.3)
                border { color: Theme.accent; width: 2 }
                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }
        }
    }
}
