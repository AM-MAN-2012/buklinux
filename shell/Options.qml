// 고급 설정 값. Hyprland 쪽(defaults/options.lua)이 저장하고 적용함
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var saved: ({})
    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/torii-shell"

    function get(key, fallback) { return saved[key] !== undefined ? saved[key] : fallback }
    function on(key, fallback) { return get(key, fallback ? "true" : "false") === "true" }
    function num(key, fallback) { return Number(get(key, fallback)) }
    function set(key, value) {
        saved = Object.assign({}, saved, { [key]: String(value) })
        // 끌고 있는 동안에는 마지막 값만 보냄
        pending = Object.assign({}, pending, { [key]: String(value) })
        send.restart()
    }
    property var pending: ({})
    Timer {
        id: send; interval: 150
        onTriggered: {
            const code = Object.keys(root.pending).map(k => `torii.option("${k}", "${root.pending[k]}")`).join("; ")
            root.pending = ({})
            Quickshell.execDetached(["torii-wm", "eval", code])
        }
    }
    function refresh() { if (!read.running) read.running = true }
    Process {
        id: read
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null", "sh", root.dir + "/options"]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = {}
                for (const line of text.split("\n")) { const i = line.indexOf("="); if (i > 0) next[line.slice(0, i)] = line.slice(i + 1) }
                root.saved = next
            }
        }
    }
    Component.onCompleted: refresh()
}
