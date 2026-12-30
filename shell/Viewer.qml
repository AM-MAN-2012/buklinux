// 사진·동영상 뷰어. ← → 로 같은 폴더의 다음 파일
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    visible: false
    title: "사진 및 동영상"
    implicitWidth: 900; implicitHeight: 600
    minimumSize: Qt.size(480, 320)
    color: "#0f0c1a"

    property string path: ""
    property var files: []
    property real zoom: 1
    property int turn: 0
    property string message: ""
    readonly property int at: files.indexOf(path)
    readonly property string name: path.split("/").pop()
    readonly property bool video: /\.(mp4|mkv|webm|mov|avi|m4v)$/i.test(path)

    function open(where) {
        visible = false
        Qt.callLater(() => {
            visible = true
            if (where) show(where)
            else if (!path && !picker.running) picker.running = true
            keys.forceActiveFocus()
        })
    }
    function show(where) {
        player.stop()
        printer.visible = false
        path = where; zoom = 1; turn = 0; message = ""
        flick.contentX = 0; flick.contentY = 0
        const dir = where.replace(/\/[^\/]*$/, "") || "/"
        list.running = false
        list.command = ["torii-fs", "list", dir, "0"]
        Qt.callLater(() => list.running = true)
        if (video) player.play()
    }
    function step(d) { if (files.length > 1 && at >= 0) show(files[(at + d + files.length) % files.length]) }
    function askPrint() { if (path && !video && photo.status === Image.Ready) printer.show(path, 1, 1, turn) }
    function toggle() { if (player.playbackState === MediaPlayer.PlayingState) player.pause(); else player.play() }
    function clock(ms) { const s = Math.floor(ms / 1000); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    function scale(factor) { zoom = Math.max(1, Math.min(8, zoom * factor)) }

    // 창을 닫으면 소리도 멈춤
    onBackingWindowVisibleChanged: if (!backingWindowVisible) player.stop()

    Process {
        id: list
        stdout: StdioCollector {
            onStreamFinished: {
                let d
                try { d = JSON.parse(text) } catch (e) { return }
                win.files = d.items.filter(i => i[4] === "image" || i[4] === "video").map(i => (d.path === "/" ? "" : d.path) + "/" + i[0])
            }
        }
    }
    Process {
        id: picker
        command: ["zenity", "--file-selection", "--title=사진이나 동영상 열기", "--filename=" + Quickshell.env("HOME") + "/"]
        stdout: StdioCollector { id: picked }
        onExited: code => { const p = picked.text.replace(/\n$/, ""); if (code === 0 && p) win.show(p) }
    }

    MediaPlayer {
        id: player
        source: win.video ? Theme.fileUrl(win.path) : ""
        videoOutput: screen
        audioOutput: AudioOutput { volume: volume.value }
        onErrorOccurred: (error, text) => win.message = "재생할 수 없어요. " + text
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Left) win.step(-1)
            else if (e.key === Qt.Key_Right) win.step(1)
            else if (e.key === Qt.Key_Space && win.video) win.toggle()
            else if (e.key === Qt.Key_Plus || e.key === Qt.Key_Equal) win.scale(1.25)
            else if (e.key === Qt.Key_Minus) win.scale(0.8)
            else if (e.key === Qt.Key_0) win.zoom = 1
            else if (e.key === Qt.Key_P && (e.modifiers & Qt.ControlModifier)) win.askPrint()
            else if (e.key === Qt.Key_R) win.turn = (win.turn + 90) % 360
            else return
            e.accepted = true
        }
    }

    Item {
        id: stage
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: controls.top }
        VideoOutput {
            id: screen
            visible: win.video
            anchors.fill: parent
        }
        MouseArea { anchors.fill: parent; enabled: win.video; onClicked: { win.toggle(); keys.forceActiveFocus() } }
        Flickable {
            id: flick
            visible: !win.video
            anchors.fill: parent; clip: true
            contentWidth: width * win.zoom; contentHeight: height * win.zoom
            boundsBehavior: Flickable.StopAtBounds
            Item {
                width: flick.contentWidth; height: flick.contentHeight
                AnimatedImage {
                    id: photo
                    anchors.centerIn: parent
                    width: win.turn % 180 ? parent.height : parent.width
                    height: win.turn % 180 ? parent.width : parent.height
                    rotation: win.turn
                    source: !win.video && win.path ? Theme.fileUrl(win.path) : ""
                    fillMode: Image.PreserveAspectFit; autoTransform: true; asynchronous: true
                    playing: win.backingWindowVisible
                }
            }
            WheelHandler { onWheel: e => win.scale(e.angleDelta.y > 0 ? 1.15 : 1 / 1.15) }
        }
        Label {
            anchors.centerIn: parent; color: Theme.textDim
            text: win.message || (!win.path ? "“열기”를 눌러 사진이나 동영상을 골라 주세요" : !win.video && photo.status === Image.Error ? "사진을 열 수 없어요" : "")
        }
    }

    Rectangle {
        id: controls
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: win.video ? 76 : 44
        color: Theme.background

        Item {
            visible: win.video
            x: 12; y: 6; width: parent.width - 24; height: 26
            Label { height: 26; text: win.clock(player.position); color: Theme.textDim }
            Seek {
                x: 50; width: parent.width - 100; anchors.verticalCenter: parent.verticalCenter
                value: player.duration > 0 ? player.position / player.duration : 0
                onMoved: v => player.position = v * player.duration
            }
            Label { anchors.right: parent.right; height: 26; text: win.clock(player.duration); color: Theme.textDim }
        }
        Row {
            anchors { left: parent.left; leftMargin: 12; bottom: parent.bottom; bottomMargin: 8 }
            spacing: 6
            PillButton { text: "열기"; onClicked: if (!picker.running) picker.running = true }
            PillButton { text: "‹ 이전"; onClicked: win.step(-1) }
            PillButton { text: "다음 ›"; onClicked: win.step(1) }
            PillButton { visible: win.video; text: player.playbackState === MediaPlayer.PlayingState ? "일시정지" : "재생"; primary: true; onClicked: win.toggle() }
            PillButton { visible: !win.video; text: "−"; onClicked: win.scale(0.8) }
            PillButton { visible: !win.video; text: "+"; onClicked: win.scale(1.25) }
            PillButton { visible: !win.video; text: "회전"; onClicked: win.turn = (win.turn + 90) % 360 }
            PillButton { visible: !win.video && win.path !== ""; text: "인쇄"; onClicked: win.askPrint() }
        }
        Row {
            anchors { right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 8 }
            spacing: 8
            Label { height: 28; width: Math.min(implicitWidth, 200); color: Theme.textDim; text: win.name + (win.at >= 0 ? "  " + (win.at + 1) + "/" + win.files.length : "") }
            Seek { id: volume; visible: win.video; width: 90; anchors.verticalCenter: parent.verticalCenter; value: 1; onMoved: v => value = v }
        }
    }

    PrintDialog { id: printer; onVisibleChanged: if (!visible) keys.forceActiveFocus() }
}
