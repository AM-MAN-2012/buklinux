// 최근 60초 그래프. values 는 0 이상, max 가 0 이면 가장 큰 값에 맞춤
import QtQuick

Rectangle {
    id: graph
    property var values: []
    property var second: []
    property real max: 100
    color: "transparent"; radius: 6
    border.color: Theme.line

    onValuesChanged: canvas.requestPaint()
    onSecondChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent; anchors.margins: 1
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            c.reset()
            const top = graph.max > 0 ? graph.max : Math.max(1024, ...graph.values, ...graph.second) * 1.15
            function line(list, color, fill) {
                if (list.length < 2) return
                const step = width / 59, start = width - (list.length - 1) * step
                const y = v => height - Math.min(1, v / top) * (height - 2) - 1
                c.beginPath()
                c.moveTo(start, y(list[0]))
                for (let i = 1; i < list.length; i++) c.lineTo(start + i * step, y(list[i]))
                c.strokeStyle = color; c.lineWidth = 1.5; c.stroke()
                if (fill) {
                    c.lineTo(width, height); c.lineTo(start, height); c.closePath()
                    c.globalAlpha = 0.18; c.fillStyle = color; c.fill(); c.globalAlpha = 1
                }
            }
            line(graph.values, String(Theme.accent), true)
            line(graph.second, "#fbbf24", false)
        }
    }
}
