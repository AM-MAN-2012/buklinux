// 설정 → 소리: 터미널 경고음 켜고 끄기 (소리는 하나)
import QtQuick

Toggle {
    label: "터미널 경고음"
    note: "터미널을 새로 열면 적용돼요."
    checked: Theme.bellSound !== "none"
    onChanged: v => Theme.set("bellSound", v ? "bell" : "none")
}
