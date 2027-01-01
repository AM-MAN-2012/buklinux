// 설정의 디스플레이 화면
import QtQuick
import Quickshell

Column {
    id: page
    property bool active: false
    spacing: 12
    onActiveChanged: if (active) Display.refresh()
    // 열어 둔 동안 케이블을 꽂고 빼는 것을 반영
    Timer { interval: 2000; running: page.active; repeat: true; onTriggered: Display.refresh() }

    readonly property var current: Display.ordered.find(m => m.name === Display.selected) || Display.ordered[0] || null

    Label { width: parent.width; color: Theme.textDim; text: "디스플레이를 선택하여 설정을 바꿉니다. 끌어서 다시 정렬합니다." }
    Arrange { id: arrange; width: parent.width }

    Item {
        width: parent.width; height: Math.max(32, modes.height)
        Row {
            visible: arrange.arrangeable
            spacing: 6
            PillButton { text: "◀"; onClicked: arrange.nudge(-10, 0) }
            PillButton { text: "▲"; onClicked: arrange.nudge(0, -10) }
            PillButton { text: "▼"; onClicked: arrange.nudge(0, 10) }
            PillButton { text: "▶"; onClicked: arrange.nudge(10, 0) }
        }
        Row {
            anchors.right: parent.right
            spacing: 10
            PillButton { height: 32; width: 100; text: "식별"; onClicked: Display.identify() }
            Select {
                id: modes
                value: !Display.external ? "internal" : Display.hasBuiltin || Display.mode === "mirror" || Display.mode === "internal" ? Display.mode : "extend"
                options: !Display.external ? [["internal", "1에만 표시"]]
                    : [["mirror", "디스플레이 복제"], ["extend", "디스플레이 확장"], ["internal", "1에만 표시"]]
                        .concat(Display.hasBuiltin ? [["second", "2에만 표시"]] : [])
                onChosen: v => { if (Display.external) Display.set("mode", v) }
            }
        }
    }
    Label { visible: !Display.external; text: "연결된 외부 모니터가 없어요."; color: Theme.textDim }

    MonitorCard {
        visible: page.current !== null
        width: parent.width
        monitor: page.current || ({})
        number: page.current ? Display.ordered.indexOf(page.current) + 1 : 1
    }

    Item {
        visible: Display.hasBuiltin
        width: parent.width; height: Math.max(32, lid.height)
        Label { height: 32; text: "클램쉘 모드 (덮개를 닫아도 외부 화면 사용)" }
        Select {
            id: lid
            anchors.right: parent.right
            value: Display.clamshell
            options: [["on", "켜기"], ["off", "끄기 (덮개 닫으면 절전)"]]
            onChosen: v => Display.set("clamshell", v)
        }
    }

    Heading { text: "화면 미러링 (TV)" }
    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 11; text: "크롬캐스트·미라캐스트 TV에 화면을 보내요. 처음 누르면 설치 내용을 확인하는 터미널이 열려요. 연결이 안 되면 방화벽을 잠깐 꺼 보세요." }
    PillButton { text: "화면 미러링"; primary: true; onClicked: Quickshell.execDetached(["buk-cast"]) }
}
