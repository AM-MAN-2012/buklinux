// 바탕화면 아이콘: 바탕화면 폴더의 내용. 끌어서 자리를 옮기거나 폴더·파일 창에 넣음
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: desk
    property string path: ""
    property var entries: []
    property string last: ""
    property var selected: []          // 선택한 이름들
    property string menuFor: ""
    property point menuAt: Qt.point(0, 0)
    readonly property int cellW: 100
    readonly property int cellH: 108
    readonly property int columns: Math.max(1, Math.floor(width / cellW))
    readonly property int perColumn: Math.max(1, Math.floor(height / cellH))

    // 끌기
    property bool moving: false
    property point from: Qt.point(0, 0)
    property point at: Qt.point(0, 0)
    property bool copying: false
    property var band: null            // 선택 상자 시작점
    property var bandBase: []

    // 이름 → [오른쪽에서 몇 번째 열, 위에서 몇 번째 줄]. 저장된 자리가 먼저, 나머지는 빈칸에 차례로
    readonly property var spots: {
        const saved = Theme.desktopSpots || {}, out = {}, used = {}
        for (const e of entries) {
            const s = saved[e[0]]
            if (s && s[0] < columns && s[1] < perColumn && !used[s]) { out[e[0]] = s; used[s] = true }
        }
        let i = 0
        for (const e of entries) {
            if (out[e[0]]) continue
            while (used[[Math.floor(i / perColumn), i % perColumn]]) i++
            const s = [Math.floor(i / perColumn), i % perColumn]
            out[e[0]] = s; used[s] = true
        }
        return out
    }
    function xOf(spot) { return width - cellW * (spot[0] + 1) }
    function yOf(spot) { return spot[1] * cellH }
    function full(name) { return path + "/" + name }
    function open(entry) {
        if (entry[1]) Quickshell.execDetached(["torii-ctl", "files", full(entry[0])])
        else Quickshell.execDetached(["xdg-open", full(entry[0])])
    }
    function refresh() { if (!list.running) list.running = true }
    function run(command) { if (job.running) return; job.command = command; job.running = true }

    function cellAt(p) {
        return entries.find(e => { const s = spots[e[0]]; return p.x >= xOf(s) && p.x < xOf(s) + cellW && p.y >= yOf(s) && p.y < yOf(s) + cellH })
    }
    // 끌어서 놓음. under 는 마우스 아래의 창 (없으면 null)
    function finish(under) {
        const names = selected.filter(n => entries.some(e => e[0] === n)), paths = names.map(full)
        if (!names.length) return
        if (under) {
            if (under["class"] === "org.quickshell" && under.title === "파일") Ui.droppedOnFiles(paths, Qt.point(under.x, under.y), copying)
            return
        }
        const hit = cellAt(at)
        if (hit && hit[1] && !names.includes(hit[0])) return run(["torii-fs", copying ? "copy" : "move", full(hit[0])].concat(paths))
        arrange(names, Math.round((at.x - from.x) / cellW), Math.round((at.y - from.y) / cellH))
    }
    // 고른 아이콘들을 칸 단위로 옮기고 자리를 저장
    function arrange(names, dx, dy) {
        const next = {}, used = {}
        for (const e of entries) if (!names.includes(e[0])) { next[e[0]] = spots[e[0]]; used[spots[e[0]]] = true }
        for (const n of names) {
            const old = spots[n]
            let s = [Math.max(0, Math.min(columns - 1, old[0] - dx)), Math.max(0, Math.min(perColumn - 1, old[1] + dy))]
            if (used[s]) s = used[old] ? null : old
            if (s) { next[n] = s; used[s] = true }
        }
        Theme.set("desktopSpots", next)
    }

    Process {
        running: true
        command: ["torii-fs", "desktop"]
        stdout: StdioCollector { onStreamFinished: { desk.path = text.trim(); desk.refresh() } }
    }
    Process {
        id: list
        command: ["torii-fs", "list", desk.path, "0"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === desk.last || desk.moving) return
                try { desk.entries = JSON.parse(text).items; desk.last = text } catch (e) {}
            }
        }
    }
    Process { id: job; onExited: desk.refresh() }
    Process {
        id: look
        command: ["torii-fs", "under"]
        stdout: StdioCollector { onStreamFinished: { let under; try { under = JSON.parse(text) } catch (e) { return } desk.finish(under) } }
    }
    Timer { interval: 1500; running: desk.path !== ""; repeat: true; onTriggered: desk.refresh() }

    // 빈 곳: 선택 해제와 선택 상자
    MouseArea {
        anchors.fill: parent
        onPressed: e => {
            desk.menuFor = ""
            desk.bandBase = (e.modifiers & Qt.ControlModifier) ? desk.selected : []
            desk.selected = desk.bandBase
            desk.band = Qt.point(e.x, e.y); desk.at = desk.band
        }
        onPositionChanged: e => {
            if (desk.band === null) return
            desk.at = Qt.point(e.x, e.y)
            const x1 = Math.min(desk.band.x, e.x), x2 = Math.max(desk.band.x, e.x)
            const y1 = Math.min(desk.band.y, e.y), y2 = Math.max(desk.band.y, e.y)
            const hit = desk.entries.filter(c => {
                const s = desk.spots[c[0]], x = desk.xOf(s), y = desk.yOf(s)
                return x + 12 < x2 && x + desk.cellW - 12 > x1 && y + 8 < y2 && y + desk.cellH - 8 > y1
            }).map(c => c[0])
            desk.selected = desk.bandBase.concat(hit.filter(n => !desk.bandBase.includes(n)))
        }
        onReleased: desk.band = null
        onCanceled: desk.band = null
    }

    Repeater {
        model: desk.entries
        Item {
            id: cell
            required property var modelData
            readonly property var spot: desk.spots[modelData[0]] || [0, 0]
            readonly property bool on: desk.selected.includes(modelData[0])
            // 끄는 동안에는 마우스를 따라감
            readonly property bool dragged: desk.moving && on
            x: desk.xOf(spot) + (dragged ? desk.at.x - desk.from.x : 0)
            y: desk.yOf(spot) + (dragged ? desk.at.y - desk.from.y : 0)
            z: dragged ? 2 : 0
            opacity: dragged ? 0.7 : 1
            width: desk.cellW; height: desk.cellH
            Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 10; color: cell.on ? "#55000000" : "transparent" }
            FileIcon { x: (parent.width - 60) / 2; y: 8; width: 60; height: 60; kind: cell.modelData[4]; ext: cell.modelData[5]; path: desk.full(cell.modelData[0]) }
            Text {
                x: 4; y: 72; width: parent.width - 8; height: 32
                text: cell.modelData[0]; color: "white"; style: Text.Outline; styleColor: "#80000000"
                font.pixelSize: 12; wrapMode: Text.WrapAnywhere; maximumLineCount: 2; elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter; textFormat: Text.PlainText
            }
            MouseArea {
                anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
                property bool waited: false   // 끌었거나 Ctrl 선택이면 클릭 처리를 건너뜀
                onPressed: e => {
                    const name = cell.modelData[0]
                    desk.menuFor = ""; waited = false
                    if (e.modifiers & Qt.ControlModifier) {
                        desk.selected = cell.on ? desk.selected.filter(n => n !== name) : desk.selected.concat(name)
                        waited = true
                    } else if (!cell.on) desk.selected = [name]
                    // 아이콘이 따라 움직이므로 바탕화면 기준 좌표로 계산
                    desk.from = mapToItem(desk, e.x, e.y); desk.at = desk.from
                }
                onPositionChanged: e => {
                    if (!(pressedButtons & Qt.LeftButton) || !cell.on) return
                    const p = mapToItem(desk, e.x, e.y)
                    if (!desk.moving && Math.abs(p.x - desk.from.x) + Math.abs(p.y - desk.from.y) < 10) return
                    desk.moving = true; waited = true
                    desk.at = p; desk.copying = (e.modifiers & Qt.ControlModifier) !== 0
                }
                onReleased: e => {
                    if (desk.moving) { desk.moving = false; if (!look.running) look.running = true; return }
                    if (waited) return
                    if (e.button === Qt.RightButton) { desk.menuFor = cell.modelData[0]; desk.menuAt = mapToItem(desk, e.x, e.y) }
                    else desk.selected = [cell.modelData[0]]
                }
                onCanceled: desk.moving = false
                onDoubleClicked: e => { if (e.button === Qt.LeftButton) desk.open(cell.modelData) }
            }
        }
    }

    Rectangle {
        visible: desk.band !== null
        x: visible ? Math.min(desk.band.x, desk.at.x) : 0
        y: visible ? Math.min(desk.band.y, desk.at.y) : 0
        width: visible ? Math.abs(desk.at.x - desk.band.x) : 0
        height: visible ? Math.abs(desk.at.y - desk.band.y) : 0
        color: "#40a78bfa"; border.color: Theme.accent; radius: 2
    }

    Rectangle {
        visible: desk.menuFor !== ""
        z: 3
        x: Math.min(desk.menuAt.x, desk.width - width); y: Math.min(desk.menuAt.y, desk.height - height)
        width: 150; height: 68; radius: 10; color: Theme.background; border.color: Theme.line
        Column {
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: [["open", "열기"], ["trash", "휴지통으로"]]
                Rectangle {
                    required property var modelData
                    width: parent.width; height: 28; radius: 6; color: hit.containsMouse ? Theme.accent : "transparent"
                    Label { x: 8; height: 28; text: parent.modelData[1]; color: hit.containsMouse ? "#17122a" : Theme.text }
                    MouseArea {
                        id: hit
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            desk.menuFor = ""
                            if (parent.modelData[0] === "open") desk.entries.filter(e => desk.selected.includes(e[0])).forEach(e => desk.open(e))
                            else desk.run(["torii-fs", "trash"].concat(desk.selected.map(desk.full)))
                        }
                    }
                }
            }
        }
    }
}
