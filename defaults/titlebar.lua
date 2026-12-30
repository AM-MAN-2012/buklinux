-- 창 제목줄과 macOS식 버튼 (공식 hyprbars 플러그인)
pcall(function() hl.plugin.load("/usr/lib/torii-shell/hyprbars.so") end)

-- 창 가장자리·모서리를 마우스로 끌어 크기 조절 (Super+오른쪽 드래그도 됨)
hl.config({ general = { resize_on_border = true, extend_border_grab_area = 15, hover_icon_on_border = true } })

-- 창을 옮기거나 크기를 바꿀 때 마우스 포인터가 튀지 않게
hl.config({ cursor = { no_warps = true } })

-- 윈도우식 창 관리: 최대화·반쪽·4분의 1 붙이기와 최소화
-- 원래 위치와 크기를 직접 기억했다가 되돌림 (Hyprland 의 전체화면 모드는 쓰지 않음)
torii = torii or {}
local saved, snapped, minned, hidden = {}, {}, {}, {}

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

-- 상단바와 Dock 사이의 빈 공간 (제목줄 28 + 테두리 1 은 창 위에 붙음)
local function area(mon)
  local r = mon.reserved
  local mw, mh = math.floor(mon.width / mon.scale), math.floor(mon.height / mon.scale)
  -- 세로로 돌린 화면은 가로·세로를 바꿔서 계산
  if (mon.transform or 0) % 2 == 1 and mw > mh then mw, mh = mh, mw end
  return {
    x = math.floor(mon.x + r.left), y = math.ceil(mon.y + r.top),
    w = math.floor(mw - r.left - r.right), h = math.floor(mh - r.top - r.bottom),
    mw = mw, mh = mh,
  }
end

local zones = {
  max = { 0, 0, 1, 1 },
  left = { 0, 0, 0.5, 1 }, right = { 0.5, 0, 0.5, 1 },
  topleft = { 0, 0, 0.5, 0.5 }, topright = { 0.5, 0, 0.5, 0.5 },
  bottomleft = { 0, 0.5, 0.5, 0.5 }, bottomright = { 0.5, 0.5, 0.5, 0.5 },
  wide = { 0, 0, 2 / 3, 1 }, narrow = { 2 / 3, 0, 1 / 3, 1 },
  third1 = { 0, 0, 1 / 3, 1 }, third2 = { 1 / 3, 0, 1 / 3, 1 }, third3 = { 2 / 3, 0, 1 / 3, 1 },
}

local function zone_box(mon, name)
  local a, z = area(mon), zones[name]
  return {
    x = a.x + math.floor(a.w * z[1]) + 1, y = a.y + math.floor(a.h * z[2]) + 29,
    w = math.floor(a.w * z[3]) - 2, h = math.floor(a.h * z[4]) - 30,
  }
end

local function near(a, b) return math.abs(a - b) <= 2 end

-- 지금 어느 칸에 붙어 있는지 (사용자가 옮기거나 크기를 바꿨으면 nil)
local function zone_of(w)
  local name = snapped[w.address]
  if not name then return nil end
  local t, n = zone_box(w.monitor, name), box(w)
  if near(t.x, n.x) and near(t.y, n.y) and near(t.w, n.w) and near(t.h, n.h) then return name end
end

local function snap(w, name)
  if not zone_of(w) then saved[w.address] = box(w) end
  snapped[w.address] = name
  place(w, zone_box(w.monitor, name))
end

local function unsnap(w)
  local a = area(w.monitor)
  place(w, saved[w.address] or {
    x = a.x + math.floor(a.w * 0.2), y = a.y + math.floor(a.h * 0.2),
    w = math.floor(a.w * 0.6), h = math.floor(a.h * 0.6),
  })
  snapped[w.address] = nil
end

local function current()
  local w = hl.get_active_window()
  if w and w.monitor then return w end
end

function torii.maximize()
  local w = current()
  if not w then return end
  if zone_of(w) == "max" then unsnap(w) else snap(w, "max") end
end

function torii.snap(name)
  local w = current()
  if w then snap(w, name) end
end

-- Super+Z: 배치 고르기. 패널이 뜨기 전에 어느 창인지 기억해 둠
local marked
function torii.mark()
  local w = current()
  marked = w and w.address or nil
end

function torii.snapmarked(name)
  local w = marked and find(marked)
  if not w or not w.monitor or not zones[name] then return end
  snap(w, name)
  hl.dispatch(hl.dsp.focus({ window = w }))
