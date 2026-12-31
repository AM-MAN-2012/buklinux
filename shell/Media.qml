pragma Singleton
// 지금 재생 중인 음악·영상 (MPRIS: 브라우저, 음악 앱 등)
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: media
    readonly property var players: Mpris.players.values.filter(p => p.trackTitle)
    readonly property var playing: players.find(p => p.isPlaying) ?? null
    property var last: null      // 일시정지해도 방금 듣던 것을 계속 보여줌
    onPlayingChanged: if (playing) last = playing
    readonly property var player: playing ?? (players.includes(last) ? last : players[0] ?? null)

    function time(s) {
        s = Math.max(0, Math.floor(s))
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, two = n => String(n).padStart(2, "0")
        return (h ? h + ":" + two(m) : m) + ":" + two(s % 60)
    }
}
