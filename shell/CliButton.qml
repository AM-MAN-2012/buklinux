// 설정 > 정보: 글자(CLI) 화면으로 전환. 그래픽 화면과 열린 앱은 그대로 남음
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: root
    readonly property int here: Number(Quickshell.env("XDG_VTNR")) || 1
    readonly property int there: here === 3 ? 4 : 3
    property bool failed: false
    spacing: 6
    topPadding: 8

    PillButton {
        text: "CLI 모드로 가기"
        primary: true
        onClicked: { root.failed = false; go.running = true }
    }
    Label {
        width: root.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 11
        text: "글자 화면으로 바뀌어요. 열어 둔 앱은 그대로예요. 돌아오려면 Ctrl+Alt+F" + root.here
    }
    Label { visible: root.failed; text: "전환하지 못했어요. Ctrl+Alt+F" + root.there + " 를 직접 눌러 주세요."; font.pixelSize: 11 }

    Process {
        id: go
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/seat/seat0",
                  "org.freedesktop.login1.Seat", "SwitchTo", "u", String(root.there)]
        onExited: code => root.failed = code !== 0
    }
}
