// 이전·재생·다음 버튼
import QtQuick

Rectangle {
    id: button
    property string icon: ""
    property int size: 24
    signal clicked()
    width: size; height: size; radius: size / 2
    color: area.containsMouse && enabled ? Theme.line : "transparent"
    opacity: enabled ? 1 : 0.35
    Image { anchors.centerIn: parent; width: Math.round(button.size * 0.55); height: width; sourceSize: Qt.size(width * 2, height * 2); source: button.icon ? "icons/media-" + button.icon + ".png" : ""; mipmap: true }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: button.clicked() }
}
