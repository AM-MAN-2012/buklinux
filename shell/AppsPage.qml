import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: page
    spacing: 10
    property bool active: false
    property var startup: []
    property var defaults: ({})
    property bool adding: false
    property int tab: 0
    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var kinds: [["web", "웹 브라우저", "x-scheme-handler/https"], ["dir", "파일 관리자", "inode/directory"],
        ["image", "사진", "image/png"], ["video", "동영상", "video/mp4"], ["text", "텍스트", "text/plain"]]
    onActiveChanged: if (active) { adding = false; read.running = true }

    function write(list) {
        startup = list
        Quickshell.execDetached(["bash", "-c", 'mkdir -p "$1" && printf "%s\\n" "${@:2}" > "$1/autostart"', "bash", Options.dir].concat(list))
    }
    function name(id) { const a = apps.find(a => a.id === id); return a ? a.name : id }
    property var mimes: ({})

    Process {
        id: read
        command: ["bash", "-c", 'cat "$1/autostart" 2>/dev/null; echo ---; for m in x-scheme-handler/https inode/directory image/png video/mp4 text/plain; do echo "$m=$(xdg-mime query default $m)"; done; echo ---; for f in /usr/share/applications/*.desktop "$HOME"/.local/share/applications/*.desktop; do [ -f "$f" ] && echo "$(basename "$f" .desktop)=$(sed -n "s/^MimeType=//p" "$f" | head -n1)"; done', "bash", Options.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                const [a, b, c] = text.split("---\n")
                page.startup = a.split("\n").filter(l => l)
                const d = {}, m = {}
                for (const line of b.split("\n")) { const i = line.indexOf("="); if (i > 0) d[line.slice(0, i)] = line.slice(i + 1).replace(/\.desktop$/, "") }
                for (const line of (c || "").split("\n")) { const i = line.indexOf("="); if (i > 0) m[line.slice(0, i)] = line.slice(i + 1).split(";") }
                page.defaults = d; page.mimes = m
            }
        }
    }

    Row {
        spacing: 6
        PillButton { text: "기본 앱·자동 실행"; primary: page.tab === 0; onClicked: { page.tab = 0; read.running = true } }
        PillButton { text: "설치·제거"; primary: page.tab === 1; onClicked: page.tab = 1 }
    }
    Packages { visible: page.tab === 1; width: page.width; active: page.active && page.tab === 1 }
    Column {
        visible: page.tab === 0
        width: page.width; spacing: 10
        Heading { text: "기본 앱" }
        Repeater {
            model: page.kinds
            Choice {
                required property var modelData
                label: modelData[1]
                options: page.apps.filter(a => (page.mimes[a.id] || []).includes(modelData[2])).map(a => [a.id, a.name])
                value: page.defaults[modelData[2]] || ""
                onChosen: v => {
                    const types = modelData[0] === "web" ? ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"]
                        : modelData[0] === "image" ? ["image/png", "image/jpeg", "image/gif", "image/webp"]
                        : modelData[0] === "video" ? ["video/mp4", "video/x-matroska", "video/webm"] : [modelData[2]]
                    Quickshell.execDetached(["xdg-mime", "default", v + ".desktop"].concat(types))
                    page.defaults = Object.assign({}, page.defaults, { [modelData[2]]: v })
                }
            }
        }
        Heading { text: "로그인할 때 자동으로 실행" }
        Label { visible: page.startup.length === 0; text: "등록된 앱이 없어요."; color: Theme.textDim }
        Repeater {
            model: page.startup
            Item {
                required property string modelData
                width: page.width; height: 30
                Label { height: 30; width: parent.width - 70; text: page.name(parent.modelData) }
                PillButton { anchors.right: parent.right; text: "제거"; onClicked: page.write(page.startup.filter(i => i !== parent.modelData)) }
            }
        }
        PillButton { text: page.adding ? "닫기" : "앱 추가"; primary: !page.adding; onClicked: page.adding = !page.adding }
        Repeater {
            model: page.adding ? page.apps.filter(a => !page.startup.includes(a.id)) : []
            Rectangle {
                required property var modelData
                width: page.width; height: 30; radius: 6
                color: area.containsMouse ? Theme.raised : "transparent"
                Image { x: 6; y: 4; width: 22; height: 22; sourceSize: Qt.size(44, 44); source: Apps.icon(parent.modelData) }
                Label { x: 36; height: 30; text: parent.modelData.name }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { page.write(page.startup.concat(parent.modelData.id)); page.adding = false } }
            }
        }
    }
}
