import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property real textScale: 1
    onActiveChanged: if (active) get.running = true
    Process {
        id: get
        command: ["gsettings", "get", "org.gnome.desktop.interface", "text-scaling-factor"]
        stdout: StdioCollector { onStreamFinished: page.textScale = Number(text.trim()) || 1 }
    }

    Heading { text: "보기" }
    Choice {
        label: "커서 크기"
        options: [["24", "보통"], ["32", "크게"], ["48", "더 크게"], ["64", "가장 크게"]]
        value: Options.get("cursor_size", "24")
        onChosen: v => Options.set("cursor_size", v)
    }
    Choice {
        label: "앱 글자 크기"
        options: [["1", "100%"], ["1.15", "115%"], ["1.3", "130%"], ["1.5", "150%"]]
        value: String(page.textScale)
        onChosen: v => { page.textScale = Number(v); Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "text-scaling-factor", v]) }
    }
    Label { width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim; font.pixelSize: 11; text: "글자 크기는 파일 선택 창 같은 GTK 앱과 일부 브라우저에 적용돼요. 화면 전체를 키우려면 디스플레이의 배율을 쓰세요." }
    Heading { text: "돋보기" }
    SliderRow {
        visible: !Quickshell.env("WAYFIRE_SOCKET")
        width: parent.width; label: "확대"
        value: (Options.num("zoom", 1) - 1) / 4; valueText: Options.num("zoom", 1).toFixed(1) + "배"
        onMoved: v => Options.set("zoom", (1 + v * 4).toFixed(2))
    }
    Label { color: Theme.textDim; text: Quickshell.env("WAYFIRE_SOCKET") ? "Super 키를 누른 채 마우스 휠을 굴리면 확대·축소돼요." : "단축키: Super + = 확대, Super + - 축소, Super + 0 원래대로" }
    Heading { text: "움직임" }
    Toggle { label: "움직임 줄이기"; note: "창 애니메이션을 끔"; checked: !Options.on("animations", true); onChanged: v => Options.set("animations", !v) }
}
