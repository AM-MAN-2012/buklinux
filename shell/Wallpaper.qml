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
        visible: Theme.wallpaper === "" && Theme.showEmblem
        source: "icons/emblem.png"
        width: parent.width * Theme.emblemSize
        height: width * 0.78
        fillMode: Image.PreserveAspectFit
        mipmap: true
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        opacity: 0.9
    }
    Image {
        anchors.fill: parent
        visible: Theme.wallpaper !== ""
        source: Theme.wallpaper === "" ? "" : Theme.fileUrl(Theme.wallpaper)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    // 아이콘은 첫 번째 화면에만
    Loader {
        anchors { fill: parent; topMargin: 44; bottomMargin: 100; leftMargin: 16; rightMargin: 16 }
        active: win.screen === Quickshell.screens[0]
        sourceComponent: DesktopIcons {}
    }
}
