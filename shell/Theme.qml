pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// 색과 크기는 ~/.config/buklinux/config.json 에서 바꿉니다. 저장하면 바로 반영됩니다.
Singleton {
    id: root
    readonly property string configPath:
        (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/buklinux/config.json"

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
    readonly property bool clock24: conf.clock24
    readonly property int saverAt: conf.saverAt
    readonly property bool powerOn: conf.powerOn
    readonly property string bellSound: conf.bellSound
    readonly property bool dnd: conf.dnd
    readonly property bool updateCheck: conf.updateCheck
    readonly property var desktopSpots: conf.desktopSpots
    readonly property bool stelDays: conf.stelDays
    readonly property bool liveShow: conf.liveShow
    readonly property bool liveAutoOpen: conf.liveAutoOpen
    readonly property string liveMember: conf.liveMember
    readonly property string dictateModel: conf.dictateModel
    readonly property string dictateLang: conf.dictateLang
    readonly property string controlIcon: conf.controlIcon === "stella" ? "stella" : "star"
    // 커스텀 로고: 내가 고른 그림 파일을 씀
    readonly property string stellLogo: conf.stellLogo
    readonly property string stellLogoUrl: stellLogo ? "file://" + encodeURIComponent(stellLogo).replace(/%2F/g, "/") : ""
    readonly property string termIcon: conf.termIcon === "system" ? "system" : "buk"
    readonly property string termFont: conf.termFont
    readonly property int termSize: conf.termSize
    readonly property bool clipHistory: conf.clipHistory
    readonly property bool saverEffects: conf.saverEffects
    readonly property bool clockSeconds: conf.clockSeconds
    readonly property var hiddenApps: conf.hiddenApps
    readonly property int iconSize: conf.dockIconSize
    readonly property bool dockFixed: conf.dockFixed
    readonly property int barHeight: 30
    readonly property int radius: 14
    readonly property color background: conf.background
    readonly property real panelOpacity: conf.panelOpacity
    readonly property bool showEmblem: conf.showEmblem
    readonly property real emblemSize: conf.emblemSize

    // 이름에 # 이나 % 가 있어도 열리도록 주소로 바꿈
    function fileUrl(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/") }

    // 설정 창에서 바꾼 값을 config.json 에 저장
    function set(key, value) { conf[key] = value; save.restart() }
    Timer { id: save; interval: 300; onTriggered: file.writeAdapter() }

    FileView {
        id: file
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
            property bool dockFixed: false
            property bool showEmblem: true
            property bool clock24: false
            property int saverAt: 20
            property bool powerOn: true
            property string bellSound: "soft"
            property bool dnd: false
            property bool updateCheck: true
            property var desktopSpots: ({})
            property bool stelDays: true
            property bool liveShow: true
            property bool liveAutoOpen: false
            property string liveMember: "부키"
            property string dictateModel: "base"
            property string dictateLang: "ko"
            property string controlIcon: "star"
            property string stellLogo: ""
            property string termIcon: "buk"
            property string termFont: ""
            property int termSize: 11
            property bool clipHistory: true
            property bool saverEffects: true
            property bool clockSeconds: false
            property real emblemSize: 0.24
            property list<string> pinned: ["foot", "buk-files", "firefox"]
            // 앱 화면에서 숨기는 항목 (개발·시험용 도구)
            property list<string> hiddenApps: ["footclient", "foot-server", "qv4l2", "qvidcap", "avahi-discover", "bssh", "bvnc", "lstopo"]
        }
    }
}
