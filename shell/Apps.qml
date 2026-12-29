pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // 설정 창은 Quickshell 창이라 org.quickshell 로 보임
    function find(appId) {
        if (appId === "org.quickshell") return DesktopEntries.byId("torii-settings")
        return appId ? DesktopEntries.heuristicLookup(appId) : null
    }
    function icon(entry) {
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : "application-x-executable", "application-x-executable")
    }
    function launch(entry) {
        if (!entry) return
        if (entry.runInTerminal) Quickshell.execDetached(["foot"].concat(entry.command))
        else entry.execute()
    }
}
