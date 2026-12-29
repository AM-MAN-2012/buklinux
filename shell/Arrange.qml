// 화면 배치: 두 번째 화면을 끌어서 놓기 + 화살표로 미세 조정
import QtQuick
import "snap.js" as Snap

Column {
    id: arrange
    spacing: 8

    readonly property var on: Display.monitors.filter(m => !m.disabled && (!m.mirrorOf || m.mirrorOf === "none"))
    readonly property var inner: on.find(m => /^(eDP|LVDS|DSI)/.test(m.name)) || null
    readonly property var outer: on.find(m => m !== inner) || null
    visible: inner !== null && outer !== null && Display.mode === "extend"

    // 회전·배율을 반영한 실제 차지하는 크기
    function size(m) {
        if (!m) return { w: 1, h: 1 }
        const turned = (m.transform || 0) % 2 === 1
        const w = Math.round((turned ? m.height : m.width) / (m.scale || 1))
        const h = Math.round((turned ? m.width : m.height) / (m.scale || 1))
        return { w: w, h: h }
    }
    readonly property var a: size(inner)
    readonly property var b: size(outer)
    readonly property int px: outer && inner ? outer.x - inner.x : 0
    readonly property int py: outer && inner ? outer.y - inner.y : 0
    readonly property real k: Math.min(width / (a.w + 2 * b.w), 240 / (a.h + 2 * b.h))

    function move(x, y) {
        const p = Snap.snap(a.w, a.h, b.w, b.h, x, y)
        Display.place(p.x, p.y, p.side)
    }
    // 화살표: 맞닿은 변을 따라 10px 씩 (다른 방향은 무시)
    function nudge(dx, dy) {
        const beside = px >= a.w || px + b.w <= 0
        const x = beside ? px : Math.max(100 - b.w, Math.min(a.w - 100, px + dx))
        const y = beside ? Math.max(100 - b.h, Math.min(a.h - 100, py + dy)) : py
        const side = beside ? (px < 0 ? "left" : "right") : (py < 0 ? "up" : "down")
        Display.place(x, y, side)
    }

    Label { text: "화면 배치 (보라색 화면을 끌어 보세요)"; font.weight: Font.Bold }
    Rectangle {
        id: canvas
        width: parent.width; height: 250; radius: 10; color: Theme.raised; clip: true
        readonly property real ox: (width - arrange.a.w * arrange.k) / 2
        readonly property real oy: (height - arrange.a.h * arrange.k) / 2
        Rectangle {
            x: canvas.ox; y: canvas.oy
            width: arrange.a.w * arrange.k; height: arrange.a.h * arrange.k
            radius: 6; color: Theme.line; border.color: Theme.text
            Label { anchors.centerIn: parent; text: "노트북" }
        }
        Rectangle {
            id: other
            width: arrange.b.w * arrange.k; height: arrange.b.h * arrange.k
            radius: 6; color: Theme.accent; border.color: Theme.text
            Label { anchors.centerIn: parent; text: arrange.outer ? arrange.outer.name : ""; color: "#17122a" }
            // 끌고 있지 않을 때는 실제 위치를 따라감
            Binding { target: other; property: "x"; value: canvas.ox + arrange.px * arrange.k; when: !drag.drag.active }
            Binding { target: other; property: "y"; value: canvas.oy + arrange.py * arrange.k; when: !drag.drag.active }
            MouseArea {
                id: drag
                anchors.fill: parent
                drag.target: other
                preventStealing: true
                onReleased: arrange.move((other.x - canvas.ox) / arrange.k, (other.y - canvas.oy) / arrange.k)
            }
        }
    }
    Row {
        spacing: 8
        PillButton { text: "◀"; onClicked: arrange.nudge(-10, 0) }
        PillButton { text: "▲"; onClicked: arrange.nudge(0, -10) }
        PillButton { text: "▼"; onClicked: arrange.nudge(0, 10) }
        PillButton { text: "▶"; onClicked: arrange.nudge(10, 0) }
        Label { height: 28; color: Theme.textDim; text: "X " + arrange.px + " · Y " + arrange.py }
    }
}
