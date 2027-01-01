// 윈도우의 ⊞+P 처럼 화면 사용 방식을 고르는 목록
import QtQuick

Column {
    id: list
    property int cursor: -1
    signal chosen()
    spacing: 4
    readonly property var modes: [
        { key: "internal", name: "PC 화면만", a: true, b: false },
        { key: "mirror", name: "복제", a: true, b: true },
        { key: "extend", name: "확장", a: true, b: true },
        { key: "second", name: "두 번째 화면만", a: false, b: true }
    ]
    // 노트북 화면이 없는 PC 에서는 "두 번째 화면만" 을 뺌
    function allowed(key) {
        if (!Display.external) return key === "internal"
        return Display.hasBuiltin || key !== "second"
    }
    readonly property string active: !Display.external ? "internal"
        : Display.hasBuiltin || Display.mode === "mirror" || Display.mode === "internal" ? Display.mode : "extend"
    function pick(i) {
        if (!allowed(modes[i].key)) return
        Display.set("mode", modes[i].key); chosen()
    }

    Repeater {
        model: list.modes
        Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool current: list.active === modelData.key
            readonly property bool usable: list.allowed(modelData.key)
            width: list.width; height: 44; radius: 8
            color: area.containsMouse || list.cursor === index ? Theme.raised : "transparent"
            border.width: list.cursor === index ? 1 : 0; border.color: Theme.text
            opacity: usable ? 1 : 0.4
            Rectangle { visible: row.current; x: 3; y: 12; width: 3; height: 20; radius: 2; color: Theme.accent }
            Row {
                x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Repeater {
                    model: [row.modelData.a, row.modelData.b]
                    Rectangle {
                        required property bool modelData
                        width: 20; height: 14; radius: 3
                        color: modelData ? Theme.accent : "transparent"
                        border.color: modelData ? Theme.accent : Theme.textDim
                    }
                }
            }
            Label { x: 76; height: 44; text: row.modelData.name }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: list.pick(row.index) }
        }
    }
}
