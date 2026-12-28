import QtQuick
import Quickshell
import Quickshell.Wayland

// 화면 위에 뜨는 패널의 공통 틀. 바깥을 누르거나 Esc를 누르면 닫힙니다.
PanelWindow {
    id: overlay
    required property string name
    default property alias content: holder.data
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    visible: Ui.panel === name
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "torii-panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    FocusScope {
        id: holder
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.close()
    }
}