end

local function minimize(w)
  minned[w.address] = box(w)
  hl.dispatch(hl.dsp.window.move({ workspace = "special:minimized", follow = false, window = w }))
end

function torii.minimize()
  local w = current()
  if w then minimize(w) end
end

-- Super+↓: 붙어 있으면 원래 크기로, 아니면 최소화
function torii.down()
  local w = current()
  if not w then return end
  if zone_of(w) then unsnap(w) else minimize(w) end
end

function torii.restore(address, workspace)
  local w = find(address)
  if not w then return end
  hl.dispatch(hl.dsp.window.move({ workspace = workspace, window = w }))
  if minned[w.address] then place(w, minned[w.address]); minned[w.address] = nil end
  hl.dispatch(hl.dsp.focus({ window = w }))
end

-- Super+D: 바탕화면 보기 (한 번 더 누르면 방금 숨긴 창을 다시 표시)
function torii.desktop()
  local now = hl.get_active_workspace()
  if not now then return end
  local shown = {}
  for _, w in ipairs(hl.get_windows()) do
    if w.mapped and w.workspace and w.workspace.id == now.id then shown[#shown + 1] = w end
  end
  if #shown > 0 then
    hidden = {}
    for _, w in ipairs(shown) do hidden[#hidden + 1] = w.address; minimize(w) end
  else
    for _, address in ipairs(hidden) do
      local w = find(address)
      if w and w.workspace and w.workspace.name == "special:minimized" then torii.restore(address, now.id) end
    end
    hidden = {}
  end
end

-- 제목줄을 끌다 놓았을 때 (PKGBUILD 에서 hyprbars 에 넣은 호출)
function torii.drop()
  local w, c = current(), hl.get_cursor_pos()
  if not w or not c then return end
  local a, mon = area(w.monitor), w.monitor
  local left, right = c.x <= mon.x + 4, c.x >= mon.x + a.mw - 5
  local top, bottom = c.y <= a.y + 4, c.y >= mon.y + a.mh - 5
  local zone
  if left or right then
    local side = left and "left" or "right"
    if c.y <= a.y + 100 then zone = "top" .. side
    elseif c.y >= mon.y + a.mh - 100 then zone = "bottom" .. side
    else zone = side end
  elseif top then zone = "max"
  elseif bottom then return
  end

  if zone then
    -- 끌기 전에 붙어 있던 창은 처음 크기를 그대로 기억
    if not snapped[w.address] then saved[w.address] = box(w) end
    snapped[w.address] = zone
    place(w, zone_box(mon, zone))
  elseif snapped[w.address] and saved[w.address] then
    -- 붙어 있던 창을 떼어 내면 원래 크기로
    local t, n, o = zone_box(mon, snapped[w.address]), box(w), saved[w.address]
    if near(t.w, n.w) and near(t.h, n.h) then
      place(w, { x = math.floor(c.x - o.w / 2), y = n.y, w = o.w, h = o.h })
    end
    snapped[w.address] = nil
  end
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

-- 모니터 설정 (확장·복제·클램쉘)
pcall(dofile, "/usr/share/torii-shell/defaults/display.lua")

-- Super+, : 시스템 설정
hl.bind("SUPER + comma", hl.dsp.exec_cmd("torii-ctl settings"))

-- Super+M: 최소화 (Dock에서 앱을 누르면 다시 나옴)
hl.bind("SUPER + M", hl.dsp.exec_cmd("torii-ctl minimize"))

-- 윈도우식 단축키
hl.unbind("SUPER + Z")
hl.bind("SUPER + Z", hl.dsp.exec_cmd("hyprctl eval 'torii.mark()'; torii-ctl snap"))
hl.bind("SUPER + left", hl.dsp.exec_cmd([[hyprctl eval 'torii.snap("left")']]))
hl.bind("SUPER + right", hl.dsp.exec_cmd([[hyprctl eval 'torii.snap("right")']]))
hl.bind("SUPER + up", hl.dsp.exec_cmd([[hyprctl eval 'torii.snap("max")']]))
hl.bind("SUPER + down", hl.dsp.exec_cmd("hyprctl eval 'torii.down()'"))
hl.bind("SUPER + D", hl.dsp.exec_cmd("hyprctl eval 'torii.desktop()'"))
pcall(dofile, "/usr/share/torii-shell/defaults/apps.lua")
pcall(dofile, "/usr/share/torii-shell/defaults/options.lua")
