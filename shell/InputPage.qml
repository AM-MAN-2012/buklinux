import QtQuick

Column {
    id: page
    spacing: 10
    property bool active: false
    Heading { text: "마우스" }
    SliderRow {
        width: parent.width; label: "포인터 속도"
        value: (Options.num("sensitivity", 0) + 1) / 2
        valueText: Math.round(Options.num("sensitivity", 0) * 100)
        onMoved: v => Options.set("sensitivity", (v * 2 - 1).toFixed(2))
    }
    Toggle { label: "포인터 가속"; note: "끄면 마우스를 움직인 만큼만 이동 (게임용)"; checked: Options.get("accel", "adaptive") !== "flat"; onChanged: v => Options.set("accel", v ? "adaptive" : "flat") }
    Toggle { label: "자연스러운 스크롤 (마우스)"; checked: Options.on("mouse_natural", false); onChanged: v => Options.set("mouse_natural", v) }
    Toggle { label: "왼손잡이 (좌우 버튼 바꾸기)"; checked: Options.on("left_handed", false); onChanged: v => Options.set("left_handed", v) }
    Heading { text: "터치패드" }
    Toggle { label: "자연스러운 스크롤"; checked: Options.on("touch_natural", true); onChanged: v => Options.set("touch_natural", v) }
    Toggle { label: "두드려서 클릭"; checked: Options.on("tap", true); onChanged: v => Options.set("tap", v) }
    Heading { text: "키보드" }
    LayoutSettings { width: parent.width; active: page.active }
    SliderRow {
        width: parent.width; label: "키 반복 속도"
        value: (Options.num("repeat_rate", 25) - 5) / 55
        valueText: "초당 " + Options.num("repeat_rate", 25) + "번"
        onMoved: v => Options.set("repeat_rate", Math.round(5 + v * 55))
    }
    SliderRow {
        width: parent.width; label: "반복하기 전 대기"
        value: (Options.num("repeat_delay", 600) - 200) / 800
        valueText: Options.num("repeat_delay", 600) + " ms"
        onMoved: v => Options.set("repeat_delay", Math.round(200 + v * 800))
    }
}
