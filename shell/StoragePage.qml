import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property var info: null
    property string asking: ""
    onActiveChanged: if (active) { asking = ""; scan.running = true }

    function size(b) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (b >= 1000 && i < 4) { b /= 1000; i++ }
        return Number(b.toFixed(i > 2 ? 1 : 0)) + " " + units[i]
    }
    Process {
        id: scan
        command: ["torii-system", "storage"]
        stdout: StdioCollector { onStreamFinished: { try { page.info = JSON.parse(text) } catch (e) {} } }
    }
    Process { id: clean; onExited: scan.running = true }
    function run(key) {
        if (asking !== key) { asking = key; return }
        asking = ""
        if (clean.running) return
        clean.command = key === "packages" ? ["pkexec", "pacman", "-Sc", "--noconfirm"] : ["torii-system", "clean", key]
        clean.running = true
    }

    Heading { text: "시스템 디스크" }
    Label { visible: !page.info; text: "계산하는 중…"; color: Theme.textDim }
    Label { visible: !!page.info; text: page.info ? page.size(page.info.free) + " 남음 / " + page.size(page.info.total) : "" }
    Rectangle {
        width: parent.width; height: 12; radius: 6; color: Theme.raised
        Rectangle { height: 12; radius: 6; color: Theme.accent; width: page.info ? parent.width * page.info.used / page.info.total : 0 }
    }
    Heading { text: "내 폴더" }
    Repeater {
        model: page.info ? page.info.folders : []
        Item {
            required property var modelData
            width: page.width; height: 24
            Label { height: 24; text: parent.modelData[0] }
            Label { anchors.right: parent.right; height: 24; text: page.size(parent.modelData[1]); color: Theme.textDim }
        }
    }
    Heading { text: "정리" }
    Repeater {
        model: [["trash", "휴지통", "휴지통의 파일을 완전히 삭제"], ["thumbnails", "미리보기 캐시", "다시 필요하면 자동으로 만들어짐"], ["packages", "설치 파일 캐시", "지금 설치 안 된 패키지 파일 삭제 (암호 필요)"]]
        Item {
            required property var modelData
            width: page.width; height: 44
            Label { height: 24; text: parent.modelData[1] + "  " + (page.info ? page.size(page.info[parent.modelData[0]]) : "") }
            Label { y: 22; height: 18; text: parent.modelData[2]; color: Theme.textDim; font.pixelSize: 11 }
            PillButton {
                anchors.right: parent.right; y: 6
                text: clean.running ? "정리 중…" : page.asking === parent.modelData[0] ? "정말 삭제" : "비우기"
                primary: page.asking === parent.modelData[0]
                onClicked: page.run(parent.modelData[0])
            }
        }
    }
    PillButton { text: "디스크 유틸리티 열기"; onClicked: Quickshell.execDetached(["torii-ctl", "disks"]) }
}
