// 계산기
import QtQuick
import Quickshell
import "calc.js" as Calc

FloatingWindow {
    id: win
    visible: false
    title: "계산기"
    implicitWidth: 300; implicitHeight: 440
    minimumSize: Qt.size(260, 380)
    color: Theme.background

    property string expr: ""
    property string past: ""
    property bool done: false
    readonly property var preview: Calc.evaluate(expr)

    function open() {
        visible = false
        Qt.callLater(() => { visible = true; keys.forceActiveFocus() })
    }
    function press(k) {
        if (k === "C") { expr = ""; past = "" }
        else if (k === "±") expr = preview === null ? expr : Calc.show(-preview)
        else if (k === "⌫") expr = done ? "" : expr.slice(0, -1)
        else if (k === "=") {
            if (expr === "") return
            if (preview === null) { past = "식이 올바르지 않아요"; return }
            past = expr + " ="; expr = Calc.show(preview); done = true
            return
        } else if (expr.length < 100) {
            // 답이 나온 뒤 숫자를 누르면 새 식, 연산자를 누르면 이어서 계산
            expr = (done && /[0-9.(]/.test(k) ? "" : expr) + k
        }
        done = false
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            const map = { "*": "×", "/": "÷", "-": "−" }
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.text === "=") win.press("=")
            else if (e.key === Qt.Key_Backspace) win.press("⌫")
            else if (e.key === Qt.Key_Escape) win.press("C")
            else if (/^[0-9.+*\/%()-]$/.test(e.text)) win.press(map[e.text] || e.text)
            else return
            e.accepted = true
        }
        Column {
            id: screen
            x: 14; y: 12; width: parent.width - 28; height: 92
            Label { width: parent.width; height: 20; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: win.past; color: Theme.textDim }
            Text {
                width: parent.width; height: 48
                horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                fontSizeMode: Text.Fit; minimumPixelSize: 14; font.pixelSize: 36; font.family: Theme.font
                color: Theme.text; text: win.expr || "0"; textFormat: Text.PlainText
            }
            Label { width: parent.width; height: 20; horizontalAlignment: Text.AlignRight; color: Theme.textDim; text: !win.done && win.preview !== null && /[-+×÷%−]/.test(win.expr) ? Calc.show(win.preview) : "" }
        }
        Grid {
            id: pad
            anchors { left: parent.left; right: parent.right; top: screen.bottom; bottom: parent.bottom; margins: 10 }
            columns: 4; spacing: 6
            Repeater {
                model: ["C", "(", ")", "⌫", "7", "8", "9", "÷", "4", "5", "6", "×", "1", "2", "3", "−", "%", "0", ".", "+", "00", "000", "±", "="]
                Rectangle {
                    required property string modelData
                    width: (pad.width - 18) / 4; height: (pad.height - 30) / 6; radius: 10
                    color: modelData === "=" ? Theme.accent : area.pressed ? Theme.line : area.containsMouse ? Theme.line : Theme.raised
                    opacity: area.pressed ? 0.7 : 1
                    Label { anchors.centerIn: parent; text: parent.modelData; font.pixelSize: 18; color: parent.modelData === "=" ? "#17122a" : Theme.text }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { win.press(parent.modelData); keys.forceActiveFocus() } }
                }
            }
        }
    }
}
