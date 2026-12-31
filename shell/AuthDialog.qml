// 관리자 암호창 (polkit 인증 에이전트를 셸이 직접 맡음)
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit

Scope {
    id: auth

    PolkitAgent { id: agent }

    PanelWindow {
        id: window
        readonly property var flow: agent.flow
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        visible: agent.isActive
        color: "#88000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "buk-auth"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: { input.text = ""; if (visible) input.forceActiveFocus() }

        function submit() {
            if (!flow || !flow.isResponseRequired) return
            flow.submit(input.text)
            input.text = ""
        }
        function cancel() {
            input.text = ""
            if (flow) flow.cancelAuthenticationRequest()
        }

        MouseArea { anchors.fill: parent }   // 뒤의 창이 눌리지 않게
        Rectangle {
            anchors.centerIn: parent
            width: 400; height: body.height + 40; radius: 16
            color: Theme.background; border.color: Theme.line
            Column {
                id: body
                x: 20; y: 20; width: parent.width - 40
                spacing: 10
                Label { text: "관리자 암호가 필요해요"; font.pixelSize: 17; font.weight: Font.Bold }
                Label { width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim; text: window.flow ? window.flow.message : "" }
                Label {
                    color: Theme.textDim
                    text: window.flow && window.flow.selectedIdentity ? "계정: " + window.flow.selectedIdentity.string : ""
                }
                Rectangle {
                    width: parent.width; height: 36; radius: 8; color: Theme.raised; border.color: input.activeFocus ? Theme.accent : Theme.line
                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.text; focus: true
                        font { family: Theme.font; pixelSize: 14 }
                        echoMode: window.flow && window.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        onAccepted: window.submit()
                        Keys.onEscapePressed: window.cancel()
                    }
                }
                Label {
                    width: parent.width; wrapMode: Text.Wrap; visible: text !== ""; color: "#ff7a85"
                    text: !window.flow ? "" : window.flow.failed ? "암호가 맞지 않아요. 여러 번 틀리면 10분 동안 잠겨요."
                        : window.flow.supplementaryIsError ? window.flow.supplementaryMessage : ""
                }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    PillButton { text: "취소"; onClicked: window.cancel() }
                    PillButton { text: "확인"; primary: true; onClicked: window.submit() }
                }
            }
        }
    }
}
