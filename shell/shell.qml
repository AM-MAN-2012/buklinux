//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens
        Scope {
            id: perScreen
            required property var modelData
            Wallpaper { screen: perScreen.modelData }
            Bar { screen: perScreen.modelData }
            Dock { screen: perScreen.modelData }
            Identify { screen: perScreen.modelData }
        }
    }

    Launcher {}
    BukMenu {}
    ControlCenter {}
    ProjectMenu {}
    Settings {}
    CaptureBar {}
    ShotPreview { id: shotPreview }
    DiskUtility { id: diskUtility }
    Files { id: files }
    Notes { id: notes }
    Viewer { id: viewer }
    ActivityMonitor { id: activity }
    CameraApp { id: cameraApp }
    PdfView { id: pdfView }
    Popups {}
    NotifyCenter {}
    ClipPanel {}
    SnapPanel {}
    SnapPreview {}
    DictateBadge {}
    Calculator { id: calculator }
    Calendar { id: calendar }
    EmojiPanel {}
    LivePanel {}
    AuthDialog {}

    // 터미널 경고음 연결
    Component.onCompleted: {
        Quickshell.execDetached(["buk-bell", "--setup"])
        Quickshell.execDetached(["buk-files-setup"])
        Clip.objectName = "clip"   // 클립보드 기록 시작
        Events.objectName = "events"   // 일정 알림 시작
    }

    // 터미널/단축키에서: buk-ctl launcher
    IpcHandler {
        target: "ui"
        function toggle(panel: string): void { Ui.toggle(panel) }
        function settings(): void { Ui.openSettings() }
        function shot(path: string): void { shotPreview.show(path) }
        function files(path: string): void { Ui.close(); files.open(path) }
        function notes(path: string): void { Ui.close(); notes.open(path) }
        function view(path: string): void { Ui.close(); viewer.open(path) }
        function pdf(path: string): void { Ui.close(); pdfView.open(path) }
        function dictate(): void { Dictate.toggle() }
        function calc(): void { Ui.close(); calculator.open() }
        function calendar(): void { Ui.close(); calendar.open() }
        function camera(): void { Ui.close(); cameraApp.open() }
        function storage(): void { Ui.openSettings(13) }
        function disks(): void { Ui.close(); diskUtility.open() }
        function activity(): void { Ui.close(); activity.open() }
    }
}
