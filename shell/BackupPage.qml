// 설정 > 백업·복원
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property var points: []
    property var missing: []
    property string message: ""
    property string ask: ""        // 한 번 더 눌러야 실행되는 동작
    property bool restored: false
    onActiveChanged: if (active) { message = ""; ask = ""; restored = false; missing = []; list.running = true }

    Process {
        id: list
        command: ["torii-backup", "list"]
        stdout: StdioCollector { onStreamFinished: { try { page.points = JSON.parse(text) } catch (e) { page.points = [] } } }
    }
    Process {
        id: act
        property string kind: ""
        stdout: StdioCollector { id: result }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (code !== 0) page.message = errors.text.trim().split("\n").pop() || "하지 못했어요."
            else if (kind === "restore") { page.restored = true; page.missing = JSON.parse(result.text || "[]"); page.message = "설정을 되돌렸어요." }
            else if (kind === "files") page.message = result.text.trim() ? "저장했어요: " + result.text.trim() : ""
            else page.message = ""
            list.running = true
        }
    }
    function run(kind, command) { if (act.running) return; act.kind = kind; act.command = command; page.ask = ""; page.message = kind === "files" ? "백업하는 중…" : ""; act.running = true }
    function confirm(key, command, kind) { if (ask === key) run(kind, command); else ask = key }

    Heading { text: "복원 지점" }
    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 11; text: "부키 설정과 설치한 앱 목록을 저장해요. 시스템 전체를 되돌리는 기능은 아니에요." }
    PillButton { text: "지금 복원 지점 만들기"; primary: true; onClicked: page.run("create", ["torii-backup", "create"]) }
    Label { visible: page.points.length === 0; text: "아직 만든 복원 지점이 없어요."; color: Theme.textDim }
    Repeater {
        model: page.points
        Item {
            id: row
            required property var modelData
            width: page.width; height: 34
            Label { height: 34; width: parent.width - 220; text: row.modelData.date + "  ·  " + row.modelData.label }
            Row {
                anchors.right: parent.right; y: 3; spacing: 6
                PillButton { text: page.ask === "r" + row.modelData.id ? "한 번 더 누르면 복원" : "복원"; onClicked: page.confirm("r" + row.modelData.id, ["torii-backup", "restore", row.modelData.id], "restore") }
                PillButton { text: page.ask === "d" + row.modelData.id ? "정말 삭제" : "삭제"; onClicked: page.confirm("d" + row.modelData.id, ["torii-backup", "delete", row.modelData.id], "delete") }
            }
        }
    }
    Row {
        spacing: 6; visible: page.restored
        PillButton { text: "지금 적용"; primary: true; onClicked: Quickshell.execDetached(["sh", "-c", "torii-wm reload; torii-ctl restart"]) }
        PillButton {
            visible: page.missing.length > 0; text: "빠진 앱 " + page.missing.length + "개 설치"
            onClicked: Quickshell.execDetached(["foot", "-e", "sh", "-c", "sudo pacman -S --needed -- \"$@\"; echo; echo Enter 를 누르면 닫혀요; read x", "sh"].concat(page.missing))
        }
    }

    Heading { text: "내 파일 백업" }
    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 11; text: "문서·사진·음악·동영상·바탕화면·다운로드와 복원 지점을 압축 파일 하나로 저장해요. 풀 때는 압축 앱에서 열면 돼요." }
    PillButton {
        text: "저장할 곳 고르기"
        onClicked: page.run("files", ["sh", "-c", "d=$(zenity --file-selection --directory --title='백업을 저장할 곳') || exit 0; exec torii-backup files \"$d\""])
    }
    Label { visible: page.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: page.message; font.pixelSize: 11 }
}
