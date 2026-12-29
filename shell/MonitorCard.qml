// 선택한 화면의 설정과 상세 정보
import QtQuick

Column {
    id: card
    property var monitor: ({})
    property int number: 1
    spacing: 10

    readonly property bool builtin: Display.builtin(monitor.name || "")
    readonly property string name: monitor.name || ""
    readonly property var turns: [["0", "가로"], ["1", "세로 (90°)"], ["2", "뒤집기 (180°)"], ["3", "세로 (270°)"]]
    readonly property var scales: [["1", "100%"], ["1.25", "125%"], ["1.5", "150%"], ["2", "200%"]]
    // "1920x1080@60.00Hz" 목록을 나눔
    readonly property var modes: {
        const found = []
        for (const m of monitor.availableModes || []) {
            const p = /^(\d+)x(\d+)@([\d.]+)/.exec(m)
            if (p) found.push({ w: Number(p[1]), h: Number(p[2]), hz: Number(p[3]), value: p[1] + "x" + p[2] + "@" + p[3] })
        }
        return found
    }
    // 지금 해상도에서 고를 수 있는 주사율 (빠른 것부터)
    readonly property var here: modes.filter(m => m.w === monitor.width && m.h === monitor.height).sort((a, b) => b.hz - a.hz)
    readonly property var rates: {
        const found = []
        for (const m of here)
            if (found.every(f => f[0] !== m.value)) found.push([m.value, Number(m.hz.toFixed(2)) + " Hz"])
        return found
    }
    readonly property string rate: {
        let best = null
        for (const m of here)
            if (!best || Math.abs(m.hz - monitor.refreshRate) < Math.abs(best.hz - monitor.refreshRate)) best = m
        return best ? best.value : ""
    }
    // 해상도마다 가장 빠른 주사율을 함께 선택
    readonly property var sizes: {
        const best = {}
        for (const m of modes)
            if (!best[m.w + "x" + m.h] || m.hz > best[m.w + "x" + m.h].hz) best[m.w + "x" + m.h] = m
        const list = Object.values(best).sort((a, b) => b.w * b.h - a.w * a.h).map(m => [m.value, m.w + " × " + m.h])
        return [["preferred", "자동 (권장)"]].concat(list)
    }
    readonly property string sizeValue: {
        if (Display.value("res", name) === "preferred") return "preferred"
        const o = sizes.find(o => o[0].indexOf(monitor.width + "x" + monitor.height + "@") === 0)
        return o ? o[0] : ""
    }
    function info(m) {
        const out = [["모델", [m.make, m.model].filter(v => v).join(" ") || "알 수 없음"], ["연결", m.name || ""]]
        if (m.disabled) out.push(["상태", "꺼짐"])
        else {
            out.push(["해상도", m.width + " × " + m.height])
            out.push(["주사율(프레임)", Number(m.refreshRate || 0).toFixed(2) + " Hz"])
            out.push(["위치", m.x + ", " + m.y])
        }
        if (m.physicalWidth > 0 && m.physicalHeight > 0)
            out.push(["화면 크기", (Math.hypot(m.physicalWidth, m.physicalHeight) / 25.4).toFixed(1) + "인치"])
        return out
    }

    component Setting: Item {
        id: setting
        property string label: ""
        property alias options: box.options
        property string key: ""
        property bool confirm: false
        property string current: ""
        width: card.width; height: Math.max(32, box.height)
        Label { height: 32; text: setting.label }
        Select {
            id: box
            anchors.right: parent.right
            value: setting.current
            onChosen: v => setting.confirm ? Display.tryMode(setting.key, v) : Display.set(setting.key, v)
        }
    }

    Label { text: "디스플레이 " + card.number + (card.builtin ? " · 노트북 화면" : " · " + card.name); font.weight: Font.Bold; font.pixelSize: 16 }
    Setting { label: "배율"; key: "scale." + card.name; options: card.scales; current: Display.value("scale", card.name) }
    Setting { label: "디스플레이 방향"; key: "rot." + card.name; options: card.turns; current: Display.value("rot", card.name) }
    Setting { visible: !card.monitor.disabled; label: "해상도"; key: "res." + card.name; options: card.sizes; current: card.sizeValue; confirm: true }
    Setting { visible: !card.monitor.disabled; label: "주사율"; key: "res." + card.name; options: card.rates; current: card.rate; confirm: true }
    Row {
        visible: Display.pending === "res." + card.name
        spacing: 8
        Label { height: 28; color: Theme.accent; text: "이 설정을 유지할까요? " + Display.seconds + "초 뒤 되돌아가요." }
        PillButton { text: "유지"; primary: true; onClicked: Display.keep() }
        PillButton { text: "되돌리기"; onClicked: Display.revert() }
    }

    Label { text: "상세 정보"; font.weight: Font.Bold; topPadding: 4 }
    Repeater {
        model: card.info(card.monitor)
        Row {
            required property var modelData
            spacing: 10
            Label { width: 110; text: parent.modelData[0]; color: Theme.textDim }
            Label { width: card.width - 120; text: parent.modelData[1] }
        }
    }
}
