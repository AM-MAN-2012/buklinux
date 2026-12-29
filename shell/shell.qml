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
    ToriiMenu {}
    ControlCenter {}
    ProjectMenu {}
    Settings {}
    CaptureBar {}
    ShotPreview { id: shotPreview }
    DiskUtility { id: diskUtility }
    Files { id: files }
    ActivityMonitor { id: activity }

    // 터미널/단축키에서: torii-ctl launcher
    IpcHandler {
        target: "ui"
        function toggle(panel: string): void { Ui.toggle(panel) }
        function settings(): void { Ui.openSettings() }
        function shot(path: string): void { shotPreview.show(path) }
        function files(path: string): void { Ui.close(); files.open(path) }
        function storage(): void { Ui.openSettings(13) }
        function disks(): void { Ui.close(); diskUtility.open() }
        function activity(): void { Ui.close(); activity.open() }
    }
}
