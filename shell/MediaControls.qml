import QtQuick

Row {
    id: controls
    property var player: null
    property int size: 24
    spacing: 4
    MediaButton { icon: "prev"; size: controls.size; enabled: controls.player?.canGoPrevious ?? false; onClicked: controls.player.previous() }
    MediaButton { icon: controls.player?.isPlaying ? "pause" : "play"; size: controls.size; enabled: controls.player?.canTogglePlaying ?? false; onClicked: controls.player.togglePlaying() }
    MediaButton { icon: "next"; size: controls.size; enabled: controls.player?.canGoNext ?? false; onClicked: controls.player.next() }
}
