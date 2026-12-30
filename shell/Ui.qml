pragma Singleton
import QtQuick
import Quickshell

// 지금 열려 있는 패널: "", "launcher", "menu", "control", "project", "capture"
Singleton {
    property string panel: ""
    function toggle(name) { panel = panel === name ? "" : name }
    signal settingsRequested(int page)
    // 바탕화면에서 파일 창 위에 놓았을 때 (point 는 창 안 좌표)
    signal droppedOnFiles(var paths, point at, bool copy)
    // page를 생략하면 마지막에 보던 화면
    function openSettings(page) { panel = ""; settingsRequested(page === undefined ? -1 : page) }
    function close() { panel = "" }
}
