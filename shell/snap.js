.pragma library
// 노트북 화면(0,0, iw×ih)에 두 번째 화면(ew×eh)이 겹치거나 떨어지지 않게 붙임
function snap(iw, ih, ew, eh, x, y) {
    const dx = (x + ew / 2) - iw / 2, dy = (y + eh / 2) - ih / 2
    const across = Math.abs(dx) / (iw + ew) >= Math.abs(dy) / (ih + eh)
    // 맞닿은 변을 따라 움직이는 값: 최소 100px 은 겹치게 하고, 끝·가운데 근처면 딱 맞춤
    function along(v, inner, outer) {
        v = Math.max(100 - outer, Math.min(inner - 100, v))
        for (const t of [0, (inner - outer) / 2, inner - outer])
            if (Math.abs(v - t) <= 60) return Math.round(t)
        return Math.round(v)
    }
    if (across) return { side: dx < 0 ? "left" : "right", x: dx < 0 ? -ew : iw, y: along(y, ih, eh) }
    return { side: dy < 0 ? "up" : "down", x: along(x, iw, ew), y: dy < 0 ? -eh : ih }
}
