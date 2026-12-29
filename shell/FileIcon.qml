// 테마 색을 따르는 폴더·파일 아이콘. 사진은 미리보기
import QtQuick

Item {
    id: icon
    property string kind: "other"
    property string ext: ""
    property string path: ""
    readonly property color tint: ({ image: "#34d399", video: "#f472b6", audio: "#fbbf24", archive: "#fb923c", doc: "#60a5fa", text: "#cbd5e1" })[kind] || "#94a3b8"

    // 폴더
    Item {
        visible: icon.kind === "folder"
        anchors.fill: parent
        Rectangle { x: parent.width * 0.06; y: parent.height * 0.14; width: parent.width * 0.42; height: parent.height * 0.24; radius: height * 0.3; color: Qt.darker(Theme.accent, 1.35) }
        Rectangle { x: parent.width * 0.06; y: parent.height * 0.24; width: parent.width * 0.88; height: parent.height * 0.62; radius: parent.width * 0.09; color: Qt.darker(Theme.accent, 1.35) }
        Rectangle {
            x: parent.width * 0.06; y: parent.height * 0.34; width: parent.width * 0.88; height: parent.height * 0.52; radius: parent.width * 0.09
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(Theme.accent, 1.15) }
                GradientStop { position: 1; color: Theme.accent }
            }
        }
    }
    // 파일
    Rectangle {
        visible: icon.kind !== "folder" && thumb.status !== Image.Ready
        anchors.centerIn: parent
        width: parent.width * 0.68; height: parent.height * 0.86; radius: width * 0.14
        color: "#f4f2fb"
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: parent.width * 0.1 }
            height: parent.height * 0.28; radius: height * 0.3; color: icon.tint
            Text {
                anchors.centerIn: parent; width: parent.width - 2
                text: icon.ext.toUpperCase().slice(0, 4); color: "#17122a"; font.bold: true
                font.pixelSize: Math.max(6, parent.height * 0.6); horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            }
        }
    }
    Image {
        id: thumb
        anchors.fill: parent; anchors.margins: 2
        source: icon.kind === "image" && icon.path ? Theme.fileUrl(icon.path) : ""
        sourceSize: Qt.size(160, 160); fillMode: Image.PreserveAspectFit; asynchronous: true
    }
}
