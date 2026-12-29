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
    property var outputs: []       // 케이블이 꽂힌 화면 이름
    readonly property bool external: outputs.some(n => !/^(eDP|LVDS|DSI)/.test(n))

    function refresh() { if (!state.running) state.running = true }
    function set(key, value) {
        root[key] = value
        Quickshell.execDetached(["hyprctl", "eval", `torii.display("${key}", "${value}")`])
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
                    else if (["mode", "position", "scale_in", "scale_out", "clamshell"].includes(key)) root[key] = value
                }
                root.outputs = found
            }
        }
    }
}
