// 받아쓰는 동안 화면 아래에 뜨는 표시. 글자가 원래 창에 들어가도록 키보드는 가져가지 않음
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    visible: Dictate.state !== ""
    anchors.bottom: true
    margins.bottom: 110
    implicitWidth: row.width + 28; implicitHeight: 44
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "torii-dictate"

    Rectangle {
        anchors.fill: parent; radius: 22; color: Theme.background; border.color: Theme.accent
        Row {
            id: row
            anchors.centerIn: parent; spacing: 10
            Rectangle { y: 9; width: 10; height: 10; radius: 5; color: Dictate.state === "working" ? Theme.accent : "#fb7185" }
            Label { height: 28; text: Dictate.state === "working" ? "글로 바꾸는 중…" : "듣는 중…  Super+H 로 끝내기" }
            PillButton { text: "취소"; onClicked: Dictate.cancel() }
        }
    }
}
