pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // 설정 같은 기본 앱 창은 모두 org.quickshell 이라 제목으로 구분
    readonly property var own: ({ "디스크 유틸리티": "torii-disks", "활성 상태 보기": "torii-activity", "파일": "torii-files", "메모장": "torii-notes", "사진 및 동영상": "torii-viewer" })
    function find(appId, title) {
        if (appId === "org.quickshell") return DesktopEntries.byId(own[title] || "torii-settings")
        return appId ? DesktopEntries.heuristicLookup(appId) : null
    }
    function icon(entry) {
        // 터미널 아이콘은 설정에서 고른 것
        if (entry && entry.id === "foot" && Theme.termIcon !== "system") return Qt.resolvedUrl("icons/term-" + Theme.termIcon + ".svg")
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : "application-x-executable", "application-x-executable")
    }
    function launch(entry) {
        if (!entry) return
        if (entry.runInTerminal) Quickshell.execDetached(["foot"].concat(entry.command))
        else entry.execute()
    }
}
