import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    visible: false
    title: "시스템 설정"
    implicitWidth: 860
    implicitHeight: 620
    minimumSize: Qt.size(640, 440)
    color: Theme.background

    property int page: 0
    property var pictures: []
    property var info: []
    readonly property var pages: ["화면", "Dock", "소리·밝기", "와이파이", "블루투스", "디스플레이", "정보",
        "입력", "전원·잠자기", "앱", "화면 효과", "접근성", "언어 및 시간", "저장 공간",
        "프린터", "방화벽", "백업·복원", "받아쓰기"]
    // 메뉴에 보이는 순서 (번호는 pages 의 위치)
    readonly property var order: [0, 1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 6]
    readonly property var accents: ["#a78bfa", "#60a5fa", "#34d399", "#fbbf24", "#fb7185", "#f472b6", "#e5e7eb"]
    readonly property var gradients: [
        ["#2b2350", "#b79af0"], ["#0f172a", "#38bdf8"], ["#3b0d2e", "#fb7185"],
        ["#052e2b", "#6ee7b7"], ["#111113", "#4b4b55"]
    ]
    readonly property var apps: DesktopEntries.applications.values
        .filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))

    onVisibleChanged: if (visible) { Options.refresh(); list.running = true; about.running = true; Sys.refresh() }
    // ✕로 닫아도 visible 이 true 로 남으므로, 열 때마다 창을 새로 띄움
    Connections {
        target: Ui
        function onSettingsRequested(page) {
            if (page >= 0) win.page = page
            win.visible = false
            Qt.callLater(() => win.visible = true)
        }
    }

    function isPinned(entry) { return Theme.pinned.some(id => { const e = Apps.find(id); return e && e.id === entry.id }) }
    function togglePin(entry) {
        const now = Array.from(Theme.pinned)
        Theme.set("pinned", isPinned(entry)
            ? now.filter(id => { const e = Apps.find(id); return !e || e.id !== entry.id })
            : now.concat(entry.id))
    }

    // 파일 선택 창 (취소하면 아무것도 바꾸지 않음)
    Process {
        id: picker
        command: ["sh", "-c", "exec zenity --file-selection --title='배경화면 선택' --filename=\"$HOME/\" --file-filter='사진 | *.png *.jpg *.jpeg *.webp *.PNG *.JPG *.JPEG *.WEBP'"]
        stdout: StdioCollector {
            onStreamFinished: { const path = text.replace(/\n$/, ""); if (path) Theme.set("wallpaper", path) }
        }
    }
    Process {
        id: list
        command: ["sh", "-c", "find \"$HOME/Pictures\" \"$HOME/Downloads\" \"$HOME/사진\" \"$HOME/다운로드\" -maxdepth 2 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | head -n 60"]
        stdout: StdioCollector { onStreamFinished: win.pictures = text.split("\n").filter(l => l) }
    }
    Process {
        id: about
        command: ["sh", "-c", ". /etc/os-release; echo \"운영체제=$PRETTY_NAME\"; echo \"커널=$(uname -r)\"; echo \"컴퓨터 이름=$(uname -n)\"; echo \"프로세서=$(sed -n 's/^model name.*: //p' /proc/cpuinfo | head -n1)\"; echo \"메모리=$(awk '/MemTotal/ {printf \"%.1f GB\", $2/1048576}' /proc/meminfo)\"; echo \"저장 공간=$(df -h --output=avail / | tail -n1 | tr -d ' ') 남음\""]
        stdout: StdioCollector {
            onStreamFinished: win.info = text.split("\n").filter(l => l).map(l => ({ key: l.slice(0, l.indexOf("=")), value: l.slice(l.indexOf("=") + 1) }))
        }
    }

    // 왼쪽 메뉴
    Rectangle {
        id: side
        width: 170; height: parent.height
        color: Theme.raised
        Flickable {
            anchors { fill: parent; margins: 8; topMargin: 10 }
            contentHeight: menu.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: menu
                width: parent.width; spacing: 4
                Repeater {
                    model: win.order
                    Rectangle {
                        required property int modelData
                        width: menu.width; height: 32; radius: 8
                        color: win.page === modelData ? Theme.accent : sideArea.containsMouse ? Theme.line : "transparent"
                        Label { x: 12; height: 32; text: win.pages[parent.modelData]; color: win.page === parent.modelData ? "#17122a" : Theme.text }
                        MouseArea { id: sideArea; anchors.fill: parent; hoverEnabled: true; onClicked: { win.page = parent.modelData; flick.contentY = 0 } }
                    }
                }
            }
        }
    }

    Flickable {
        id: flick
        anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 20 }
        contentHeight: stack.childrenRect.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Item {
            id: stack
            width: flick.width

            Column {
                visible: win.page === 0
                width: parent.width; spacing: 14
                Label { text: "강조색"; font.weight: Font.Bold }
                Row {
                    spacing: 10
                    Repeater {
                        model: win.accents
                        Rectangle {
                            required property string modelData
                            width: 28; height: 28; radius: 14; color: modelData
                            border.width: Qt.colorEqual(Theme.accent, modelData) ? 3 : 0
                            border.color: Theme.text
                            MouseArea { anchors.fill: parent; onClicked: Theme.set("accent", parent.modelData) }
                        }
                    }
                }
                Label { text: "배경색"; font.weight: Font.Bold }
                Row {
                    spacing: 10
                    Repeater {
                        model: win.gradients
                        Rectangle {
                            required property var modelData
                            width: 72; height: 44; radius: 8
                            border.width: Theme.wallpaper === "" && Qt.colorEqual(Theme.wallTop, modelData[0]) ? 3 : 1
                            border.color: Theme.text
                            gradient: Gradient {
                                GradientStop { position: 0; color: modelData[0] }
                                GradientStop { position: 1; color: modelData[1] }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { Theme.set("wallpaperTop", parent.modelData[0]); Theme.set("wallpaperBottom", parent.modelData[1]); Theme.set("wallpaper", "") }
                            }
                        }
                    }
                }
                Label { text: "배경 사진"; font.weight: Font.Bold }
                PillButton { text: "파일에서 선택…"; primary: true; onClicked: picker.running = true }
                Label { visible: win.pictures.length === 0; text: "사진·다운로드 폴더의 사진은 여기에도 보여요."; color: Theme.textDim }
                Flow {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: win.pictures
                        Rectangle {
                            required property string modelData
                            width: 120; height: 70; color: Theme.raised
                            border.width: Theme.wallpaper === modelData ? 3 : 0
                            border.color: Theme.accent
                            Image { anchors.fill: parent; anchors.margins: 3; source: Theme.fileUrl(parent.modelData); sourceSize.width: 240; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                            MouseArea { anchors.fill: parent; onClicked: Theme.set("wallpaper", parent.modelData) }
                        }
                    }
                }
                Rectangle {
                    width: 200; height: 30; radius: 8; color: Theme.raised
                    visible: Theme.wallpaper === ""
                    Label { anchors.centerIn: parent; text: Theme.showEmblem ? "배경 로고 숨기기" : "배경 로고 보이기" }
                    MouseArea { anchors.fill: parent; onClicked: Theme.set("showEmblem", !Theme.showEmblem) }
                }
                SliderRow {
                    width: parent.width; label: "로고 크기"
                    visible: Theme.wallpaper === "" && Theme.showEmblem
                    value: (Theme.emblemSize - 0.1) / 0.4
                    onMoved: v => Theme.set("emblemSize", 0.1 + v * 0.4)
                }
                SliderRow {
                    width: parent.width; label: "상단바·Dock 불투명도"
                    value: (Theme.panelOpacity - 0.3) / 0.7
                    valueText: Math.round(Theme.panelOpacity * 100) + "%"
                    onMoved: v => Theme.set("panelOpacity", 0.3 + v * 0.7)
                }
                StylePicks { width: parent.width }
            }

            Column {
                visible: win.page === 1
                width: parent.width; spacing: 10
                SliderRow {
                    width: parent.width; label: "아이콘 크기"
                    value: (Theme.iconSize - 32) / 40
                    valueText: Theme.iconSize + "px"
                    onMoved: v => Theme.set("dockIconSize", Math.round(32 + v * 40))
                }
                Label { text: "Dock에 고정할 앱"; font.weight: Font.Bold }
                Repeater {
                    model: win.page === 1 ? win.apps : []
                    Rectangle {
                        required property var modelData
                        readonly property bool on: win.isPinned(modelData)
                        width: parent.width; height: 34; radius: 8
                        color: pinArea.containsMouse ? Theme.raised : "transparent"
                        Image { x: 8; y: 5; width: 24; height: 24; sourceSize: Qt.size(48, 48); source: Apps.icon(parent.modelData) }
                        Label { x: 42; height: 34; width: parent.width - 110; text: parent.modelData.name }
                        Label { anchors.right: parent.right; anchors.rightMargin: 12; height: 34; text: parent.on ? "✓ 고정됨" : "추가"; color: parent.on ? Theme.accent : Theme.textDim }
                        MouseArea { id: pinArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.togglePin(parent.modelData) }
                    }
                }
            }

            Column {
                visible: win.page === 2
                width: parent.width; spacing: 18
                SliderRow { width: parent.width; label: Sys.muted ? "소리 (음소거)" : "소리"; value: Sys.volume; onMoved: v => Sys.setVolume(v) }
                OutputList { width: parent.width }
                SliderRow { width: parent.width; label: "밝기"; visible: Sys.brightness >= 0; value: Math.max(0, Sys.brightness); onMoved: v => Sys.setBrightness(v) }
                BellSound { width: parent.width }
            }

            WifiPage { visible: win.page === 3; width: parent.width; active: win.visible && win.page === 3 }
            BluetoothPage { visible: win.page === 4; width: parent.width; active: win.visible && win.page === 4 }

            MonitorPage { visible: win.page === 5; width: parent.width; active: win.visible && win.page === 5 }

            InputPage { visible: win.page === 7; width: parent.width }
            PowerPage { visible: win.page === 8; width: parent.width; active: win.visible && win.page === 8 }
            AppsPage { visible: win.page === 9; width: parent.width; active: win.visible && win.page === 9 }
            EffectsPage { visible: win.page === 10; width: parent.width }
            AccessPage { visible: win.page === 11; width: parent.width; active: win.visible && win.page === 11 }
            TimePage { visible: win.page === 12; width: parent.width; active: win.visible && win.page === 12 }
            StoragePage { visible: win.page === 13; width: parent.width; active: win.visible && win.page === 13 }
            PrinterPage { visible: win.page === 14; width: parent.width; active: win.visible && win.page === 14 }
            FirewallPage { visible: win.page === 15; width: parent.width; active: win.visible && win.page === 15 }
            BackupPage { visible: win.page === 16; width: parent.width; active: win.visible && win.page === 16 }
            DictatePage { visible: win.page === 17; width: parent.width; active: win.visible && win.page === 17 }

            Column {
                visible: win.page === 6
                width: parent.width; spacing: 10
                Image { source: "icons/emblem.png"; width: 120; height: 94; fillMode: Image.PreserveAspectFit; mipmap: true }
                Label { text: "torii-shell"; font.pixelSize: 22; font.weight: Font.Bold }
                Repeater {
                    model: win.info
                    Row {
                        required property var modelData
                        spacing: 12
                        Label { width: 100; text: parent.modelData.key; color: Theme.textDim }
                        Label { width: stack.width - 112; text: parent.modelData.value }
                    }
                }
                CliButton { width: parent.width }
            }
        }
    }
}
