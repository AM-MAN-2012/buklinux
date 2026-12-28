pragma Singleton
import QtQuick
import Quickshell

// 지금 열려 있는 패널: "", "launcher", "menu", "control"
Singleton {
    property string panel: ""
    function toggle(name) { panel = panel === name ? "" : name }
    function close() { panel = "" }
}
