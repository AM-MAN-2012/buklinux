// 설정 > 와이파이 아래쪽의 VPN
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property var vpns: []
    property string login: ""       // 계정을 적는 중인 VPN 의 uuid
    property string message: ""
    onActiveChanged: if (active) { message = ""; login = ""; refresh() }
    function refresh() { if (!read.running) read.running = true }

    Process {
        id: read
        command: ["buk-net", "status"]
        stdout: StdioCollector {
            onStreamFinished: { try { const d = JSON.parse(text); page.vpns = d.vpn } catch (e) {} }
        }
    }
    Process {
        id: act
        property string input: ""
        stdinEnabled: true
        onStarted: { write(input + "\n"); input = ""; stdinEnabled = false }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            page.message = code === 0 ? "" : errors.text.trim() || "하지 못했어요."
            page.refresh()
        }
    }
    function run(args, input) {
        if (act.running) return
        message = ""; act.input = input || ""
        act.command = args; act.stdinEnabled = true; act.running = true
    }
    Process {
        id: picker
        command: ["sh", "-c", "exec zenity --file-selection --title='VPN 설정 파일' --filename=\"$HOME/\" --file-filter='VPN | *.ovpn *.conf'"]
        stdout: StdioCollector { onStreamFinished: { const p = text.replace(/\n$/, ""); if (p) page.run(["buk-net", "import", p]) } }
    }

    Heading { text: "VPN" }
    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; text: "VPN 업체나 회사에서 받은 설정 파일(.ovpn 또는 .conf)을 가져오세요." }
    Repeater {
        model: page.vpns
        Column {
            id: row
            required property var modelData
            width: page.width; spacing: 6
            Item {
                width: parent.width; height: 34
                Label { height: 34; width: parent.width - 220; text: row.modelData.name + "  " + row.modelData.kind + (row.modelData.on ? "  ● 연결됨" : "") }
                Row {
                    anchors.right: parent.right; y: 3; spacing: 6
                    PillButton { text: row.modelData.on ? "끊기" : "연결"; primary: !row.modelData.on; onClicked: page.run(["buk-net", row.modelData.on ? "down" : "up", row.modelData.uuid]) }
                    PillButton { visible: row.modelData.kind !== "WireGuard"; text: "계정"; onClicked: page.login = page.login === row.modelData.uuid ? "" : row.modelData.uuid }
                    PillButton { text: "삭제"; onClicked: page.run(["buk-net", "delete", row.modelData.uuid]) }
                }
            }
            Row {
                visible: page.login === row.modelData.uuid
                spacing: 6
                Field { id: who; width: 160; hint: "사용자 이름" }
                Field { id: pass; width: 160; hint: "암호"; secret: true; onAccepted: go.clicked() }
                PillButton { id: go; y: 2; text: "연결"; primary: true; onClicked: { page.run(["buk-net", "up", row.modelData.uuid, who.text], pass.text); pass.text = "" } }
            }
        }
    }
    PillButton { text: "설정 파일 가져오기…"; onClicked: if (!picker.running) picker.running = true }

    Label { visible: page.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: page.message; font.pixelSize: 11 }
}
