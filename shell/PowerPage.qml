import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property string profile: ""
    onActiveChanged: if (active) get.running = true

    Process {
        id: get
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector { onStreamFinished: page.profile = text.trim() }
    }
    Process { id: put; onExited: get.running = true }

    Heading { text: "전원 모드" }
    Choice {
        visible: page.profile !== ""
        label: "성능"
        options: [["power-saver", "절전"], ["balanced", "균형"], ["performance", "최고 성능"]]
        value: page.profile
        onChosen: v => { put.command = ["powerprofilesctl", "set", v]; put.running = true }
    }
    Label {
        visible: page.profile === ""; width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim
        text: "전원 모드를 쓰려면 터미널에서 한 번만 실행하세요:\nsudo systemctl enable --now power-profiles-daemon"
    }
    Heading { text: "자동으로" }
    Choice {
        label: "화면 끄기"
        options: [["0", "안 함"], ["1", "1분"], ["5", "5분"], ["10", "10분"], ["30", "30분"], ["60", "1시간"]]
        value: Options.get("screen_off", "0")
        onChosen: v => Options.set("screen_off", v)
    }
    Choice {
        label: "절전 상태로"
        options: [["0", "안 함"], ["10", "10분"], ["15", "15분"], ["30", "30분"], ["60", "1시간"], ["120", "2시간"]]
        value: Options.get("sleep", "0")
        onChosen: v => Options.set("sleep", v)
    }
    Toggle { label: "자리를 비우면 화면 잠금"; note: "화면이 꺼지고 1분 뒤, 그리고 절전 전에 잠금. 지금 잠그기: Super+L"; checked: Options.on("lock", false); onChanged: v => Options.set("lock", v) }
}
