// 오른쪽 위 알림 팝업
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

PanelWindow {
    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    implicitWidth: 340
    implicitHeight: Math.max(1, list.height)
    exclusiveZone: 0
    visible: Notify.popups.length > 0 && Ui.panel !== "notify"
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "torii-panel"

    Column {
        id: list
        width: parent.width; spacing: 8
        Repeater {
            model: ScriptModel { values: Notify.popups }
            NoteCard {
                id: card
                required property var modelData
                note: modelData
                width: list.width
                onClosed: Notify.hide(modelData)
                // 급한 알림은 직접 닫을 때까지, 마우스를 올린 동안에는 그대로
                Timer {
                    interval: 6000
                    running: !card.hovered && card.note.urgency !== NotificationUrgency.Critical
                    onTriggered: Notify.hide(card.modelData)
                }
            }
        }
    }
}
