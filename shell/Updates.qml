pragma Singleton
// 업데이트 확인 (checkupdates 는 시스템을 바꾸지 않고 확인만 함)
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property int count: 0
    property bool checking: check.running
    function refresh() { if (!check.running) check.running = true }
    function run() { Ui.close(); count = 0; Quickshell.execDetached(["foot", "-e", "sh", "-c", "sudo pacman -Syu; echo; read -p '엔터를 누르면 닫혀요 ' x"]) }

    Timer { interval: 90000; running: Theme.updateCheck; onTriggered: root.refresh() }
    Timer { interval: 6 * 3600 * 1000; repeat: true; running: Theme.updateCheck; onTriggered: root.refresh() }
    Process {
        id: check
        command: ["checkupdates", "--nocolor"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.split("\n").filter(l => l !== "").length
                if (n > 0 && root.count === 0 && Theme.updateCheck)
                    Quickshell.execDetached(["notify-send", "-a", "소프트웨어 업데이트", "-i", "system-software-update", "업데이트 " + n + "개", "상단바의 업데이트를 눌러 설치할 수 있어요."])
                root.count = n
            }
        }
    }
}
