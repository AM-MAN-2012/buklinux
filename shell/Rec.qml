pragma Singleton
// 화면 녹화 상태
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property bool recording: proc.running
    property int seconds: 0
    property bool audio: false
    property string file: ""
    property bool stopping: false

    function start(mode) {
        if (proc.running) return
        file = ""; seconds = 0; stopping = false
        proc.command = ["sh", "-c", "sleep 0.3; exec torii-record \"$@\"", "sh", mode].concat(audio ? ["audio"] : [])
        proc.running = true
    }
    function stop() { if (proc.running) { stopping = true; proc.signal(2) } }

    Timer { interval: 1000; repeat: true; running: proc.running && root.file !== ""; onTriggered: root.seconds++ }
    Process {
        id: proc
        stdout: SplitParser { onRead: line => root.file = line }
        onExited: code => {
            if (code === 3) return   // 영역 고르기를 취소함
            const ok = root.stopping || code === 0
            Quickshell.execDetached(["notify-send", "-a", "화면 녹화", "-i", "media-record",
                ok ? "녹화를 저장했어요" : "녹화하지 못했어요", ok ? root.file.split("/").pop() : "터미널에서 torii-record screen 을 실행해 원인을 확인해 주세요."])
        }
    }
}
