pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function find(appId) { return appId ? DesktopEntries.heuristicLookup(appId) : null }
    function icon(entry) {
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : "application-x-executable", "application-x-executable")
    }
    function launch(entry) {
        if (!entry) return
        if (entry.runInTerminal) Quickshell.execDetached(["foot"].concat(entry.command))
        else entry.execute()
    }
}
