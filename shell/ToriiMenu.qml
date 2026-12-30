import QtQuick
import Quickshell

Overlay {
    name: "menu"
    onVisibleChanged: pending = ""
    // 종료처럼 되돌릴 수 없는 항목은 한 번 더 눌러야 실행
    property string pending: ""
    id: menu

    readonly property var entries: [
        { label: "앱 검색", panel: "launcher" },
        { label: "터미널", command: ["foot"] },
        { label: "파일", command: ["torii-ctl", "files"] },
        { label: "시스템 설정", settings: true },
        {},
        { label: "잠자기", command: ["systemctl", "suspend"] },
        { label: "재시동", command: ["systemctl", "reboot"], confirm: true },
        { label: "시스템 종료", command: ["systemctl", "poweroff"], confirm: true },
        {},
        { label: "로그아웃", command: ["sh", "-c", "loginctl terminate-session \"$XDG_SESSION_ID\""], confirm: true }
    ]
    function run(e) {
        if (e.confirm && pending !== e.label) { pending = e.label; return }
        if (e.settings) { Ui.openSettings(); return }
        if (e.panel) { Ui.panel = e.panel; return }
        Ui.close()
        Quickshell.execDetached(e.command)
    }

    Rectangle {
        x: 8; y: Theme.barHeight + 6
        width: 230; height: column.height + 12
        radius: Theme.radius
        color: Theme.panel
        border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Column {
            id: column
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: menu.entries
                Item {
                    id: row
                    required property var modelData
                    readonly property bool separator: !modelData.label
                    width: column.width; height: separator ? 11 : 30
                    Rectangle { visible: row.separator; x: 8; y: 5; width: parent.width - 16; height: 1; color: Theme.line }
                    Rectangle {
                        visible: !row.separator
                        anchors.fill: parent; radius: 8
                        color: area.containsMouse ? Theme.accent : "transparent"
                        Label {
                            x: 12; height: 30
                            color: area.containsMouse ? "#17122a" : Theme.text
                            text: !row.modelData.label ? "" : menu.pending === row.modelData.label ? row.modelData.label + " – 한 번 더 누르기" : row.modelData.label
                        }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: menu.run(row.modelData) }
                    }
                }
            }
        }
    }
}
