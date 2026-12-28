-- 창 제목줄과 macOS식 버튼 (공식 hyprbars 플러그인)
pcall(function() hl.plugin.load("/usr/lib/torii-shell/hyprbars.so") end)

-- 플러그인이 로드되면 설정이 한 번 더 읽히면서 아래가 적용됨
if hl.plugin.hyprbars then
  hl.config({ plugin = { hyprbars = {
    bar_height = 28,
    bar_color = "rgb(1d1830)",
    col = { text = "rgb(f7f4ff)" },
    bar_text_size = 10,
    bar_text_font = "Noto Sans CJK KR",
    bar_buttons_alignment = "left",
    bar_padding = 10,
    bar_button_padding = 8,
    icon_on_hover = true,
    on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
  } } })

  local function button(color, icon, action)
    hl.plugin.hyprbars.add_button({ bg_color = color, fg_color = "rgb(3a2a2a)", size = 13, icon = icon, action = action })
  end
  -- 왼쪽부터: 닫기, 최소화, 최대화
  button("rgb(ff5f57)", "×", "hyprctl dispatch 'hl.dsp.window.close()'")
  button("rgb(febc2e)", "−", "torii-ctl minimize")
  button("rgb(28c840)", "+", [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']])
end

-- Super+M: 최소화 (Dock에서 앱을 누르면 다시 나옴)
hl.bind("SUPER + M", hl.dsp.exec_cmd("torii-ctl minimize"))
