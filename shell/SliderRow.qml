import QtQuick

Column {
    id: slider
    property string label: ""
    property real value: 0
    property string valueText: Math.round(value * 100) + "%"
    signal moved(real value)
    spacing: 8
    Item {
        width: parent.width; height: 18
        Label { text: slider.label; font.weight: Font.Bold }
        Label { anchors.right: parent.right; text: slider.valueText; color: Theme.textDim }
    }
    Rectangle {
        id: track
        width: parent.width; height: 24; radius: 12
        color: Theme.raised
        Rectangle { height: 24; radius: 12; color: Theme.accent; width: 24 + (track.width - 24) * Math.min(1, slider.value) }
        Rectangle { width: 20; height: 20; y: 2; radius: 10; color: "white"; x: 2 + (track.width - 24) * Math.min(1, slider.value) }
        MouseArea {
            anchors.fill: parent
            function apply(x) { slider.moved(Math.max(0, Math.min(1, (x - 12) / (width - 24)))) }
            onPressed: e => apply(e.x)
            onPositionChanged: e => apply(e.x)
        }
    }
}
