// 윈도우처럼 번호 붙은 화면 상자: 눌러서 선택하고, 끌어서 정렬
import QtQuick
import "snap.js" as Snap

Rectangle {
    id: canvas
    height: 270; radius: 10
    color: Theme.raised; border.color: Theme.line; clip: true

    readonly property var list: Display.ordered
    // 끌 수 있는 것: 켜져 있고 복제 중이 아닌 화면이 둘 이상일 때
    function placed(m) { return !m.disabled && (!m.mirrorOf || m.mirrorOf === "none") }
    readonly property bool arrangeable: list.filter(placed).length > 1

    // 화면마다 그릴 위치: 켜진 화면은 실제 위치, 꺼지거나 복제 중인 화면은 오른쪽에 나란히
    readonly property var rects: {
        const out = []
        let right = 0
        for (const m of list) {
            const s = Display.size(m)
            const on = placed(m)
            const r = { m: m, x: on ? m.x : NaN, y: on ? m.y : 0, w: s.w, h: s.h }
            if (on) right = Math.max(right, r.x + r.w)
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
        Display.place(Snap.drop(Display.layout(), m.name, x, y))
    }
    // 화살표: 선택한 화면을 10px 씩
    function nudge(dx, dy) {
        const next = Snap.nudge(Display.layout(), Display.selected, dx, dy)
        if (next) Display.place(next)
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
                drag.target: canvas.arrangeable && canvas.placed(screenBox.modelData.m) ? screenBox : null
                drag.threshold: 6
                property bool moved: false
                drag.onActiveChanged: if (drag.active) moved = true
                onPressed: { moved = false; Display.selected = screenBox.modelData.m.name }
                onReleased: if (moved) canvas.drop(screenBox.modelData.m, (screenBox.x - canvas.ox) / canvas.k, (screenBox.y - canvas.oy) / canvas.k)
            }
        }
    }
}
