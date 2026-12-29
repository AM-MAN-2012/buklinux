// 윈도우처럼 번호 붙은 화면 상자: 눌러서 선택하고, 끌어서 정렬
import QtQuick
import "snap.js" as Snap

Rectangle {
    id: canvas
    height: 270; radius: 10
    color: Theme.raised; border.color: Theme.line; clip: true

    readonly property var list: Display.ordered
    readonly property var inner: list.find(m => Display.builtin(m.name) && !m.disabled) || null
    readonly property var outer: list.find(m => !Display.builtin(m.name) && !m.disabled) || null
    readonly property bool arrangeable: inner !== null && outer !== null && Display.mode === "extend"

    // 회전·배율을 반영한 크기 (꺼진 화면은 지원 모드의 첫 해상도)
    function size(m) {
        if (!m) return { w: 1920, h: 1080 }
        let w = m.width, h = m.height
        if (m.disabled || !w) {
            const p = /^(\d+)x(\d+)/.exec((m.availableModes || [])[0] || "")
            w = p ? Number(p[1]) : 1920; h = p ? Number(p[2]) : 1080
        }
        if ((m.transform || 0) % 2 === 1) { const t = w; w = h; h = t }
        const s = m.scale > 0 ? m.scale : 1
        return { w: Math.round(w / s), h: Math.round(h / s) }
    }
    // 화면마다 그릴 위치: 켜진 화면은 실제 위치, 꺼지거나 복제 중인 화면은 오른쪽에 나란히
    readonly property var rects: {
        const out = []
        let right = 0
        for (const m of list) {
            const s = size(m)
            const placed = !m.disabled && (!m.mirrorOf || m.mirrorOf === "none")
            const r = { m: m, x: placed ? m.x : NaN, y: placed ? m.y : 0, w: s.w, h: s.h }
            if (placed) right = Math.max(right, r.x + r.w)
            out.push(r)
        }
        for (const r of out) if (isNaN(r.x)) { r.x = right; right += r.w }
        return out
    }
    readonly property var bounds: {
        if (!rects.length) return { x: 0, y: 0, w: 1920, h: 1080 }
        const x = Math.min(...rects.map(r => r.x)), y = Math.min(...rects.map(r => r.y))
        return { x: x, y: y, w: Math.max(...rects.map(r => r.x + r.w)) - x, h: Math.max(...rects.map(r => r.y + r.h)) - y }
    }
    // 끌 자리를 남기도록 여유 있게 축소
    readonly property real k: Math.min(width * 0.6 / bounds.w, height * 0.55 / bounds.h)
    readonly property real ox: (width - bounds.w * k) / 2 - bounds.x * k
    readonly property real oy: (height - bounds.h * k) / 2 - bounds.y * k

    // 화면 m 을 (x, y) 에 놓았을 때
    function drop(m, x, y) {
        const a = size(inner), b = size(outer)
        const isOuter = m.name === outer.name
        if (!isOuter && m.name !== inner.name) return
        // 노트북 화면을 끌면 상대 위치는 반대로
        const rx = isOuter ? x - inner.x : outer.x - x
        const ry = isOuter ? y - inner.y : outer.y - y
        const p = Snap.snap(a.w, a.h, b.w, b.h, rx, ry)
        Display.place(p.x, p.y, p.side)
    }
    // 화살표: 두 번째 화면을 맞닿은 변을 따라 10px 씩
    function nudge(dx, dy) {
        if (!arrangeable) return
        const a = size(inner), b = size(outer)
        const px = outer.x - inner.x, py = outer.y - inner.y
        const beside = px >= a.w || px + b.w <= 0
        const x = beside ? px : Math.max(100 - b.w, Math.min(a.w - 100, px + dx))
        const y = beside ? Math.max(100 - b.h, Math.min(a.h - 100, py + dy)) : py
        Display.place(x, y, beside ? (px < 0 ? "left" : "right") : (py < 0 ? "up" : "down"))
    }

    Repeater {
        model: canvas.rects
        Rectangle {
            id: screenBox
            required property var modelData
            required property int index
            readonly property bool picked: Display.selected === modelData.m.name
            width: modelData.w * canvas.k - 2; height: modelData.h * canvas.k - 2
            radius: 6
            color: picked ? Theme.accent : Theme.line
            opacity: modelData.m.disabled ? 0.6 : 1
            Binding { target: screenBox; property: "x"; value: canvas.ox + screenBox.modelData.x * canvas.k; when: !area.drag.active }
            Binding { target: screenBox; property: "y"; value: canvas.oy + screenBox.modelData.y * canvas.k; when: !area.drag.active }
            Label { anchors.centerIn: parent; text: screenBox.index + 1; font.pixelSize: 26; color: screenBox.picked ? "#17122a" : Theme.text }
            MouseArea {
                id: area
                anchors.fill: parent
                preventStealing: true
                drag.target: canvas.arrangeable && !screenBox.modelData.m.disabled ? screenBox : null
                drag.threshold: 6
                property bool moved: false
                drag.onActiveChanged: if (drag.active) moved = true
                onPressed: { moved = false; Display.selected = screenBox.modelData.m.name }
                onReleased: if (moved) canvas.drop(screenBox.modelData.m, (screenBox.x - canvas.ox) / canvas.k, (screenBox.y - canvas.oy) / canvas.k)
            }
        }
    }
}
