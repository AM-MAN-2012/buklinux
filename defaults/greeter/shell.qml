// 부키 로그인 화면 (greetd). greeter 계정으로 cage 안에서 실행됨
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

ShellRoot {
    FloatingWindow {
        id: win
        visible: true
        color: "#2b2350"
        property var users: []
        property int at: 0
        property string message: ""
        property bool busy: false
        readonly property string user: users.length ? users[at] : ""
        // 로그인 창을 띄울 모니터. 화면은 끄지 않고 위치만 맞춤
        readonly property var main: Quickshell.screens.find(s => s.name.startsWith(Quickshell.env("BUK_MAIN") || "DP-")) || null

        function login() {
            if (busy || !user || password.text === "") return
            busy = true; message = ""
            Greetd.createSession(user)
        }
        Connections {
            target: Greetd
            function onAuthMessage(message, error, responseRequired, echoResponse) {
                if (responseRequired) Greetd.respond(password.text)
                else { win.message = message; Greetd.respond("") }
            }
            function onAuthFailure(message) { win.busy = false; win.message = "암호가 맞지 않아요."; password.text = ""; password.forceActiveFocus() }
            function onReadyToLaunch() { Greetd.launch(["buk-session"], ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland"]) }
            function onError(error) { win.busy = false; win.message = "로그인하지 못했어요: " + error }
        }
        Process {
            running: true
            command: ["sh", "-c", "getent passwd | awk -F: '$3>=1000 && $3<60000 && $7 !~ /(nologin|false)$/ {print $1}'"]
            stdout: StdioCollector { onStreamFinished: win.users = text.split("\n").filter(u => u !== "") }
        }
        SystemClock { id: clock; precision: SystemClock.Minutes }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#2b2350" }
                GradientStop { position: 1; color: "#b79af0" }
            }
        }
        Item {
            x: win.main ? win.main.x : 0
            y: win.main ? win.main.y : 0
            width: win.main ? win.main.width : parent.width
            height: win.main ? win.main.height : parent.height

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.max(16, parent.height * 0.08)
                spacing: 4
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: clock.date.toLocaleString(Qt.locale("ko_KR"), "M월 d일 dddd"); color: "#ddd2ff"; font.pixelSize: 18 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "HH:mm"); color: "white"; font.pixelSize: 72; font.weight: Font.Bold }
            }
            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 60
                spacing: 14
                Image { anchors.horizontalCenter: parent.horizontalCenter; source: "file:///usr/share/buklinux/shell/icons/emblem.png"; width: 140; height: 100; fillMode: Image.PreserveAspectFit; mipmap: true }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: win.users.length > 1 ? "‹  " + win.user + "  ›" : win.user
                    color: "white"; font.pixelSize: 18; font.weight: Font.Bold
                    MouseArea { anchors.fill: parent; onClicked: { if (!win.busy && win.users.length) { win.at = (win.at + 1) % win.users.length; password.text = "" } } }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 280; height: 40; radius: 20; color: "#40ffffff"; border.color: "#80ffffff"
                    TextInput {
                        id: password
                        anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password; color: "white"; clip: true; focus: true
                        font.pixelSize: 16
                        readOnly: win.busy
                        onAccepted: win.login()
                        Component.onCompleted: forceActiveFocus()
                        Text { anchors.fill: parent; verticalAlignment: Text.AlignVCenter; visible: password.text === ""; text: "암호를 입력하고 Enter"; color: "#ccffffff"; font.pixelSize: 14 }
                    }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.busy ? "로그인 중…" : win.message; color: "white"; font.pixelSize: 13 }
            }
            Row {
                anchors { right: parent.right; bottom: parent.bottom; margins: 20 }
                spacing: 10
                Repeater {
                    model: [["다시 시작", "reboot"], ["종료", "poweroff"]]
                    Rectangle {
                        required property var modelData
                        width: 90; height: 32; radius: 16; color: "#40ffffff"
                        Text { anchors.centerIn: parent; text: parent.modelData[0]; color: "white" }
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["systemctl", parent.modelData[1]]) }
                    }
                }
            }
        }
    }
}
