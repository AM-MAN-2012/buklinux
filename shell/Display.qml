pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// 모니터 설정 상태 (적용과 저장은 defaults/display.lua)
Singleton {
    id: root
    property string mode: "extend"
    property string position: "right"
    property string scale_in: "1"
    property string scale_out: "1"
    property string clamshell: "on"
    property string rot_in: "0"
    property string rot_out: "0"
    property string res_in: "preferred"     // 예: 1920x1080@60.00
    property string res_out: "preferred"
    property string pending: ""             // 확인을 기다리는 항목 (res_in / res_out)
    property string before: ""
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
    readonly property bool external: outputs.some(n => !/^(eDP|LVDS|DSI)/.test(n))

    function refresh() {
        if (!state.running) state.running = true
        if (!detail.running) detail.running = true
    }
    function set(key, value) {
        root[key] = value
        Quickshell.execDetached(["hyprctl", "eval", `torii.display("${key}", "${value}")`])
        later.restart()
    }
    function place(x, y, side) {
        root.position = "custom"
        Quickshell.execDetached(["hyprctl", "eval", `torii.position(${Math.round(x)}, ${Math.round(y)}, "${side}")`])
        later.restart()
    }
    // 주사율은 윈도우처럼 확인을 받고, 누르지 않으면 자동으로 되돌림
    function tryMode(key, value) {
        if (pending && pending !== key) revert()
        if (!pending) before = root[key]
        pending = key; seconds = 10
        set(key, value)
    }
    function keep() { pending = "" }
    function revert() {
        if (!pending) return
        const key = pending
        pending = ""
        set(key, before)
    }
    Timer {
        interval: 1000; repeat: true; running: root.pending !== ""
        onTriggered: if (--root.seconds <= 0) root.revert()
    }
    // 적용된 뒤 화면 정보를 다시 읽음
    Timer { id: later; interval: 800; onTriggered: root.refresh() }

    Process {
        id: detail
        command: ["hyprctl", "monitors", "all", "-j"]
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
                const found = []
                for (const row of text.split("\n")) {
                    const i = row.indexOf("=")
                    if (i < 0) continue
                    const key = row.slice(0, i), value = row.slice(i + 1)
                    if (key === "output") found.push(value)
                    else if (["mode", "position", "scale_in", "scale_out", "clamshell", "rot_in", "rot_out", "res_in", "res_out"].includes(key)) root[key] = value
                }
                root.outputs = found
            }
        }
    }
}
