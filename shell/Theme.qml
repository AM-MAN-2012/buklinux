pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// 색과 크기는 ~/.config/torii-shell/config.json 에서 바꿉니다. 저장하면 바로 반영됩니다.
Singleton {
    id: root
    readonly property string configPath:
        (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/torii-shell/config.json"

    readonly property color accent: conf.accent
    readonly property color text: conf.text
    readonly property color textDim: Qt.alpha(text, 0.62)
    readonly property color panel: Qt.alpha(conf.background, conf.panelOpacity)
    readonly property color raised: Qt.alpha(text, 0.10)
    readonly property color line: Qt.alpha(text, 0.16)
    readonly property color wallTop: conf.wallpaperTop
    readonly property color wallBottom: conf.wallpaperBottom
    readonly property string wallpaper: conf.wallpaper
    readonly property string font: conf.font
    readonly property var pinned: conf.pinned
    readonly property int iconSize: conf.dockIconSize
    readonly property int barHeight: 30
    readonly property int radius: 14

    FileView {
        path: root.configPath
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: conf
            property string accent: "#a78bfa"
            property string text: "#f7f4ff"
            property string background: "#1d1830"
            property real panelOpacity: 0.72
            property string wallpaper: ""
            property string wallpaperTop: "#2b2350"
            property string wallpaperBottom: "#b79af0"
            property string font: "Noto Sans CJK KR"
            property int dockIconSize: 48
            property list<string> pinned: ["foot", "thunar", "firefox"]
        }
    }
}
