pragma Singleton
// 캘린더 일정: ~/.config/torii-shell/events.json. 시간이 있는 일정은 그때 알림
import QtQuick
import Quickshell
import Quickshell.Io
import "stellive.js" as Stel

Singleton {
    id: root
    property var all: []          // [{id, date: "2026-12-30", time: "14:00" 또는 "", title}]
    property var told: ({})
    readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/torii-shell/events.json"

    // 매년 돌아오는 기념일(id 없음)을 앞에, 내가 적은 일정을 뒤에
    function on(date) {
        const days = Theme.stelDays ? Stel.on(date).map(t => ({ id: 0, date: date, time: "", title: t })) : []
        return days.concat(all.filter(e => e.date === date).sort((a, b) => a.time.localeCompare(b.time)))
    }
    function add(date, time, title) { save(all.concat({ id: Date.now(), date: date, time: time, title: title })) }
    function remove(id) { save(all.filter(e => e.id !== id)) }
    function save(next) { all = next; file.setText(JSON.stringify(next)) }
    function pad(n) { return String(n).padStart(2, "0") }
    function key(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
    // 지난 5분 안에 시작한 일정만 알림 (꺼져 있던 동안의 것은 건너뜀)
    function check() {
        const now = new Date()
        // 오늘이 기념일이면 켠 뒤에 한 번 알려 줌
        const today = key(now)
        if (Theme.stelDays && !told[today]) {
            told[today] = true
            for (const t of Stel.on(today)) Quickshell.execDetached(["notify-send", "-a", "캘린더", "--", t, "오늘이에요"])
        }
        for (const e of all) {
            if (!e.time || told[e.id]) continue
            const late = now - new Date(e.date + "T" + e.time + ":00")
            if (late < 0 || late > 5 * 60000) continue
            told[e.id] = true
            Quickshell.execDetached(["notify-send", "-a", "캘린더", "-u", "critical", "--", e.title, e.time + " 일정"])
        }
    }

    FileView {
        id: file
        path: root.path
        blockLoading: true
        printErrors: false
        onLoaded: { try { root.all = JSON.parse(text()) } catch (e) {} }
    }
    Timer { interval: 20000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.check() }
}
