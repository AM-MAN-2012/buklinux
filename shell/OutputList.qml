// 소리를 내보낼 장치 고르기 (스피커, 이어폰, HDMI 등)
import QtQuick
import Quickshell.Services.Pipewire

Column {
    id: list
    spacing: 2
    readonly property var sinks: Array.from(Pipewire.nodes.values).filter(n => n.isSink && !n.isStream && n.audio !== null)
    visible: sinks.length > 0

    PwObjectTracker { objects: list.sinks }
    // 바꾼 장치의 음량을 슬라이더에 다시 읽어 옴
    Timer { id: refresh; interval: 500; onTriggered: Sys.refresh() }

    Label { text: "소리 출력"; font.weight: Font.Bold; height: 24 }
    Repeater {
        model: list.sinks
        Rectangle {
            id: row
            required property var modelData
            readonly property bool chosen: Pipewire.defaultAudioSink === modelData
            width: list.width; height: 32; radius: 8
            color: area.containsMouse ? Theme.raised : "transparent"
            Label { x: 8; height: 32; width: parent.width - 36; text: row.modelData.description || row.modelData.nickname || row.modelData.name; color: row.chosen ? Theme.accent : Theme.text }
            Label { anchors.right: parent.right; anchors.rightMargin: 8; height: 32; visible: row.chosen; text: "✓"; color: Theme.accent }
            MouseArea {
                id: area; anchors.fill: parent; hoverEnabled: true
                onClicked: { Pipewire.preferredDefaultAudioSink = row.modelData; refresh.restart() }
            }
        }
    }
}
