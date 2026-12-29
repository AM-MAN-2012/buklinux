-- 창 제목줄과 macOS식 버튼 (공식 hyprbars 플러그인)
pcall(function() hl.plugin.load("/usr/lib/torii-shell/hyprbars.so") end)

-- 창 가장자리·모서리를 마우스로 끌어 크기 조절 (Super+오른쪽 드래그도 됨)
hl.config({ general = { resize_on_border = true, extend_border_grab_area = 15, hover_icon_on_border = true } })

-- 창을 옮기거나 크기를 바꿀 때 마우스 포인터가 튀지 않게
hl.config({ cursor = { no_warps = true } })

-- 최대화·최소화: 창의 원래 위치와 크기를 직접 기억했다가 되돌림
-- (Hyprland 의 전체화면 모드를 쓰지 않아서, 제목줄을 건드려도 창이 튀지 않음)
torii = torii or {}
local maxed, minned = {}, {}

local function find(address)
  local want = tostring(address):gsub("^0x", "")
  for _, w in ipairs(hl.get_windows()) do
    if tostring(w.address):gsub("^0x", "") == want then return w end
  end
end

local function box(w) return { x = w.at.x, y = w.at.y, w = w.size.x, h = w.size.y } end

local function place(w, b)
  hl.dispatch(hl.dsp.window.resize({ x = b.w, y = b.h, window = w }))
  hl.dispatch(hl.dsp.window.move({ x = b.x, y = b.y, window = w }))
end

-- 상단바와 Dock 사이를 꽉 채우는 크기 (제목줄 28 + 테두리 1 만큼 아래에서 시작)
local function full(mon)
  local r, gap = mon.reserved, 10
  return {
    x = math.floor(mon.x + r.left + gap),
    y = math.ceil(mon.y + r.top) + 29,
    w = math.floor(mon.width / mon.scale - r.left - r.right - gap * 2),
    h = math.floor(mon.height / mon.scale - r.top - r.bottom - 29 - gap),
  }
end

local function near(a, b) return math.abs(a - b) <= 2 end

function torii.maximize()
  local w = hl.get_active_window()
  if not w or not w.monitor then return end
  local target, now = full(w.monitor), box(w)
  if near(now.x, target.x) and near(now.y, target.y) and near(now.w, target.w) and near(now.h, target.h) then
    local mw, mh = w.monitor.width / w.monitor.scale, w.monitor.height / w.monitor.scale
    place(w, maxed[w.address] or {
      x = math.floor(w.monitor.x + mw * 0.2), y = math.floor(w.monitor.y + mh * 0.2),
      w = math.floor(mw * 0.6), h = math.floor(mh * 0.6),
    })
    maxed[w.address] = nil
  else
    maxed[w.address] = now
    place(w, target)
  end
end

function torii.minimize()
  local w = hl.get_active_window()
  if not w then return end
  minned[w.address] = box(w)
  hl.dispatch(hl.dsp.window.move({ workspace = "special:minimized", follow = false, window = w }))
end

function torii.restore(address, workspace)
  local w = find(address)
  if not w then return end
  hl.dispatch(hl.dsp.window.move({ workspace = workspace, window = w }))
  if minned[w.address] then place(w, minned[w.address]); minned[w.address] = nil end
  hl.dispatch(hl.dsp.focus({ window = w }))
end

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
    on_double_click = "hyprctl eval 'torii.maximize()'",
  } } })

  local function button(color, icon, action)
    hl.plugin.hyprbars.add_button({ bg_color = color, fg_color = "rgb(3a2a2a)", size = 13, icon = icon, action = action })
  end
  -- 왼쪽부터: 닫기, 최소화, 최대화
  button("rgb(ff5f57)", "×", "hyprctl dispatch 'hl.dsp.window.close()'")
  button("rgb(febc2e)", "−", "torii-ctl minimize")
  button("rgb(28c840)", "+", "hyprctl eval 'torii.maximize()'")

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
