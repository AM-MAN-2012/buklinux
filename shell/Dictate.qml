pragma Singleton
// 받아쓰기 상태 (Super+H)
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string state: ""       // "" | listening | working

    function toggle() {
        if (!proc.running) {
            state = "listening"
            proc.command = ["torii-dictate", "run", Theme.dictateModel, Theme.dictateLang]
            proc.running = true
        } else if (state === "listening") proc.signal(2)
    }
    function cancel() { if (proc.running) proc.signal(15) }

    Process {
        id: proc
        stdout: SplitParser { onRead: line => root.state = line }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            root.state = ""
            const why = errors.text.trim().split("\n").pop()
            if (code !== 0 && why) Quickshell.execDetached(["notify-send", "-a", "받아쓰기", why])
        }
    }
}
