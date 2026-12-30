import QtQuick

Column {
    id: page
    spacing: 10
    property bool active: false
    onActiveChanged: if (active) Power.refresh()

    Heading { text: "전원 모드" }
    Toggle { label: "전원 모드"; note: Power.state; checked: Power.on; onChanged: v => Power.toggle(v) }
    Label { visible: Power.message !== ""; text: Power.message; color: Theme.textDim; font.pixelSize: 11 }
    Column {
        visible: Power.on
        width: page.width; spacing: 10
        PowerModes {}
        Label {
            width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim; font.pixelSize: 11
            text: "최고의 성능: CPU·GPU 클럭을 낮추지 않고, 화면 효과와 잠자기를 멈춰요. 켜고 끌 때 암호가 필요하고, 열과 팬 소리·배터리 소모가 늘어요. 이 모드에서는 자동 절전이 작동하지 않아요."
        }
        Label {
            visible: Power.profile !== "" && !Power.available.includes("performance")
            text: "이 컴퓨터는 고성능 모드를 지원하지 않아요."; color: Theme.textDim
        }
        Choice {
            visible: Power.hasBattery
            label: "배터리로 쓸 때 자동 절전"
            options: [["0", "안 함"], ["10", "10% 이하"], ["20", "20% 이하"], ["30", "30% 이하"], ["50", "50% 이하"], ["100", "항상"]]
            value: String(Theme.saverAt)
            onChosen: v => { Theme.set("saverAt", Number(v)); Power.wanted = false; Qt.callLater(Power.refresh) }
        }
        Toggle {
            label: "절전일 때 효과 줄이기"
            note: Power.hasBattery ? "흐림·그림자·애니메이션을 끄고 밝기를 40%로" : "흐림·그림자·애니메이션 끄기"
            checked: Theme.saverEffects
            onChanged: v => { Theme.set("saverEffects", v); Qt.callLater(Power.refresh) }
        }
    }
    Heading { text: "자동으로" }
    Choice {
        label: "화면 끄기"
        options: [["0", "안 함"], ["1", "1분"], ["5", "5분"], ["10", "10분"], ["30", "30분"], ["60", "1시간"]]
        value: Options.get("screen_off", "0")
        onChosen: v => Options.set("screen_off", v)
    }
    Choice {
        label: "절전 상태로"
        options: [["0", "안 함"], ["10", "10분"], ["15", "15분"], ["30", "30분"], ["60", "1시간"], ["120", "2시간"]]
        value: Options.get("sleep", "0")
        onChosen: v => Options.set("sleep", v)
    }
    Toggle { label: "자리를 비우면 화면 잠금"; note: "화면이 꺼지고 1분 뒤, 그리고 절전 전에 잠금. 지금 잠그기: Super+L"; checked: Options.on("lock", false); onChanged: v => Options.set("lock", v) }
}
