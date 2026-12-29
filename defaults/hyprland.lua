-- torii-shell 창 관리 설정 (Hyprland 0.55 이상)
-- 내 설정은 ~/.config/torii-shell/hyprland.lua 에 있는 사본을 고치세요.
local mod = "SUPER"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
  general = {
    gaps_in = 5, gaps_out = 10, border_size = 1,
    col = { active_border = "rgba(a78bfaee)", inactive_border = "rgba(3b3054aa)" },
  },
  decoration = {
    rounding = 12,
    blur = { enabled = true, size = 6, passes = 1 }, -- 버벅이면 enabled = false
    shadow = { enabled = true, range = 12 },
  },
  input = {
    kb_layout = "us",
    kb_options = "korean:ralt_hangul", -- 오른쪽 Alt = 한/영
    touchpad = { natural_scroll = true },
  },
  misc = { disable_hyprland_logo = true },
})

hl.on("hyprland.start", function()
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
  hl.exec_cmd("fcitx5 -d")
  hl.exec_cmd("torii-ctl start")
end)

dofile("/usr/share/torii-shell/defaults/titlebar.lua")

-- 창을 macOS처럼 자유롭게 띄우기
hl.window_rule({ match = { class = ".*" }, float = true })
-- 상단바·Dock·패널 뒤를 흐리게
hl.layer_rule({ match = { namespace = "torii-(bar|dock|panel)" }, blur = true, ignore_alpha = 0.3 })

hl.bind(mod .. " + RETURN", hl.dsp.exec_cmd("foot"))
hl.bind(mod .. " + SPACE", hl.dsp.exec_cmd("torii-ctl launcher"))
hl.bind(mod .. " + E", hl.dsp.exec_cmd("torii-ctl files"))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

for i = 1, 5 do
  hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

local hold = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), hold)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), hold)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), hold)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), hold)

-- Hyprland 버전에 따라 이름이 바뀔 수 있는 기능: 실패해도 나머지 설정은 유지
pcall(function() hl.bind(mod .. " + Q", hl.dsp.window.close()) end)
pcall(function() hl.bind("ALT + TAB", hl.dsp.window.cycle_next()) end)
pcall(function() hl.bind(mod .. " + SHIFT + E", hl.dsp.exit()) end)
