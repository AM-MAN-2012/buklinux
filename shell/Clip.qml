pragma Singleton
// 클립보드 기록: 복사한 것을 cliphist 에 모아 둠
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    Process { running: Theme.clipHistory; command: ["wl-paste", "--type", "text", "--watch", "cliphist", "store"] }
    Process { running: Theme.clipHistory; command: ["wl-paste", "--type", "image", "--watch", "cliphist", "store"] }
}
