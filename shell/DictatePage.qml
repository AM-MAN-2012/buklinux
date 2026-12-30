// 설정 > 받아쓰기
import QtQuick
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property var have: []
    property string getting: ""
    property string progress: ""
    property string message: ""
    onActiveChanged: if (active) { message = ""; look.running = true }

    Process {
        id: look
        command: ["sh", "-c", "ls ~/.local/share/torii-shell/models/ 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: page.have = text.split("\n").map(f => f.replace(/^ggml-(.*)\.bin$/, "$1")) }
    }
    Process {
        id: get
        stdout: SplitParser { onRead: line => page.progress = line }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            page.message = code === 0 ? "받았어요." : errors.text.trim().split("\n").pop()
            if (code === 0) Theme.set("dictateModel", page.getting)
            page.getting = ""; look.running = true
        }
    }
    function download(name) { if (get.running) return; getting = name; progress = "0"; message = ""; get.command = ["torii-dictate", "download", name]; get.running = true }

    Heading { text: "받아쓰기" }
    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 11; text: "글을 쓸 곳을 누르고 Super+H, 말한 뒤 다시 Super+H. 소리는 이 컴퓨터 안에서만 처리하고 지워요." }
    Repeater {
        model: [["base", "빠름 (약 150MB)"], ["small", "더 정확함 (약 490MB, 느림)"]]
        Item {
            id: row
            required property var modelData
            readonly property bool ready: page.have.includes(modelData[0])
            width: page.width; height: 34
            Label { height: 34; text: row.modelData[1] + (row.ready && Theme.dictateModel === row.modelData[0] ? "  ✓ 사용 중" : "") }
            PillButton {
                anchors.right: parent.right; y: 3
                text: page.getting === row.modelData[0] ? page.progress + "%" : !row.ready ? "받기" : "사용"
                visible: !row.ready || Theme.dictateModel !== row.modelData[0]
                onClicked: row.ready ? Theme.set("dictateModel", row.modelData[0]) : page.download(row.modelData[0])
            }
        }
    }
    Choice {
        label: "말하는 언어"
        options: [["ko", "한국어"], ["en", "영어"], ["ja", "일본어"], ["auto", "자동"]]
        value: Theme.dictateLang
        onChosen: v => Theme.set("dictateLang", v)
    }
    Label { visible: page.message !== ""; width: parent.width; wrapMode: Text.WordWrap; text: page.message; font.pixelSize: 11 }
}
