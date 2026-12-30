// 디스크 유틸리티: 용량 확인, 마운트, 꺼내기 USB·SD 카드 포맷. 파티션 편집은 GNOME 디스크에 맡김
import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    visible: false
    title: "디스크 유틸리티"
    implicitWidth: 720; implicitHeight: 520
    minimumSize: Qt.size(560, 380)
    color: Theme.background

    property var disks: []
    property string message: ""
    property string formatting: ""      // 포맷 화면을 연 장치 (열려 있는 동안은 목록을 새로 안 읽음)
    property string kind: "exfat"
    readonly property var kinds: [["exfat", "exFAT", "윈도우·맥·리눅스 모두"], ["vfat", "FAT32", "옛 기기용, 파일당 4GB까지"], ["ext4", "ext4", "리눅스 전용"], ["ntfs", "NTFS", "윈도우용"]]

    function open() { visible = false; message = ""; formatting = ""; Qt.callLater(() => { visible = true; refresh() }) }
    function refresh() { if (!list.running) list.running = true }
    function size(b) {
        if (!(b > 0)) return "0 B"
        const units = ["B", "KB", "MB", "GB", "TB"]
        const i = Math.min(4, Math.floor(Math.log(b) / Math.log(1000)))
        return Number((b / Math.pow(1000, i)).toFixed(i > 2 ? 1 : 0)) + " " + units[i]
    }
    function mounts(p) { return (p.mountpoints || []).filter(m => m) }
    // 시스템이 쓰는 곳은 해제할 수 없음
    function system(p) { return mounts(p).some(m => m === "/" || m === "[SWAP]" || /^\/(boot|efi|home|var|usr)(\/|$)/.test(m)) }
    function mountable(p) { return p.fstype && !["swap", "crypto_LUKS", "LVM2_member", "linux_raid_member"].includes(p.fstype) }
    function external(d) {
        return (d.tran === "usb" || d.rm || (d.tran === "mmc" && d.hotplug))
            && !volumes(d).some(p => system(p) || (p.children || []).some(c => system(c)))
    }
    // 비어 있는 USB 도 포맷할 수 있게 디스크 자체를 보여줌
    function volumes(d) { return d.children && d.children.length ? d.children : (d.fstype || d.tran === "usb" || d.rm ? [d] : []) }

    function run(command) {
        if (action.running) return
        message = "처리 중…"
        action.command = command
        action.running = true
    }
    function mount(p) {
        // 윈도우 파티션은 읽기 전용 (빠른 시작·절전 상태의 윈도우를 망가뜨리지 않게)
        const ntfs = p.fstype === "ntfs" || p.fstype === "BitLocker"
        run(["udisksctl", "mount", "-b", p.path].concat(ntfs ? ["-o", "ro"] : []))
    }
    function eject(d) {
        run(["sh", "-c", 'disk=$1; shift; for p in "$@"; do udisksctl unmount -b "$p" || exit 1; done; udisksctl power-off -b "$disk"', "sh", d.path]
            .concat(volumes(d).filter(p => mounts(p).length).map(p => p.path)))
    }

    Timer { interval: 3000; running: win.visible && win.formatting === ""; repeat: true; onTriggered: win.refresh() }
    Process {
        id: list
        command: ["lsblk", "-J", "-b", "-o", "PATH,TYPE,SIZE,MODEL,LABEL,FSTYPE,FSUSED,FSSIZE,MOUNTPOINTS,RM,HOTPLUG,TRAN"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { win.disks = JSON.parse(text).blockdevices.filter(d => d.type === "disk" && d.size > 0 && !/zram/.test(d.path)) }
                catch (e) { win.disks = [] }
            }
        }
    }
    Process {
        id: action
        stdout: StdioCollector {}
        stderr: StdioCollector { id: errors }
        onExited: code => {
            win.message = code === 0 ? "완료했어요." : "실패: " + errors.text.trim().split("\n").pop()
            win.formatting = ""
            win.refresh()
        }
    }

    Label { id: status; x: 20; y: 10; width: parent.width - 170; height: 24; color: Theme.textDim; text: win.message; elide: Text.ElideRight }
    PillButton { anchors.right: parent.right; anchors.rightMargin: 20; y: 8; text: "파티션 편집…"; onClicked: Quickshell.execDetached(["gnome-disks"]) }
    Flickable {
        anchors { fill: parent; topMargin: 40; leftMargin: 20; rightMargin: 20; bottomMargin: 12 }
        contentHeight: column.height; clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: column
            width: parent.width; spacing: 18
            Repeater {
                model: win.disks
                Column {
                    id: disk
                    required property var modelData
                    readonly property bool removable: (modelData.rm || modelData.hotplug || modelData.tran === "usb")
                        && !win.volumes(modelData).some(p => win.system(p))
                    width: column.width; spacing: 8
                    Item {
                        width: parent.width; height: 30
                        Label {
                            height: 30; width: parent.width - 90; font.weight: Font.Bold; font.pixelSize: 15
                            text: ((disk.modelData.model || "").trim() || disk.modelData.path) + " · " + win.size(disk.modelData.size)
                        }
                        PillButton { visible: disk.removable; anchors.right: parent.right; text: "꺼내기"; onClicked: win.eject(disk.modelData) }
                    }
                    Repeater {
                        model: win.volumes(disk.modelData)
                        Rectangle {
                            id: part
                            required property var modelData
                            readonly property var at: win.mounts(modelData)
                            readonly property real used: modelData.fssize > 0 ? modelData.fsused / modelData.fssize : 0
                            width: disk.width; height: open ? 176 : 66; radius: 10; color: Theme.raised
                            readonly property bool open: win.formatting === modelData.path
                            Label {
                                x: 12; y: 6; height: 22; width: parent.width - 290
                                text: (part.modelData.label || part.modelData.path) + "  (" + (part.modelData.fstype || "알 수 없음") + ")"
                            }
                            Label {
                                x: 12; y: 28; height: 18; width: parent.width - 290; color: Theme.textDim; font.pixelSize: 12
                                text: part.at.length ? win.size(part.modelData.fssize - part.modelData.fsused) + " 남음 / " + win.size(part.modelData.size) + " · " + part.at[0]
                                                     : win.size(part.modelData.size) + " · 마운트 안 됨"
                            }
                            Rectangle {
                                x: 12; y: 52; width: parent.width - 24; height: 6; radius: 3; color: Theme.line
                                Rectangle { width: parent.width * Math.min(1, part.used); height: 6; radius: 3; color: part.used > 0.9 ? "#fb7185" : Theme.accent }
                            }
                            Row {
                                anchors.right: parent.right; anchors.rightMargin: 10; y: 12; spacing: 8
                                PillButton { visible: part.at.length > 0 && part.at[0] !== "[SWAP]"; text: "열기"; onClicked: Quickshell.execDetached(["thunar", part.at[0]]) }
                                PillButton { visible: part.at.length > 0 && !win.system(part.modelData); text: "마운트 해제"; onClicked: win.run(["udisksctl", "unmount", "-b", part.modelData.path]) }
                                PillButton { visible: part.at.length === 0 && win.mountable(part.modelData); text: "마운트"; primary: true; onClicked: win.mount(part.modelData) }
                                PillButton {
                                    visible: win.external(disk.modelData) && !part.open
                                    text: "포맷…"
                                    onClicked: { win.message = ""; win.kind = "exfat"; name.text = ""; win.formatting = part.modelData.path }
                                }
                            }
                            Column {
                                visible: part.open
                                x: 12; y: 66; width: parent.width - 24; spacing: 8
                                Row {
                                    spacing: 6
                                    Repeater {
                                        model: win.kinds
                                        PillButton { required property var modelData; text: modelData[1]; primary: win.kind === modelData[0]; onClicked: win.kind = modelData[0] }
                                    }
                                    Label { height: 28; color: Theme.textDim; font.pixelSize: 12; text: (win.kinds.find(k => k[0] === win.kind) || ["", "", ""])[2] }
                                }
                                Row {
                                    spacing: 6
                                    Field { id: name; width: 180; hint: "이름 (비워도 됨)" }
                                    PillButton {
                                        y: 2; text: "지우고 포맷"; primary: true
                                        onClicked: win.run(["buk-format", part.modelData.path, String(part.modelData.size), win.kind, name.text])
                                    }
                                    PillButton { y: 2; text: "취소"; onClicked: if (!action.running) win.formatting = "" }
                                }
                                Label { width: parent.width; font.pixelSize: 12; color: "#ff7a85"; text: part.modelData.path + " (" + win.size(part.modelData.size) + ") 의 파일이 모두 지워지고 되돌릴 수 없어요." }
                            }
                        }
                    }
                }
            }
        }
    }
}
