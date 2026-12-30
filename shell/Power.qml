// 전원 모드. 배터리 상태를 보고 자동 절전, 절전일 때 효과와 밝기 낮추기
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string profile: ""        // 비어 있으면 power-profiles-daemon 이 꺼져 있음
    property var available: []
    property bool hasBattery: false
    property bool discharging: false
    property int percent: 100
    property bool maxed: false         // 최고의 성능
    property string message: ""
    readonly property string mode: maxed ? "max" : profile
    readonly property var names: ({ "power-saver": "절전", "balanced": "균형", "performance": "고성능", "max": "최고의 성능" })
    readonly property var modes: ["power-saver", "balanced", "performance"].filter(m => available.includes(m)).concat(["max"])

    property bool wanted: false        // 자동 절전 조건
    property string before: "balanced"
    property bool lowered: false       // 밝기를 낮춰 둔 상태
    property bool plainNow: false      // 효과를 꺼 둔 상태

    function profileTo(p) { put.command = ["powerprofilesctl", "set", p]; put.running = true }
    function set(m) {
        if (perf.running || m === mode) return
        message = ""
        if (m === "max") {   // 암호를 통과한 뒤에 프로필을 바꿈
            perf.next = available.includes("performance") ? "performance" : "balanced"; perf.command = ["pkexec", "/usr/bin/torii-perf", "on"]; perf.running = true
        } else if (maxed) {
            perf.next = m; perf.command = ["pkexec", "/usr/bin/torii-perf", "off"]; perf.running = true
        } else profileTo(m)
    }
    // 기능을 끄면 바꿔 둔 것을 모두 되돌림
    function use(value) {
        wanted = false
        // 최고의 성능 중에 끌 때는 암호 확인이 끝나야 꺼짐
        if (!value && maxed) { perf.disable = true; set("balanced"); return }
        Theme.set("powerOn", value)
        if (!value) set("balanced")
        Qt.callLater(refresh)
    }
    // 스위치에 보이는 상태: 설정이 켜져 있고 전원 관리 서비스도 실제로 돌아야 켜짐
    readonly property bool on: Theme.powerOn && profile !== ""
    readonly property string state: on ? "켜짐 · 지금: " + names[mode] : "꺼짐"
    function toggle(value) {
        message = ""
        if (!value) { use(false); return }
        use(true)
        if (profile === "" && !start.running) start.running = true   // 처음 한 번은 암호 필요
    }
    function refresh() { if (!read.running) read.running = true }

    function decide() {
        if (!profile || !Theme.powerOn || maxed) return
        const want = hasBattery && discharging && percent <= Theme.saverAt
        if (want !== wanted) {
            wanted = want
            // 조건이 바뀔 때만 바꿔서, 직접 고른 모드는 그대로 둠
            if (want && profile !== "power-saver") { before = profile; profileTo("power-saver") }
            else if (!want && profile === "power-saver") profileTo(before)
        }
    }
    function lower() {
        if (!profile) return
        const saving = Theme.powerOn && !maxed && profile === "power-saver" && Theme.saverEffects
        const plain = saving || maxed   // 효과 끄기
        if (plain !== plainNow) {
            plainNow = plain
            Quickshell.execDetached(["torii-wm", "eval", "torii.saver(" + plain + ")"])
        }
        const low = saving
        if (low === lowered || !hasBattery) return
        lowered = low
        // 낮출 때 원래 밝기를 적어 두고, 그동안 안 건드렸으면 되돌림
        Quickshell.execDetached(["sh", "-c", low
            ? 'f="$XDG_RUNTIME_DIR/torii-brightness"; n=$(brightnessctl -m -c backlight | cut -d, -f4 | tr -d %); [ "${n:-0}" -gt 40 ] && echo "$n" > "$f" && brightnessctl -q -c backlight set 40%'
            : 'f="$XDG_RUNTIME_DIR/torii-brightness"; [ -r "$f" ] || exit 0; n=$(brightnessctl -m -c backlight | cut -d, -f4 | tr -d %); [ "$n" = 40 ] && brightnessctl -q -c backlight set "$(cat "$f")%"; rm -f "$f"'])
    }

    Process {
        id: read
        command: ["sh", "-c", "echo \"profile=$(powerprofilesctl get 2>/dev/null)\";" +
            "powerprofilesctl list 2>/dev/null | sed -n 's/^[ *]*\\([a-z-]*\\):$/has=\\1/p';" +
            "[ -e /run/torii-perf.json ] && echo maxed=1; for b in /sys/class/power_supply/BAT*; do [ -r $b/capacity ] || continue; echo \"percent=$(cat $b/capacity)\"; echo \"status=$(cat $b/status)\"; break; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                let profile = "", status = "", percent = -1
                const has = []
                let maxed = false
                for (const line of text.split("\n")) {
                    const i = line.indexOf("="), key = line.slice(0, i), value = line.slice(i + 1)
                    if (key === "profile") profile = value
                    else if (key === "has") has.push(value)
                    else if (key === "maxed") maxed = true
                    else if (key === "percent") percent = parseInt(value)
                    else if (key === "status") status = value
                }
                root.maxed = maxed
                root.available = has
                root.hasBattery = percent >= 0
                root.percent = percent >= 0 ? percent : 100
                root.discharging = status === "Discharging"
                root.profile = profile
                root.decide()
                root.lower()
            }
        }
    }
    Process { id: put; onExited: root.refresh() }
    Process {
        id: perf
        property string next: ""
        property bool disable: false
        onExited: code => {
            if (code !== 0) root.message = "암호 확인이 취소됐거나 바꾸지 못했어요."
            else {
                root.profileTo(next)
                if (disable) Theme.set("powerOn", false)
            }
            disable = false
            root.refresh()
        }
    }
    // 최고의 성능 동안에는 화면 끄기와 잠자기를 미룸
    Process { running: root.maxed; command: ["systemd-inhibit", "--what=idle:sleep", "--who=torii", "--why=최고의 성능", "sleep", "infinity"] }
    Process { id: start; command: ["pkexec", "systemctl", "enable", "--now", "power-profiles-daemon"]; onExited: code => { if (code !== 0) root.message = "암호 확인이 취소됐거나 켜지 못했어요."; root.refresh() } }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
}
