// 설정의 모니터 화면
import QtQuick

Column {
    id: page
    property bool active: false
    readonly property var turns: [["0", "가로"], ["1", "세로 (90°)"], ["2", "뒤집기 (180°)"], ["3", "세로 (270°)"]]
    spacing: 12
    onActiveChanged: if (active) Display.refresh()
    // 열어 둔 동안 케이블을 꽂고 빼는 것을 반영
    Timer { interval: 2000; running: page.active; repeat: true; onTriggered: Display.refresh() }

    component Choice: Row {
        id: choice
        property string key: ""
        property var options: []
        spacing: 8
        Repeater {
            model: choice.options
            PillButton {
                required property var modelData
                text: modelData[1]
                primary: Display[choice.key] === modelData[0]
                onClicked: Display.set(choice.key, modelData[0])
            }
        }
    }

    Label { text: "화면 정보"; font.weight: Font.Bold }
    Label { visible: Display.monitors.length === 0; text: "연결된 화면: " + (Display.outputs.join(", ") || "확인 중…"); color: Theme.textDim }
    Repeater {
        model: Display.monitors
        MonitorCard { required property var modelData; monitor: modelData; width: page.width }
    }
    Label { text: "여러 화면 (Super+P)"; font.weight: Font.Bold }
    ModeList { width: parent.width }
    Label { visible: Display.external && Display.mode === "extend"; text: "두 번째 화면 위치"; font.weight: Font.Bold }
    Choice { visible: Display.external && Display.mode === "extend"; key: "position"; options: [["left", "왼쪽"], ["up", "위"], ["down", "아래"], ["right", "오른쪽"]] }
    Arrange { width: parent.width }
    Label { text: "노트북 화면 방향"; font.weight: Font.Bold }
    Choice { key: "rot_in"; options: page.turns }
    Label { visible: Display.external; text: "외부 모니터 방향"; font.weight: Font.Bold }
    Choice { visible: Display.external; key: "rot_out"; options: page.turns }
    Label { text: "노트북 화면 배율"; font.weight: Font.Bold }
    Choice { key: "scale_in"; options: [["1", "100%"], ["1.25", "125%"], ["1.5", "150%"]] }
    Label { visible: Display.external; text: "외부 모니터 배율"; font.weight: Font.Bold }
    Choice { visible: Display.external; key: "scale_out"; options: [["1", "100%"], ["1.25", "125%"], ["1.5", "150%"]] }
    Label { text: "클램쉘 모드"; font.weight: Font.Bold }
    Choice { key: "clamshell"; options: [["on", "켜기"], ["off", "끄기"]] }
    Label {
        width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim
        text: "켜면 외부 모니터를 연결한 채 덮개를 닫아도 계속 쓸 수 있어요. 끄면 덮개를 닫을 때 절전해요."
    }
}
