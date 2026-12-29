// 화면 하나의 상세 정보 (해상도, 주사율 등)
import QtQuick

Rectangle {
    id: card
    property var monitor: ({})
    height: body.height + 20
    radius: 10
    color: Theme.raised

    readonly property bool builtin: /^(eDP|LVDS|DSI)/.test(monitor.name || "")

    // "1920x1080@60.00Hz" 목록을 해상도별 주사율로 묶음
    function modes(list) {
        const by = {}
        for (const m of list || []) {
            const p = /^(\d+x\d+)@([\d.]+)/.exec(m)
            if (!p) continue
            const hz = Math.round(Number(p[2])) + "Hz"
            if (!by[p[1]]) by[p[1]] = []
            if (by[p[1]].indexOf(hz) < 0) by[p[1]].push(hz)
        }
        return Object.keys(by).slice(0, 6).map(size => size + " (" + by[size].join(", ") + ")").join("\n")
    }
    function rows(m) {
        const out = [["모델", [m.make, m.model].filter(v => v).join(" ") || "알 수 없음"]]
        if (m.disabled) out.push(["상태", "꺼짐"])
        else {
            out.push(["해상도", m.width + " × " + m.height])
            out.push(["주사율(프레임)", Number(m.refreshRate || 0).toFixed(2) + " Hz"])
            out.push(["배율", Math.round((m.scale || 1) * 100) + "%"])
            out.push(["위치", m.x + ", " + m.y])
            if (m.mirrorOf && m.mirrorOf !== "none") out.push(["복제 중", "다른 화면을 따라 표시"])
        }
        if (m.physicalWidth > 0 && m.physicalHeight > 0) {
            const inch = Math.hypot(m.physicalWidth, m.physicalHeight) / 25.4
            out.push(["화면 크기", inch.toFixed(1) + "인치 (" + m.physicalWidth + " × " + m.physicalHeight + " mm)"])
        }
        const all = modes(m.availableModes)
        if (all) out.push(["지원 모드", all])
        return out
    }

    Column {
        id: body
        x: 12; y: 10; width: parent.width - 24
        spacing: 4
        Label { text: (card.builtin ? "노트북 화면" : "외부 모니터") + " · " + card.monitor.name; font.weight: Font.Bold }
        Repeater {
            model: card.rows(card.monitor)
            Row {
                required property var modelData
                spacing: 10
                Label { width: 110; text: parent.modelData[0]; color: Theme.textDim }
                Label { width: body.width - 120; wrapMode: Text.Wrap; text: parent.modelData[1] }
            }
        }
    }
}
