// 제어 센터의 재생 위젯: 앨범 표지, 제목, 위치 막대, 이전·재생·다음
import QtQuick

Rectangle {
    id: card
    readonly property var player: Media.player
    readonly property bool timed: player !== null && player.positionSupported && player.lengthSupported && player.length > 0
    property bool live: false     // 제어 센터가 열려 있을 때만 위치를 갱신
    visible: player !== null
    height: body.implicitHeight + 20
    radius: 12; color: Theme.raised

    Timer {
        interval: 500; repeat: true; triggeredOnStart: true
        running: card.live && card.timed
        onTriggered: card.player.positionChanged()
    }
    Column {
        id: body
        x: 10; y: 10; width: parent.width - 20; spacing: 4
        Row {
            spacing: 10
            Rectangle {
                width: 44; height: 44; radius: 8; color: Theme.line; clip: true
                Image { anchors.centerIn: parent; width: 26; height: 22; visible: art.status !== Image.Ready; source: "icons/emblem.png"; fillMode: Image.PreserveAspectFit; mipmap: true }
                Image { id: art; anchors.fill: parent; source: card.player?.trackArtUrl ?? ""; sourceSize.height: 96; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            Column {
                width: body.width - 54; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; font.weight: Font.Bold; text: card.player?.trackTitle ?? "" }
                Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; color: Theme.textDim; font.pixelSize: 12; text: card.player?.trackArtist || card.player?.identity || "" }
            }
        }
        Seek {
            visible: card.timed
            enabled: card.player?.canSeek ?? false
            width: parent.width
            value: card.timed ? card.player.position / card.player.length : 0
            onMoved: v => card.player.position = v * card.player.length
        }
        Item {
            visible: card.timed
            width: parent.width; height: 11
            Label { height: 12; color: Theme.textDim; font.pixelSize: 10; text: card.timed ? Media.time(card.player.position) : "" }
            Label { height: 12; anchors.right: parent.right; color: Theme.textDim; font.pixelSize: 10; text: card.timed ? Media.time(card.player.length) : "" }
        }
        MediaControls { anchors.horizontalCenter: parent.horizontalCenter; player: card.player; size: 26; spacing: 16 }
    }
}
