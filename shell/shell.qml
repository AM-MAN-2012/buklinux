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

    // 터미널/단축키에서: torii-ctl launcher
    IpcHandler {
        target: "ui"
        function toggle(panel: string): void { Ui.toggle(panel) }
        function settings(): void { Ui.openSettings() }
    }
}
