// 선택한 화면의 설정과 상세 정보
import QtQuick

Column {
    id: card
    property var monitor: ({})
    property int number: 1
    spacing: 10

    readonly property bool builtin: Display.builtin(monitor.name || "")
    // 두 번째 이후의 외부 모니터는 설정을 따로 저장하지 않으므로 선택 불가
    readonly property bool choosable: builtin || monitor.name === Display.firstExternal
    readonly property string end: builtin ? "in" : "out"
    readonly property var turns: [["0", "가로"], ["1", "세로 (90°)"], ["2", "뒤집기 (180°)"], ["3", "세로 (270°)"]]
    readonly property var scales: [["1", "100%"], ["1.25", "125%"], ["1.5", "150%"], ["2", "200%"]]
    // 지금 해상도에서 고를 수 있는 주사율
    readonly property var rates: {
        const found = [["preferred", "자동"]]
        const list = []
        for (const m of monitor.availableModes || []) {
            const p = /^(\d+)x(\d+)@([\d.]+)/.exec(m)
            if (!p || Number(p[1]) !== monitor.width || Number(p[2]) !== monitor.height) continue
            const value = p[1] + "x" + p[2] + "@" + p[3]
            if (list.every(f => f[0] !== value)) list.push([value, Number(Number(p[3]).toFixed(2)) + " Hz"])
        }
        return found.concat(list.sort((a, b) => parseFloat(b[1]) - parseFloat(a[1])))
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
        width: card.width; height: Math.max(32, box.height)
        Label { height: 32; text: setting.label }
        Select {
            id: box
            anchors.right: parent.right
            value: Display[setting.key] || ""
            onChosen: v => setting.confirm ? Display.tryMode(setting.key, v) : Display.set(setting.key, v)
        }
    }

    Label { text: "디스플레이 " + card.number + (card.builtin ? " · 노트북 화면" : " · 외부 모니터"); font.weight: Font.Bold; font.pixelSize: 16 }
    Setting { visible: card.choosable; label: "배율"; key: "scale_" + card.end; options: card.scales }
    Setting { visible: card.choosable; label: "디스플레이 방향"; key: "rot_" + card.end; options: card.turns }
    Setting { visible: card.choosable && !card.monitor.disabled; label: "주사율"; key: "res_" + card.end; options: card.rates; confirm: true }
    Row {
        visible: card.choosable && Display.pending === "res_" + card.end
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
