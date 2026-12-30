pragma Singleton
// 알림 서버: 앱이 보낸 알림을 받아 팝업과 알림 센터에 보여줌
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root
    property var popups: []
    readonly property var all: server.trackedNotifications.values
    readonly property int count: all.length

    function hide(n) { popups = popups.filter(p => p !== n) }
    function clear() { const list = all.slice(); popups = []; list.forEach(n => n.dismiss()) }

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            n.closed.connect(() => root.hide(n))
            // 방해 금지 중에는 급한 알림만 띄움
            if (!Theme.dnd || n.urgency === NotificationUrgency.Critical) root.popups = [n].concat(root.popups).slice(0, 4)
            // 오래된 것부터 정리
            const list = server.trackedNotifications.values
            if (list.length > 50) list[0].dismiss()
        }
    }
}
