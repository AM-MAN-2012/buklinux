// 전원 모드 고르는 버튼 줄 (설정, 제어센터)
import QtQuick

Column {
    spacing: 6
    Flow {
        width: parent.parent ? parent.parent.width : 280
        spacing: 6
        Repeater {
            model: Power.modes
            PillButton {
                required property string modelData
                text: Power.names[modelData]
                primary: Power.mode === modelData
                onClicked: Power.set(modelData)
            }
        }
    }
}
