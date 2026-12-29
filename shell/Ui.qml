pragma Singleton
import QtQuick
import Quickshell

// 지금 열려 있는 패널: "", "launcher", "menu", "control", "project", "capture"
Singleton {
    property string panel: ""
    function toggle(name) { panel = panel === name ? "" : name }
    signal settingsRequested(int page)
    // page를 생략하면 마지막에 보던 화면
    function openSettings(page) { panel = ""; settingsRequested(page === undefined ? -1 : page) }
    function close() { panel = "" }
}
