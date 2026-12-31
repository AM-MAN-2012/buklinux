// 상단바 방송 현황을 누르면 열리는 메뉴
import QtQuick
import Quickshell
import "stellive.js" as Stel

Overlay {
    id: panel
    name: "live"

    Rectangle {
        anchors.right: parent.right; anchors.rightMargin: 8
        y: Theme.barHeight + 8
        width: 320; height: Math.min(column.implicitHeight + 24, parent.height - y - 20)
        radius: Theme.radius + 4
        color: Theme.panel; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Flickable {
            anchors { fill: parent; margins: 12 }
            clip: true; contentHeight: column.implicitHeight; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: column
                width: parent.width; spacing: 8
                Label { text: Live.member[0]; font.weight: Font.Bold; font.pixelSize: 16 }
                Label {
                    visible: !Live.graduated
                    width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText
                    color: Live.status === "OPEN" ? "#ff6b7a" : Theme.textDim
                    text: Live.status === "OPEN" ? "● 방송 중: " + Live.title : Live.status === "CLOSE" ? "오프라인" : Live.status === "FAIL" ? "상태를 확인하지 못했어요" : "확인 중…"
                }
                PillButton { visible: !Live.graduated; width: parent.width; text: "방송 페이지 열기"; primary: Live.status === "OPEN"; onClicked: { Ui.close(); Live.open(Live.liveUrl) } }
                PillButton { visible: !Live.graduated; width: parent.width; text: "채널 페이지 열기"; onClicked: { Ui.close(); Live.open(Live.channelUrl) } }
                PillButton { visible: !Live.graduated; width: parent.width; text: "지금 확인"; onClicked: Live.check() }
                Column {
                    visible: Live.graduated
                    width: parent.width; spacing: 6; topPadding: 10; bottomPadding: 14
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: "🐉💎"; font.pixelSize: 40 }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: "그립습니다"; font.pixelSize: 15 }
                }
                Toggle { label: "방송 시작하면 자동으로 열기"; checked: Theme.liveAutoOpen; onChanged: v => Theme.set("liveAutoOpen", v) }
                Label { text: "다른 멤버 보기"; color: Theme.textDim; font.pixelSize: 11 }
                Flow {
                    width: parent.width; spacing: 4
                    Repeater {
                        model: Stel.members
                        PillButton { required property var modelData; text: modelData[1]; primary: Theme.liveMember === modelData[1]; onClicked: Theme.set("liveMember", modelData[1]) }
                    }
                }
                PillButton { text: "상단바에서 숨기기"; onClicked: { Ui.close(); Theme.set("liveShow", false) } }
                Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 10; text: "다시 보이게: 설정 → 화면" }
            }
        }
    }
}
