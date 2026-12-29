-- 기본 앱 단축키와 시작 프로그램
hl.bind("Print", hl.dsp.exec_cmd("torii-shot screen"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("torii-shot area"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("torii-shot area"))
hl.bind("SUPER + Print", hl.dsp.exec_cmd("torii-ctl capture"))

-- 윈도우의 작업 관리자 단축키
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("torii-ctl activity"))

-- 내장 디스크를 마운트할 때 암호를 물어보는 창
hl.on("hyprland.start", function() hl.exec_cmd("systemctl --user start hyprpolkitagent") end)
