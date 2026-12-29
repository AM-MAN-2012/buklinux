pragma Singleton
import QtQuick
import Quickshell

// 지금 열려 있는 패널: "", "launcher", "menu", "control"
Singleton {
    property string panel: ""
    function toggle(name) { panel = panel === name ? "" : name }
    signal settingsRequested()
    function openSettings() { panel = ""; settingsRequested() }
    function close() { panel = "" }
}
