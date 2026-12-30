import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Column {
    id: page
    property bool active: false
    property var target: null   // 비밀번호를 입력 중인 네트워크
    property string message: ""
    spacing: 10

    readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: !device ? [] : Array.from(device.networks.values)
        .filter(n => n.name)
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || a.name.localeCompare(b.name))

    // 이 화면이 열려 있을 때만 주변 네트워크를 검색
    Binding { target: page.device; property: "scannerEnabled"; value: page.active; when: page.device !== null }
    onActiveChanged: if (!active) { target = null; message = ""; hiddenOpen = false; secret.text = "" }

    property bool hiddenOpen: false
    property string hiddenNote: ""
    function joinHidden() {
        if (join.running) return
        if (!ssid.text) { hiddenNote = "네트워크 이름을 입력해 주세요."; return }
        if (secret.text && secret.text.length < 8) { hiddenNote = "비밀번호는 8자 이상이어야 해요."; return }
        hiddenNote = "연결 중…"
        join.command = ["buk-system", "wifi-hidden", ssid.text]
        join.stdinEnabled = true
        join.running = true
    }
    Process {
        id: join
        onStarted: { write(secret.text + "\n"); stdinEnabled = false }
        stderr: StdioCollector { id: joinError }
        onExited: code => {
            page.hiddenNote = code === 0 ? "연결했어요." : joinError.text.trim().split("\n").pop()
            if (code === 0) secret.text = ""
        }
    }

    function isOpen(n) { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe }
    function choose(n) {
        message = ""
        if (n.connected) return
        if (n.known || isOpen(n)) { target = null; attempt.net = n; n.connect() }
        else { target = n; password.text = ""; password.forceActiveFocus() }
    }
    function submit() {
        if (!target || password.text.length < 8) { message = "비밀번호는 8자 이상이어야 해요."; return }
        attempt.net = target
        target.connectWithPsk(password.text)
        target = null; password.text = ""
    }

    Connections {
        id: attempt
        property var net: null
        target: net
        function onConnectionFailed(reason) {
            if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout) {
                page.target = net; password.forceActiveFocus()
                page.message = "비밀번호를 확인해 주세요."
            } else page.message = "연결하지 못했어요."
        }
    }

    Item {
        width: parent.width; height: 28
        Label { height: 28; text: "Wi-Fi"; font.weight: Font.Bold; font.pixelSize: 16 }
        PillButton {
            anchors.right: parent.right
            text: Networking.wifiEnabled ? "끄기" : "켜기"
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
        }
    }
    Label { visible: !page.device; text: "와이파이 장치를 찾지 못했어요."; color: Theme.textDim }
    Label { visible: page.message !== ""; text: page.message; color: "#ff7a85" }

    Column {
        visible: page.target !== null
        width: parent.width; spacing: 8
        Label { text: page.target ? "“" + page.target.name + "” 비밀번호" : "" }
        Row {
            spacing: 8
            Rectangle {
                width: 260; height: 28; radius: 8; color: Theme.raised; border.color: Theme.accent
                TextInput {
                    id: password
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    color: Theme.text; clip: true
                    onAccepted: page.submit()
                }
            }
            PillButton { text: "연결"; primary: true; onClicked: page.submit() }
            PillButton { text: "취소"; onClicked: { page.target = null; password.text = ""; page.message = "" } }
        }
    }

    Repeater {
        model: page.active && Networking.wifiEnabled ? page.networks : []
        Rectangle {
            id: row
            required property var modelData
            width: page.width; height: 38; radius: 8
            color: rowArea.containsMouse ? Theme.raised : "transparent"
            MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; onClicked: page.choose(row.modelData) }
            Label { x: 10; height: 38; width: parent.width - 240; text: row.modelData.name; font.weight: row.modelData.connected ? Font.Bold : Font.Normal }
            Row {
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 8
                Label {
                    height: 28; color: row.modelData.connected ? Theme.accent : Theme.textDim
                    text: row.modelData.connected ? "✓ 연결됨" : row.modelData.stateChanging ? "연결 중…"
                        : (page.isOpen(row.modelData) ? "" : "잠김 · ") + Math.round(row.modelData.signalStrength * 100) + "%"
                }
                PillButton { visible: row.modelData.connected; text: "연결 끊기"; onClicked: row.modelData.disconnect() }
                PillButton { visible: row.modelData.known; text: "잊기"; onClicked: row.modelData.forget() }
            }
        }
    }

    PillButton {
        visible: !!page.device && Networking.wifiEnabled
        text: page.hiddenOpen ? "닫기" : "숨겨진 네트워크 연결"
        onClicked: { page.hiddenOpen = !page.hiddenOpen; page.hiddenNote = ""; secret.text = ""; if (page.hiddenOpen) ssid.forceActiveFocus() }
    }
    Column {
        visible: page.hiddenOpen
        spacing: 8
        Rectangle {
            width: 260; height: 28; radius: 8; color: Theme.raised
            TextInput {
                id: ssid
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter; color: Theme.text; clip: true
                KeyNavigation.tab: secret
                Label { visible: !parent.text; height: parent.height; text: "네트워크 이름 (대소문자 구분)"; color: Theme.textDim }
            }
        }
        Rectangle {
            width: 260; height: 28; radius: 8; color: Theme.raised
            TextInput {
                id: secret
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter; color: Theme.text; clip: true
                echoMode: TextInput.Password
                onAccepted: page.joinHidden()
                Label { visible: !parent.text; height: parent.height; text: "비밀번호 (없으면 비워 두기)"; color: Theme.textDim }
            }
        }
        PillButton { text: "연결"; primary: true; onClicked: page.joinHidden() }
        Label { text: page.hiddenNote; color: Theme.textDim }
    }

    VpnSection { width: parent.width; active: page.active }
}
