// 설정 > 사용자 계정
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property var users: []
    property string editing: ""      // 암호를 바꾸는 중인 계정
    property string removing: ""     // 삭제를 한 번 더 확인하는 계정
    property bool adminNew: false
    property string message: ""
    onActiveChanged: if (active) { message = ""; editing = ""; removing = ""; refresh() }
    function refresh() { if (!read.running) read.running = true }

    Process {
        id: read
        command: ["buk-users"]
        stdout: StdioCollector { onStreamFinished: { try { page.users = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: act
        property string input: ""
        stdinEnabled: true
        onStarted: { write(input + "\n"); input = ""; stdinEnabled = false }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            page.message = code === 0 ? "바꿨어요." : code === 126 || code === 127 ? "암호 확인이 안 돼서 바꾸지 않았어요." : errors.text.trim() || "하지 못했어요."
            page.refresh()
        }
    }
    function admin(args, input) {
        if (act.running) return
        message = ""; act.input = input || ""; act.command = ["pkexec", "/usr/bin/buk-admin"].concat(args)
        act.stdinEnabled = true; act.running = true
    }
    Heading { text: "사용자 계정" }
    Repeater {
        model: page.users
        Column {
            id: row
            required property var modelData
            width: page.width; spacing: 6
            Item {
                width: parent.width; height: 34
                Label { height: 34; width: parent.width - 270; text: row.modelData.name + (row.modelData.current ? " (나)" : "") + (row.modelData.admin ? "  · 관리자" : "") }
                Row {
                    anchors.right: parent.right; y: 3; spacing: 6
                    PillButton { text: "암호"; onClicked: page.editing = page.editing === row.modelData.name ? "" : row.modelData.name }
                    PillButton { visible: !row.modelData.current; text: row.modelData.admin ? "일반으로" : "관리자로"; onClicked: page.admin(["user-admin", row.modelData.name, row.modelData.admin ? "off" : "on"]) }
                    PillButton {
                        visible: !row.modelData.current
                        text: page.removing === row.modelData.name ? "정말 삭제" : "삭제"
                        onClicked: {
                            if (page.removing !== row.modelData.name) { page.removing = row.modelData.name; page.message = "계정만 지워요. 파일은 /home/" + row.modelData.name + " 에 남아요."; return }
                            page.removing = ""; page.admin(["user-delete", row.modelData.name])
                        }
                    }
                }
            }
            Row {
                visible: page.editing === row.modelData.name
                spacing: 6
                Field { id: first; width: 160; hint: "새 암호"; secret: true }
                Field { id: again; width: 160; hint: "한 번 더"; secret: true; onAccepted: save.clicked() }
                PillButton {
                    id: save; y: 2; text: "바꾸기"; primary: true
                    onClicked: {
                        if (first.text !== again.text) { page.message = "두 암호가 달라요."; return }
                        page.admin(["user-passwd", row.modelData.name], first.text)
                        first.text = ""; again.text = ""; page.editing = ""
                    }
                }
            }
        }
    }
    Label { text: "새 계정"; font.weight: Font.Bold }
    Row {
        spacing: 6
        Field { id: name; width: 160; hint: "이름 (영어 소문자)" }
        Field { id: pass; width: 160; hint: "암호"; secret: true }
    }
    Toggle { label: "관리자 (설치·설정 변경 가능)"; checked: page.adminNew; onChanged: v => page.adminNew = v }
    PillButton {
        text: "계정 만들기"; primary: true
        onClicked: { if (!name.text || !pass.text) { page.message = "이름과 암호를 적어 주세요."; return } page.admin(["user-add", name.text, page.adminNew ? "admin" : "user"], pass.text); name.text = ""; pass.text = "" }
    }
    Label { visible: page.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: page.message; font.pixelSize: 11 }
}
