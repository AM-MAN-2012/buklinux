// 설정 > 사용자·지문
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
    // 지문
    property bool sensor: false
    property var fingers: []
    property bool sudoFinger: false
    property string progress: ""
    readonly property string me: (users.find(u => u.current) || { name: "" }).name

    onActiveChanged: {
        if (active) { message = ""; editing = ""; removing = ""; progress = ""; refresh() }
        else { enroll.running = false }
    }
    function refresh() { if (!read.running) read.running = true; if (!prints.running) prints.running = true }

    Process {
        id: read
        command: ["torii-users"]
        stdout: StdioCollector { onStreamFinished: { try { page.users = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: prints
        command: ["sh", "-c", "export LC_ALL=C; grep -q 'pam_fprintd.so  # torii-shell' /etc/pam.d/sudo && echo on || echo off; fprintd-list \"$(id -un)\" 2>&1"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.sudoFinger = text.startsWith("on\n")
                page.sensor = /found [1-9]\d* devices?/.test(text)
                page.fingers = (text.match(/^ - #\d+: .+$/gm) || []).map(l => l.replace(/^ - #\d+: /, ""))
            }
        }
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
        message = ""; act.input = input || ""; act.command = ["pkexec", "/usr/bin/torii-admin"].concat(args)
        act.stdinEnabled = true; act.running = true
    }
    Process {
        id: enroll
        property int count: 0
        command: ["stdbuf", "-oL", "fprintd-enroll"]
        environment: ({ "LC_ALL": "C" })
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("enroll-stage-passed")) page.progress = "좋아요 (" + (++enroll.count) + "번). 손가락을 뗐다가 다시 대 주세요."
                else if (line.includes("enroll-completed")) page.progress = "지문을 등록했어요."
                else if (line.includes("enroll-failed") || line.includes("enroll-unknown-error") || line.includes("enroll-data-full")) page.progress = "등록하지 못했어요. 다시 해 주세요."
                else if (line.includes("Enroll result:")) page.progress = "잘 안 읽혔어요. 센서 가운데에 다시 대 주세요."
            }
        }
        onExited: code => { if (code !== 0 && !page.progress.startsWith("지문")) page.progress = "등록하지 못했어요."; page.refresh() }
    }
    Process { id: erase; command: ["sh", "-c", "exec fprintd-delete \"$(id -un)\""]; onExited: { page.progress = ""; page.refresh() } }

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

    Heading { text: "지문" }
    Label { visible: !page.sensor; width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; text: "리눅스에서 쓸 수 있는 지문 센서를 찾지 못했어요. 센서가 있어도 드라이버가 없으면 여기에 안 나와요." }
    Column {
        visible: page.sensor
        width: parent.width; spacing: 8
        Label { text: page.fingers.length ? "등록된 지문 " + page.fingers.length + "개" : "등록된 지문이 없어요." }
        Row {
            spacing: 6
            PillButton {
                text: enroll.running ? "취소" : "지문 등록"; primary: !enroll.running
                onClicked: {
                    if (enroll.running) { enroll.running = false; page.progress = ""; return }
                    enroll.count = 0; page.progress = "센서에 손가락(오른손 검지)을 대 주세요."; enroll.running = true
                }
            }
            PillButton { visible: page.fingers.length > 0 && !enroll.running; text: "지문 모두 지우기"; onClicked: erase.running = true }
        }
        Label { visible: page.progress !== ""; width: parent.width; wrapMode: Text.WordWrap; text: page.progress }
        Toggle {
            label: "sudo·암호 창에서도 지문 쓰기"; note: "지문이 안 되면 암호를 물어요. 잠금화면은 등록만 하면 돼요"
            checked: page.sudoFinger; onChanged: v => page.admin(["finger-auth", v ? "on" : "off"])
        }
    }
}
