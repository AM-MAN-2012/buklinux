// 설정 > 방화벽 (ufw)
import QtQuick
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property bool on: false
    property bool ssh: false
    property string message: ""
    onActiveChanged: if (active) { message = ""; read.running = true }

    Process {
        id: read
        command: ["sh", "-c", "grep -q '^ENABLED=yes' /etc/ufw/ufw.conf 2>/dev/null && systemctl is-enabled -q ufw && echo on || echo off; cat /var/lib/buklinux/firewall-ssh 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: { const l = text.split("\n"); page.on = l[0] === "on"; page.ssh = l[1] === "on" }
        }
    }
    Process {
        id: act
        stderr: StdioCollector { id: errors }
        onExited: code => {
            // 126·127 은 암호 창을 닫았거나 확인에 실패한 경우
            page.message = code === 0 ? "" : code === 126 || code === 127 ? "암호 확인이 안 돼서 바꾸지 않았어요."
                : "바꾸지 못했어요. 업데이트한 뒤라면 다시 시작해 보세요.\n" + errors.text.trim()
            read.running = true
        }
    }
    function run(args) { if (act.running) return; page.message = ""; act.command = ["pkexec", "/usr/bin/buk-admin"].concat(args); act.running = true }

    Heading { text: "방화벽" }
    Toggle {
        label: "방화벽"; note: "밖에서 들어오는 연결을 막아요. 인터넷 사용은 그대로예요 (암호 필요)"
        checked: page.on; onChanged: v => page.run([v ? "firewall-on" : "firewall-off"])
    }
    Toggle {
        visible: page.on
        label: "SSH 접속 허용"; note: "다른 컴퓨터에서 ssh 로 이 컴퓨터에 들어올 때만 켜세요"
        checked: page.ssh; onChanged: v => page.run(["firewall-ssh", v ? "on" : "off"])
    }
    Label { visible: page.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: page.message; font.pixelSize: 11 }
}
