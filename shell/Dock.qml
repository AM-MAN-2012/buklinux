import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io

PanelWindow {
    id: dock
    anchors { bottom: true }
    implicitWidth: Math.max(640, plate.width + 40)
    // 위쪽 빈 곳은 창 목록이 뜨는 자리 (클릭은 뒤 창으로 통과)
    implicitHeight: Theme.iconSize + 330
    exclusiveZone: covered && !Theme.dockFixed ? 0 : Theme.iconSize + 26
    // (창을 끌어다 겹친 것만으로는 자리를 바꾸지 않아 다른 창이 움직이지 않음)
    WlrLayershell.namespace: "buk-dock"
    color: "transparent"
    // Dock 판 바깥의 투명한 부분은 클릭이 뒤 창으로 통과
    mask: Region { item: plate; Region { item: edge } Region { item: windowList.visible ? bridge : null } }

    // 창이 2개 이상인 앱에 포인터를 올리면 창 목록
    property string listName: ""
    property real listX: 0
    readonly property var listItem: items.find(i => i.name === listName && i.windows.length > 1) || null
    Timer { id: listClose; interval: 350; onTriggered: dock.listName = "" }
    // Wayfire: 창 내용 미리보기 (buk-wm thumbs). 못 만들면 제목만 보여줌
    property var thumbs: []
    property int chosenRow: 0
    onListNameChanged: {
        thumbs = []; chosenRow = 0
        shot.running = false
        if (listName !== "") shotLater.restart()
    }
    Timer {
        id: shotLater; interval: 120
        onTriggered: {
            if (!dock.wayfire || !dock.listItem) return
            const ids = dock.listItem.windows.map(w => w.appId).filter((v, i, a) => a.indexOf(v) === i)
            shot.asked = dock.listName
            shot.command = ["buk-wm", "thumbs"].concat(ids)
            shot.running = true
        }
    }
    Process {
        id: shot
        property string asked: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (shot.asked !== dock.listName) return
                try { dock.thumbs = JSON.parse(text) } catch (e) { dock.thumbs = [] }
            }
        }
    }
    readonly property var rows: {
        if (!listItem) return []
        if (thumbs.length > 1) return thumbs
        return listItem.windows.slice(0, 5).map(w => ({ title: w.title, minimized: w.minimized, activated: w.activated, image: "", win: w }))
    }
    function choose(row) {
        if (row.win) focusWindow(row.win)
        else Quickshell.execDetached(["buk-wm", "activate", String(row.id)])
        listName = ""
    }
    function focusWindow(w) {
        const h = dock.wayfire ? null : minimized(w)
        if (h && Hyprland.focusedWorkspace) {
            Quickshell.execDetached(["hyprctl", "eval", `buk.restore("${h.address}", ${Hyprland.focusedWorkspace.id})`])
            return
        }
        if (w.minimized) w.minimized = false
        w.activate()
    }

    // 최대화·전체화면 창이 있으면 자리를 내주고, 1초 겹쳐 있다가 아래로 내려감
    readonly property bool covered: ToplevelManager.toplevels.values.some(w => !w.minimized && (w.maximized || w.fullscreen)
                                        && (w.screens.length === 0 || w.screens.includes(dock.screen)))
    // 창을 아래로 끌어 Dock 에 겹쳤을 때도 같은 방식으로 내려감 (Wayfire: buk-wm watch-windows)
    property var rects: []
    readonly property bool overlapped: {
        if (!dock.screen) return false
        const left = (dock.screen.width - plate.width) / 2, right = left + plate.width
        const top = dock.screen.height - plate.height - 6
        return rects.some(v => v.o === dock.screen.name && v.x < right && v.x + v.w > left && v.y + v.h > top && v.y < dock.screen.height)
    }
    // 설정에서 고정하면 내려가지 않음
    readonly property bool away: !Theme.dockFixed && (covered || overlapped)
    Process {
        id: watcher
        running: dock.wayfire
        command: ["buk-wm", "watch-windows"]
        stdout: SplitParser { onRead: line => { try { dock.rects = JSON.parse(line) } catch (e) {} } }
        onExited: if (dock.wayfire) rewatch.start()
    }
    Timer { id: rewatch; interval: 3000; onTriggered: watcher.running = true }
    property bool tucked: false
    property bool peek: false
    readonly property bool hovering: plateHover.hovered || edgeHover.hovered || listHover.hovered
    onAwayChanged: { if (away) linger.restart(); else { linger.stop(); tucked = false; peek = false } }
    onHoveringChanged: { if (hovering) { leave.stop(); peek = true } else leave.restart() }
    Timer { id: linger; interval: 1000; onTriggered: dock.tucked = true }
    Timer { id: leave; interval: 600; onTriggered: dock.peek = false }

    // 숨었을 때 화면 맨 아래에 마우스를 대면 다시 올라옴
    Item {
        id: edge
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: dock.away ? 3 : 0
        HoverHandler { id: edgeHover }
    }

    // 열려 있는 앱: 한 번 클릭은 그 창으로, 두 번 클릭은 새 창
    property string clicked: ""
    property var pending: null
    Timer { id: single; interval: 280; onTriggered: { const item = dock.pending; dock.clicked = ""; if (item && item.windows.length) dock.press(item) } }
    function tap(item) {
        const again = single.running && clicked === item.name
        if (item.windows.length === 0) {
            // 아직 안 열린 앱은 바로 실행하고, 이어지는 두 번째 클릭은 무시
            if (again) return
            clicked = item.name; pending = null; single.restart()
            Apps.launch(item.entry)
            return
        }
        if (again) {
            single.stop(); clicked = ""
            if (pending) Apps.launch(item.entry)
            return
        }
        if (single.running && pending) press(pending)
        clicked = item.name; pending = item; single.restart()
    }

    // 고정 앱 다음에, 실행 중이지만 고정되지 않은 앱
    readonly property var items: {
        const list = [], seen = {}
        // 앱 목록이 늦게 읽혀도 Dock이 다시 그려지도록
        DesktopEntries.applications.values.length
        for (const id of Theme.pinned) {
            const entry = Apps.find(id)
            if (!entry || seen[entry.id]) continue
            seen[entry.id] = { entry: entry, windows: [], name: entry.name }
            list.push(seen[entry.id])
        }
        for (const w of ToplevelManager.toplevels.values) {
            const entry = Apps.find(w.appId, w.title)
            const key = entry ? entry.id : w.appId
            if (!seen[key]) {
                seen[key] = { entry: entry, windows: [], name: entry ? entry.name : w.appId }
                list.push(seen[key])
            }
            seen[key].windows.push(w)
        }
        return list
    }

    // 최소화된 창(special:minimized)이면 Hyprland 쪽 창 정보를 돌려줌
    function minimized(win) {
        return Hyprland.toplevels.values.find(h => h.wayland === win && h.workspace && h.workspace.name === "special:minimized")
    }

    readonly property bool wayfire: !!Quickshell.env("WAYFIRE_SOCKET")

    function press(item) {
        if (item.windows.length === 0) { Apps.launch(item.entry); return }
        // Wayfire 는 표준 창 목록으로 최소화와 되돌리기를 바로 할 수 있음
        if (dock.wayfire) {
            const hidden = item.windows.find(w => w.minimized)
            if (hidden) { hidden.minimized = false; hidden.activate(); return }
            if (item.windows.length === 1 && item.windows[0].activated) { item.windows[0].minimized = true; return }
        }
        // 최소화한 창이 있으면 지금 작업공간으로 먼저 꺼냄
        for (const w of item.windows) {
            const h = minimized(w)
            if (!h || !Hyprland.focusedWorkspace) continue
            // 최소화하기 전의 위치와 크기로 되돌림 (titlebar.lua)
            Quickshell.execDetached(["hyprctl", "eval", `buk.restore("${h.address}", ${Hyprland.focusedWorkspace.id})`])
            return
        }
        // 윈도우 작업표시줄처럼: 창이 하나이고 지금 쓰는 중이면 최소화
        if (item.windows.length === 1 && item.windows[0].activated) {
            Quickshell.execDetached(["buk-ctl", "minimize"])
            return
        }
        // 같은 앱의 창이 여러 개면 누를 때마다 다음 창으로
        const now = item.windows.findIndex(w => w.activated)
        item.windows[(now + 1) % item.windows.length].activate()
    }

    // 창마다 Dock 아이콘 자리를 알려줘서, 최소화하면 그 아이콘으로 들어가게 함
    // (Dock 이 내려가 있어도 올라와 있을 때의 자리를 알려줌)
    function place() {
        if (!dock.wayfire) return
        for (let i = 0; i < icons.count; i++) {
            const slot = icons.itemAt(i)
            if (!slot) continue
            const at = Qt.rect(plate.x + row.x + slot.x, dock.height - plate.height, Theme.iconSize, Theme.iconSize)
            for (const w of slot.modelData.windows) w.setRectangle(dock, at)
        }
    }
    readonly property var placeKey: [items, width, height, plate.width]
    onPlaceKeyChanged: placeLater.restart()
    Timer { id: placeLater; interval: 60; running: true; onTriggered: dock.place() }

    Rectangle {
        id: plate
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom
                  bottomMargin: dock.tucked && !dock.peek ? -(Theme.iconSize + 30) : 6 }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: 320; easing.type: Easing.InOutCubic } }
        HoverHandler { id: plateHover }
        width: row.width + 20
        height: Theme.iconSize + 18
        radius: 18
        color: Theme.panel
        border.color: Theme.line

        Row {
            id: row
            x: 10; y: 6
            spacing: 8

            Item {
                width: Theme.iconSize; height: Theme.iconSize + 8
                Rectangle {
                    width: Theme.iconSize; height: Theme.iconSize; radius: 12
                    color: Theme.accent
                    scale: homeArea.containsMouse ? 1.15 : 1
                    transformOrigin: Item.Bottom
                    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    Image { anchors.centerIn: parent; width: parent.width * 0.74; height: width * 0.78; fillMode: Image.PreserveAspectFit; mipmap: true; source: "icons/emblem.png" }
                }
                MouseArea { id: homeArea; anchors.fill: parent; hoverEnabled: true; onClicked: Ui.toggle("launcher") }
            }
            Rectangle { width: 1; height: Theme.iconSize - 8; y: 4; color: Theme.line; visible: dock.items.length > 0 }

            Repeater {
                id: icons
                model: dock.items
                Item {
                    id: slot
                    required property var modelData
                    width: Theme.iconSize; height: Theme.iconSize + 8
                    Image {
                        width: Theme.iconSize; height: Theme.iconSize
                        sourceSize: Qt.size(128, 128)
                        source: Apps.icon(slot.modelData.entry)
                        scale: area.containsMouse ? 1.15 : 1
                        transformOrigin: Item.Bottom
                        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                    // 열린 창 수만큼 점 (최대 3개)
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                        spacing: 3
                        Repeater {
                            model: Math.min(3, slot.modelData.windows.length)
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.text }
                        }
                    }
                    Rectangle {
                        visible: area.containsMouse && slot.modelData.windows.length < 2
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 12 }
                        width: tip.implicitWidth + 18; height: 24; radius: 7
                        color: Theme.panel; border.color: Theme.line
                        Label { id: tip; anchors.centerIn: parent; text: slot.modelData.name; font.pixelSize: 12 }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onContainsMouseChanged: {
                            if (!containsMouse) { listClose.restart(); return }
                            listClose.stop()
                            dock.listX = plate.x + row.x + slot.x + slot.width / 2
                            dock.listName = slot.modelData.name
                        }
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        // 가운데 클릭: 새 창
                        onClicked: e => e.button === Qt.MiddleButton ? Apps.launch(slot.modelData.entry) : dock.tap(slot.modelData)
                    }
                }
            }
        }
    }

    // 창 목록과 Dock 사이를 지나가도 안 닫히게 잇는 영역
    Item {
        id: bridge
        visible: windowList.visible
        x: windowList.x; y: windowList.y
        width: windowList.width; height: plate.y - windowList.y
        HoverHandler { id: listHover; onHoveredChanged: { if (hovered) listClose.stop(); else listClose.restart() } }

        Rectangle {
            width: parent.width; height: windowList.height; radius: 12
            color: Theme.panel; border.color: Theme.line
        }
    }
    // 왼쪽은 창 제목, 오른쪽은 가리킨 창의 내용
    Row {
        id: windowList
        visible: dock.listItem !== null && !(dock.tucked && !dock.peek)
        x: Math.max(4, Math.min(dock.width - width - 4, dock.listX - width / 2))
        y: plate.y - height - 10
        z: 1
        padding: 6; spacing: 8
        readonly property var current: dock.rows[Math.min(dock.chosenRow, dock.rows.length - 1)]
        readonly property bool pictured: dock.rows.some(r => r.image !== "")

        Column {
            spacing: 2
            Repeater {
                model: dock.rows
                Rectangle {
                    id: entryRow
                    required property var modelData
                    required property int index
                    width: 250; height: 32; radius: 8
                    color: rowHover.containsMouse || (windowList.pictured && dock.chosenRow === index) ? Theme.accent : "transparent"
                    Label {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        elide: Text.ElideRight
                        font.pixelSize: 12
                        font.bold: entryRow.modelData.activated
                        opacity: entryRow.modelData.minimized ? 0.7 : 1
                        text: (entryRow.modelData.title || dock.listName) + (entryRow.modelData.minimized ? "  (최소화)" : "")
                    }
                    MouseArea {
                        id: rowHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onContainsMouseChanged: if (containsMouse) { listClose.stop(); dock.chosenRow = entryRow.index }
                        onClicked: dock.choose(entryRow.modelData)
                    }
                }
            }
        }
        Rectangle {
            visible: windowList.pictured
            width: 320; height: 214; radius: 8
            color: "#66000000"
            Image {
                anchors { fill: parent; margins: 4 }
                fillMode: Image.PreserveAspectFit
                cache: false
                source: windowList.current && windowList.current.image ? "file://" + windowList.current.image : ""
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onContainsMouseChanged: if (containsMouse) listClose.stop()
                onClicked: if (windowList.current) dock.choose(windowList.current)
            }
        }
    }
}
