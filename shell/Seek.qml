// 얇은 조절 막대 (재생 위치, 소리 크기)
import QtQuick

Item {
    id: seek
    property real value: 0
    signal moved(real value)
    height: 18
    Rectangle { y: 7; width: parent.width; height: 4; radius: 2; color: Theme.raised }
    Rectangle { y: 7; width: parent.width * Math.max(0, Math.min(1, seek.value)); height: 4; radius: 2; color: Theme.accent }
    Rectangle { y: 3; x: (parent.width - 12) * Math.max(0, Math.min(1, seek.value)); width: 12; height: 12; radius: 6; color: "white" }
    MouseArea {
        anchors.fill: parent
        function apply(x) { seek.moved(Math.max(0, Math.min(1, x / width))) }
        onPressed: e => apply(e.x)
        onPositionChanged: e => apply(e.x)
    }
}
