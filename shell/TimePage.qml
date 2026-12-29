import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property string zone: ""
    property bool ntp: false
    property var zones: []
    property string locale: ""
    onActiveChanged: if (active) { message.text = ""; read.running = true }

    Process {
        id: read
        command: ["sh", "-c", "echo \"$(timedatectl show -p Timezone --value)\"; echo \"$(timedatectl show -p NTP --value)\"; echo \"$LANG\"; timedatectl list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                page.zone = l[0] || ""; page.ntp = l[1] === "yes"; page.locale = l[2] || ""; page.zones = l.slice(3).filter(z => z)
            }
        }
    }
    Process {
        id: change
        onExited: code => { message.text = code === 0 ? "" : "바꾸지 못했어요."; read.running = true }
    }
    function run(command) { if (change.running) return; change.command = command; change.running = true }

    Heading { text: "날짜와 시간" }
    Toggle { label: "24시간 표시"; checked: Theme.clock24; onChanged: v => Theme.set("clock24", v) }
    Toggle { label: "초 표시"; checked: Theme.clockSeconds; onChanged: v => Theme.set("clockSeconds", v) }
    Toggle { label: "인터넷에서 시간 자동 맞춤"; checked: page.ntp; onChanged: v => page.run(["timedatectl", "set-ntp", v ? "true" : "false"]) }
    Heading { text: "시간대  ·  지금: " + page.zone }
    Flow {
        width: parent.width; spacing: 6
        Repeater {
            model: [["Asia/Seoul", "서울"], ["Asia/Tokyo", "도쿄"], ["America/Los_Angeles", "로스앤젤레스"], ["America/New_York", "뉴욕"], ["Europe/London", "런던"], ["UTC", "UTC"]]
            PillButton { required property var modelData; text: modelData[1]; primary: page.zone === modelData[0]; onClicked: page.run(["timedatectl", "set-timezone", modelData[0]]) }
        }
    }
    Rectangle {
        width: 260; height: 30; radius: 8; color: Theme.raised
        TextInput {
            id: search; anchors.fill: parent; anchors.margins: 7; color: Theme.text; font.pixelSize: 13; clip: true
            Label { visible: !search.text; text: "다른 도시 검색 (영어)"; color: Theme.textDim }
        }
    }
    Repeater {
        model: search.text.length > 1 ? page.zones.filter(z => z.toLowerCase().includes(search.text.toLowerCase())).slice(0, 8) : []
        PillButton { required property string modelData; text: modelData; onClicked: { page.run(["timedatectl", "set-timezone", modelData]); search.text = "" } }
    }
    Label { id: message; color: Theme.textDim }
    Heading { text: "언어" }
    Label { text: "시스템 언어: " + page.locale }
    Label { text: "한글 입력: 오른쪽 Alt (한/영)"; color: Theme.textDim }
    PillButton { text: "입력기 설정 열기"; onClicked: Quickshell.execDetached(["fcitx5-configtool"]) }
}
