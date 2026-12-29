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
    property var outputs: []       // 케이블이 꽂힌 화면 이름
    property var monitors: []      // hyprctl 이 알려 주는 화면별 정보 (꺼진 화면 포함)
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
    // 적용된 뒤 화면 정보를 다시 읽음
    Timer { id: later; interval: 800; onTriggered: root.refresh() }

    Process {
        id: detail
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.monitors = JSON.parse(text) } catch (e) { root.monitors = [] } }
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
                    else if (["mode", "position", "scale_in", "scale_out", "clamshell", "rot_in", "rot_out"].includes(key)) root[key] = value
                }
                root.outputs = found
            }
        }
    }
}
