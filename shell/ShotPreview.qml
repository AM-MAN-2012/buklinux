// 찍은 뒤 오른쪽 아래에 잠깐 뜨는 미리보기
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: preview
    property string file: ""
    function show(path) { file = path; visible = true; hide.restart() }

    visible: false
    anchors { right: true; bottom: true }
    margins { right: 16; bottom: 100 }
    implicitWidth: 260; implicitHeight: 190
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    Timer { id: hide; interval: 6000; running: false; onTriggered: preview.visible = false }

    Rectangle {
        anchors.fill: parent; radius: 12
        color: Theme.panel; border.color: Theme.line
        Image {
            x: 8; y: 8; width: parent.width - 16; height: 140
            source: preview.file ? Theme.fileUrl(preview.file) : ""
            sourceSize.width: 500; fillMode: Image.PreserveAspectFit; cache: false; asynchronous: true
            MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["xdg-open", preview.file]); preview.visible = false } }
        }
        Label { x: 12; y: 154; height: 28; text: "복사됨 · 저장됨"; color: Theme.textDim }
        PillButton {
            anchors.right: parent.right; anchors.rightMargin: 8; y: 154
            text: "폴더"
            onClicked: { Quickshell.execDetached(["thunar", preview.file.replace(/\/[^\/]*$/, "")]); preview.visible = false }
        }
    }
}
