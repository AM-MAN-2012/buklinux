# torii-shell

Arch Linux CLI에서 설치하는 데스크톱 셸. 상단바, Dock, 앱 검색, 토리이 메뉴, 제어 센터를 QML로 직접 만들었습니다. 창 관리는 Hyprland가 맡습니다.

## 설치

Arch를 Minimal로 설치하고 일반 사용자로 로그인한 뒤, 이 폴더에서:

    sudo pacman -Syu --needed base-devel
    makepkg -si
    torii-session

## 단축키

| 키 | 동작 |
|---|---|
| Super+Space | 앱 검색 |
| Super+Enter | 터미널 |
| Super+E | 파일 |
| Super+Q | 창 닫기 |
| Super+←/→ | 화면 왼쪽/오른쪽 절반에 붙이기 |
| Super+↑ / ↓ | 최대화 / 원래 크기(또는 최소화) |
| Super+D | 바탕화면 보기 |
| Super+P | 화면 전환 (PC 화면만/복제/확장/두 번째만) |
| Super+왼쪽/오른쪽 드래그 | 창 이동 / 크기 조절 |
| Super+1~5 | 작업 공간 이동 (Shift: 창 보내기) |
| 오른쪽 Alt | 한/영 |
| Super+Shift+E | 로그아웃 |

## 꾸미기

`~/.config/torii-shell/config.json`에서 색, 배경화면(절대 경로), Dock 앱을 바꿉니다. 저장하면 바로 반영됩니다. 창 테두리와 단축키는 같은 폴더의 `hyprland.lua`에 있습니다.

## 문제가 생기면

- 셸만 다시 시작: `torii-ctl restart`
- 셸 오류 보기: 터미널에서 `torii-ctl start`
- Hyprland 설정 오류: `hyprctl configerrors`

## 아직 없는 것

알림, 잠금화면, 자체 컴포지터.

## 창 버튼

- 빨강: 닫기 / 노랑: 최소화 (`Super+M`) / 초록: 최대화
- 제목줄을 화면 위 끝으로 끌면 최대화, 좌우 끝은 절반, 모서리 쪽은 4분의 1
- Dock에서 사용 중인 앱 아이콘을 다시 누르면 최소화됩니다.
- 최소화한 창은 Dock에서 앱 아이콘을 누르면 다시 나옵니다.
- Hyprland를 업데이트하면 플러그인을 다시 빌드해야 합니다: `makepkg -sif`

## 시스템 설정

`Super+,` 또는 왼쪽 위 아이콘 → 시스템 설정

블루투스는 처음 한 번 `sudo systemctl enable --now bluetooth` 를 실행해야 합니다.
PIN 입력이 필요한 장치(일부 키보드)는 `bluetoothctl` 로 페어링하세요.

창 크기는 가장자리나 모서리를 마우스로 끌어서 바꿉니다.

## 기본 앱

| 앱 | 여는 법 |
|---|---|
| 스크린샷 | `Print` 전체, `Super+Shift+S` 영역, `Super+Print` 도구 막대. `사진/Screenshots` 에 저장하고 복사 |
| 압축 유틸리티 | 압축 파일 더블클릭, 파일 우클릭 → 압축하기 / 압축 풀기 |
| 디스크 유틸리티 | 앱 목록. 용량 확인, 마운트, 꺼내기. 지우기·포맷은 없음. NTFS 는 읽기 전용 |
| 활성 상태 보기 | `Ctrl+Shift+Esc`. 프로세스 목록(끝내기)과 CPU·메모리·디스크·네트워크·GPU 그래프 |
| 파일 | `Super+E`, Dock. 아이콘·목록 보기, 복사·이동, 휴지통, 압축. `Ctrl+H` 숨김 파일 |

## 설정의 고급 항목

입력, 전원·잠자기, 앱, 화면 효과, 접근성, 언어 및 시간, 저장 공간. 값은 `~/.config/torii-shell/options` 에 저장돼요.
`Super+L` 잠금, `Super+=` / `Super+-` / `Super+0` 돋보기. 전원 모드는 `sudo systemctl enable --now power-profiles-daemon` 이 필요해요.

## 0.7

- **메모장** (`torii-ctl notes`): `Ctrl+S` 저장, `Ctrl+O` 열기, `Ctrl+N` 새 메모
- **사진 및 동영상** (`torii-ctl view`): `←` `→` 이동, `Space` 재생, `+` `-` `0` 확대, `R` 회전
- 설정 → 앱 → 설치·제거: Arch 공식 저장소만 (AUR 제외)
- 설정 → 와이파이 → 숨겨진 네트워크 연결
- 활성 상태 보기: AMD·Intel·NVIDIA GPU
- 파일: 끌어서 폴더·사이드바·휴지통에 놓으면 이동 (`Ctrl` 누르면 복사, `Esc` 취소)

## 0.8

- 전원 모드(절전·균형·성능): 제어센터 또는 설정 → 전원·잠자기
- 노트북: 배터리가 20% 이하면 자동 절전 (설정에서 변경), 절전일 때 효과와 밝기 낮추기

## 0.9

- 전원 모드 네 단계: 절전·균형·고성능·최고의 성능 (`torii-perf`, 암호 필요, 재부팅하면 해제)
- 설정 → 전원·잠자기 → `전원 모드` 스위치로 켜기·끄기 (제어센터에도 있음)
- 0.9.2: 카메라 앱(`torii-ctl camera`), 터미널 경고음 선택(설정 → 소리·밝기, `torii-bell`)

## 0.10

- 알림 팝업과 알림 센터(시계 누르기), 방해 금지
- PDF 보기 (`torii-ctl pdf`)
- 클립보드 기록 (Super+V)
- 화면·영역 녹화 (`torii-record`, 캡처 막대에서)
- 0.10.1: 설정 → 화면에서 제어센터 아이콘, 터미널 아이콘·글꼴 고르기 (`torii-term`)

## 0.12.0
- 설정 → 프린터: 와이파이 프린터 자동 찾기, 기본 프린터, 테스트 인쇄
- 설정 → 방화벽: 켜고 끄기, SSH 허용
- 설정 → 백업·복원: 설정·앱 목록 복원 지점, 내 파일 백업
- 부키 터미널 아이콘을 귀 모양으로 바꾸고, 제어센터 아이콘 이름 "원래" → "토글"

## 0.11.2
- 설정 → 정보에 "CLI 모드로 가기" 버튼

## 0.11.1
- 그림 로그인 화면에서 암호를 친 뒤 다시 로그인 화면으로 돌아오던 문제 수정

## 0.11

- 로그인 화면: `sudo torii-greeter enable` (끄기: `disable`). 문제가 생기면 Ctrl+Alt+F2 → 로그인 → `sudo torii-greeter disable`
- 창 배치 고르기: Super+Z
- 업데이트 알림: 상단바, 시계를 누르면 켜고 끄기
