pragma Singleton
// 치지직 방송 상태. 1분마다 확인하고, 켜지는 순간 알림
import QtQuick
import Quickshell
import Quickshell.Io
import "stellive.js" as Stel

Singleton {
    id: live
    readonly property var member: Stel.members.find(m => m[1] === Theme.liveMember) || Stel.members.find(m => m[1] === "부키")
    readonly property bool graduated: member[1] === "칸나"   // 2024-12-02 졸업, 방송 확인 안 함
    readonly property string channelUrl: "https://chzzk.naver.com/" + member[3]
    readonly property string liveUrl: "https://chzzk.naver.com/live/" + member[3]
    property string status: ""      // "" 확인 전, "OPEN", "CLOSE", "FAIL"
    property string title: ""
    property bool wasOff: false     // 꺼진 것을 본 다음에 켜져야 알림

    function open(url) { Quickshell.execDetached(["xdg-open", url]) }
    function check() {
        check_.running = false
        if (graduated) return
        check_.who = member[3]
        check_.command = ["curl", "-sS", "-m", "10", "-A", "Mozilla/5.0", "https://api.chzzk.naver.com/polling/v2/channels/" + member[3] + "/live-status"]
        Qt.callLater(() => check_.running = true)
    }
    onMemberChanged: { status = ""; title = ""; wasOff = false; check() }

    Process {
        id: check_
        property string who: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (check_.who !== live.member[3]) return   // 그사이 멤버를 바꿈
                let c
                try { c = JSON.parse(text).content; if (!c.status) throw 0 } catch (e) { live.status = "FAIL"; return }
                live.title = c.liveTitle || ""
                if (c.status === "OPEN") {
                    if (live.wasOff) {
                        live.wasOff = false
                        Quickshell.execDetached(["notify-send", "-a", "방송 알림", "--", live.member[1] + " 방송이 시작됐어요!", live.title])
                        if (Theme.liveAutoOpen) live.open(live.liveUrl)
                    }
                    live.status = "OPEN"
                } else { live.status = "CLOSE"; live.wasOff = true }
            }
        }
    }
    Timer { interval: 60000; running: Theme.liveShow; repeat: true; triggeredOnStart: true; onTriggered: live.check() }
}
