.pragma library
// 화면 배치 계산. 화면 하나는 { name, x, y, w, h }

function overlaps(a, b) {
    return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h
}
// 변이 맞닿아 마우스가 넘어갈 수 있는지
function touches(a, b) {
    const across = (a.x + a.w === b.x || b.x + b.w === a.x) && a.y < b.y + b.h && b.y < a.y + a.h
    const down = (a.y + a.h === b.y || b.y + b.h === a.y) && a.x < b.x + b.w && b.x < a.x + a.w
    return across || down
}
// 맞닿은 변을 따라 움직이는 값: 최소 100px 은 겹치게 하고, 끝·가운데 근처면 딱 맞춤
function along(v, start, size, mine) {
    v = Math.max(start + 100 - mine, Math.min(start + size - 100, v))
    for (const t of [start, start + (size - mine) / 2, start + size - mine])
        if (Math.abs(v - t) <= 60) return Math.round(t)
    return Math.round(v)
}
// (r.x, r.y) 근처에서, 다른 화면에 붙고 겹치지 않는 가장 가까운 자리
function attach(others, r) {
    let best = null, cost = Infinity
    for (const o of others) {
        const y = along(r.y, o.y, o.h, r.h), x = along(r.x, o.x, o.w, r.w)
        for (const p of [[o.x - r.w, y], [o.x + o.w, y], [x, o.y - r.h], [x, o.y + o.h]]) {
            const c = { name: r.name, x: p[0], y: p[1], w: r.w, h: r.h }
            const d = Math.hypot(c.x - r.x, c.y - r.y)
            if (d < cost && !others.some(n => overlaps(c, n))) { best = c; cost = d }
        }
    }
    return best || { name: r.name, x: Math.max(...others.map(o => o.x + o.w)), y: others[0].y, w: r.w, h: r.h }
}
// 왼쪽 위 끝이 (0,0) 이 되도록
function normalize(list) {
    const x = Math.min(...list.map(r => r.x)), y = Math.min(...list.map(r => r.y))
    return list.map(r => ({ name: r.name, x: r.x - x, y: r.y - y, w: r.w, h: r.h }))
}
// name 화면을 (x, y) 에 놓음. 빠진 자리 때문에 떨어진 화면은 다시 붙임
function drop(rects, name, x, y) {
    const moved = rects.find(r => r.name === name)
    let rest = rects.filter(r => r.name !== name)
    if (!moved || !rest.length) return rects
    const joined = [rest.shift()]
    while (rest.length) {
        let i = rest.findIndex(r => joined.some(j => touches(r, j)) && !joined.some(j => overlaps(r, j)))
        if (i >= 0) joined.push(rest.splice(i, 1)[0])
        else joined.push(attach(joined, rest.shift()))
    }
    joined.push(attach(joined, { name: name, x: x, y: y, w: moved.w, h: moved.h }))
    return normalize(joined)
}
// 화살표: 겹치지 않고 어딘가에 붙어 있을 때만 이동. 안 되면 null
function nudge(rects, name, dx, dy) {
    const r = rects.find(r => r.name === name)
    const rest = rects.filter(o => o.name !== name)
    if (!r || !rest.length) return null
    const c = { name: name, x: r.x + dx, y: r.y + dy, w: r.w, h: r.h }
    if (rest.some(o => overlaps(c, o)) || !rest.some(o => touches(c, o))) return null
    return normalize(rest.concat([c]))
}
// 해상도·배율·방향이 바뀌면 오른쪽·아래쪽 화면을 같이 밀거나 당김
function resize(rects, name, w, h) {
    const r = rects.find(r => r.name === name)
    if (!r) return rects
    return normalize(rects.map(o => ({
        name: o.name,
        x: o !== r && o.x >= r.x + r.w ? o.x + w - r.w : o.x,
        y: o !== r && o.y >= r.y + r.h ? o.y + h - r.h : o.y,
        w: o === r ? w : o.w, h: o === r ? h : o.h
    })))
}
