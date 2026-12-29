import QtQuick

Column {
    spacing: 10
    Heading { text: "창" }
    Toggle { label: "애니메이션"; checked: Options.on("animations", true); onChanged: v => Options.set("animations", v) }
    Toggle { label: "흐림 효과"; note: "끄면 가벼워져요"; checked: Options.on("blur", true); onChanged: v => Options.set("blur", v) }
    Toggle { label: "창 그림자"; checked: Options.on("shadow", true); onChanged: v => Options.set("shadow", v) }
    SliderRow {
        width: parent.width; label: "모서리 둥글기"
        value: Options.num("rounding", 12) / 24; valueText: Options.num("rounding", 12) + "px"
        onMoved: v => Options.set("rounding", Math.round(v * 24))
    }
    SliderRow {
        width: parent.width; label: "창 바깥 간격"
        value: Options.num("gaps", 10) / 30; valueText: Options.num("gaps", 10) + "px"
        onMoved: v => Options.set("gaps", Math.round(v * 30))
    }
    SliderRow {
        width: parent.width; label: "선택하지 않은 창의 불투명도"
        value: (Options.num("inactive", 1) - 0.5) * 2; valueText: Math.round(Options.num("inactive", 1) * 100) + "%"
        onMoved: v => Options.set("inactive", (0.5 + v / 2).toFixed(2))
    }
    Heading { text: "야간 모드" }
    Toggle { label: "화면을 따뜻한 색으로"; checked: Options.on("night", false); onChanged: v => Options.set("night", v) }
    SliderRow {
        visible: Options.on("night", false)
        width: parent.width; label: "따뜻한 정도"
        value: (6000 - Options.num("night_temp", 4500)) / 3500; valueText: Options.num("night_temp", 4500) + " K"
        onMoved: v => Options.set("night_temp", Math.round((6000 - v * 3500) / 100) * 100)
    }
}
