-- 기본 앱 단축키와 시작 프로그램
hl.bind("Print", hl.dsp.exec_cmd("torii-shot screen"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("torii-shot area"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("torii-shot area"))
hl.bind("SUPER + Print", hl.dsp.exec_cmd("torii-ctl capture"))

-- 받아쓰기 (윈도우의 Win+H)
hl.bind("SUPER + H", hl.dsp.exec_cmd("torii-ctl dictate"))

-- 이모지 (윈도우의 Win+.)
hl.bind("SUPER + period", hl.dsp.exec_cmd("torii-ctl emoji"))

-- 윈도우의 작업 관리자 단축키
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("torii-ctl activity"))

-- 내장 디스크를 마운트할 때 암호를 물어보는 창
hl.on("hyprland.start", function() hl.exec_cmd("systemctl --user start hyprpolkitagent") end)

-- Super+E 는 파일 앱. 설정을 다 읽은 뒤에 예전 Thunar 단축키를 바꿈
local function files_key()
  hl.unbind("SUPER + V")
  hl.bind("SUPER + V", hl.dsp.exec_cmd("torii-ctl clip"))
  hl.unbind("SUPER + E")
  hl.bind("SUPER + E", hl.dsp.exec_cmd("torii-ctl files"))
end
hl.on("hyprland.start", files_key)
hl.on("config.reloaded", files_key)
