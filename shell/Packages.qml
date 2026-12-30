// 앱 설치·제거 (Arch 공식 저장소)
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 8
    property bool active: false
    property var installed: []
    property var results: []
    property string message: ""
    property string pending: ""     // 확인을 기다리는 패키지
    property var losing: []         // 지우면 함께 사라지는 것
    property string filter: ""
    onActiveChanged: if (active) { pending = ""; if (!job.running) message = ""; apps.running = true }

    function search() {
        const q = query.text.trim()
        pending = ""
        if (!q || find.running) return
        message = "검색 중…"
        find.command = ["torii-pkg", "search", q]
        find.running = true
    }
    function change(action, pkg) {
        if (job.running) return
        pending = ""
        message = pkg + (action === "install" ? " 설치 중… (암호 창이 뜨면 입력해 주세요)" : " 제거 중…")
        job.action = action
        job.command = ["torii-pkg", action, pkg]
        job.running = true
    }
    function askRemove(pkg) {
        if (check.running || job.running) return
        check.pkg = pkg
        check.command = ["torii-pkg", "preview", pkg]
        check.running = true
    }

    Process {
        id: apps
        command: ["torii-pkg", "apps"]
        stdout: StdioCollector { onStreamFinished: { try { page.installed = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: find
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    page.results = d.results
                    page.message = d.error || (d.results.length ? "" : "찾는 패키지가 없어요. (영어 이름으로 검색해 주세요)")
                } catch (e) { page.message = "검색하지 못했어요." }
            }
        }
    }
    Process {
        id: check
        property string pkg: ""
        stdout: StdioCollector { id: checked }
        stderr: StdioCollector { id: checkError }
        onExited: code => {
            if (code !== 0) { page.message = checkError.text.trim().split("\n").pop(); return }
            page.losing = JSON.parse(checked.text); page.pending = check.pkg; page.message = ""
        }
    }
    Process {
        id: job
        property string action: ""
        stdout: StdioCollector {}
        stderr: StdioCollector { id: jobError }
        onExited: code => {
            const err = jobError.text
            if (code === 0) page.message = action === "install" ? "설치했어요." : "제거했어요."
            else if (code === 126 || code === 127) page.message = "암호 확인이 취소됐어요."
            else if (/404|failed retrieving/.test(err)) page.message = "패키지 목록이 오래됐어요. 시스템 업데이트를 한 뒤 다시 해 주세요."
            else page.message = "실패: " + err.trim().split("\n").pop()
            apps.running = true
            if (query.text.trim()) { find.command = ["torii-pkg", "search", query.text.trim()]; find.running = true }
        }
    }

    Heading { text: "새 앱 설치" }
    Row {
        spacing: 6
        Rectangle {
            width: page.width - 70; height: 28; radius: 8; color: Theme.raised
            TextInput {
                id: query
                anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.pixelSize: 13; clip: true
                onAccepted: page.search()
                Label { visible: !parent.text; text: "이름 검색 (예: vlc, gimp, discord)"; color: Theme.textDim }
            }
        }
        PillButton { text: "검색"; primary: true; onClicked: page.search() }
    }
    PillButton { text: "시스템 업데이트"; onClicked: Quickshell.execDetached(["foot", "-e", "sh", "-c", "sudo pacman -Syu; echo; read -p '엔터를 누르면 닫혀요 ' x"]) }
    Label { visible: page.message !== ""; width: page.width; wrapMode: Text.Wrap; text: page.message; color: Theme.accent }

    // 제거 확인
    Column {
        visible: page.pending !== ""
        width: page.width; spacing: 6
        Label { width: parent.width; wrapMode: Text.Wrap; text: "다음 " + page.losing.length + "개가 삭제돼요: " + page.losing.join(", ") }
        Row {
            spacing: 8
            PillButton { text: "정말 제거"; primary: true; onClicked: page.change("remove", page.pending) }
            PillButton { text: "취소"; onClicked: page.pending = "" }
        }
    }

    Repeater {
        model: page.results
        Item {
            required property var modelData
            width: page.width; height: 44
            Label { width: parent.width - 100; height: 22; text: parent.modelData.pkg + "  " + parent.modelData.version; font.weight: Font.Bold }
            Label { y: 22; width: parent.width - 100; height: 18; text: parent.modelData.about; color: Theme.textDim; font.pixelSize: 11 }
            PillButton {
                anchors.right: parent.right; y: 6
                text: parent.modelData.installed ? "설치됨" : "설치"
                opacity: parent.modelData.installed || job.running ? 0.5 : 1
                onClicked: if (!parent.modelData.installed) page.change("install", parent.modelData.pkg)
            }
        }
    }

    Heading { text: "설치된 앱" }
    Rectangle {
        width: 260; height: 28; radius: 8; color: Theme.raised
        TextInput {
            anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.pixelSize: 13; clip: true
            onTextChanged: page.filter = text.toLowerCase()
            Label { visible: !parent.text; text: "목록에서 찾기"; color: Theme.textDim }
        }
    }
    Repeater {
        model: page.active ? page.installed.filter(a => (a.name + " " + a.pkg).toLowerCase().includes(page.filter)) : []
        Item {
            required property var modelData
            width: page.width; height: 34
            Label { height: 34; width: parent.width - 260; text: parent.modelData.name }
            Label { x: parent.width - 250; height: 34; width: 150; text: parent.modelData.pkg; color: Theme.textDim }
            PillButton { visible: !parent.modelData.locked; anchors.right: parent.right; y: 3; text: "제거"; onClicked: page.askRemove(parent.modelData.pkg) }
            Label { visible: parent.modelData.locked; anchors.right: parent.right; height: 34; text: "시스템 앱"; color: Theme.textDim; font.pixelSize: 11 }
        }
    }
}
