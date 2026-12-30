// 스크린샷 도구 막대
import QtQuick
import Quickshell

Overlay {
    id: capture
    name: "capture"
    property int delay: 0

    function shoot(mode) {
        Ui.close()
        // 막대가 화면에서 사라진 뒤에 찍음
        Quickshell.execDetached(["torii-shot", mode, String(Math.max(0.3, delay))])
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - 110
        width: row.width + 24; height: 52
        radius: Theme.radius + 4
        color: Theme.panel; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Row {
            id: row
            anchors.centerIn: parent; spacing: 8
            PillButton { text: "전체 화면"; onClicked: capture.shoot("screen") }
            PillButton { text: "이 모니터"; onClicked: capture.shoot("monitor") }
            PillButton { text: "창"; onClicked: capture.shoot("window") }
            PillButton { text: "영역"; primary: true; onClicked: capture.shoot("area") }
            Rectangle { width: 1; height: 28; color: Theme.line }
            PillButton {
                text: capture.delay ? capture.delay + "초 뒤" : "바로"
                onClicked: capture.delay = capture.delay === 0 ? 5 : capture.delay === 5 ? 10 : 0
            }
            Rectangle { width: 1; height: 28; color: Theme.line }
            PillButton { text: "화면 녹화"; onClicked: { Ui.close(); Rec.start("screen") } }
            PillButton { text: "영역 녹화"; onClicked: { Ui.close(); Rec.start("area") } }
            PillButton { text: "소리 함께"; primary: Rec.audio; onClicked: Rec.audio = !Rec.audio }
        }
    }
}
