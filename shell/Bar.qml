import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    WlrLayershell.namespace: "buk-bar"
    color: Theme.panel

    readonly property var active: ToplevelManager.activeToplevel
    readonly property var activeEntry: active ? Apps.find(active.appId, active.title) : null
    readonly property bool charging: Sys.power === "Charging"

    // Hyprland 에서는 선택한 창의 버튼을 상단바에 둠 (Wayfire 는 창마다 버튼이 있음)
    readonly property bool windowButtons: !Quickshell.env("WAYFIRE_SOCKET")

    // 세로로 세운 작은 보조 모니터처럼 좁으면 덜 급한 글자를 숨겨 겹치지 않게 함
    readonly property bool narrow: width < 900

    SystemClock { id: clock; precision: Theme.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }

    Row {
        id: leftRow
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4
        BarButton {
            active: Ui.panel === "menu"
            onClicked: Ui.toggle("menu")
            Image { source: "icons/emblem.png"; width: 22; height: 18; fillMode: Image.PreserveAspectFit; mipmap: true }
        }
        Row {
            visible: bar.windowButtons && bar.active !== null
            height: 24
            leftPadding: 4
            rightPadding: 6
            // 왼쪽부터: 닫기, 최소화, 최대화
            Repeater {
                model: [["#ff5f57", "×"], ["#febc2e", "−"], ["#28c840", "+"]]
                MouseArea {
                    id: dot
                    required property var modelData
                    required property int index
                    width: 22; height: 24
                    hoverEnabled: true
                    onClicked: {
                        if (index === 0) bar.active.close()
                        else if (index === 1) Quickshell.execDetached(["buk-ctl", "minimize"])
                        else Quickshell.execDetached(["buk-wm", "eval", "buk.maximize()"])
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 14; height: 14; radius: 7
                        color: dot.modelData[0]
                        opacity: dot.containsMouse ? 1 : 0.85
                        Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -1; visible: dot.containsMouse; text: dot.modelData[1]; font.pixelSize: 12; font.bold: true; color: "#3a2a2a" }
                    }
                }
            }
        }
        Label {
            height: 24
            // 오른쪽 아이콘들이 쓰고 남은 만큼만
            readonly property real room: bar.width - rightRow.width - x - 24
            width: Math.max(0, Math.min(implicitWidth, 420, room))
            visible: room > 40
            elide: Text.ElideRight
            font.weight: Font.Bold
            text: !bar.active ? "데스크탑" : bar.activeEntry ? bar.activeEntry.name : (bar.active.appId || bar.active.title)
        }
    }

    Row {
        id: rightRow
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        // 지금 듣는 것. 제어 센터가 열려 있으면 거기 큰 위젯이 있으므로 숨김
        Row {
            visible: Media.player !== null && Ui.panel !== "control"
            spacing: 2
            rightPadding: 8
            BarButton {
                visible: !bar.narrow
                onClicked: Ui.toggle("control")
                Label {
                    width: Math.min(implicitWidth, Math.max(80, Math.min(240, bar.width - 1040)))
                    elide: Text.ElideRight; textFormat: Text.PlainText
                    text: "♪ " + (Media.player?.trackTitle ?? "")
                }
            }
            MediaControls { player: Media.player }
        }
        // 방송 현황: 왼쪽 클릭은 방송 중이면 바로 열기, 오른쪽 클릭은 메뉴
        BarButton {
            visible: Theme.liveShow
            active: Ui.panel === "live"
            onClicked: if (Live.status === "OPEN") Live.open(Live.liveUrl); else Ui.toggle("live")
            onRightClicked: Ui.toggle("live")
            Rectangle { width: 8; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: Live.status === "OPEN" ? "#ff4d5e" : Theme.line }
            Label {
                text: Live.member[1] + (Live.status === "OPEN" ? " 방송 중" : "")
                color: Live.status === "OPEN" ? Theme.text : Theme.textDim
                font.weight: Live.status === "OPEN" ? Font.Bold : Font.Normal
            }
        }
        BarButton {
            visible: Theme.updateCheck && Updates.count > 0
            onClicked: Updates.run()
            Label { text: "업데이트 " + Updates.count; color: Theme.accent; font.weight: Font.Bold }
        }
        BarButton {
            visible: Rec.recording
            onClicked: Rec.stop()
            Label { text: "● " + Math.floor(Rec.seconds / 60) + ":" + String(Rec.seconds % 60).padStart(2, "0") + "  정지"; color: "#ff7a85"; font.weight: Font.Bold }
        }
        BarButton {
            visible: Sys.layouts.length > 1
            onClicked: Sys.nextLayout()
            Label { text: (Sys.layouts[Sys.layout] || Sys.layouts[0] || "").split(":")[0].toUpperCase(); font.weight: Font.Bold }
        }
        BarButton {
            onClicked: Quickshell.execDetached(["fcitx5-remote", "-t"])
            Label { width: 16; horizontalAlignment: Text.AlignHCenter; font.weight: Font.Bold; text: Sys.hangul ? "한" : "A" }
        }
        BarButton {
            visible: !bar.narrow && Theme.powerOn && Power.mode !== "" && Power.mode !== "balanced"
            onClicked: Ui.openSettings(8)
            Label { text: Power.names[Power.mode] || ""; color: Power.mode === "power-saver" ? "#6ee7a0" : Power.mode === "max" ? "#ff7a85" : "#fbbf24"; font.weight: Font.Bold }
        }
        BarButton {
            visible: Sys.battery >= 0
            enabled: false
            Label { text: (bar.charging ? "⚡ 충전 중 " : Sys.power === "Discharging" ? "" : "전원 연결 ") + Sys.battery + "%" }
            Item {
                width: 25; height: 18
                Rectangle {
                    y: 3; width: 22; height: 12; radius: 3.5
                    color: "transparent"; border.color: Theme.textDim
                    Rectangle {
                        x: 2; y: 2; height: 8; radius: 2
                        width: Math.max(2, 18 * Math.min(100, Sys.battery) / 100)
                        color: bar.charging ? "#6ee7a0" : Sys.battery <= 15 ? "#ff7a85" : Theme.text
                    }
                }
                Rectangle { x: 23; y: 7; width: 2; height: 4; radius: 1; color: Theme.textDim }
            }
        }
        BarButton {
            onClicked: Ui.toggle("launcher")
            Image { source: "icons/search.png"; mipmap: true; width: 16; height: 16; sourceSize: Qt.size(32, 32) }
        }
        BarButton {
            active: Ui.panel === "control"
            onClicked: Ui.toggle("control")
            Label { visible: Sys.vpn !== ""; text: "VPN"; font.pixelSize: 11; font.weight: Font.Bold }
            Image { source: Sys.ethernet ? "icons/ethernet.png" : Sys.wifiIcon; width: Sys.ethernet ? 17 : 20; height: width; sourceSize: Qt.size(40, 40); mipmap: true }
            Image {
                width: 17; height: 17; sourceSize: Qt.size(34, 34); fillMode: Image.PreserveAspectFit
                // 고른 로고 파일이 없어졌으면 별로 대신함
                readonly property bool stell: Theme.controlIcon === "stella" && Theme.stellLogo !== ""
                source: stell && status !== Image.Error ? Theme.stellLogoUrl : "icons/control-star.png"
            }
        }
        BarButton {
            active: Ui.panel === "notify"
            onClicked: Ui.toggle("notify")
            Rectangle { visible: Notify.count > 0; width: 7; height: 7; radius: 4; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
            Label { visible: Theme.dnd; text: "방해 금지"; color: Theme.textDim; font.pixelSize: 11 }
            Label { text: clock.date.toLocaleString(Qt.locale("ko_KR"), "M월 d일 (ddd)  " + (Theme.clock24 ? "HH:mm" : "AP h:mm") + (Theme.clockSeconds ? ":ss" : "")) }
        }
    }
}
