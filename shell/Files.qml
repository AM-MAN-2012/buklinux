// 파일: Finder 느낌의 파일 관리자
import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    visible: false
    title: "파일"
    implicitWidth: 900; implicitHeight: 580
    minimumSize: Qt.size(620, 400)
    color: Theme.background

    readonly property string home: Quickshell.env("HOME")
    property string path: home
    property var past: []
    property var future: []
    property var places: []
    property var entries: []
    property var selected: []        // 선택한 이름들
    property int anchor: -1
    property bool hidden: false
    property bool listView: false
    property string query: ""
    property var clip: ({ op: "", paths: [] })
    property string message: ""
    property string editing: ""      // "rename" | "mkdir" | ""
    property string last: ""
    property var menuAt: null        // 오른쪽 클릭 메뉴 위치

    // 끌어서 옮기기
    property var dragging: []        // 끌고 있는 경로
    property point dragAt: Qt.point(0, 0)
    property bool dragCopy: false    // Ctrl 을 누르면 복사
    property bool dragged: false     // 끌고 난 뒤의 클릭은 무시
    property string dropTarget: ""
    property bool outside: false     // 창 밖(바탕화면)으로 끌고 있음

    // 빈 곳에서 끌어 여러 개 고르기 (좌표는 목록 안쪽 기준)
    property var bandFrom: null
    property point bandTo: Qt.point(0, 0)
    property var bandBase: []
    property point bandMouse: Qt.point(0, 0)

    readonly property var shown: query ? entries.filter(e => e[0].toLowerCase().includes(query.toLowerCase())) : entries
    readonly property bool inTrash: path.endsWith("/Trash/files")

    function open(where) {
        visible = false
        if (where) { path = where; past = []; future = [] }
        selected = []; editing = ""; menuAt = null; message = ""; last = ""
        cancelDrag(); bandEnd()
        Qt.callLater(() => { visible = true; side.running = true; refresh(); keys.forceActiveFocus() })
    }
    function refresh() { if (!list.running) list.running = true }
    function show(where) {
        path = where; selected = []; anchor = -1; editing = ""; menuAt = null; message = ""; query = ""; search.text = ""
        last = ""; entries = []
        list.running = false
        Qt.callLater(refresh)
    }
    function go(where) { if (where === path) return refresh(); past = past.concat(path); future = []; show(where) }
    function back() { if (!past.length) return; future = future.concat(path); const p = past[past.length - 1]; past = past.slice(0, -1); show(p) }
    function forward() { if (!future.length) return; past = past.concat(path); const p = future[future.length - 1]; future = future.slice(0, -1); show(p) }
    function up() { if (path !== "/") go(path.replace(/\/[^\/]*$/, "") || "/") }
    function full(name) { return (path === "/" ? "" : path) + "/" + name }
    function chosen() { return selected.map(full) }
    function entry(name) { return entries.find(e => e[0] === name) }
    function size(b) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (b >= 1000 && i < 4) { b /= 1000; i++ }
        return Number(b.toFixed(i > 1 ? 1 : 0)) + " " + units[i]
    }
    function run(command) {
        menuAt = null
        if (job.running) { message = "이전 작업이 끝난 뒤에 다시 해 주세요."; return }
        message = "처리 중…"
        job.command = command
        job.running = true
    }
    function activate(name) {
        const e = entry(name)
        if (!e) return
        if (e[1]) go(full(name))
        else if (inTrash) message = "먼저 되돌린 뒤에 열 수 있어요."
        else if (e[4] === "archive") run(["torii-archive", "extract", full(name)])
        else Quickshell.execDetached(["xdg-open", full(name)])
    }
    function click(index, mods) {
        const name = shown[index][0]
        if (mods & Qt.ControlModifier)
            selected = selected.includes(name) ? selected.filter(n => n !== name) : selected.concat(name)
        else if ((mods & Qt.ShiftModifier) && anchor >= 0) {
            selected = shown.slice(Math.min(anchor, index), Math.max(anchor, index) + 1).map(e => e[0])
            return
        } else selected = [name]
        anchor = index
    }
    function press() { dragged = false }
    // p 는 창 기준 좌표. 조금 움직인 것은 클릭으로 봄
    function drag(name, from, p, mods) {
        if (inTrash) return
        if (!dragging.length) {
            if (Math.abs(p.x - from.x) + Math.abs(p.y - from.y) < 10) return
            if (!selected.includes(name)) selected = [name]
            dragging = chosen(); dragged = true; menuAt = null; editing = ""
        }
        dragAt = p
        dragCopy = (mods & Qt.ControlModifier) !== 0
        outside = p.x < 0 || p.y < 0 || p.x > keys.width || p.y > keys.height
        aim()
    }
    // 마우스 아래에 있는 폴더
    function folderAt(p) {
        const view = p.x < sidebar.width ? places_ : listView ? rows : grid
        const q = keys.mapToItem(view, p.x, p.y)
        if (q.x < 0 || q.y < 0 || q.x >= view.width || q.y >= view.height) return ""
        const item = view.itemAt(q.x + view.contentX, q.y + view.contentY)
        if (!item || !item.modelData) return ""
        if (view === places_) return item.modelData[1]
        return item.modelData[1] ? full(item.modelData[0]) : ""
    }
    function aim() {
        const t = folderAt(dragAt)
        const parent = x => x.slice(0, x.lastIndexOf("/")) || "/"
        dropTarget = !t || dragging.includes(t) || (!dragCopy && dragging.every(x => parent(x) === t)) ? "" : t
    }
    function drop() {
        if (!dragging.length) return
        const paths = dragging, target = dropTarget, op = dragCopy ? "copy" : "move", away = outside
        cancelDrag()
        // 창 밖에서 놓으면: 빈 바탕화면이면 바탕화면 폴더로
        if (away) return run(["torii-fs", "desktop-drop", op].concat(paths))
        if (!target) return
        if (target.endsWith("/Trash/files")) run(["torii-fs", "trash"].concat(paths))
        else run(["torii-fs", op, target].concat(paths))
    }
    function cancelDrag() { dragging = []; dropTarget = ""; outside = false }

    Connections {
        target: Ui
        // 바탕화면에서 끌어다 놓은 것: 마우스 아래 폴더, 없으면 지금 보는 폴더로
        function onDroppedOnFiles(paths, at, copy) {
            if (!win.visible) return
            if (win.inTrash) return win.run(["torii-fs", "trash"].concat(paths))
            const target = win.folderAt(at) || win.path
            if (target.endsWith("/Trash/files")) win.run(["torii-fs", "trash"].concat(paths))
            else win.run(["torii-fs", copy ? "copy" : "move", target].concat(paths))
        }
    }

    readonly property var view: listView ? rows : grid
    function inContent(p) { const q = keys.mapToItem(view, p.x, p.y); return Qt.point(q.x + view.contentX, q.y + view.contentY) }
    function bandStart(p, mods) {
        keys.forceActiveFocus(); editing = ""; menuAt = null
        bandBase = (mods & Qt.ControlModifier) ? selected : []
        selected = bandBase; bandMouse = p; bandTo = inContent(p); bandFrom = bandTo
    }
    function bandMove(p) {
        if (bandFrom === null) return
        bandMouse = p; bandTo = inContent(p)
        const x1 = Math.min(bandFrom.x, bandTo.x), x2 = Math.max(bandFrom.x, bandTo.x)
        const y1 = Math.min(bandFrom.y, bandTo.y), y2 = Math.max(bandFrom.y, bandTo.y)
        const columns = Math.max(1, Math.floor(grid.width / grid.cellWidth))
        const hit = shown.filter((e, i) => {
            const x = listView ? 0 : (i % columns) * grid.cellWidth + 12
            const y = listView ? i * 30 : Math.floor(i / columns) * grid.cellHeight + 8
            const w = listView ? rows.width : grid.cellWidth - 24
            const h = listView ? 30 : grid.cellHeight - 16
            return x < x2 && x + w > x1 && y < y2 && y + h > y1
        }).map(e => e[0])
        selected = bandBase.concat(hit.filter(n => !bandBase.includes(n)))
    }
    function bandEnd() { bandFrom = null }

    function copy(op) { if (selected.length) { clip = { op: op, paths: chosen() }; message = selected.length + "개를 " + (op === "move" ? "잘라냈어요." : "복사했어요.") } menuAt = null }
    function paste() {
        if (!clip.paths.length || inTrash) return
        run(["torii-fs", clip.op, path].concat(clip.paths))
        if (clip.op === "move") clip = { op: "", paths: [] }
    }
    function trash() { if (selected.length && !inTrash) run(["torii-fs", "trash"].concat(chosen())) }
    function ask(kind) {
        menuAt = null
        if (kind === "rename" && selected.length !== 1) return
        editing = kind
        name.text = kind === "rename" ? selected[0] : "새 폴더"
        name.forceActiveFocus()
        const dot = name.text.lastIndexOf(".")
        if (kind === "rename" && dot > 0) name.select(0, dot); else name.selectAll()
    }
    function commit() {
        const text = name.text.trim()
        if (text) run(editing === "rename" ? ["torii-fs", "rename", full(selected[0]), text] : ["torii-fs", "mkdir", path, text])
        editing = ""; selected = []; keys.forceActiveFocus()
    }

    Process {
        id: list
        command: ["torii-fs", "list", win.path, win.hidden ? "1" : "0"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === win.last || win.dragging.length) return
                let d
                try { d = JSON.parse(text) } catch (e) { return }
                if (d.path !== win.path) return
                win.last = text
                win.entries = d.items
                win.selected = win.selected.filter(n => d.items.some(e => e[0] === n))
                if (d.error) win.message = d.error
            }
        }
    }
    Process {
        id: side
        command: ["torii-fs", "places"]
        stdout: StdioCollector { onStreamFinished: { try { win.places = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: job
        stdout: StdioCollector {}
        stderr: StdioCollector { id: errors }
        onExited: code => { win.message = code === 0 ? "" : errors.text.trim().split("\n").pop(); win.last = ""; win.refresh() }
    }
    Timer { interval: 2000; running: win.visible; repeat: true; onTriggered: { win.refresh(); if (!side.running) side.running = true } }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier
            if (ctrl && e.key === Qt.Key_C) win.copy("copy")
            else if (ctrl && e.key === Qt.Key_X) win.copy("move")
            else if (ctrl && e.key === Qt.Key_V) win.paste()
            else if (ctrl && e.key === Qt.Key_A) win.selected = win.shown.map(i => i[0])
            else if (ctrl && e.key === Qt.Key_H) { win.hidden = !win.hidden; win.last = ""; win.refresh() }
            else if (ctrl && e.key === Qt.Key_N) win.ask("mkdir")
            else if (ctrl && e.key === Qt.Key_F) search.forceActiveFocus()
            else if (e.key === Qt.Key_Delete) win.trash()
            else if (e.key === Qt.Key_F2) win.ask("rename")
            else if (e.key === Qt.Key_Backspace) win.up()
            else if ((e.modifiers & Qt.AltModifier) && e.key === Qt.Key_Left) win.back()
            else if ((e.modifiers & Qt.AltModifier) && e.key === Qt.Key_Right) win.forward()
            else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && win.selected.length === 1) win.activate(win.selected[0])
            else if (e.key === Qt.Key_Escape) { if (win.dragging.length) win.cancelDrag(); else { win.selected = []; win.menuAt = null } }
            else return
            e.accepted = true
        }
    }

    // 사이드바
    Rectangle {
        id: sidebar
        width: 170; height: parent.height
        color: Theme.raised
        ListView {
            id: places_
            anchors { fill: parent; margins: 8; topMargin: 12 }
            model: win.places; spacing: 2; clip: true; boundsBehavior: Flickable.StopAtBounds
            header: Label { height: 24; x: 8; text: "즐겨찾기"; color: Theme.textDim; font.pixelSize: 11; font.weight: Font.Bold }
            delegate: Rectangle {
                required property var modelData
                readonly property bool here: win.path === modelData[1]
                width: ListView.view.width; height: 30; radius: 8
                color: here ? Theme.line : area.containsMouse ? Theme.raised : "transparent"
                border.color: win.dropTarget === modelData[1] ? Theme.accent : "transparent"; border.width: 2
                Rectangle { x: 10; y: 10; width: 10; height: 10; radius: parent.modelData[0] === "휴지통" ? 2 : 5; color: parent.here ? Theme.accent : Theme.textDim }
                Label { x: 28; height: 30; width: parent.width - 34; text: parent.modelData[0] }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { win.go(parent.modelData[1]); keys.forceActiveFocus() } }
            }
        }
    }

    // 위 도구 막대
    Item {
        id: toolbar
        anchors { left: sidebar.right; right: parent.right; top: parent.top; leftMargin: 12; rightMargin: 12 }
        height: 48
        Row {
            id: nav
            y: 10; spacing: 4
            PillButton { text: "‹"; opacity: win.past.length ? 1 : 0.4; onClicked: win.back() }
            PillButton { text: "›"; opacity: win.future.length ? 1 : 0.4; onClicked: win.forward() }
            PillButton { text: "↑"; onClicked: win.up() }
        }
        Label {
            anchors { left: nav.right; leftMargin: 10; right: tools.left; rightMargin: 10 }
            y: 10; height: 28; font.weight: Font.Bold; font.pixelSize: 15; elide: Text.ElideLeft
            text: win.inTrash ? "휴지통" : win.path === win.home ? "홈" : win.path.replace(win.home + "/", "").split("/").join("  ›  ") || "컴퓨터"
        }
        Row {
            id: tools
            anchors.right: parent.right; y: 10; spacing: 6
            PillButton { visible: !win.inTrash; text: "새 폴더"; onClicked: win.ask("mkdir") }
            PillButton { visible: win.inTrash; text: "휴지통 비우기"; onClicked: Quickshell.execDetached(["torii-ctl", "settings-storage"]) }
            PillButton { text: win.listView ? "아이콘" : "목록"; onClicked: win.listView = !win.listView }
            Rectangle {
                width: 150; height: 28; radius: 8; color: Theme.raised
                TextInput {
                    id: search
                    anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.pixelSize: 13; clip: true
                    onTextChanged: { win.query = text; win.selected = [] }
                    Keys.onEscapePressed: { text = ""; keys.forceActiveFocus() }
                    Label { visible: !parent.text; text: "검색"; color: Theme.textDim }
                }
            }
        }
    }

    // 내용
    Item {
        id: content
        anchors { left: sidebar.right; right: parent.right; top: toolbar.bottom; bottom: status.top; leftMargin: 8; rightMargin: 4 }
        MouseArea {
            anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => { win.selected = []; win.editing = ""; keys.forceActiveFocus(); win.menuAt = e.button === Qt.RightButton ? mapToItem(keys, e.x, e.y) : null }
        }
        GridView {
            id: grid
            visible: !win.listView
            anchors.fill: parent; clip: true; boundsBehavior: Flickable.StopAtBounds
            cellWidth: 108; cellHeight: 112

            MouseArea {
                parent: grid.contentItem; z: -1
                width: grid.width; height: Math.max(grid.contentHeight, grid.height)
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                preventStealing: true
                onPressed: e => { if (e.button === Qt.LeftButton) win.bandStart(mapToItem(keys, e.x, e.y), e.modifiers) }
                onPositionChanged: e => win.bandMove(mapToItem(keys, e.x, e.y))
                onReleased: win.bandEnd()
                onCanceled: win.bandEnd()
                onClicked: e => { if (e.button === Qt.RightButton) { win.selected = []; win.menuAt = mapToItem(keys, e.x, e.y) } }
            }
            model: visible ? win.shown : []
            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool on: win.selected.includes(modelData[0])
                width: grid.cellWidth; height: grid.cellHeight
                opacity: win.clip.op === "move" && win.clip.paths.includes(win.full(modelData[0])) ? 0.45 : 1
                Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 10; color: cell.on ? Theme.line : mouse.containsMouse ? Theme.raised : "transparent"; border.width: 2; border.color: win.dropTarget === win.full(cell.modelData[0]) ? Theme.accent : "transparent" }
                FileIcon { x: (parent.width - 64) / 2; y: 8; width: 64; height: 64; kind: cell.modelData[4]; ext: cell.modelData[5]; path: win.full(cell.modelData[0]) }
                Label {
                    x: 6; y: 76; width: parent.width - 12; height: 30
                    text: cell.modelData[0]; font.pixelSize: 12
                    wrapMode: Text.WrapAnywhere; maximumLineCount: 2; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignTop
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 6; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
                    preventStealing: true
                    property point from
                    onPressed: e => { win.press(); from = mapToItem(keys, e.x, e.y) }
                    onPositionChanged: e => { if (pressedButtons & Qt.LeftButton) win.drag(cell.modelData[0], from, mapToItem(keys, e.x, e.y), e.modifiers) }
                    onReleased: win.drop()
                    onCanceled: win.cancelDrag()
                    onClicked: e => {
                        if (win.dragged) return
                        keys.forceActiveFocus(); win.editing = ""
                        if (e.button === Qt.RightButton) { if (!cell.on) win.click(cell.index, 0); win.menuAt = mapToItem(keys, e.x, e.y) }
                        else { win.menuAt = null; win.click(cell.index, e.modifiers) }
                    }
                    onDoubleClicked: e => { if (!win.dragged && e.button === Qt.LeftButton) win.activate(cell.modelData[0]) }
                }
            }
        }
        ListView {
            id: rows
            visible: win.listView
            anchors.fill: parent; clip: true; boundsBehavior: Flickable.StopAtBounds

            MouseArea {
                parent: rows.contentItem; z: -1
                width: rows.width; height: Math.max(rows.contentHeight, rows.height)
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                preventStealing: true
                onPressed: e => { if (e.button === Qt.LeftButton) win.bandStart(mapToItem(keys, e.x, e.y), e.modifiers) }
                onPositionChanged: e => win.bandMove(mapToItem(keys, e.x, e.y))
                onReleased: win.bandEnd()
                onCanceled: win.bandEnd()
                onClicked: e => { if (e.button === Qt.RightButton) { win.selected = []; win.menuAt = mapToItem(keys, e.x, e.y) } }
            }
            model: visible ? win.shown : []
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool on: win.selected.includes(modelData[0])
                width: rows.width; height: 30; radius: 6
                color: on ? Theme.line : rowMouse.containsMouse ? Theme.raised : "transparent"
                border.width: 2; border.color: win.dropTarget === win.full(modelData[0]) ? Theme.accent : "transparent"
                FileIcon { x: 6; y: 3; width: 24; height: 24; kind: row.modelData[4]; ext: row.modelData[5]; path: win.full(row.modelData[0]) }
                Label { x: 38; height: 30; width: parent.width - 300; text: row.modelData[0] }
                Label { x: parent.width - 250; height: 30; width: 150; color: Theme.textDim; text: Qt.formatDateTime(new Date(row.modelData[3] * 1000), "yyyy-MM-dd HH:mm") }
                Label { x: parent.width - 90; height: 30; width: 80; color: Theme.textDim; horizontalAlignment: Text.AlignRight; text: row.modelData[1] ? "폴더" : win.size(row.modelData[2]) }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
                    preventStealing: true
                    property point from
                    onPressed: e => { win.press(); from = mapToItem(keys, e.x, e.y) }
                    onPositionChanged: e => { if (pressedButtons & Qt.LeftButton) win.drag(row.modelData[0], from, mapToItem(keys, e.x, e.y), e.modifiers) }
                    onReleased: win.drop()
                    onCanceled: win.cancelDrag()
                    onClicked: e => {
                        if (win.dragged) return
                        keys.forceActiveFocus(); win.editing = ""
                        if (e.button === Qt.RightButton) { if (!row.on) win.click(row.index, 0); win.menuAt = mapToItem(keys, e.x, e.y) }
                        else { win.menuAt = null; win.click(row.index, e.modifiers) }
                    }
                    onDoubleClicked: e => { if (!win.dragged && e.button === Qt.LeftButton) win.activate(row.modelData[0]) }
                }
            }
        }
        Rectangle {
            visible: win.bandFrom !== null
            x: visible ? Math.min(win.bandFrom.x, win.bandTo.x) - win.view.contentX : 0
            y: visible ? Math.min(win.bandFrom.y, win.bandTo.y) - win.view.contentY : 0
            width: visible ? Math.abs(win.bandTo.x - win.bandFrom.x) : 0
            height: visible ? Math.abs(win.bandTo.y - win.bandFrom.y) : 0
            color: "#40a78bfa"; border.color: Theme.accent; radius: 2
        }
        Label { anchors.centerIn: parent; visible: win.shown.length === 0; color: Theme.textDim; text: win.query ? "찾는 항목이 없어요" : "비어 있어요" }
    }

    Item {
        id: status
        anchors { left: sidebar.right; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14 }
        height: 26
        Label {
            height: 26; width: parent.width; color: Theme.textDim; font.pixelSize: 11
            text: win.message || (win.selected.length ? win.selected.length + "개 선택" : win.shown.length + "개 항목")
        }
    }

    Timer {
        interval: 30; repeat: true; running: win.bandFrom !== null
        onTriggered: {
            const view = win.view
            const q = keys.mapToItem(view, win.bandMouse.x, win.bandMouse.y)
            const step = q.y < 20 ? -10 : q.y > view.height - 20 ? 10 : 0
            if (!step || view.contentHeight <= view.height) return
            view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY + step))
            win.bandMove(win.bandMouse)
        }
    }

    Rectangle {
        visible: win.dragging.length > 0
        z: 10
        x: win.dragAt.x + 14; y: win.dragAt.y + 10
        width: ghost.implicitWidth + 20; height: 28; radius: 8
        color: Theme.accent; opacity: 0.95
        Label {
            id: ghost
            anchors.centerIn: parent; color: "#17122a"
            text: {
                const what = win.dragging.length === 1 ? win.dragging[0].split("/").pop() : win.dragging.length + "개"
                const trash = win.dropTarget.endsWith("/Trash/files")
                return what + (!win.dropTarget ? "" : trash ? "  →  휴지통" : win.dragCopy ? "  복사" : "  이동")
            }
        }
    }
    Timer {
        interval: 30; repeat: true; running: win.dragging.length > 0
        onTriggered: {
            const view = win.listView ? rows : grid
            const q = keys.mapToItem(view, win.dragAt.x, win.dragAt.y)
            if (q.x < 0 || view.contentHeight <= view.height) return
            const step = q.y < 30 ? -10 : q.y > view.height - 30 ? 10 : 0
            if (!step) return
            view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY + step))
            win.aim()
        }
    }

    // 이름 입력 창
    Rectangle {
        visible: win.editing !== ""
        anchors.centerIn: parent
        width: 340; height: 116; radius: 14
        color: Theme.background; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Label { x: 16; y: 12; height: 20; font.weight: Font.Bold; text: win.editing === "rename" ? "이름 바꾸기" : "새 폴더" }
        Rectangle {
            x: 16; y: 40; width: parent.width - 32; height: 28; radius: 6; color: Theme.raised
            TextInput {
                id: name
                anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.pixelSize: 13; clip: true; selectByMouse: true
                onAccepted: win.commit()
                Keys.onEscapePressed: { win.editing = ""; keys.forceActiveFocus() }
            }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 16; y: 78; spacing: 8
            PillButton { text: "취소"; onClicked: { win.editing = ""; keys.forceActiveFocus() } }
            PillButton { text: "확인"; primary: true; onClicked: win.commit() }
        }
    }

    // 오른쪽 클릭 메뉴
    Rectangle {
        visible: win.menuAt !== null
        x: win.menuAt ? Math.min(win.menuAt.x, win.width - width - 6) : 0
        y: win.menuAt ? Math.min(win.menuAt.y, win.height - height - 6) : 0
        width: 180; height: actions.height + 12; radius: 10
        color: Theme.background; border.color: Theme.line
        Column {
            id: actions
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: {
                    const n = win.selected.length
                    if (win.inTrash) return n ? [["restore", "원래 위치로"]] : []
                    if (!n) return [["mkdir", "새 폴더"], ["paste", "붙여넣기"], ["terminal", "여기서 터미널 열기"], ["hidden", win.hidden ? "숨김 파일 감추기" : "숨김 파일 보기"]]
                    const one = n === 1 ? win.entry(win.selected[0]) : null
                    return [["open", "열기"]].concat(one && one[4] === "archive" ? [["extract", "압축 풀기"]] : [])
                        .concat([["compress", "압축하기"], ["copy", "복사"], ["cut", "잘라내기"]])
                        .concat(n === 1 ? [["rename", "이름 바꾸기"]] : [])
                        .concat(one && one[4] === "image" ? [["wallpaper", "배경화면으로"]] : [])
                        .concat([["trash", "휴지통으로"]])
                }
                Rectangle {
                    required property var modelData
                    width: actions.width; height: 28; radius: 6
                    color: hit.containsMouse ? Theme.accent : "transparent"
                    Label { x: 8; height: 28; text: parent.modelData[1]; color: hit.containsMouse ? "#17122a" : Theme.text }
                    MouseArea {
                        id: hit
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            const k = parent.modelData[0], paths = win.chosen()
                            win.menuAt = null
                            if (k === "open") { if (win.selected.length === 1) win.activate(win.selected[0]); else paths.forEach(p => Quickshell.execDetached(["xdg-open", p])) }
                            else if (k === "extract") win.run(["torii-archive", "extract"].concat(paths))
                            else if (k === "compress") win.run(["torii-archive", "compress"].concat(paths))
                            else if (k === "copy") win.copy("copy")
                            else if (k === "cut") win.copy("move")
                            else if (k === "paste") win.paste()
                            else if (k === "rename") win.ask("rename")
                            else if (k === "mkdir") win.ask("mkdir")
                            else if (k === "trash") win.trash()
                            else if (k === "restore") win.run(["torii-fs", "restore"].concat(win.selected))
                            else if (k === "wallpaper") Theme.set("wallpaper", paths[0])
                            else if (k === "terminal") Quickshell.execDetached(["foot", "--working-directory=" + win.path])
                            else if (k === "hidden") { win.hidden = !win.hidden; win.last = ""; win.refresh() }
                        }
                    }
                }
            }
        }
    }
}
