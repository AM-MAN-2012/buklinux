import QtQuick
import Quickshell

Overlay {
    id: launcher
    name: "launcher"
    onVisibleChanged: if (visible) { input.text = ""; list.currentIndex = 0; input.forceActiveFocus() }

    readonly property var results: {
        const q = input.text.trim().toLowerCase()
        const found = []
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay) continue
            const name = e.name.toLowerCase()
            const extra = [e.id, e.genericName, e.comment].concat(Array.from(e.keywords || [])).join(" ").toLowerCase()
            const score = !q || name.startsWith(q) ? 0 : name.includes(q) ? 1 : extra.includes(q) ? 2 : -1
            if (score >= 0) found.push({ entry: e, score: score })
        }
        found.sort((a, b) => a.score - b.score || a.entry.name.localeCompare(b.entry.name))
        return found.map(f => f.entry)
    }
    function run(entry) { if (entry) { Ui.close(); Apps.launch(entry) } }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2
        width: 600
        height: 58 + (list.count > 0 ? list.height + 10 : 0)
        radius: Theme.radius + 4
        color: Theme.panel
        border.color: Theme.line
        MouseArea { anchors.fill: parent }

        Image { x: 20; y: 19; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: "icons/search.svg" }
        TextInput {
            id: input
            x: 54; width: parent.width - 74; height: 58
            focus: true
            clip: true
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text
            selectionColor: Theme.accent
            font { family: Theme.font; pixelSize: 21 }
            onTextChanged: list.currentIndex = 0
            onAccepted: launcher.run(launcher.results[list.currentIndex])
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Label { anchors.fill: parent; visible: input.text === "" && input.preeditText === ""; text: "앱 검색"; font.pixelSize: 21; color: Theme.textDim }
        }
        ListView {
            id: list
            x: 10; y: 58
            width: parent.width - 20
            height: Math.min(count, 7) * 48
            clip: true
            model: launcher.results
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: item
                required property var modelData
                required property int index
                width: list.width; height: 48; radius: 10
                color: ListView.isCurrentItem ? Theme.accent : "transparent"
                Image { x: 10; y: 8; width: 32; height: 32; sourceSize: Qt.size(64, 64); source: Apps.icon(item.modelData) }
                Label { x: 54; width: parent.width - 66; height: 48; text: item.modelData.name; font.pixelSize: 15
                        color: item.ListView.isCurrentItem ? "#17122a" : Theme.text }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: list.currentIndex = item.index; onClicked: launcher.run(item.modelData) }
            }
        }
    }
}
