import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "torii-wallpaper"
    color: Theme.wallTop

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.wallTop }
            GradientStop { position: 1; color: Theme.wallBottom }
        }
    }
    Image {
        visible: Theme.wallpaper === ""
        source: "icons/torii.svg"
        height: parent.height * 0.42
        width: height
        sourceSize: Qt.size(width, height)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        opacity: 0.16
    }
    Image {
        anchors.fill: parent
        visible: Theme.wallpaper !== ""
        source: Theme.wallpaper === "" ? "" : "file://" + Theme.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
