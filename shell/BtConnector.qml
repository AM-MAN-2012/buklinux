// 페어링 → 신뢰 → 연결을 bluetoothctl 로 처리 (PIN·번호 확인 포함, 실패하면 다시 시도)
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: bt
    property string address: ""
    property string deviceName: ""
    property string status: ""      // 화면에 보여 줄 안내
    property string question: ""    // "confirm" | "input" | ""
    property int tries: 0
    property string buffer: ""
    readonly property bool busy: ctl.running

    function start(addr, name, paired) {
        if (ctl.running) return
        address = addr; deviceName = name; tries = 0; question = ""; buffer = ""
        status = name + (paired ? " 연결 중…" : " 페어링 중…")
        ctl.pairFirst = !paired
        ctl.running = true
        limit.restart()
    }
    function send(line) { ctl.write(line + "\n") }
    function answer(text) { question = ""; status = deviceName + " 처리 중…"; send(text) }
    function finish(message) {
        status = message; question = ""
        limit.stop(); retry.stop(); ctl.running = false
    }
    function connectNow() { tries++; buffer = ""; send("connect " + address) }
    function trustAndConnect() { send("trust " + address); status = deviceName + " 연결 중…"; connectNow() }

    function read(chunk) {
        buffer += chunk.replace(/\x1b\[[0-9;?]*[A-Za-z]|[\x01\x02\r]/g, "")
        let m
        if (/Connection successful/.test(buffer)) finish(deviceName + " 연결됨")
        else if (/Pairing successful|org\.bluez\.Error\.AlreadyExists/.test(buffer)) { buffer = ""; trustAndConnect() }
        else if ((m = buffer.match(/Failed to pair: (\S+)/))) finish("페어링 실패 — 장치를 페어링 모드로 두고 다시 눌러 주세요. (" + m[1] + ")")
        else if ((m = buffer.match(/Failed to connect: (\S+)/))) {
            buffer = ""
            if (tries < 3) { status = deviceName + " 다시 연결하는 중… (" + (tries + 1) + "/3)"; retry.restart() }
            else finish("연결 실패 — 다른 기기(폰 등)의 연결을 끊고 다시 눌러 주세요. (" + m[1] + ")")
        }
        else if (/Device \S+ not available/.test(buffer)) finish("장치를 찾지 못했어요. 페어링 모드인지 확인해 주세요.")
        else if ((m = buffer.match(/Confirm passkey (\d+) \(yes\/no\)/))) {
            buffer = ""; question = "confirm"; status = "장치에 " + m[1] + " 이(가) 보이면 '맞아요'를 누르세요."
        }
        else if (/(Accept pairing|Authorize service \S+) \(yes\/no\)/.test(buffer)) { buffer = ""; send("yes") }
        else if (/Enter (PIN code|passkey)[^:]*:/.test(buffer)) {
            buffer = ""; question = "input"; status = "장치의 PIN을 입력하세요. (설명서에 없으면 보통 0000)"
        }
        else if ((m = buffer.match(/(?:Passkey|PIN code): (\w+)/))) {
            buffer = buffer.slice(m.index + m[0].length); status = deviceName + " 에서 " + m[1] + " 을(를) 입력하고 Enter 를 누르세요."
        }
    }

    Process {
        id: ctl
        property bool pairFirst: false
        command: ["stdbuf", "-oL", "bluetoothctl"]
        stdinEnabled: true
        stdout: SplitParser { splitMarker: ""; onRead: data => bt.read(data) }
        onStarted: begin.restart()
    }
    // bluetoothctl 이 준비될 때까지 잠깐 기다린 뒤 명령 전송
    Timer {
        id: begin; interval: 700
        onTriggered: {
            bt.send("default-agent")
            if (ctl.pairFirst) bt.send("pair " + bt.address); else bt.trustAndConnect()
        }
    }
    Timer { id: retry; interval: 2000; onTriggered: bt.connectNow() }
    Timer { id: limit; interval: 60000; onTriggered: bt.finish("응답이 없어요. 다시 눌러 주세요.") }
}
