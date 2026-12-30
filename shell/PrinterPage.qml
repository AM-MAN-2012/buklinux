// 설정 > 프린터 (CUPS)
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property bool on: false
    property var printers: []
    property string main: ""
    property int jobs: 0
    property string message: ""
    onActiveChanged: if (active) { message = ""; read.running = true }

    Process {
        id: read
        command: ["sh", "-c", "export LC_ALL=C; systemctl is-active -q cups.socket && echo on || echo off; echo \"$(lpstat -d 2>/dev/null | sed -n 's/^system default destination: //p')\"; lpstat -o 2>/dev/null | wc -l; lpstat -e 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                page.on = l[0] === "on"; page.main = l[1] || ""; page.jobs = Number(l[2]) || 0; page.printers = l.slice(3).filter(p => p)
            }
        }
    }
    Timer { running: page.active && page.on; interval: 5000; repeat: true; onTriggered: read.running = true }
    Process {
        id: act
        property string done: ""
        onExited: code => { page.message = code === 0 ? done : "하지 못했어요. 암호 확인을 취소했는지 확인해 주세요."; read.running = true }
    }
    function run(command, done) { if (act.running) return; page.message = ""; act.done = done; act.command = command; act.running = true }

    Heading { text: "프린터" }
    Toggle {
        label: "인쇄 기능"; note: "켜면 같은 와이파이의 프린터를 자동으로 찾아요 (암호 필요)"
        checked: page.on; onChanged: v => page.run(["pkexec", "/usr/bin/torii-admin", v ? "printer-on" : "printer-off"], "")
    }
    Label { visible: page.on && page.printers.length === 0; text: "아직 찾은 프린터가 없어요."; color: Theme.textDim }
    Repeater {
        model: page.on ? page.printers : []
        Item {
            id: row
            required property string modelData
            width: page.width; height: 34
            Label { height: 34; width: parent.width - 240; text: row.modelData + (page.main === row.modelData ? "  ✓ 기본" : "") }
            Row {
                anchors.right: parent.right; y: 3; spacing: 6
                PillButton { text: "기본으로"; visible: page.main !== row.modelData; onClicked: page.run(["lpoptions", "-d", row.modelData], "기본 프린터를 바꿨어요.") }
                PillButton { text: "테스트 인쇄"; onClicked: page.run(["lp", "-d", row.modelData, "/usr/share/torii-shell/defaults/testpage.txt"], "테스트 페이지를 보냈어요.") }
            }
        }
    }
    Row {
        spacing: 6; visible: page.on
        PillButton { text: "새로 찾기"; onClicked: read.running = true }
        PillButton { text: "대기 중인 인쇄 " + page.jobs + "건 취소"; visible: page.jobs > 0; onClicked: page.run(["cancel", "-a"], "취소했어요.") }
        PillButton { text: "고급 관리 (USB·구형 프린터)"; onClicked: Quickshell.execDetached(["xdg-open", "http://localhost:631"]) }
    }
    Label { visible: page.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: page.message; font.pixelSize: 11 }
}
