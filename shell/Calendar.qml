// 캘린더: 월 보기와 일정
import QtQuick
import Quickshell

FloatingWindow {
    id: win
    visible: false
    title: "캘린더"
    implicitWidth: 820; implicitHeight: 560
    minimumSize: Qt.size(620, 440)
    color: Theme.background

    property int year: 2026
    property int month: 0          // 0 = 1월
    property string picked: ""
    property string today: ""
    property string message: ""
    readonly property var days: {
        const first = new Date(year, month, 1)
        return Array.from({ length: 42 }, (_, i) => new Date(year, month, 1 - first.getDay() + i))
    }

    function open() {
        visible = false
        Qt.callLater(() => { visible = true; goToday() })
    }
    function goToday() { const d = new Date(); year = d.getFullYear(); month = d.getMonth(); today = Events.key(d); picked = today; message = "" }
    function step(n) { const d = new Date(year, month + n, 1); year = d.getFullYear(); month = d.getMonth() }
    function add() {
        const title = what.text.trim()
        let time = when.text.trim()
        if (!title) return
        if (time) {
            const m = time.match(/^(\d{1,2})(?::|시\s*)?(\d{2})?$/)
            if (!m || Number(m[1]) > 23 || Number(m[2] || 0) > 59) { message = "시간은 14:30 처럼 적어 주세요."; return }
            time = Events.pad(Number(m[1])) + ":" + Events.pad(Number(m[2] || 0))
        }
        message = ""
        Events.add(picked, time, title)
        what.text = ""; when.text = ""
    }

    Item {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: side.left; margins: 14 }
        Row {
            id: head
            spacing: 6
            PillButton { text: "‹"; onClicked: win.step(-1) }
            Label { width: 130; height: 28; horizontalAlignment: Text.AlignHCenter; text: win.year + "년 " + (win.month + 1) + "월"; font.pixelSize: 16; font.weight: Font.Bold }
            PillButton { text: "›"; onClicked: win.step(1) }
            PillButton { text: "오늘"; onClicked: win.goToday() }
        }
        Row {
            id: week
            anchors { top: head.bottom; topMargin: 10 }
            Repeater {
                model: ["일", "월", "화", "수", "목", "금", "토"]
                Label { required property string modelData; required property int index; width: grid.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData; color: index === 0 ? "#fb7185" : index === 6 ? "#60a5fa" : Theme.textDim }
            }
        }
        Grid {
            id: grid
            anchors { left: parent.left; right: parent.right; top: week.bottom; topMargin: 4; bottom: parent.bottom }
            columns: 7
            Repeater {
                model: win.days
                Rectangle {
                    required property var modelData
                    readonly property string day: Events.key(modelData)
                    readonly property var items: Events.on(day)
                    width: grid.width / 7; height: grid.height / 6; radius: 8
                    color: win.picked === day ? Theme.raised : "transparent"
                    border.width: win.today === day ? 2 : 0; border.color: Theme.accent
                    opacity: modelData.getMonth() === win.month ? 1 : 0.35
                    clip: true
                    Column {
                        x: 5; y: 3; width: parent.width - 10; spacing: 1
                        Label { text: modelData.getDate(); color: modelData.getDay() === 0 ? "#fb7185" : modelData.getDay() === 6 ? "#60a5fa" : Theme.text }
                        Repeater {
                            model: items.slice(0, 2)
                            Label { required property var modelData; width: parent.width; font.pixelSize: 10; color: Theme.accent; text: modelData.title; textFormat: Text.PlainText }
                        }
                        Label { visible: items.length > 2; font.pixelSize: 10; color: Theme.textDim; text: "+" + (items.length - 2) }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { win.picked = parent.day; win.message = "" } }
                }
            }
        }
    }

    Rectangle {
        id: side
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 240; color: Theme.raised
        Column {
            x: 12; y: 14; width: parent.width - 24; spacing: 8
            Label { text: win.picked ? Number(win.picked.slice(5, 7)) + "월 " + Number(win.picked.slice(8)) + "일" : ""; font.pixelSize: 16; font.weight: Font.Bold }
            Rectangle {
                width: parent.width; height: 30; radius: 6; color: Theme.background
                TextInput { id: what; anchors { fill: parent; leftMargin: 8; rightMargin: 8 } verticalAlignment: TextInput.AlignVCenter; color: Theme.text; clip: true; onAccepted: win.add() }
                Label { x: 8; height: 30; visible: !what.text && !what.preeditText; text: "새 일정"; color: Theme.textDim }
            }
            Row {
                spacing: 6
                Rectangle {
                    width: side.width - 24 - 66; height: 30; radius: 6; color: Theme.background
                    TextInput { id: when; anchors { fill: parent; leftMargin: 8; rightMargin: 8 } verticalAlignment: TextInput.AlignVCenter; color: Theme.text; clip: true; onAccepted: win.add() }
                    Label { x: 8; height: 30; visible: !when.text; text: "시간 (선택)"; color: Theme.textDim }
                }
                PillButton { width: 60; height: 30; text: "추가"; primary: true; onClicked: win.add() }
            }
            Label { visible: win.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: win.message; font.pixelSize: 11 }
        }
        Toggle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
            width: undefined
            label: "스텔라이브 기념일"; checked: Theme.stelDays; onChanged: v => Theme.set("stelDays", v)
        }
        ListView {
            anchors { fill: parent; margins: 12; topMargin: 130; bottomMargin: 56 }
            clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
            model: Events.on(win.picked)
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width; height: 44; radius: 8; color: Theme.background
                Label { x: 8; y: 3; width: parent.width - 34; height: 20; text: parent.modelData.title; textFormat: Text.PlainText }
                Label { x: 8; y: 22; height: 18; text: parent.modelData.id === 0 ? "매년" : parent.modelData.time || "하루 종일"; font.pixelSize: 11; color: Theme.textDim }
                Label {
                    anchors { right: parent.right; rightMargin: 10 }
                    height: 44; text: "✕"; color: Theme.textDim; visible: modelData.id !== 0
                    MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Events.remove(modelData.id) }
                }
            }
        }
    }
}
