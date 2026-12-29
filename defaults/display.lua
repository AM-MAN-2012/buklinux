-- 모니터: PC 화면만 / 복제 / 확장 / 두 번째 화면만, 클램쉘 모드
torii = torii or {}

local path = (os.getenv("HOME") or "") .. "/.config/torii-shell/display"
local defaults = { mode = "extend", position = "right", scale_in = "1", scale_out = "1", clamshell = "on" }

local function settings()
  local s = {}
  for k, v in pairs(defaults) do s[k] = v end
  local f = io.open(path, "r")
  if f then
    for line in f:lines() do
      local k, v = line:match("^([%w_]+)=([%w%.%-]+)$")
      if k and defaults[k] then s[k] = v end
    end
    f:close()
  end
  return s
end

local function read(command)
  local p = io.popen(command)
  if not p then return "" end
  local out = p:read("*a") or ""
  p:close()
  return out
end

-- 케이블이 꽂힌 화면 (꺼 둔 화면도 포함). 노트북 화면과 나머지를 나눠서 돌려줌
local function connected()
  local inner, outer = nil, {}
  local out = read([[for f in /sys/class/drm/card*-*/status; do [ "$(cat $f)" = connected ] || continue; d=${f%/status}; n=${d##*/}; echo "${n#*-}"; done 2>/dev/null]])
  for name in out:gmatch("[^\n]+") do
    if not inner and (name:match("^eDP") or name:match("^LVDS") or name:match("^DSI")) then inner = name
    else outer[#outer + 1] = name end
  end
  return inner, outer
end

local lid_closed = read("cat /proc/acpi/button/lid/*/state 2>/dev/null"):match("closed") ~= nil

local function on(name, position, scale, mirror)
  hl.monitor({ output = name, disabled = false, mode = "preferred", position = position, scale = tonumber(scale) or 1, mirror = mirror })
end
local function off(name) hl.monitor({ output = name, disabled = true }) end

local function apply()
  local s = settings()
  local inner, outer = connected()
  -- 노트북 화면만 있으면 반드시 켬 (외부 모니터를 뽑았을 때 검은 화면 방지)
  if #outer == 0 then
    if inner then on(inner, "0x0", s.scale_in) end
    return
  end
  if not inner then
    for _, name in ipairs(outer) do on(name, "auto", s.scale_out) end
    return
  end
  local mode = s.mode
  if lid_closed and s.clamshell == "on" then mode = "second" end
  local sides = { right = "auto-right", left = "auto-left", up = "auto-up" }
  -- 화면이 하나도 없는 순간이 없도록, 켜는 것을 먼저 함
  if mode == "second" then
    for _, name in ipairs(outer) do on(name, "auto", s.scale_out) end
    off(inner)
  elseif mode == "internal" then
    on(inner, "0x0", s.scale_in)
    for _, name in ipairs(outer) do off(name) end
  elseif mode == "mirror" then
    on(inner, "0x0", s.scale_in)
    for _, name in ipairs(outer) do on(name, "auto", s.scale_out, inner) end
  else
    on(inner, "0x0", s.scale_in)
    for _, name in ipairs(outer) do on(name, sides[s.position] or "auto-right", s.scale_out) end
  end
end

function torii.display(key, value)
  if not defaults[key] then return end
  local s = settings()
  s[key] = tostring(value)
  os.execute('mkdir -p "' .. path:match("^(.*)/") .. '"')
  local f = io.open(path, "w")
  if f then
    for k, v in pairs(s) do f:write(k, "=", v, "\n") end
    f:close()
  end
  apply()
end

-- 케이블을 꽂거나 뽑으면 잠시 뒤 다시 적용
local function later() hl.timer(apply, { timeout = 700, type = "oneshot" }) end
hl.on("monitor.added", later)
hl.on("monitor.removed", later)
hl.on("config.reloaded", later)
hl.on("hyprland.start", later)

-- 덮개: 클램쉘이 켜져 있으면 외부 모니터만 사용, 꺼져 있으면 절전
hl.bind("switch:on:Lid Switch", function()
  lid_closed = true
  local _, outer = connected()
  if settings().clamshell == "on" then apply()
  elseif #outer > 0 then hl.dispatch(hl.dsp.exec_cmd("systemctl suspend")) end
  -- 외부 모니터가 없을 때는 시스템(logind)이 알아서 절전
end, { locked = true })
hl.bind("switch:off:Lid Switch", function() lid_closed = false; apply() end, { locked = true })

-- Super+P: 화면 전환 메뉴
hl.bind("SUPER + P", hl.dsp.exec_cmd("torii-ctl project"))
