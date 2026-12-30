// 활성 상태 보기: 프로세스 목록과 성능 그래프
import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    visible: false
    title: "활성 상태 보기"
    implicitWidth: 860; implicitHeight: 600
    minimumSize: Qt.size(720, 480)
    color: Theme.background

    property int tab: 1            // 0: 프로세스, 1: 성능
    property var stats: null
    property var history: ({})     // 이름별 최근 60개 값
    property string picked: "cpu"
    property string sortBy: "cpu"
    property string query: ""
    property var target: null      // 끝낼 프로세스 [pid, 이름, 시작 시각]
    property string message: ""

    function open() { visible = false; target = null; message = ""; Qt.callLater(() => win.visible = true) }
    function size(b) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (b >= 1024 && i < 4) { b /= 1024; i++ }
        return Number(b.toFixed(i > 2 ? 1 : 0)) + " " + units[i]
    }
    function past(key) { return history[key] || [] }
    function take(data) {
        const next = Object.assign({}, history)
        function add(key, v) { next[key] = (next[key] || []).concat(v).slice(-60) }
        add("cpu", data.cpu.use)
        data.cpu.cores.forEach((v, i) => add("core" + i, v))
        add("mem", 100 * data.mem.used / data.mem.total)
        for (const d of data.disks) { add("disk:" + d.name, d.use); add("read:" + d.name, d.read); add("write:" + d.name, d.write) }
        for (const n of data.nets) { add("down:" + n.name, n.down); add("up:" + n.name, n.up) }
        for (const g of data.gpus) { add("gpu:" + g.name, g.use || 0); add("vram:" + g.name, g.total ? 100 * g.used / g.total : 0) }
        history = next
        stats = data
    }

    // 왼쪽 목록에 보일 항목
    readonly property var items: {
        const s = stats
        if (!s) return []
        const out = [{ key: "cpu", name: "CPU", sub: s.cpu.use.toFixed(0) + "%  " + s.cpu.ghz + " GHz", graph: "cpu", max: 100 },
                     { key: "mem", name: "메모리", sub: size(s.mem.used) + " / " + size(s.mem.total), graph: "mem", max: 100 }]
        for (const d of s.disks) out.push({ key: "disk:" + d.name, name: "디스크 " + d.name, sub: d.use.toFixed(0) + "%", graph: "disk:" + d.name, max: 100 })
        for (const n of s.nets) out.push({ key: "net:" + n.name, name: (/^wl/.test(n.name) ? "Wi-Fi " : "이더넷 ") + n.name, sub: "↓" + size(n.down) + " ↑" + size(n.up), graph: "down:" + n.name, max: 0 })
        s.gpus.forEach((g, i) => out.push({ key: "gpu:" + g.name, name: "GPU " + i, sub: (g.use === null ? (g.mhz ? g.mhz + " MHz" : "측정 불가") : Math.round(g.use) + "%") + (g.temp !== null ? "  " + g.temp + "°C" : ""), graph: "gpu:" + g.name, max: 100 }))
        return out
    }
    readonly property var current: items.find(i => i.key === picked) || items[0] || null

    readonly property var facts: {
        const s = stats, c = current
        if (!s || !c) return []
        if (c.key === "cpu") {
            const t = s.cpu.uptime
            return [["사용률", s.cpu.use.toFixed(0) + "%"], ["속도", s.cpu.ghz + " GHz"], ["논리 프로세서", s.cpu.cores.length],
                    ["온도", s.cpu.temp === null ? "알 수 없음" : s.cpu.temp + "°C"], ["프로세스", s.procs.length],
                    ["작동 시간", Math.floor(t / 3600) + "시간 " + Math.floor(t / 60) % 60 + "분"]]
        }
        if (c.key === "mem") return [["사용 중", size(s.mem.used)], ["사용 가능", size(s.mem.total - s.mem.used)], ["캐시", size(s.mem.cache)],
                                     ["스왑", s.mem.swapTotal ? size(s.mem.swapUsed) + " / " + size(s.mem.swapTotal) : "없음"]]
        const name = c.key.slice(c.key.indexOf(":") + 1)
        if (c.key.startsWith("disk:")) {
            const d = s.disks.find(d => d.name === name)
            return d ? [["모델", d.model || d.name], ["활성 시간", d.use.toFixed(0) + "%"], ["읽기", size(d.read) + "/s"], ["쓰기", size(d.write) + "/s"]] : []
        }
        if (c.key.startsWith("net:")) {
            const n = s.nets.find(n => n.name === name)
            return n ? [["받기 (보라)", size(n.down) + "/s"], ["보내기 (노랑)", size(n.up) + "/s"]] : []
        }
        const g = s.gpus.find(g => g.name === name)
        if (!g) return []
        const rows = [["사용률", g.use === null ? "알 수 없음" : Math.round(g.use) + "%"]]
        for (const e in g.engines) rows.push([e, Math.round(g.engines[e]) + "%"])
        rows.push(g.total ? ["전용 메모리", size(g.used) + " / " + size(g.total)] : ["메모리 (공유)", g.used ? size(g.used) : "알 수 없음"])
        if (g.mhz) rows.push(["클럭", g.mhz + " MHz"])
        rows.push([g.chip ? "온도 (CPU 칩)" : "온도", g.temp === null ? "알 수 없음" : g.temp + "°C"])
        return rows
    }

    readonly property var rows: {
        if (!stats || tab !== 0) return []
        const q = query.toLowerCase()
        const col = { name: 1, pid: 0, cpu: 3, mem: 4 }[sortBy]
        return stats.procs.filter(p => !q || p[1].toLowerCase().includes(q) || String(p[0]) === q)
            .sort((a, b) => sortBy === "name" ? a[1].localeCompare(b[1]) : sortBy === "pid" ? a[0] - b[0] : b[col] - a[col])
    }

    // 창이 열려 있을 때만 측정
    Process {
        running: win.visible
        command: ["buk-stats"]
        stdout: SplitParser { onRead: line => { try { win.take(JSON.parse(line)) } catch (e) {} } }
    }
    Process {
        id: killer
        stderr: StdioCollector { id: errors }
        onExited: code => win.message = code === 0 ? "끝내기를 요청했어요." : "실패: " + errors.text.trim()
    }

    Row {
        id: tabs
        x: 14; y: 10; spacing: 6
        PillButton { text: "프로세스"; primary: win.tab === 0; onClicked: win.tab = 0 }
        PillButton { text: "성능"; primary: win.tab === 1; onClicked: win.tab = 1 }
    }

    // 프로세스 탭
    Item {
        visible: win.tab === 0
        anchors { fill: parent; topMargin: 48; leftMargin: 14; rightMargin: 14; bottomMargin: 10 }

        Rectangle {
            id: search
            width: 240; height: 28; radius: 8; color: Theme.raised
            TextInput {
                anchors.fill: parent; anchors.margins: 6
                color: Theme.text; clip: true; font.pixelSize: 13
                onTextChanged: win.query = text
                Label { visible: !parent.text; text: "이름이나 PID 검색"; color: Theme.textDim }
            }
        }
        Label { x: 252; height: 28; width: parent.width - 262; color: Theme.textDim; text: win.message }

        Row {
            id: head
            y: 36; width: parent.width
            Repeater {
                model: [["name", "이름", 0], ["pid", "PID", 70], ["user", "사용자", 100], ["cpu", "CPU", 70], ["mem", "메모리", 100], ["", "", 110]]
                Label {
                    required property var modelData
                    width: modelData[2] || head.width - 450
                    height: 24; font.weight: Font.Bold
                    text: modelData[1] + (win.sortBy === modelData[0] ? " ▾" : "")
                    MouseArea { anchors.fill: parent; enabled: ["name", "pid", "cpu", "mem"].includes(parent.modelData[0]); onClicked: win.sortBy = parent.modelData[0] }
                }
            }
        }
        ListView {
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom }
            clip: true; boundsBehavior: Flickable.StopAtBounds
            // 1초마다 목록이 바뀌어도 보던 자리를 유지
            property real keep: 0
            model: win.rows.length
            onMovementEnded: keep = contentY
            onModelChanged: contentY = Math.max(0, Math.min(keep, model * 26 - height))
            delegate: Rectangle {
                id: row
                required property int index
                readonly property var p: win.rows[index] || [0, "", "", 0, 0, ""]
                readonly property bool asking: win.target !== null && win.target[0] === p[0]
                width: ListView.view.width; height: 26; radius: 6
                color: hover.hovered ? Theme.raised : "transparent"
                HoverHandler { id: hover }
                Row {
                    anchors.fill: parent
                    Label { width: parent.width - 450; height: 26; text: row.p[1]; elide: Text.ElideRight }
                    Label { width: 70; height: 26; text: row.p[0]; color: Theme.textDim }
                    Label { width: 100; height: 26; text: row.p[2]; color: Theme.textDim; elide: Text.ElideRight }
                    Label { width: 70; height: 26; text: row.p[3].toFixed(1) + "%" }
                    Label { width: 100; height: 26; text: win.size(row.p[4]) }
                }
                PillButton {
                    visible: hover.hovered || row.asking
                    anchors.right: parent.right; y: 1; height: 24
                    text: row.asking ? "정말 끝내기" : "끝내기"
                    primary: row.asking
                    onClicked: {
                        if (!row.asking) { win.target = [row.p[0], row.p[1], row.p[5]]; return }
                        killer.command = ["buk-stats", "kill", String(win.target[0]), String(win.target[2])]
                        killer.running = true
                        win.target = null
                    }
                }
            }
        }
    }

    // 성능 탭
    Item {
        visible: win.tab === 1
        anchors { fill: parent; topMargin: 48; leftMargin: 14; rightMargin: 14; bottomMargin: 14 }

        ListView {
            id: side
            width: 210; height: parent.height
            clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
            model: win.items.length
            delegate: Rectangle {
                id: entry
                required property int index
                readonly property var item: win.items[index] || { key: "", name: "", sub: "", graph: "", max: 100 }
                width: side.width; height: 56; radius: 8
                color: win.current && win.current.key === item.key ? Theme.raised : "transparent"
                Graph { x: 6; y: 8; width: 56; height: 40; values: win.past(entry.item.graph); max: entry.item.max }
                Label { x: 70; y: 8; width: parent.width - 74; height: 20; text: entry.item.name; font.weight: Font.Bold; elide: Text.ElideRight }
                Label { x: 70; y: 28; width: parent.width - 74; height: 18; text: entry.item.sub; color: Theme.textDim; font.pixelSize: 11 }
                MouseArea { anchors.fill: parent; onClicked: win.picked = entry.item.key }
            }
        }

        Item {
            id: detail
            anchors { left: side.right; leftMargin: 16; right: parent.right; top: parent.top; bottom: parent.bottom }
            readonly property string key: win.current ? win.current.key : ""
            readonly property bool cpu: key === "cpu"
            property bool perCore: false

            Label { id: heading; width: parent.width - 120; height: 28; font.pixelSize: 18; font.weight: Font.Bold
                text: !win.current ? "측정하는 중…" : detail.cpu ? win.stats.cpu.name : detail.key.startsWith("gpu:") ? (win.stats.gpus.find(g => "gpu:" + g.name === detail.key) || { model: win.current.name }).model : win.current.name; elide: Text.ElideRight }
            PillButton { visible: detail.cpu; anchors.right: parent.right; text: detail.perCore ? "전체 보기" : "코어별 보기"; onClicked: detail.perCore = !detail.perCore }

            Graph {
                id: big
                visible: !(detail.cpu && detail.perCore)
                // 아래 항목이 몇 줄이든 잘리지 않게, 남는 높이를 그래프가 씀
                anchors { left: parent.left; right: parent.right; top: heading.bottom; topMargin: 10; bottom: info.top; bottomMargin: 24 }
                values: win.current ? win.past(win.current.graph) : []
                second: detail.key.startsWith("net:") ? win.past("up:" + detail.key.slice(4)) : []
                max: win.current ? win.current.max : 100
            }
            Grid {
                id: cores
                visible: detail.cpu && detail.perCore
                anchors.fill: big
                readonly property int count: win.stats ? win.stats.cpu.cores.length : 1
                columns: Math.ceil(Math.sqrt(count)); spacing: 4
                Repeater {
                    model: cores.visible ? cores.count : 0
                    Graph {
                        required property int index
                        width: (cores.width - 4 * (cores.columns - 1)) / cores.columns
                        height: (cores.height - 4 * (Math.ceil(cores.count / cores.columns) - 1)) / Math.ceil(cores.count / cores.columns)
                        values: win.past("core" + index)
                    }
                }
            }
            Label { anchors { right: big.right; top: big.bottom } height: 18; font.pixelSize: 11; color: Theme.textDim; text: "최근 60초" }
            Flow {
                id: info
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                spacing: 12
                Repeater {
                    model: win.facts
                    Column {
                        required property var modelData
                        width: 170
                        Label { height: 18; text: parent.modelData[0]; color: Theme.textDim; font.pixelSize: 11 }
                        Label { width: parent.width; height: 24; text: parent.modelData[1]; font.pixelSize: 16; elide: Text.ElideRight }
                    }
                }
            }
        }
    }
}
