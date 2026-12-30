-- 설정의 고급 항목. ~/.config/torii-shell/options 에 저장하고, 저장한 것만 적용합니다.
torii = torii or {}
local file = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/torii-shell/options"

local function bool(v) if v == "true" then return true elseif v == "false" then return false end end
local function num(min, max, whole)
  return function(v)
    local n = tonumber(v)
    if n and n >= min and n <= max and (not whole or n == math.floor(n)) then return whole and math.floor(n) or n end
  end
end
local function one(...)
  local list = { ... }
  return function(v) for _, a in ipairs(list) do if v == a then return v end end end
end

-- 키 = { 검사, Hyprland 설정 위치 }
local specs = {
  sensitivity = { num(-1, 1), "input.sensitivity" },
  accel = { one("flat", "adaptive"), "input.accel_profile" },
  mouse_natural = { bool, "input.natural_scroll" },
  left_handed = { bool, "input.left_handed" },
  touch_natural = { bool, "input.touchpad.natural_scroll" },
  tap = { bool, "input.touchpad.tap_to_click" },
  repeat_rate = { num(1, 100, true), "input.repeat_rate" },
  repeat_delay = { num(100, 2000, true), "input.repeat_delay" },
  animations = { bool, "animations.enabled" },
  blur = { bool, "decoration.blur.enabled" },
  shadow = { bool, "decoration.shadow.enabled" },
  rounding = { num(0, 30, true), "decoration.rounding" },
  gaps = { num(0, 30, true), "general.gaps_out" },
  inactive = { num(0.5, 1), "decoration.inactive_opacity" },
  zoom = { num(1, 5), "cursor.zoom_factor" },
  -- 아래는 다른 프로그램으로 적용
  night = { bool }, night_temp = { num(2500, 6000, true) },
  cursor_size = { num(16, 96, true) },
  screen_off = { num(0, 240, true) }, sleep = { num(0, 480, true) }, lock = { bool },
}

local function load()
  local s = {}
  local f = io.open(file, "r")
  if f then
    for line in f:lines() do
      local k, v = line:match("^([%w_]+)=([%w%.%-]+)$")
      if k and specs[k] and specs[k][1](v) ~= nil then s[k] = v end
    end
    f:close()
  end
  return s
end

local function save(s)
  os.execute("mkdir -p \"$(dirname '" .. file:gsub("'", "'\\''") .. "')\"")
  local f = io.open(file, "w")
  if not f then return end
  for k, v in pairs(s) do f:write(k, "=", v, "\n") end
  f:close()
end

local function set_path(path, value)
  local t, keys = {}, {}
  for k in path:gmatch("[^%.]+") do keys[#keys + 1] = k end
  local at = t
  for i = 1, #keys - 1 do at[keys[i]] = {}; at = at[keys[i]] end
  at[keys[#keys]] = value
  hl.config(t)
end

local function night(s)
  local on = s.night == "true"
  hl.exec_cmd("pkill -x hyprsunset; " .. (on and ("sleep 0.3; exec hyprsunset -t " .. (tonumber(s.night_temp) or 4500)) or "true"))
end

-- 화면 끄기·절전·잠금은 hypridle 에 맡김
local function idle(s)
  local off, sleep, lock = tonumber(s.screen_off) or 0, tonumber(s.sleep) or 0, s.lock == "true"
  local locker = "pidof hyprlock || hyprlock -c /usr/share/torii-shell/defaults/hyprlock.conf"
  local out = { "general {", "  lock_cmd = " .. locker }
  if lock then out[#out + 1] = "  before_sleep_cmd = loginctl lock-session" end
  out[#out + 1] = "  after_sleep_cmd = hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'"
  out[#out + 1] = "}"
  local function listener(minutes, command, resume)
    if minutes == 0 then return end
    out[#out + 1] = "listener {\n  timeout = " .. minutes * 60 .. "\n  on-timeout = " .. command
      .. (resume and ("\n  on-resume = " .. resume) or "") .. "\n}"
  end
  listener(off, "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'", "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'")
  if lock and off > 0 then listener(off + 1, "loginctl lock-session") end
  listener(sleep, "systemctl suspend")
  local conf = file:gsub("options$", "hypridle.conf")
  local f = io.open(conf, "w")
  if not f then return end
  f:write(table.concat(out, "\n"), "\n")
  f:close()
  hl.exec_cmd("pkill -x hypridle; sleep 0.3; exec hypridle -c '" .. conf:gsub("'", "'\\''") .. "'")
end

local function cursor(s)
  if s.cursor_size then hl.exec_cmd("hyprctl setcursor \"${XCURSOR_THEME:-default}\" " .. tonumber(s.cursor_size)) end
end

local function apply_config(s)
  for key, value in pairs(s) do
    local spec = specs[key]
    if spec[2] then set_path(spec[2], spec[1](value)) end
  end
end

function torii.option(key, value)
  local spec = specs[key]
  if not spec or spec[1](tostring(value)) == nil then return end
  local s = load()
  s[key] = tostring(value)
  save(s)
  if spec[2] then set_path(spec[2], spec[1](s[key]))
  elseif key == "night" or key == "night_temp" then night(s)
  elseif key == "cursor_size" then cursor(s)
  else idle(s) end
end

-- 절전일 때 효과를 끄고, 벗어나면 설정에서 고른 값으로 되돌림
function torii.saver(on)
  local s = load()
  for _, key in ipairs({ "animations", "blur", "shadow" }) do
    set_path(specs[key][2], not on and s[key] ~= "false")
  end
end

function torii.zoom(step)
  local now = tonumber(load().zoom) or 1
  torii.option("zoom", string.format("%.2f", math.max(1, math.min(5, step == 0 and 1 or now + step))))
end

apply_config(load())

hl.on("hyprland.start", function()
  local s = load()
  if s.night == "true" then night(s) end
  cursor(s)
  idle(s)
  hl.exec_cmd("torii-system autostart")
end)

hl.bind("SUPER + L", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind("SUPER + equal", function() torii.zoom(0.5) end)
hl.bind("SUPER + minus", function() torii.zoom(-0.5) end)
hl.bind("SUPER + 0", function() torii.zoom(0) end)
