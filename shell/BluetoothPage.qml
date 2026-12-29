import QtQuick
import Quickshell
import Quickshell.Bluetooth

Column {
    id: page
    property bool active: false
    spacing: 10

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: !adapter ? [] : Array.from(adapter.devices.values)
        .filter(d => d.paired || d.deviceName)
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))

    // 이 화면이 열려 있을 때만 새 장치 검색
    readonly property bool scan: active && adapter !== null && adapter.enabled
    onScanChanged: if (adapter && adapter.enabled) adapter.discovering = scan

    function toggle() {
        if (adapter.enabled) { adapter.enabled = false; return }
        Quickshell.execDetached(["rfkill", "unblock", "bluetooth"])
        power.restart()
    }
    function choose(d) {
        if (d.connected) d.disconnect()
        else connector.start(d.address, d.name, d.paired)
    }
    Timer { id: power; interval: 500; onTriggered: page.adapter.enabled = true }
    BtConnector { id: connector; width: 0; height: 0 }

    Item {
        width: parent.width; height: 28
        Label { height: 28; text: "블루투스"; font.weight: Font.Bold; font.pixelSize: 16 }
        PillButton {
            anchors.right: parent.right
            visible: page.adapter !== null
            text: page.adapter && page.adapter.enabled ? "끄기" : "켜기"
            onClicked: page.toggle()
        }
    }
    Label {
        visible: !page.adapter
        width: parent.width; wrapMode: Text.Wrap
        text: "블루투스를 찾지 못했어요. 터미널에서 sudo systemctl enable --now bluetooth 를 실행해 주세요."
        color: Theme.textDim
    }
    Label { visible: page.scan; text: "장치를 페어링 모드로 두면 아래에 나타나요."; color: Theme.textDim }

    Label {
        visible: connector.status !== ""
        width: parent.width; wrapMode: Text.Wrap
        text: connector.status; color: Theme.accent
    }
    Row {
        visible: connector.question !== ""
        spacing: 8
        Rectangle {
            visible: connector.question === "input"
            width: 160; height: 28; radius: 8; color: Theme.raised
            TextInput {
                id: pin
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter; color: Theme.text; clip: true
                onAccepted: { connector.answer(text); text = "" }
            }
        }
        PillButton {
            primary: true
            text: connector.question === "input" ? "확인" : "맞아요"
            onClicked: { connector.answer(connector.question === "input" ? pin.text : "yes"); pin.text = "" }
        }
        PillButton {
            visible: connector.question === "confirm"
            text: "아니에요"; onClicked: { connector.answer("no") }
        }
    }

    Repeater {
        model: page.active && page.adapter && page.adapter.enabled ? page.devices : []
        Rectangle {
            id: row
            required property var modelData
            width: page.width; height: 38; radius: 8
            color: rowArea.containsMouse ? Theme.raised : "transparent"
            MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; onClicked: page.choose(row.modelData) }
            Label { x: 10; height: 38; width: parent.width - 220; text: row.modelData.name; font.weight: row.modelData.connected ? Font.Bold : Font.Normal }
            Row {
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 8
                Label {
                    height: 28; color: row.modelData.connected ? Theme.accent : Theme.textDim
                    text: row.modelData.connected ? "✓ 연결됨" + (row.modelData.batteryAvailable ? " · " + Math.round(row.modelData.battery * 100) + "%" : "")
                        : row.modelData.paired ? "눌러서 연결" : "눌러서 페어링"
                }
                PillButton { visible: row.modelData.paired; text: "잊기"; onClicked: row.modelData.forget() }
            }
        }
    }
}
