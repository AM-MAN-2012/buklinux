pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// 와이파이·소리·밝기·한영 상태
Singleton {
    id: root
    property string wifi: ""
    property int signal: 0        // 와이파이 신호 0~100
    readonly property string wifiIcon: "icons/wifi-" + (!wifi ? "off" : signal >= 67 ? "3" : signal >= 34 ? "2" : "1") + ".png"
    property bool ethernet: false   // 유선 연결
    property string vpn: ""         // 연결 중인 VPN 이름 (없으면 빈 칸)
    property real volume: 0
    property bool muted: false
    property real brightness: -1   // -1: 밝기 조절 장치 없음
    // 노트북 화면이 없으면(데스크톱) 외부 모니터를 DDC/CI 로 조절
    property real ddc: -1
    property bool external: false
    property bool hangul: false
    property int battery: -1      // -1: 배터리 없음
    property string power: ""     // Charging, Discharging, Full, Not charging

    function refresh() { if (!status.running) status.running = true }
    function setVolume(v) {
        volume = v; muted = false
        Quickshell.execDetached(["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " + v.toFixed(2)])
    }
    function setBrightness(v) {
        brightness = Math.max(0.05, v)
        if (external) { ddc = brightness; ddcSend.restart() }
        else Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(brightness * 100) + "%"])
    }
    // 모니터는 반응이 느려서 손을 멈췄을 때 한 번만 보냄
    Timer { id: ddcSend; interval: 300; onTriggered: Quickshell.execDetached(["buk-ddc", "set", String(Math.round(root.ddc * 100))]) }
    Process {
        running: true
        command: ["buk-ddc", "get"]
        stdout: StdioCollector { onStreamFinished: if (text.trim() !== "") { root.ddc = parseInt(text) / 100; root.refresh() } }
    }
    function parse(out) {
        wifi = ""; ethernet = false; vpn = ""; brightness = -1; battery = -1; power = ""
        for (const row of out.split("\n")) {
            const i = row.indexOf("=")
            const key = row.slice(0, i), value = row.slice(i + 1)
            if (key === "wifi") {
                const c = value.indexOf(":")   // "신호:이름"
                signal = c > 0 ? parseInt(value.slice(0, c)) : 0
                wifi = value.slice(c + 1)
            }
            else if (key === "eth") ethernet = parseInt(value) > 0
            else if (key === "vpn") vpn = value.replace(/\\:/g, ":")
            else if (key === "battery" && value) battery = parseInt(value)
            else if (key === "power") power = value
            else if (key === "light" && value) brightness = parseInt(value) / 100
            else if (key === "volume" && value) {
                muted = value.includes("MUTED")
                volume = parseFloat(value.replace("Volume: ", "")) || 0
            }
        }
        external = brightness < 0 && ddc >= 0
        if (external) brightness = ddc
    }

    Process {
        id: status
        command: ["sh", "-c",
            "echo \"wifi=$(LC_ALL=C nmcli -t -f ACTIVE,SIGNAL,SSID device wifi list --rescan no 2>/dev/null | sed -n 's/^yes://p' | head -n1)\";" +
            "echo \"eth=$(LC_ALL=C nmcli -t -f TYPE,STATE device 2>/dev/null | grep -cx 'ethernet:connected')\";" +
            "echo \"vpn=$(LC_ALL=C nmcli -t -f TYPE,NAME connection show --active 2>/dev/null | sed -n -E 's/^(vpn|wireguard)://p' | paste -sd, -)\";" +
            "echo \"volume=$(LC_ALL=C wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)\";" +
            "echo \"light=$(brightnessctl -m -c backlight 2>/dev/null | head -n1 | cut -d, -f4)\";" +
            // UPower 서비스 없이 커널에서 바로 읽음
            "for b in /sys/class/power_supply/BAT*; do [ -r $b/capacity ] || continue; echo \"battery=$(cat $b/capacity)\"; echo \"power=$(cat $b/status)\"; break; done"]
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
    }
    // 레이아웃이 둘 이상일 때만 지금 어느 것인지 확인
    readonly property var layouts: Options.get("layouts", "us").split(",").filter(v => v)
    property int layout: 0
    Process {
        id: keyboard
        command: ["buk-wm", "kbstate"]
        stdout: StdioCollector { onStreamFinished: root.layout = parseInt(text) || 0 }
    }
    function nextLayout() { if (!keyboard.running) { keyboard.command = ["buk-wm", "kbnext"]; keyboard.running = true } }
    Timer {
        interval: 1000; running: root.layouts.length > 1; repeat: true; triggeredOnStart: true
        onTriggered: if (!keyboard.running) { keyboard.command = ["buk-wm", "kbstate"]; keyboard.running = true }
    }
    Process {
        id: ime
        command: ["fcitx5-remote"]
        stdout: StdioCollector { onStreamFinished: root.hangul = text.trim() === "2" }
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!ime.running) ime.running = true }
}
