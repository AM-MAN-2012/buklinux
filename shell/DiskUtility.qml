// 디스크 유틸리티: 용량 확인, 마운트, 꺼내기 (지우기·포맷은 하지 않음)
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

    function open() { visible = false; message = ""; Qt.callLater(() => { visible = true; refresh() }) }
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
    function volumes(d) { return d.children && d.children.length ? d.children : (d.fstype ? [d] : []) }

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

    Timer { interval: 3000; running: win.visible; repeat: true; onTriggered: win.refresh() }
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
            win.refresh()
        }
    }

    Label { id: status; x: 20; y: 10; width: parent.width - 40; height: 24; color: Theme.textDim; text: win.message }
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
                            width: disk.width; height: 66; radius: 10; color: Theme.raised
                            Label {
                                x: 12; y: 6; height: 22; width: parent.width - 220
                                text: (part.modelData.label || part.modelData.path) + "  (" + (part.modelData.fstype || "알 수 없음") + ")"
                            }
                            Label {
                                x: 12; y: 28; height: 18; width: parent.width - 220; color: Theme.textDim; font.pixelSize: 12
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
                            }
                        }
                    }
                }
            }
        }
    }
}
