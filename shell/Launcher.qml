// 앱 화면: macOS Launchpad 처럼 아이콘 격자. 오른쪽 클릭으로 숨기기/되돌리기
import QtQuick
import Quickshell

Overlay {
    id: launcher
    name: "launcher"
    property bool showHidden: false
    onVisibleChanged: if (visible) { input.text = ""; showHidden = false; grid.currentIndex = 0; input.forceActiveFocus() }

    function isHidden(e) { return Theme.hiddenApps.includes(e.id) }
    readonly property int hiddenCount: DesktopEntries.applications.values.filter(e => !e.noDisplay && isHidden(e)).length
    readonly property var results: {
        const q = input.text.trim().toLowerCase()
        const found = []
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay || isHidden(e) !== showHidden) continue
            const name = e.name.toLowerCase()
            const extra = [e.id, e.genericName, e.comment].concat(Array.from(e.keywords || [])).join(" ").toLowerCase()
            const score = !q || name.startsWith(q) ? 0 : name.includes(q) ? 1 : extra.includes(q) ? 2 : -1
            if (score >= 0) found.push({ entry: e, score: score })
        }
        found.sort((a, b) => a.score - b.score || a.entry.name.localeCompare(b.entry.name))
        return found.map(f => f.entry)
    }
    function run(entry) { if (entry) { Ui.close(); Apps.launch(entry) } }
    function toggleHidden(entry) {
        const now = Array.from(Theme.hiddenApps)
        Theme.set("hiddenApps", isHidden(entry) ? now.filter(id => id !== entry.id) : now.concat(entry.id))
        if (showHidden && hiddenCount <= 1) showHidden = false
    }

    Rectangle { anchors.fill: parent; color: "#b3120f22" }

    // 검색창
    Rectangle {
        id: search
        anchors.horizontalCenter: parent.horizontalCenter
        y: 70; width: 360; height: 42; radius: 12
        color: Theme.raised; border.color: Theme.line
        MouseArea { anchors.fill: parent }
        Image { x: 14; y: 12; width: 18; height: 18; sourceSize: Qt.size(36, 36); source: "icons/search.png"; mipmap: true }
        TextInput {
            id: input
            x: 42; width: parent.width - 54; height: parent.height
            focus: true
            clip: true
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text
            selectionColor: Theme.accent
            font { family: Theme.font; pixelSize: 16 }
            onTextChanged: grid.currentIndex = 0
            onAccepted: launcher.run(launcher.results[grid.currentIndex])
            Keys.onDownPressed: grid.moveCurrentIndexDown()
            Keys.onUpPressed: grid.moveCurrentIndexUp()
            Keys.onLeftPressed: grid.moveCurrentIndexLeft()
            Keys.onRightPressed: grid.moveCurrentIndexRight()
            Label { anchors.fill: parent; visible: input.text === "" && input.preeditText === ""; text: "앱 검색"; font.pixelSize: 16; color: Theme.textDim }
        }
    }

    GridView {
        id: grid
        cellWidth: 140; cellHeight: 130
        readonly property int columns: Math.max(1, Math.min(7, Math.floor((parent.width - 80) / cellWidth)))
        anchors.horizontalCenter: parent.horizontalCenter
        y: search.y + search.height + 40
        width: columns * cellWidth
        height: parent.height - y - Theme.iconSize - 100
        clip: true
        model: launcher.results
        boundsBehavior: Flickable.StopAtBounds
        // 아이콘 사이의 빈 곳을 누르면 닫힘
        MouseArea { z: -1; width: grid.width; height: Math.max(grid.height, grid.contentHeight); onClicked: Ui.close() }
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: grid.cellWidth; height: grid.cellHeight
            Rectangle {
                anchors { fill: parent; margins: 6 }
                radius: 16
                color: cell.GridView.isCurrentItem ? Theme.line : "transparent"
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 10; width: 64; height: 64; sourceSize: Qt.size(128, 128)
                    source: Apps.icon(cell.modelData)
                }
                Label {
                    x: 4; y: 82; width: parent.width - 8; height: 30
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.9
                    text: cell.modelData.name; font.pixelSize: 12
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onPositionChanged: grid.currentIndex = cell.index
                    onClicked: e => e.button === Qt.RightButton ? launcher.toggleHidden(cell.modelData) : launcher.run(cell.modelData)
                }
            }
        }
    }

    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.iconSize + 52 }
        spacing: 14
        Label { height: 28; color: Theme.textDim; text: launcher.showHidden ? "오른쪽 클릭: 다시 표시" : "오른쪽 클릭: 숨기기" }
        PillButton {
            visible: launcher.hiddenCount > 0 || launcher.showHidden
            text: launcher.showHidden ? "돌아가기" : "숨긴 앱 " + launcher.hiddenCount + "개"
            onClicked: { launcher.showHidden = !launcher.showHidden; grid.currentIndex = 0; input.forceActiveFocus() }
        }
    }
}
