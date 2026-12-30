// 설정 → 소리: 터미널 경고음 고르기
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: bell
    spacing: 10
    z: 2
    readonly property var built: [["soft", "부드러운 톡"], ["wood", "나무 두드림"], ["drop", "물방울"], ["bell", "작은 종"], ["none", "소리 없음"]]
    readonly property bool own: Theme.bellSound.startsWith("/")
    function pick(v) { Theme.set("bellSound", v); if (v !== "none") play(v) }
    function play(v) { Quickshell.execDetached(["torii-bell", v]) }
    Choice {
        label: "터미널 경고음"
        options: bell.own ? bell.built.concat([[Theme.bellSound, "내 파일: " + Theme.bellSound.split("/").pop()]]) : bell.built
        value: Theme.bellSound
        onChosen: v => bell.pick(v)
    }
    Row {
        spacing: 8
        PillButton { text: "들어보기"; onClicked: bell.play(Theme.bellSound) }
        PillButton { text: "내 소리 파일 고르기…"; onClicked: picker.running = true }
    }
    Label { text: "터미널을 새로 열면 적용돼요."; color: Theme.textDim; font.pixelSize: 11 }
    Process {
        id: picker
        command: ["sh", "-c", "exec zenity --file-selection --title='경고음 선택' --filename=\"$HOME/\" --file-filter='소리 | *.wav *.mp3 *.ogg *.flac *.WAV *.MP3 *.OGG *.FLAC'"]
        stdout: StdioCollector {
            onStreamFinished: { const path = text.replace(/\n$/, ""); if (path) bell.pick(path) }
        }
    }
}
