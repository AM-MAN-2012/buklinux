// 키보드 레이아웃 여러 개 추가·삭제·순서 (우분투의 "입력 소스"처럼)
import QtQuick
import Quickshell.Io

Column {
    id: page
    spacing: 8
    property bool active: false
    property var all: []          // [[값, 영어 이름], ...]
    readonly property var korean: ({
        us: "영어 (미국)", gb: "영어 (영국)", kr: "한국어", jp: "일본어", cn: "중국어", tw: "대만", de: "독일어", fr: "프랑스어",
        es: "스페인어", latam: "스페인어 (중남미)", it: "이탈리아어", pt: "포르투갈어", br: "포르투갈어 (브라질)", ru: "러시아어",
        ua: "우크라이나어", vn: "베트남어", th: "태국어", tr: "터키어", pl: "폴란드어", nl: "네덜란드어", se: "스웨덴어",
        no: "노르웨이어", fi: "핀란드어", dk: "덴마크어", cz: "체코어", gr: "그리스어", il: "히브리어", ara: "아랍어", in: "인도", id: "인도네시아어"
    })
    readonly property var chosen: Options.get("layouts", "us").split(",").filter(v => v)
    onActiveChanged: if (active) { search.text = ""; if (!all.length) read.running = true }

    function title(value) {
        if (korean[value]) return korean[value] + "  ·  " + value
        const found = all.find(a => a[0] === value)
        return (found ? found[1] : value) + "  ·  " + value
    }
    function save(list) { Options.set("layouts", list.join(",")) }
    function move(i, step) {
        const list = chosen.slice(), j = i + step
        if (j < 0 || j >= list.length) return
        const t = list[i]; list[i] = list[j]; list[j] = t
        save(list)
    }
    function rank(item, q) {
        if (item[0] === q) return 0
        const plain = !item[0].includes(":"), starts = item[1].toLowerCase().startsWith(q)
        return plain ? (starts ? 1 : 2) : (starts ? 3 : 4)
    }
    function matches(query) {
        const q = query.trim().toLowerCase()
        if (!q) return []
        return all.filter(a => !chosen.includes(a[0])
            && (a[0].toLowerCase() === q || a[1].toLowerCase().includes(q) || (korean[a[0]] || "").includes(q)))
            // 기본 레이아웃 먼저, 그다음 변형 (QML 의 sort 는 원래 순서를 지켜 주지 않음)
            .sort((a, b) => rank(a, q) - rank(b, q) || a[1].localeCompare(b[1])).slice(0, 8)
    }

    Process {
        id: read
        command: ["cat", "/usr/share/X11/xkb/rules/base.lst"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = []
                let part = ""
                for (const line of text.split("\n")) {
                    if (line.startsWith("!")) { part = line.slice(1).trim(); continue }
                    let m
                    if (part === "layout" && (m = line.match(/^\s+(\S+)\s+(.+)$/)) && m[1] !== "custom") found.push([m[1], m[2]])
                    if (part === "variant" && (m = line.match(/^\s+(\S+)\s+(\S+):\s+(.+)$/))) found.push([m[2] + ":" + m[1], m[3]])
                }
                page.all = found
            }
        }
    }

    Label { text: "레이아웃 (맨 위가 기본, 최대 4개)"; color: Theme.textDim }
    Repeater {
        model: page.chosen
        Rectangle {
            required property string modelData
            required property int index
            width: page.width; height: 38; radius: 8; color: Theme.raised
            Label { x: 12; height: 38; width: parent.width - 180; text: page.title(parent.modelData) }
            Row {
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                spacing: 6
                PillButton { visible: parent.parent.index > 0; text: "↑"; onClicked: page.move(parent.parent.index, -1) }
                PillButton { visible: parent.parent.index < page.chosen.length - 1; text: "↓"; onClicked: page.move(parent.parent.index, 1) }
                PillButton { visible: page.chosen.length > 1; text: "삭제"; onClicked: page.save(page.chosen.filter(v => v !== parent.parent.modelData)) }
            }
        }
    }
    Field { id: search; visible: page.chosen.length < 4; width: 320; hint: "추가할 언어 검색 (예: 일본어, german)" }
    Repeater {
        model: page.chosen.length < 4 ? page.matches(search.text) : []
        PillButton {
            required property var modelData
            text: "+ " + page.title(modelData[0])
            onClicked: { page.save(page.chosen.concat([modelData[0]])); search.text = "" }
        }
    }
    Choice {
        visible: page.chosen.length > 1
        width: page.width; label: "레이아웃 전환 단축키"
        options: [["grp:alt_shift_toggle", "Alt + Shift"], ["grp:ctrl_shift_toggle", "Ctrl + Shift"], ["grp:shifts_toggle", "Shift 두 개"], ["grp:caps_toggle", "Caps Lock"]]
        value: Options.get("layout_key", "grp:alt_shift_toggle")
        onChosen: v => Options.set("layout_key", v)
    }
}
