import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: dock
    anchors { bottom: true }
    implicitWidth: Math.max(120, plate.width + 40)
    implicitHeight: Theme.iconSize + 62
    exclusiveZone: Theme.iconSize + 26
    WlrLayershell.namespace: "torii-dock"
    color: "transparent"
    // Dock 판 바깥의 투명한 부분은 클릭이 뒤 창으로 통과
    mask: Region { item: plate }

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
            Quickshell.execDetached(["hyprctl", "eval", `torii.restore("${h.address}", ${Hyprland.focusedWorkspace.id})`])
            return
        }
        // 윈도우 작업표시줄처럼: 창이 하나이고 지금 쓰는 중이면 최소화
        if (item.windows.length === 1 && item.windows[0].activated) {
            Quickshell.execDetached(["torii-ctl", "minimize"])
            return
        }
        // 같은 앱의 창이 여러 개면 누를 때마다 다음 창으로
        const now = item.windows.findIndex(w => w.activated)
        item.windows[(now + 1) % item.windows.length].activate()
    }

    Rectangle {
        id: plate
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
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
                    Rectangle {
                        visible: slot.modelData.windows.length > 0
                        width: 4; height: 4; radius: 2
                        color: Theme.text
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                    }
                    Rectangle {
                        visible: area.containsMouse
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 12 }
                        width: tip.implicitWidth + 18; height: 24; radius: 7
                        color: Theme.panel; border.color: Theme.line
                        Label { id: tip; anchors.centerIn: parent; text: slot.modelData.name; font.pixelSize: 12 }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        // 가운데 클릭: 새 창
                        onClicked: e => e.button === Qt.MiddleButton ? Apps.launch(slot.modelData.entry) : dock.press(slot.modelData)
                    }
                }
            }
        }
    }
}
