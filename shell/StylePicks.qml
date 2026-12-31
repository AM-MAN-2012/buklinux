// 설정 → 화면: 제어센터 아이콘, 터미널 아이콘·글꼴
import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: picks
    spacing: 10
    component Tiles: Row {
        id: tiles
        property var options: []
        property string value: ""
        property string prefix: ""
        signal chosen(string value)
        spacing: 8
        Repeater {
            model: tiles.options
            Rectangle {
                required property var modelData
                width: 72; height: 62; radius: 10; color: Theme.raised
                border.width: tiles.value === modelData[0] ? 3 : 0; border.color: Theme.accent
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 28; height: 28; sourceSize: Qt.size(56, 56)
                    source: parent.modelData[0] === "system" ? Quickshell.iconPath("foot", "utilities-terminal") : "icons/" + tiles.prefix + parent.modelData[0] + (tiles.prefix === "term-" ? ".png" : ".svg")
                }
                Label { anchors.horizontalCenter: parent.horizontalCenter; y: 40; text: parent.modelData[1]; font.pixelSize: 11 }
                MouseArea { anchors.fill: parent; onClicked: tiles.chosen(parent.modelData[0]) }
            }
        }
    }
    // 글꼴·크기는 새로 여는 터미널부터 적용
    function font(name, size) {
        Theme.set("termFont", name); Theme.set("termSize", size)
        Quickshell.execDetached(["buk-term", name, String(size)])
    }

    Label { text: "제어센터 아이콘"; font.weight: Font.Bold }
    Row {
        spacing: 8
        Tiles {
            prefix: "control-"
            options: [["star", "별"], ["flower", "꽃"], ["grid", "네모"], ["classic", "토글"]]
            value: Theme.controlIcon
            onChosen: v => Theme.set("controlIcon", v)
        }
        Rectangle {
            width: 72; height: 62; radius: 10; color: Theme.raised
            border.width: Theme.controlIcon === "stella" ? 3 : 0; border.color: Theme.accent
            Image {
                anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 28; height: 28
                sourceSize: Qt.size(56, 56); fillMode: Image.PreserveAspectFit; source: Theme.stellLogoUrl
            }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: 8; height: 28; visible: !Theme.stellLogo; text: "+"; font.pixelSize: 22 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; y: 40; text: "커스텀 로고"; font.pixelSize: 11 }
            MouseArea { anchors.fill: parent; onClicked: Theme.stellLogo ? Theme.set("controlIcon", "stella") : pickLogo.running = true }
        }
        PillButton { anchors.verticalCenter: parent.verticalCenter; visible: Theme.stellLogo !== ""; text: "로고 바꾸기…"; onClicked: pickLogo.running = true }
    }
    Process {
        id: pickLogo
        command: ["sh", "-c", "exec zenity --file-selection --title='커스텀 로고 그림 선택' --filename=\"$HOME/\" --file-filter='그림 | *.svg *.png *.webp *.jpg *.jpeg *.SVG *.PNG'"]
        stdout: StdioCollector {
            onStreamFinished: { const path = text.replace(/\n$/, ""); if (path) { Theme.set("stellLogo", path); Theme.set("controlIcon", "stella") } }
        }
    }
    Label { text: "터미널 아이콘"; font.weight: Font.Bold }
    Tiles {
        prefix: "term-"
        options: [["buk", "부키"], ["system", "기본"]]
        value: Theme.termIcon
        onChosen: v => Theme.set("termIcon", v)
    }
    Label { text: "터미널 글꼴"; font.weight: Font.Bold }
    Column {
        width: parent.width; spacing: 10; z: 2
        Choice {
            z: 3
            label: "글꼴"
            options: [["", "기본"], ["JetBrains Mono", "JetBrains Mono"], ["Fira Code", "Fira Code"], ["Cascadia Code", "Cascadia Code"], ["Hack", "Hack"]]
            value: Theme.termFont
            onChosen: v => picks.font(v, Theme.termSize)
        }
        Choice {
            label: "글자 크기"
            options: [["9", "9"], ["10", "10"], ["11", "11"], ["12", "12"], ["14", "14"], ["16", "16"]]
            value: String(Theme.termSize)
            onChosen: v => picks.font(Theme.termFont, Number(v))
        }
    }
    Rectangle {
        width: parent.width; height: 58; radius: 8; color: "#17122a"
        Text {
            x: 12; anchors.verticalCenter: parent.verticalCenter; color: "#eee8ff"
            font.family: Theme.termFont || "monospace"; font.pixelSize: Math.round(Theme.termSize * 4 / 3)
            text: "$ sudo pacman -Syu  0O 1lI {}\n부키 터미널 미리보기"
        }
    }
    Label { text: "글꼴은 터미널을 새로 열면 적용돼요."; color: Theme.textDim; font.pixelSize: 11 }
}
