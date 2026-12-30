// 설정 > VPN·핫스팟
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property var vpns: []
    property string wifi: ""
    property string hotspot: ""
    property string login: ""       // 계정을 적는 중인 VPN 의 uuid
    property string message: ""
    onActiveChanged: if (active) { message = ""; login = ""; refresh() }
    function refresh() { if (!read.running) read.running = true }

    Process {
        id: read
        command: ["torii-net", "status"]
        stdout: StdioCollector {
            onStreamFinished: { try { const d = JSON.parse(text); page.vpns = d.vpn; page.wifi = d.wifi; page.hotspot = d.hotspot } catch (e) {} }
        }
    }
    Process {
        id: act
        property string input: ""
        property var after: null
        stdinEnabled: true
        onStarted: { write(input + "\n"); input = ""; stdinEnabled = false }
        stdout: StdioCollector { id: out }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            page.message = code === 0 ? "" : errors.text.trim() || "하지 못했어요."
            const next = after; after = null
            if (code === 0 && next) next(out.text.trim())
            page.refresh()
        }
    }
    function run(args, input, after) {
        if (act.running) return
        message = ""; act.input = input || ""; act.after = after || null
        act.command = args; act.stdinEnabled = true; act.running = true
    }
    // 방화벽이 켜져 있을 때만 핫스팟용 규칙을 넣고 뺌 (암호 창)
    function firewall(action, device) {
        if (!device) return
        Quickshell.execDetached(["sh", "-c", "grep -q '^ENABLED=yes' /etc/ufw/ufw.conf && exec pkexec /usr/bin/torii-admin \"$1\" \"$2\"", "sh", action, device])
    }

    Process {
        id: picker
        command: ["sh", "-c", "exec zenity --file-selection --title='VPN 설정 파일' --filename=\"$HOME/\" --file-filter='VPN | *.ovpn *.conf'"]
        stdout: StdioCollector { onStreamFinished: { const p = text.replace(/\n$/, ""); if (p) page.run(["torii-net", "import", p]) } }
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
                    PillButton { text: row.modelData.on ? "끊기" : "연결"; primary: !row.modelData.on; onClicked: page.run(["torii-net", row.modelData.on ? "down" : "up", row.modelData.uuid]) }
                    PillButton { visible: row.modelData.kind !== "WireGuard"; text: "계정"; onClicked: page.login = page.login === row.modelData.uuid ? "" : row.modelData.uuid }
                    PillButton { text: "삭제"; onClicked: page.run(["torii-net", "delete", row.modelData.uuid]) }
                }
            }
            Row {
                visible: page.login === row.modelData.uuid
                spacing: 6
                Field { id: who; width: 160; hint: "사용자 이름" }
                Field { id: pass; width: 160; hint: "암호"; secret: true; onAccepted: go.clicked() }
                PillButton { id: go; y: 2; text: "연결"; primary: true; onClicked: { page.run(["torii-net", "up", row.modelData.uuid, who.text], pass.text); pass.text = "" } }
            }
        }
    }
    PillButton { text: "설정 파일 가져오기…"; onClicked: if (!picker.running) picker.running = true }

    Heading { text: "핫스팟" }
    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; text: "이 컴퓨터를 와이파이 공유기처럼 써요. 와이파이 장치가 하나면 켜는 동안 지금 와이파이는 끊겨요. 인터넷을 나눠 주려면 유선이나 휴대폰 USB 연결이 있어야 해요." }
    Label { visible: page.wifi === ""; text: "와이파이 장치가 없어요."; color: Theme.textDim }
    Column {
        visible: page.wifi !== "" && page.hotspot === ""
        spacing: 6
        Field { id: ssid; hint: "핫스팟 이름"; text: "buki-hotspot" }
        Field { id: key; hint: "암호 (8자 이상)"; secret: true }
        PillButton { text: "핫스팟 켜기"; primary: true; onClicked: page.run(["torii-net", "hotspot-on", ssid.text], key.text, d => page.firewall("hotspot-allow", d)) }
    }
    Row {
        visible: page.hotspot !== ""
        spacing: 10
        Label { height: 28; text: "● 켜짐: " + page.hotspot }
        PillButton { text: "끄기"; onClicked: page.run(["torii-net", "hotspot-off"], "", d => page.firewall("hotspot-deny", d)) }
    }
    Label { visible: page.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: page.message; font.pixelSize: 11 }
}
