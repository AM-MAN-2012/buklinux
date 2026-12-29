-- 모니터: PC 화면만 / 복제 / 확장 / 두 번째 화면만, 클램쉘 모드
torii = torii or {}

-- 전체 화면 영상(유튜브 등)에서 모니터가 자동으로 HDR 로 바뀌지 않게
hl.config({ render = { cm_auto_hdr = 0 } })

local path = (os.getenv("HOME") or "") .. "/.config/torii-shell/display"
local defaults = { mode = "extend", position = "right", scale_in = "1", scale_out = "1", clamshell = "on",
  rot_in = "0", rot_out = "0", pos_x = "0", pos_y = "0", side = "right",
  res_in = "preferred", res_out = "preferred" }

local function settings()
  local s = {}
  for k, v in pairs(defaults) do s[k] = v end
  local f = io.open(path, "r")
  if f then
    for line in f:lines() do
      local k, v = line:match("^([%w_%.%-]+)=([%w%.%-@]+)$")
      if k and (defaults[k] or k:match("^%a+%.[%w%-]+$")) then s[k] = v end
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

local function on(name, position, scale, rotation, mirror, res)
  hl.monitor({ output = name, disabled = false, mode = res or "preferred", position = position,
    scale = tonumber(scale) or 1, transform = tonumber(rotation) or 0, mirror = mirror })
end
local function off(name) hl.monitor({ output = name, disabled = true }) end

-- 화면 하나를 켬. 화면별 값이 없으면 예전 설정(role: "in" / "out")을 씀
local function show(s, name, role, position, mirror)
  local function pick(kind)
    return s[kind .. "." .. name] or (role and s[kind .. "_" .. role]) or defaults[kind .. "_in"]
  end
  on(name, position, pick("scale"), pick("rot"), mirror, pick("res"))
end

local function apply()
  local s = settings()
  local inner, outer = connected()
  local function outers(mirror)
    for i, name in ipairs(outer) do
      local role = i == 1 and "out" or nil
      if not (mirror and name == mirror) then
        local position = s["pos." .. name]
        -- 예전 방식의 위치 설정은 첫 번째 외부 모니터에만
        if not position and i == 1 and inner and s.position == "custom" then position = s.pos_x .. "x" .. s.pos_y end
        local sides = { right = "auto-right", left = "auto-left", up = "auto-up", down = "auto-down" }
        if not position then position = (inner and sides[s.position]) or "auto-right" end
        show(s, name, role, mirror and "auto" or position, mirror)
      end
    end
  end

  -- 노트북 화면만 있으면 반드시 켬 (외부 모니터를 뽑았을 때 검은 화면 방지)
  if #outer == 0 then
    if inner then show(s, inner, "in", "0x0") end
    return
  end
  -- 노트북 화면이 없는 PC: 확장 또는 첫 화면 복제
  if not inner then
    if s.mode == "mirror" and #outer > 1 then
      show(s, outer[1], "out", "0x0")
      outers(outer[1])
    else
      outers()
    end
    return
  end
  local mode = s.mode
  if lid_closed and s.clamshell == "on" then mode = "second" end
  local home = s["pos." .. inner] or "0x0"
  -- 화면이 하나도 없는 순간이 없도록, 켜는 것을 먼저 함
  if mode == "second" then
    outers()
    off(inner)
  elseif mode == "internal" then
    show(s, inner, "in", "0x0")
    for _, name in ipairs(outer) do off(name) end
  elseif mode == "mirror" then
    show(s, inner, "in", "0x0")
    outers(inner)
  else
    show(s, inner, "in", home)
    outers()
  end
end

local function save(s)
  os.execute('mkdir -p "' .. path:match("^(.*)/") .. '"')
  local f = io.open(path, "w")
  if f then
    for k, v in pairs(s) do f:write(k, "=", v, "\n") end
    f:close()
  end
  apply()
end

-- "DP-1=0x0,HDMI-A-1=2560x0"
local function positions(s, spec)
  for name, pos in (spec or ""):gmatch("([%w%-]+)=(%-?%d+x%-?%d+)") do
    s["pos." .. name] = pos
  end
end

function torii.display(key, value, spec)
  if not (defaults[key] or key:match("^res%.[%w%-]+$") or key:match("^scale%.[%w%-]+$") or key:match("^rot%.[%w%-]+$")) then return end
  local s = settings()
  s[key] = tostring(value)
  -- 복제·확장을 다시 고르거나 방향을 바꾸면 끌어 놓은 배치 대신 새 방향을 씀
  if key == "position" then
    s.side = tostring(value)
    for k in pairs(s) do if k:match("^pos%.") then s[k] = nil end end
  end
  positions(s, spec)
  save(s)
end

-- 화면 배치에서 끌어 놓은 위치
function torii.layout(spec)
  local s = settings()
  positions(s, spec)
  save(s)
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
