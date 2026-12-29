-- 창 제목줄과 macOS식 버튼 (공식 hyprbars 플러그인)
pcall(function() hl.plugin.load("/usr/lib/torii-shell/hyprbars.so") end)

-- 창 가장자리·모서리를 마우스로 끌어 크기 조절 (Super+오른쪽 드래그도 됨)
hl.config({ general = { resize_on_border = true, extend_border_grab_area = 15, hover_icon_on_border = true } })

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

  -- 떠 있는 창의 제목줄이 상단바 밑으로 들어가면 바로 아래로 내림
  local titlebar = 29 -- 제목줄 28 + 테두리 1
  -- 끄는 중에 건드리면 떨리므로, 0.5초 동안 가만히 있는 창만 내림
  local seen = {}
  hl.timer(function()
    for _, w in ipairs(hl.get_windows()) do
      local mon = w.monitor
      if mon and w.mapped and w.floating and not w.hidden and w.fullscreen == 0 then
        local top = math.ceil(mon.y + mon.reserved.top) + titlebar
        local last = seen[w.address]
        if not last or last.x ~= w.at.x or last.y ~= w.at.y then
          last = { x = w.at.x, y = w.at.y, still = 0 }
          seen[w.address] = last
        else
          last.still = last.still + 1
        end
        if w.at.y < top and last.still >= 5 then
          hl.dispatch(hl.dsp.window.move({ x = w.at.x, y = top, window = w }))
        end
      end
    end
  end, { timeout = 100, type = "repeat" })
end

-- Super+, : 시스템 설정
hl.bind("SUPER + comma", hl.dsp.exec_cmd("torii-ctl settings"))

-- Super+M: 최소화 (Dock에서 앱을 누르면 다시 나옴)
hl.bind("SUPER + M", hl.dsp.exec_cmd("torii-ctl minimize"))
