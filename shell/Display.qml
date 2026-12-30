pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "snap.js" as Snap

// 모니터 설정 상태 (적용과 저장은 defaults/display.lua)
Singleton {
    id: root
    property string mode: "extend"
    property string position: "right"
    property string clamshell: "on"
    property var saved: ({})                // 화면별 설정: "res.DP-1" 등
    property string pending: ""             // 확인을 기다리는 항목 (res.화면이름)
    property string before: ""
    property var beforeLayout: []
    property int seconds: 0
    property var outputs: []       // 케이블이 꽂힌 화면 이름
    property var monitors: []      // hyprctl 이 알려 주는 화면별 정보 (꺼진 화면 포함)
    property string selected: ""
    property bool identifying: false
    function builtin(name) { return /^(eDP|LVDS|DSI)/.test(name) }
    // 번호 순서: 노트북 화면이 1번, 그 뒤에 외부 모니터
    readonly property var ordered: Array.from(monitors).sort((a, b) => (builtin(b.name) - builtin(a.name)) || a.name.localeCompare(b.name))
    readonly property string firstExternal: { const m = monitors.find(m => !builtin(m.name)); return m ? m.name : "" }
    function identify() { refresh(); identifying = true; identifyTimer.restart() }
    Timer { id: identifyTimer; interval: 3000; onTriggered: root.identifying = false }
    // hyprctl 이 알려 주는 화면을 먼저 보고, /sys 는 보조로만 사용
    readonly property var names: monitors.map(m => m.name).concat(outputs)
    readonly property bool hasBuiltin: names.some(n => builtin(n))
    readonly property bool external: names.some(n => !builtin(n))

    function refresh() {
        if (!state.running) state.running = true
        if (!detail.running) detail.running = true
    }
    // 화면별 값. 예전 설정 파일의 res_in / res_out 도 읽음
    function value(kind, name) {
        const own = saved[kind + "." + name]
        if (own !== undefined) return own
        const old = builtin(name) ? saved[kind + "_in"] : name === firstExternal ? saved[kind + "_out"] : undefined
        return old !== undefined ? old : ({ res: "preferred", scale: "1", rot: "0" })[kind]
    }
    // 회전·배율을 반영한 크기 (꺼진 화면은 지원 모드의 첫 해상도)
    function size(m, changed) {
        const c = changed || {}
        let w = m.width, h = m.height, turn = m.transform || 0, scale = m.scale > 0 ? m.scale : 1
        const mode = c.res === "preferred" || m.disabled || !w ? (m.availableModes || [])[0] : c.res
        const p = /^(\d+)x(\d+)/.exec(mode || "")
        if (p) { w = Number(p[1]); h = Number(p[2]) }
        if (!w) { w = 1920; h = 1080 }
        if (c.rot !== undefined) turn = Number(c.rot)
        if (c.scale !== undefined) scale = Number(c.scale)
        if (turn % 2 === 1) { const t = w; w = h; h = t }
        return { w: Math.round(w / scale), h: Math.round(h / scale) }
    }
    // 켜져 있고 복제 중이 아닌 화면들의 지금 배치
    function layout() {
        return ordered.filter(m => !m.disabled && (!m.mirrorOf || m.mirrorOf === "none")).map(m => {
            const s = size(m)
            return { name: m.name, x: m.x, y: m.y, w: s.w, h: s.h }
        })
    }
    function spec(list) { return list.map(r => `${r.name}=${Math.round(r.x)}x${Math.round(r.y)}`).join(",") }
    function send(code) {
        Quickshell.execDetached(["torii-wm", "eval", code])
        later.restart()
    }
    function set(key, value, positions) {
        const dot = key.indexOf(".")
        if (dot < 0) {
            root[key] = value
            send(`torii.display("${key}", "${value}")`)
            return
        }
        const kind = key.slice(0, dot), name = key.slice(dot + 1)
        // 크기가 달라지면 옆 화면이 겹치거나 떨어지지 않게 배치도 같이 보냄
        const m = monitors.find(m => m.name === name)
        let next = positions
        if (!next && m) {
            const now = layout()
            const s = size(m, { [kind]: value })
            const r = now.find(r => r.name === name)
            if (now.length > 1 && r && (r.w !== s.w || r.h !== s.h)) next = Snap.resize(now, name, s.w, s.h)
        }
        saved = Object.assign({}, saved, { [key]: value })
        send(`torii.display("${key}", "${value}", "${next ? spec(next) : ""}")`)
    }
    function place(list) { send(`torii.layout("${spec(list)}")`) }
    // 해상도·주사율은 윈도우처럼 확인을 받고, 누르지 않으면 자동으로 되돌림
    function tryMode(key, value) {
        if (pending && pending !== key) revert()
        if (!pending) {
            const dot = key.indexOf(".")
            before = root.value(key.slice(0, dot), key.slice(dot + 1))
            beforeLayout = layout()
        }
        pending = key; seconds = 10
        set(key, value)
    }
    function keep() { pending = "" }
    function revert() {
        if (!pending) return
        const key = pending
        pending = ""
        set(key, before, beforeLayout.length > 1 ? beforeLayout : null)
    }
    Timer {
        interval: 1000; repeat: true; running: root.pending !== ""
        onTriggered: if (--root.seconds <= 0) root.revert()
    }
    // 적용된 뒤 화면 정보를 다시 읽음
    Timer { id: later; interval: 800; onTriggered: root.refresh() }

    Process {
        id: detail
        command: ["torii-wm", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.monitors = JSON.parse(text) } catch (e) { root.monitors = [] }
                // 아직 고른 화면이 없으면 1번 선택
                if (root.ordered.length && !root.ordered.some(m => m.name === root.selected)) root.selected = root.ordered[0].name
            }
        }
    }
    Process {
        id: state
        command: ["sh", "-c",
            "cat \"$HOME/.config/torii-shell/display\" 2>/dev/null; " +
            "for f in /sys/class/drm/card*-*/status; do [ \"$(cat $f)\" = connected ] || continue; d=${f%/status}; n=${d##*/}; echo \"output=${n#*-}\"; done 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = [], kept = {}
                for (const row of text.split("\n")) {
                    const i = row.indexOf("=")
                    if (i < 0) continue
                    const key = row.slice(0, i), value = row.slice(i + 1)
                    if (key === "output") found.push(value)
                    else if (["mode", "position", "clamshell"].includes(key)) root[key] = value
                    else kept[key] = value
                }
                root.saved = kept
                root.outputs = found
            }
        }
    }
}
