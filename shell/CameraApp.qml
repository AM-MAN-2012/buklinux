// 카메라: 사진과 동영상 찍기. Space 로 촬영
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    visible: false
    title: "카메라"
    implicitWidth: 820; implicitHeight: 600
    minimumSize: Qt.size(520, 400)
    color: "#0f0c1a"

    property bool filming: false      // 동영상 모드
    property bool mirror: true
    property int delay: 0             // 타이머 (초)
    property int left: 0
    property int index: -1            // -1 이면 기본 카메라
    property string photos: ""
    property string videos: ""
    property string last: ""          // 마지막으로 저장한 파일
    property string message: ""
    readonly property int count: devices.videoInputs.length
    readonly property bool recording: recorder.recorderState !== MediaRecorder.StoppedState

    function open() {
        visible = false
        Qt.callLater(() => { visible = true; message = ""; folders.running = true; keys.forceActiveFocus() })
    }
    function stamp() { return Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss-zzz") }
    function press() {
        if (recording) { recorder.stop(); return }
        if (left > 0) { left = 0; return }
        if (!count || !photos) return
        message = ""
        if (delay > 0) left = delay
        else capture()
    }
    function capture() {
        if (filming) {
            last = ""
            recorder.outputLocation = Theme.fileUrl(videos + "/" + stamp() + ".mp4")
            recorder.record()
        } else shot.captureToFile(photos + "/" + stamp() + ".jpg")
    }
    onBackingWindowVisibleChanged: if (!backingWindowVisible) { left = 0; if (recording) recorder.stop() }

    Timer { interval: 1000; repeat: true; running: win.left > 0; onTriggered: { win.left--; if (win.left === 0) win.capture() } }
    Process {
        id: folders
        command: ["sh", "-c", "p=$(xdg-user-dir PICTURES)/Camera; v=$(xdg-user-dir VIDEOS)/Camera; mkdir -p \"$p\" \"$v\" && printf '%s\\n%s\\n' \"$p\" \"$v\""]
        stdout: StdioCollector { onStreamFinished: { const d = text.split("\n"); win.photos = d[0] || ""; win.videos = d[1] || "" } }
    }

    MediaDevices { id: devices }
    CaptureSession {
        videoOutput: view
        audioInput: AudioInput {}
        camera: Camera {
            id: camera
            cameraDevice: win.index >= 0 && win.index < win.count ? devices.videoInputs[win.index] : devices.defaultVideoInput
            // 창이 닫혀 있으면 카메라를 끔 (녹화를 마무리하는 동안만 유지)
            active: win.count > 0 && (win.backingWindowVisible || win.recording)
            onErrorOccurred: (error, text) => win.message = "카메라를 열 수 없어요: " + text
        }
        imageCapture: ImageCapture {
            id: shot
            onImageSaved: (id, path) => { win.last = path; flash.restart() }
            onErrorOccurred: (id, error, text) => win.message = "사진을 저장하지 못했어요: " + text
        }
        recorder: MediaRecorder {
            id: recorder
            onRecorderStateChanged: if (recorderState === MediaRecorder.StoppedState && actualLocation.toString())
                win.last = decodeURIComponent(actualLocation.toString().replace("file://", ""))
            onErrorOccurred: (error, text) => win.message = "녹화하지 못했어요: " + text
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onSpacePressed: win.press()
        Keys.onEscapePressed: win.left = 0

        Item {
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: controls.top }
            VideoOutput {
                id: view
                anchors.fill: parent
                visible: win.count > 0
                transform: Scale { origin.x: view.width / 2; xScale: win.mirror ? -1 : 1 }
            }
            Label {
                anchors.centerIn: parent; visible: win.count === 0
                horizontalAlignment: Text.AlignHCenter; color: Theme.textDim
                text: "카메라를 찾을 수 없어요.\n웹캠이 연결돼 있는지 확인해 주세요."
            }
            Label { anchors.centerIn: parent; visible: win.left > 0; text: win.left; font.pixelSize: 110; font.weight: Font.Bold; color: "white" }
            Label {
                x: 14; y: 10; visible: win.recording
                text: "● " + Math.floor(recorder.duration / 60000) + ":" + String(Math.floor(recorder.duration / 1000) % 60).padStart(2, "0")
                color: "#ff5f6b"; font.weight: Font.Bold
            }
            Label {
                anchors { bottom: parent.bottom; bottomMargin: 8; horizontalCenter: parent.horizontalCenter }
                visible: win.message !== ""; text: win.message; color: "#ff9aa2"
            }
            Rectangle {
                id: white
                anchors.fill: parent; color: "white"; opacity: 0
                NumberAnimation on opacity { id: flash; running: false; from: 0.8; to: 0; duration: 250 }
            }
        }

        Rectangle {
            id: controls
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 124; color: Theme.panel
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; y: 10; spacing: 8
                PillButton { text: "사진"; primary: !win.filming; onClicked: if (!win.recording) win.filming = false }
                PillButton { text: "동영상"; primary: win.filming; onClicked: win.filming = true }
                PillButton { text: win.delay ? "타이머 " + win.delay + "초" : "타이머 끔"; onClicked: win.delay = win.delay === 0 ? 3 : win.delay === 3 ? 10 : 0 }
                PillButton { text: "좌우 반전"; primary: win.mirror; onClicked: win.mirror = !win.mirror }
                PillButton {
                    visible: win.count > 1; text: "카메라 전환"
                    onClicked: if (!win.recording) win.index = (Math.max(0, win.index) + 1) % win.count
                }
            }
            // 셔터
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter; y: 52
                width: 62; height: 62; radius: 31; color: "transparent"; border.width: 4; border.color: "white"
                opacity: win.count > 0 ? 1 : 0.35
                Rectangle {
                    anchors.centerIn: parent
                    width: win.recording ? 26 : 46; height: width
                    radius: win.recording ? 6 : width / 2
                    color: win.filming ? "#ff5f6b" : "white"
                }
                MouseArea { anchors.fill: parent; onClicked: win.press() }
            }
            PillButton { x: 16; y: 68; text: "저장 폴더"; onClicked: if (win.photos) Quickshell.execDetached(["torii-ctl", "files", win.filming ? win.videos : win.photos]) }
            PillButton { anchors { right: parent.right; rightMargin: 16 } y: 68; visible: win.last !== ""; text: "방금 찍은 것 보기"; onClicked: Quickshell.execDetached(["torii-ctl", "view", win.last]) }
        }
    }
}
