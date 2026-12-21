--[[
  Noir Fisher v3.0
  Auto equip rod / cast / shake / reel for the fishing mode of "Noir Voice-Chat CZ/SK" (Fisch-style).

  Why v2 never moved the bar: your report shows reels=0, so it never found the reel UI. It looked for a
  fixed layout (a track containing a zone and a fish). v2.1 does not assume any layout:

    1. DISCOVERY: it remembers which GUI objects were already on screen (HUD). When new objects appear that
       look like a wide zone plus a small fish icon in the same horizontal band, that is the reel UI.
    2. SELF-TEST: it holds / releases / holds the input and measures which candidate object actually moves in
       response. The one that responds is the zone. The candidate that moves by itself is the fish.
       If nothing responds, it switches to the next of 7 input methods (including two that feed the game's own
       input handlers), and remembers the first one that works.
    3. CONTROL: it learns how fast the zone moves while held and while released and plays the input as a
       pulse train that keeps the zone under the fish.

  UI: drag the title bar, "-" collapses to a bubble, "X" unloads.
  "Copy report" now includes a log of every candidate and every self-test result.

  NOT verified (I cannot run the game): the real GUI names, and which input method your game accepts.
  Both are measured at runtime instead of assumed.
]]

if getgenv and getgenv().NoirFisherUnload then
    pcall(getgenv().NoirFisherUnload)
end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local VIM = game:GetService("VirtualInputManager")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local SAVE_FILE = "NoirFisher3_cfg.json"
local VERSION = "3.0"
local CFG_VER = 4

---------------------------------------------------------------------
-- Input backends (index is saved in the config; the first four keep their v2 order)
---------------------------------------------------------------------
local BACKENDS = {
    { name = "Mouse on screen", kind = "vim", touch = false, onBar = false },
    { name = "Touch on screen", kind = "vim", touch = true, onBar = false },
    { name = "Mouse on reel bar", kind = "vim", touch = false, onBar = true },
    { name = "Touch on reel bar", kind = "vim", touch = true, onBar = true },
    { name = "Game input events (mouse)", kind = "event", touch = false },
    { name = "Game input events (touch)", kind = "event", touch = true },
    { name = "Mouse-state spoof", kind = "poll" },
}

---------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------
local DEFAULTS = {
    cfgVer = CFG_VER,
    autoCast = true,
    autoShake = true,
    autoReel = true,
    antiAfk = true,
    humanize = true,
    autoDetect = true,   -- true: discover zone/fish automatically, false: use manual picks
    backend = 1,
    backendOk = false,   -- true once a self-test saw a zone respond to this backend
    shakeMode = 1,       -- 1 = signal + tap, 2 = tap only, 3 = signal only
    kp = 7,              -- reel correction strength (1/s). UNCALIBRATED
    castHold = 0.6,      -- UNCALIBRATED
    recastDelay = 1.5,
    recastTimeout = 25,  -- UNCALIBRATED
    tapYAdjust = 0,
    rodName = "",
    vHoldN = 0.6,        -- starting guess: zone speed while held, in track widths per second. Learned at runtime
    vRelN = -0.6,        -- starting guess: zone speed while released. Learned at runtime
}
local S = {}
for k, v in pairs(DEFAULTS) do S[k] = v end
S.barPath = nil
S.fishPath = nil

local function saveCfg()
    if not writefile then return end
    pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(S)) end)
end

local function loadCfg()
    if not (isfile and readfile) then return end
    local ok, data = pcall(function()
        if isfile(SAVE_FILE) then return HttpService:JSONDecode(readfile(SAVE_FILE)) end
        return nil
    end)
    if not ok or type(data) ~= "table" then return end
    for k, v in pairs(data) do
        if k == "barPath" or k == "fishPath" then
            if type(v) == "table" then S[k] = v end
        elseif DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then
            S[k] = v
        end
    end
    if data.cfgVer ~= CFG_VER then
        -- older configs may hold a backend chosen by hand while nothing worked: start clean
        S.backend, S.backendOk, S.cfgVer = 1, false, CFG_VER
    end
    S.backend = math.clamp(math.floor(S.backend), 1, #BACKENDS)
end
loadCfg()

---------------------------------------------------------------------
-- Lifecycle bookkeeping
---------------------------------------------------------------------
local alive = true
local conns = {}
local function conn(signal, fn)
    local c = signal:Connect(fn)
    table.insert(conns, c)
    return c
end

local sg, win, bubble
local running = false
local runId = 0
local status = "Stopped"
local reelDebug = ""
local stats = { casts = 0, shakes = 0, reels = 0 }
local ignoreReelUntil = 0

local diag = { log = {}, newSnap = "", snapAt = 0 }
local function dlog(s)
    table.insert(diag.log, string.format("[%06.1f] %s", os.clock() % 1000, s))
    if #diag.log > 70 then table.remove(diag.log, 1) end
end

local function jit(x, p)
    if not S.humanize then return x end
    return x * (1 + (math.random() * 2 - 1) * p)
end

---------------------------------------------------------------------
-- Input injection
---------------------------------------------------------------------
local held, heldPos, heldIdx = false, nil, 1
local spoofHeld = false
local spoofHooked = false

local function inject(down, pos, touch)
    pcall(function()
        if touch then
            VIM:SendTouchEvent(1, down and 0 or 2, pos.X, pos.Y)
        else
            VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, down, game, 0)
        end
    end)
end

-- Feeds a synthetic mouse/touch event straight into the handlers the game connected to UserInputService.
local function fireGameInput(down, pos, touch)
    if not getconnections then return end
    local fake = {
        UserInputType = touch and Enum.UserInputType.Touch or Enum.UserInputType.MouseButton1,
        UserInputState = down and Enum.UserInputState.Begin or Enum.UserInputState.End,
        KeyCode = Enum.KeyCode.Unknown,
        Position = Vector3.new(pos.X, pos.Y, 0),
        Delta = Vector3.new(0, 0, 0),
    }
    local ok, list = pcall(getconnections, down and UIS.InputBegan or UIS.InputEnded)
    if not ok or type(list) ~= "table" then return end
    for _, c in ipairs(list) do
        task.spawn(function() pcall(function() c:Fire(fake, false) end) end)
    end
end

-- Makes UserInputService:IsMouseButtonPressed(MouseButton1) return true while spoofHeld is set.
local function ensureSpoofHook()
    if spoofHooked then return end
    if not (hookmetamethod and getnamecallmethod) then return end
    local old
    local function hook(self, ...)
        local m = getnamecallmethod()
        if spoofHeld and alive and m == "IsMouseButtonPressed" and self == UIS then
            local a = ...
            if a == Enum.UserInputType.MouseButton1 then return true end
        end
        return old(self, ...)
    end
    old = hookmetamethod(game, "__namecall", newcclosure and newcclosure(hook) or hook)
    spoofHooked = true
end

local function backendDown(idx, pos)
    local b = BACKENDS[idx]
    if b.kind == "vim" then
        inject(true, pos, b.touch)
    elseif b.kind == "event" then
        fireGameInput(true, pos, b.touch)
    else
        ensureSpoofHook()
        spoofHeld = true
    end
end

local function backendUp(idx, pos)
    local b = BACKENDS[idx]
    if b.kind == "vim" then
        inject(false, pos, b.touch)
    elseif b.kind == "event" then
        fireGameInput(false, pos, b.touch)
    else
        spoofHeld = false
    end
end

local function pressDown(pos, idx)
    if held then return end
    backendDown(idx, pos)
    held, heldPos, heldIdx = true, pos, idx
end

local function pressUp()
    if not held then return end
    backendUp(heldIdx, heldPos)
    held, heldPos = false, nil
end

local function tap(pos)
    inject(true, pos, false)
    task.wait(0.04)
    inject(false, pos, false)
end

---------------------------------------------------------------------
-- GUI helpers (game side)
---------------------------------------------------------------------
local function playerGui()
    return player:FindFirstChildOfClass("PlayerGui")
end

local function isShown(obj)
    if not obj or not obj.Parent or not obj:IsA("GuiObject") or not obj.Visible then return false end
    local p = obj.Parent
    while p and not p:IsA("PlayerGui") do
        if p:IsA("GuiObject") and not p.Visible then return false end
        if p:IsA("ScreenGui") and not p.Enabled then return false end
        p = p.Parent
    end
    return true
end

-- AbsolutePosition is assumed to exclude the top inset when the ScreenGui respects it (UNVERIFIED).
-- Use "Tap Y adjust" if taps land off target.
local function centerOf(obj)
    local screenGui = obj:FindFirstAncestorWhichIsA("ScreenGui")
    local inset = Vector2.new(0, 0)
    if screenGui and not screenGui.IgnoreGuiInset then inset = GuiService:GetGuiInset() end
    local a, s = obj.AbsolutePosition, obj.AbsoluteSize
    return Vector2.new(a.X + s.X / 2 + inset.X, a.Y + s.Y / 2 + inset.Y + S.tapYAdjust)
end

local function cx(o)
    return o.AbsolutePosition.X + o.AbsoluteSize.X / 2
end

local ownInput = setmetatable({}, { __mode = "k" })
local function markOwn(input)
    local t = input.UserInputType
    if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
    ownInput[input] = true
    local c
    c = input.Changed:Connect(function()
        if input.UserInputState == Enum.UserInputState.End then
            ownInput[input] = nil
            c:Disconnect()
        end
    end)
end

local function insideOwn(p)
    for _, f in ipairs({ win, bubble }) do
        if f and f.Visible then
            local a, s = f.AbsolutePosition, f.AbsoluteSize
            if p.X >= a.X - 10 and p.X <= a.X + s.X + 10 and p.Y >= a.Y - 10 and p.Y <= a.Y + s.Y + 10 then
                return true
            end
        end
    end
    return false
end

local function safePoint()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
    local cands = { { .5, .4 }, { .5, .25 }, { .3, .4 }, { .7, .4 }, { .5, .6 } }
    for _, c in ipairs(cands) do
        local p = Vector2.new(vp.X * c[1], vp.Y * c[2])
        if not insideOwn(p) then return p end
    end
    return Vector2.new(vp.X * .5, vp.Y * .4)
end

local function pathOf(obj)
    local gui = playerGui()
    local path, cur = {}, obj
    while cur and cur ~= gui do
        local parent = cur.Parent
        if not parent then return nil end
        local idx = 0
        for _, c in ipairs(parent:GetChildren()) do
            if c.Name == cur.Name then idx += 1 end
            if c == cur then break end
        end
        table.insert(path, 1, { n = cur.Name, i = idx })
        cur = parent
    end
    if cur ~= gui then return nil end
    return path
end

local function resolvePath(path)
    if type(path) ~= "table" or #path == 0 then return nil end
    local node = playerGui()
    for _, st in ipairs(path) do
        if not node then return nil end
        local k, found = 0, nil
        for _, c in ipairs(node:GetChildren()) do
            if c.Name == st.n then
                k += 1
                if k == (st.i or 1) then found = c break end
            end
        end
        node = found
    end
    return node
end

---------------------------------------------------------------------
-- Rod
---------------------------------------------------------------------
local function isRod(t)
    if not t:IsA("Tool") then return false end
    if S.rodName ~= "" then return t.Name:lower() == S.rodName:lower() end
    return t.Name:lower():find("rod", 1, true) ~= nil
end

local function ensureRod()
    local char = player.Character
    if not char then return false end
    local equipped = char:FindFirstChildOfClass("Tool")
    if equipped and isRod(equipped) then return true end
    local bp = player:FindFirstChildOfClass("Backpack")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if bp and hum then
        for _, t in ipairs(bp:GetChildren()) do
            if isRod(t) then
                hum:EquipTool(t)
                task.wait(0.4)
                return true
            end
        end
    end
    return equipped ~= nil
end

---------------------------------------------------------------------
-- Shake (works on your device according to your report: 16 shakes)
---------------------------------------------------------------------
local function norm(s) return ((s:gsub("%s+", ""))):upper() end

local function isShakeButton(b)
    if b:IsA("TextButton") and norm(b.Text) == "SHAKE" then return true end
    local n = b.Name:lower()
    if n == "shake" or n == "shakebutton" then return true end
    for _, c in ipairs(b:GetDescendants()) do
        if c:IsA("TextLabel") and norm(c.Text) == "SHAKE" then return true end
    end
    return false
end

local shakeCache, lastScan = nil, 0
local function findShake(now)
    if shakeCache and shakeCache.Parent and isShown(shakeCache) then return shakeCache end
    shakeCache = nil
    if now - lastScan < 0.2 then return nil end
    lastScan = now
    local gui = playerGui()
    if not gui then return nil end
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("GuiButton") and not (sg and d:IsDescendantOf(sg)) and isShown(d) and isShakeButton(d) then
            shakeCache = d
            return d
        end
    end
    return nil
end

local function activateShake(btn)
    local usedSignal = false
    if S.shakeMode ~= 2 and firesignal then
        local a = pcall(firesignal, btn.MouseButton1Click)
        local b = pcall(firesignal, btn.Activated)
        usedSignal = a or b
    end
    if S.shakeMode ~= 3 or not usedSignal then
        tap(centerOf(btn))
    end
end

---------------------------------------------------------------------
-- Reel UI discovery (appearance based)
---------------------------------------------------------------------
local NEW_AGE = math.huge -- accept persistent reel UI too; it may already be visible when the script starts
local seen = setmetatable({}, { __mode = "k" }) -- object -> time it first became visible on screen
local lastReelScan = 0

local function scanVisible(now)
    local gui = playerGui()
    if not gui then return end
    local vp = workspace.CurrentCamera.ViewportSize
    local current = {}
    for _, root in ipairs(gui:GetChildren()) do
        if root:IsA("ScreenGui") and root.Enabled and root ~= sg and not string.find(root.Name, "^Topbar") then
            for _, d in ipairs(root:GetDescendants()) do
                if d:IsA("GuiObject") and d.Visible then
                    local s = d.AbsoluteSize
                    if s.X >= 20 and s.X <= 600 and s.Y >= 10 and s.Y <= 120 then
                        local p = d.AbsolutePosition
                        if p.X + s.X > 0 and p.X < vp.X and p.Y + s.Y > 0 and p.Y < vp.Y and isShown(d) then
                            current[d] = true
                            if not seen[d] then seen[d] = now end
                        end
                    end
                end
            end
        end
    end
    for d in pairs(seen) do
        if not current[d] then seen[d] = nil end
    end
end

local function scoreZone(z)
    local sc, arrows = 0, 0
    for _, d in ipairs(z:GetDescendants()) do
        if d:IsA("GuiObject") then
            if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.AbsoluteSize.Y <= z.AbsoluteSize.Y * 0.8 then
                arrows += 1
            elseif d:IsA("TextLabel") and d.Text ~= "" and #d.Text <= 4 then
                arrows += 1
            end
        end
    end
    if arrows > 0 then sc += 3 end
    local n = z.Name:lower()
    if n:find("bar") or n:find("zone") or n:find("player") or n:find("catch") or n:find("control") then sc += 1 end
    return sc
end

local function describeObj(o)
    local s = o.AbsoluteSize
    return string.format("%s [%s] %.0fx%.0f @%.0f,%.0f", o:GetFullName(), o.ClassName, s.X, s.Y,
        o.AbsolutePosition.X, o.AbsolutePosition.Y)
end

local function snapshotNew(now)
    if now - diag.snapAt < 1 then return end
    diag.snapAt = now
    local L = {}
    for d, t in pairs(seen) do
        if now - t <= NEW_AGE and d.Parent then
            L[#L + 1] = describeObj(d) .. string.format(" age=%.1f", now - t)
            if #L >= 40 then break end
        end
    end
    if #L > 0 then diag.newSnap = table.concat(L, "\n") end
end

-- Returns a list of zone candidates and a list of fish candidates, or nil if no reel-like UI is on screen.
-- anyAge = true ignores the "new" filter (used by the "Detect reel now" button).
local function findCandidates(now, anyAge)
    if not S.autoDetect then
        local b, f = resolvePath(S.barPath), resolvePath(S.fishPath)
        if b and f and isShown(b) and isShown(f) then return { b }, { f } end
        return nil
    end
    if not anyAge then
        if now - lastReelScan < 0.25 then return nil end
        lastReelScan = now
    end
    scanVisible(now)

    local zones, fishes = {}, {}
    for d, t in pairs(seen) do
        if d.Parent and (anyAge or now - t <= NEW_AGE)
            and not (shakeCache and (d == shakeCache or d:IsDescendantOf(shakeCache))) then
            local s = d.AbsoluteSize
            local r = s.X / math.max(s.Y, 1)
            if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and r >= 0.4 and r <= 3.2 and s.X <= 200 then
                fishes[#fishes + 1] = d
            end
            if r >= 1.8 and s.X >= 40 and not (d:IsA("TextLabel") or d:IsA("TextButton")) then
                zones[#zones + 1] = d
            end
        end
    end
    if #zones == 0 or #fishes == 0 then
        snapshotNew(now)
        return nil
    end

    -- keep zones that have a fish candidate in the same horizontal band
    local ranked = {}
    for _, z in ipairs(zones) do
        local zp, zs = z.AbsolutePosition, z.AbsoluteSize
        local zcy, zcx = zp.Y + zs.Y / 2, zp.X + zs.X / 2
        for _, f in ipairs(fishes) do
            if f ~= z and not f:IsDescendantOf(z) and not z:IsDescendantOf(f) then
                local fp, fs = f.AbsolutePosition, f.AbsoluteSize
                if math.abs(fp.Y + fs.Y / 2 - zcy) <= math.max(zs.Y, fs.Y)
                    and math.abs(fp.X + fs.X / 2 - zcx) <= zs.X * 3 then
                    ranked[#ranked + 1] = { obj = z, score = scoreZone(z), w = zs.X }
                    break
                end
            end
        end
    end
    if #ranked == 0 then
        snapshotNew(now)
        return nil
    end
    table.sort(ranked, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.w > b.w
    end)
    local outZ, outF = {}, {}
    for i = 1, math.min(#ranked, 8) do outZ[i] = ranked[i].obj end
    table.sort(fishes, function(a, b)
        return a.AbsoluteSize.X * a.AbsoluteSize.Y > b.AbsoluteSize.X * b.AbsoluteSize.Y
    end)
    for i = 1, math.min(#fishes, 8) do outF[i] = fishes[i] end
    return outZ, outF
end

---------------------------------------------------------------------
-- Reel controller
-- Model: zone center x moves at vHold while input is held and at vRel while released (track widths per second).
-- Both are learned online. Duty cycle d = (vDesired - vRel) / (vHold - vRel), played back by sigma-delta
-- modulation, so the sign of the controls never needs to be assumed.
---------------------------------------------------------------------
local PROBE_DUR, SETTLE, MIN_DWELL, REEL_MAX = 0.22, 0.08, 0.05, 60
local R = { active = false, phase = "idle", locked = false }

local function lerp(a, b, t) return a + (b - a) * t end

local function holdPos()
    local b = BACKENDS[S.backend]
    if b.onBar then
        local o = R.bar or (R.zc and R.zc[1] and R.zc[1].obj)
        if o then return centerOf(o) end
    end
    return safePoint()
end

local function setHold(h, now)
    if h then
        if not held then pressDown(holdPos(), S.backend) end
    else
        pressUp()
    end
    if h ~= R.stateHold then R.stateHold, R.stateSince = h, now end
end

local function advanceBackend()
    pressUp()
    S.backend = S.backend % #BACKENDS + 1
    S.backendOk = false
    R.fails = (R.fails or 0) + 1
    saveCfg()
end

local function resetProbeData(now)
    R.probe = { step = 1, t = now }
    for _, z in ipairs(R.zc) do
        z.x = cx(z.obj)
        z.d = {}
    end
    for _, f in ipairs(R.fc) do
        f.travel = 0
        f.last = cx(f.obj)
    end
end

local function startReel(now, zones, fishes)
    R.active, R.locked, R.t0, R.lastT = true, false, now, now
    R.zc, R.fc = {}, {}
    for _, z in ipairs(zones) do R.zc[#R.zc + 1] = { obj = z, x = cx(z), d = {} } end
    for _, f in ipairs(fishes) do R.fc[#R.fc + 1] = { obj = f, last = cx(f), travel = 0 } end
    R.bar, R.fish, R.track = nil, nil, nil
    R.phase = "probe"
    R.probe = { step = 1, t = now }
    R.acc, R.stateHold, R.stateSince = 0, false, now
    R.nH, R.nR, R.fails, R.reprobes = 0, 0, 0, 0
    R.vH, R.vR = S.vHoldN, S.vRelN
    R.prevBar, R.prevFish, R.fishV = 0, 0, 0
    R.dbg = ""
    dlog(string.format("reel candidates: %d zone, %d fish | backend %d %s", #R.zc, #R.fc, S.backend,
        BACKENDS[S.backend].name))
    for _, z in ipairs(R.zc) do dlog("  zone? " .. describeObj(z.obj)) end
    for _, f in ipairs(R.fc) do dlog("  fish? " .. describeObj(f.obj)) end
end

local function endReel()
    pressUp()
    if R.active and R.locked then
        stats.reels += 1
        if R.nH >= 6 and R.nR >= 6 then
            S.vHoldN, S.vRelN = R.vH, R.vR
            saveCfg()
        end
    end
    R.active, R.phase, R.locked = false, "idle", false
end

local function lockSelection(best)
    local zobj = best.obj
    local zp, zs = zobj.AbsolutePosition, zobj.AbsoluteSize
    local zcy, zcx = zp.Y + zs.Y / 2, zp.X + zs.X / 2
    local bf, bscore
    for _, f in ipairs(R.fc) do
        local o = f.obj
        if o ~= zobj and o.Parent and not o:IsDescendantOf(zobj) and not zobj:IsDescendantOf(o) then
            local fp, fs = o.AbsolutePosition, o.AbsoluteSize
            local dy = math.abs(fp.Y + fs.Y / 2 - zcy)
            local dx = math.abs(fp.X + fs.X / 2 - zcx)
            -- A fish icon should sit in the same horizontal lane as the control zone.
            -- Prefer objects that visibly travelled during the input probe, not static decorations.
            local sameParent = o.Parent == zobj.Parent and 1 or 0
            local inLane = dy <= math.max(zs.Y * 1.8, fs.Y * 2.2)
            local inTrack = dx <= zs.X * 2.8
            if inLane and inTrack then
                local travelScore = math.min(f.travel or 0, zs.X * 2)
                local sizePenalty = math.abs(fs.Y - zs.Y) * 0.025
                local score = travelScore - dy * 0.22 - dx * 0.015 + sameParent * 12 - sizePenalty
                if not bscore or score > bscore then bf, bscore = o, score end
            end
        end
    end
    if not bf then return false end
    local track
    local p = zobj.Parent
    for _ = 1, 5 do
        if p and p:IsA("GuiObject") then
            if p.AbsoluteSize.X > zobj.AbsoluteSize.X * 1.3 then track = p break end
            p = p.Parent
        else
            break
        end
    end
    R.bar, R.fish, R.track = zobj, bf, track
    R.locked = true
    R.phase = "control"
    R.nH, R.nR = 0, 0
    R.prevBar, R.prevFish, R.fishV = cx(zobj), cx(bf), 0
    R.lastT = os.clock()
    dlog("LOCKED zone: " .. describeObj(zobj))
    dlog("LOCKED moving fish: " .. describeObj(bf))
    return true
end

local function evaluateProbe(now)
    setHold(false, now)
    local best, bestM
    for _, z in ipairs(R.zc) do
        local dH1, dR, dH2 = z.d[1] or 0, z.d[2] or 0, z.d[3] or 0
        local avgH = (dH1 + dH2) / 2
        local m = math.abs(avgH - dR)
        local thr = math.max(4, 0.04 * z.obj.AbsoluteSize.X)
        local consistent = (dH1 * dH2 >= 0) and (avgH * dR <= 0)
        local responds = m >= thr and consistent
        dlog(string.format("  test %s w=%.0f dH1=%+.1f dR=%+.1f dH2=%+.1f m=%.1f %s", z.obj.Name,
            z.obj.AbsoluteSize.X, dH1, dR, dH2, m, responds and "RESPONDS" or "-"))
        z.m, z.avgH, z.dR = m, avgH, dR
        if responds and (not bestM or m > bestM) then best, bestM = z, m end
    end
    if best then
        local trW = best.obj.AbsoluteSize.X * 2.4
        local p = best.obj.Parent
        if p and p:IsA("GuiObject") and p.AbsoluteSize.X > best.obj.AbsoluteSize.X then trW = p.AbsoluteSize.X end
        if lockSelection(best) then
            S.backendOk = true
            R.vH = best.avgH / PROBE_DUR / trW
            R.vR = best.dR / PROBE_DUR / trW
            R.fails = 0
            saveCfg()
            dlog(string.format("self-test OK with '%s' vH=%+.2f vR=%+.2f", BACKENDS[S.backend].name, R.vH, R.vR))
            return
        end
        dlog("a zone responded but no fish candidate was found")
        status = "Zone found but no fish icon"
        endReel()
        ignoreReelUntil = now + 4
        return
    end
    dlog("no candidate responded to " .. BACKENDS[S.backend].name)
    advanceBackend()
    if R.fails >= #BACKENDS then
        S.backend = 1
        saveCfg()
        dlog("no input method moved any candidate")
        status = "No input method moved the zone (see report)"
        endReel()
        ignoreReelUntil = now + 6
        return
    end
    resetProbeData(now)
end

local function probeTick(now)
    local anyShown = false
    for _, z in ipairs(R.zc) do
        if isShown(z.obj) then anyShown = true break end
    end
    if not anyShown then return false end
    for _, f in ipairs(R.fc) do
        if f.obj.Parent then
            local x = cx(f.obj)
            f.travel += math.abs(x - f.last)
            f.last = x
        end
    end
    local p = R.probe
    setHold(p.step == 1 or p.step == 3, now)
    if now - p.t >= PROBE_DUR then
        for _, z in ipairs(R.zc) do
            local x = cx(z.obj)
            z.d[p.step] = x - z.x
            z.x = x
        end
        p.t = now
        if p.step < 3 then
            p.step += 1
        else
            evaluateProbe(now)
        end
    end
    R.dbg = string.format("self-test %d/3 | %s | %d candidates", p.step, BACKENDS[S.backend].name, #R.zc)
    return true
end

local function controlTick(now)
    local bar, fish, track = R.bar, R.fish, R.track
    if not (bar and fish and isShown(bar) and isShown(fish)) then
        endReel()
        return false
    end
    local bw = bar.AbsoluteSize.X
    local trW = track and track.AbsoluteSize.X or bw * 2.4
    if trW < 50 then trW = 50 end
    local trL = track and track.AbsolutePosition.X or nil
    local barC, fishC = cx(bar), cx(fish)

    local dt = math.max(now - R.lastT, 1 / 240)
    R.lastT = now
    local barV = (barC - R.prevBar) / dt
    R.fishV = lerp(R.fishV, (fishC - R.prevFish) / dt, 0.3)
    R.prevBar, R.prevFish = barC, fishC

    local atBound = false
    if trL then
        local lo, hi = trL + bw / 2, trL + trW - bw / 2
        atBound = barC <= lo + 3 or barC >= hi - 3
    end

    if now - R.stateSince >= SETTLE and not atBound and math.abs(barV) < trW * 3 then
        local vn = barV / trW
        if R.stateHold then
            R.vH = lerp(R.vH, vn, 0.12)
            R.nH += 1
        else
            R.vR = lerp(R.vR, vn, 0.12)
            R.nR += 1
        end
    end

    -- both states look identical: the chosen zone or the input method stopped responding -> test again
    if R.nH >= 45 and R.nR >= 45 and math.abs(R.vH - R.vR) < 0.03 then
        R.reprobes += 1
        dlog("zone stopped responding, re-running the self-test (" .. R.reprobes .. ")")
        if R.reprobes > 3 then
            endReel()
            ignoreReelUntil = now + 6
            return false
        end
        R.phase, R.locked = "probe", false
        R.fails = 0
        R.nH, R.nR = 0, 0
        R.vH, R.vR = S.vHoldN, S.vRelN
        resetProbeData(now)
        return true
    end

    local vH, vR = R.vH * trW, R.vR * trW
    local span = vH - vR
    local predictedFishC = fishC + R.fishV * 0.09
    local e = predictedFishC - barC
    local db = bw * 0.10
    local eEff = 0
    if math.abs(e) > db then eEff = e - (e > 0 and db or -db) end
    local vdes = R.fishV + S.kp * 1.15 * eEff

    local d
    if math.abs(span) < trW * 0.05 then
        if eEff == 0 then d = 0.5 else d = ((eEff > 0) == (span >= 0)) and 1 or 0 end
    else
        d = math.clamp((vdes - vR) / span, 0, 1)
    end

    R.acc = math.clamp(R.acc + d, -1, 2)
    local want = false
    if R.acc >= 1 then
        want = true
        R.acc -= 1
    end
    if want ~= R.stateHold and now - R.stateSince < MIN_DWELL then want = R.stateHold end
    setHold(want, now)

    R.dbg = string.format("%s | e=%+.0f vH=%+.2f vR=%+.2f d=%.2f %s", BACKENDS[S.backend].name, e, R.vH, R.vR, d,
        held and "HOLD" or "free")
    return true
end

local function reelTick(now)
    if not R.active then
        local zones, fishes = findCandidates(now, false)
        if not zones then return false end
        startReel(now, zones, fishes)
    end
    if R.phase == "probe" then
        if not probeTick(now) then
            endReel()
            return false
        end
        return true
    end
    return controlTick(now)
end

---------------------------------------------------------------------
-- Main state machine
---------------------------------------------------------------------
local needCast, endedAt, castedAt, lastActivity, reeling = true, 0, 0, 0, false
local nextShake, castDelayNow = 0, 1.5

local function markNeedCast(now, immediate)
    needCast = true
    castDelayNow = immediate and 0 or jit(S.recastDelay, 0.3)
    endedAt = now
end

local function cast()
    if not ensureRod() then
        status = "No rod found (set Rod name)"
        return false
    end
    status = "Casting"
    -- casting always uses a plain on-screen press; touch if the active backend is a touch one
    pressDown(safePoint(), BACKENDS[S.backend].touch and 2 or 1)
    task.wait(jit(S.castHold, 0.15))
    pressUp()
    stats.casts += 1
    return true
end

local function step()
    local now = os.clock()

    if not S.autoReel and R.active then endReel() end

    if S.autoReel and now >= ignoreReelUntil and reelTick(now) then
        reeling = true
        lastActivity = now
        status = R.phase == "probe" and "Reel: testing input" or "Reeling"
        reelDebug = R.dbg or ""
        if now - R.t0 > REEL_MAX then
            endReel()
            ignoreReelUntil = now + 8
            reeling = false
            dlog("reel UI stuck for " .. REEL_MAX .. "s, ignoring it for 8s")
            status = "Reel UI stuck, ignoring it for 8s"
            markNeedCast(now, true)
        end
        return
    end
    if reeling then
        reeling = false
        pressUp()
        markNeedCast(now, false)
    end
    if held then pressUp() end

    if S.autoShake and now >= nextShake then
        local b = findShake(now)
        if b then
            activateShake(b)
            nextShake = now + jit(0.11, 0.3)
            lastActivity = now
            stats.shakes += 1
            status = "Shaking"
            return
        end
    end

    if S.autoCast then
        if needCast then
            if now - endedAt >= castDelayNow then
                if cast() then
                    needCast = false
                    castedAt = os.clock()
                    lastActivity = castedAt
                end
            else
                status = "Waiting to recast"
            end
        else
            status = "Waiting for bite"
            if now - math.max(castedAt, lastActivity) > S.recastTimeout then
                markNeedCast(now, true)
            end
        end
    else
        status = "Idle (auto cast off)"
    end
end

local refreshStart

local function mainLoop(id)
    needCast, endedAt, castDelayNow, reeling = true, 0, 0, false
    castedAt, lastActivity = os.clock(), os.clock()
    while alive and running and id == runId do
        local ok, err = pcall(step)
        if not ok then
            status = "Error: " .. tostring(err)
            dlog("step error: " .. tostring(err))
            task.wait(0.5)
        end
        task.wait()
    end
    pressUp()
    if R.active then endReel() end
    reeling = false
    status = "Stopped"
end

local function setRunning(v)
    if v == running then return end
    running = v
    if v then
        runId += 1
        local id = runId
        task.spawn(mainLoop, id)
    else
        pressUp()
    end
    if refreshStart then refreshStart() end
end

---------------------------------------------------------------------
-- Pick tool (manual fallback, used when auto-detect is OFF)
---------------------------------------------------------------------
local pick = { armed = false, target = nil, list = {}, idx = 0, deadline = 0 }

local function applyCandidate()
    local obj = pick.list[pick.idx]
    if not obj or not pick.target then return end
    local path = pathOf(obj)
    if not path then return end
    if pick.target == "bar" then S.barPath = path else S.fishPath = path end
    saveCfg()
end

local function startPick(which)
    pick.armed, pick.target, pick.list, pick.idx = true, which, {}, 0
    pick.deadline = os.clock() + 40
end

conn(UIS.InputBegan, function(input)
    if not pick.armed then return end
    local t = input.UserInputType
    if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
    task.delay(0.05, function()
        if not pick.armed or ownInput[input] then return end
        local gui = playerGui()
        if not gui then return end
        local list = {}
        for _, o in ipairs(gui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)) do
            if not (sg and o:IsDescendantOf(sg)) then table.insert(list, o) end
        end
        if #list == 0 then return end
        pick.list, pick.idx, pick.armed = list, 1, false
        applyCandidate()
    end)
end)

local function nextCandidate()
    if #pick.list < 2 then return end
    pick.idx = pick.idx % #pick.list + 1
    applyCandidate()
end

---------------------------------------------------------------------
-- Diagnostics
---------------------------------------------------------------------
local function output(text)
    print(text)
    if setclipboard then pcall(setclipboard, text) end
end

local function dumpGui()
    local gui = playerGui()
    if not gui then return end
    local lines = {}
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("GuiObject") and not (sg and d:IsDescendantOf(sg)) and isShown(d) then
            local txt = ""
            if d:IsA("TextLabel") or d:IsA("TextButton") then txt = ' text="' .. d.Text .. '"' end
            table.insert(lines, string.format("%s [%s] %.0fx%.0f @%.0f,%.0f%s", d:GetFullName(), d.ClassName,
                d.AbsoluteSize.X, d.AbsoluteSize.Y, d.AbsolutePosition.X, d.AbsolutePosition.Y, txt))
        end
    end
    output(table.concat(lines, "\n"))
    status = string.format("Dumped %d GUI objects%s", #lines, setclipboard and " (clipboard)" or " (console)")
end

local function buildReport()
    local L = {}
    local function add(s) L[#L + 1] = s end
    local exName = "unknown"
    if identifyexecutor then
        local ok, n, v = pcall(identifyexecutor)
        if ok then exName = tostring(n) .. " " .. tostring(v or "") end
    end
    local vp = workspace.CurrentCamera.ViewportSize
    add("NoirFisher " .. VERSION .. " | executor: " .. exName)
    add(string.format("caps: firesignal=%s getconnections=%s writefile=%s setclipboard=%s gethui=%s hookmetamethod=%s",
        tostring(firesignal ~= nil), tostring(getconnections ~= nil), tostring(writefile ~= nil),
        tostring(setclipboard ~= nil), tostring(gethui ~= nil), tostring(hookmetamethod ~= nil)))
    add(string.format("viewport %.0fx%.0f, gui inset %s, touch=%s mouse=%s keyboard=%s", vp.X, vp.Y,
        tostring(GuiService:GetGuiInset()), tostring(UIS.TouchEnabled), tostring(UIS.MouseEnabled),
        tostring(UIS.KeyboardEnabled)))
    add(string.format("backend=%d (%s) ok=%s | vHoldN=%.3f vRelN=%.3f | autoDetect=%s kp=%s tapYAdjust=%s",
        S.backend, BACKENDS[S.backend].name, tostring(S.backendOk), S.vHoldN, S.vRelN, tostring(S.autoDetect),
        tostring(S.kp), tostring(S.tapYAdjust)))
    add(string.format("stats: casts=%d shakes=%d reels=%d | status=%s", stats.casts, stats.shakes, stats.reels, status))
    add("reel active=" .. tostring(R.active) .. " phase=" .. tostring(R.phase) .. " | last debug: " .. tostring(R.dbg))
    if R.bar then add("locked zone: " .. describeObj(R.bar)) end
    if R.fish then add("locked fish: " .. describeObj(R.fish)) end
    if R.track then add("track: " .. describeObj(R.track)) end
    add("--- recently appeared objects (latest snapshot) ---")
    add(diag.newSnap ~= "" and diag.newSnap or "(none recorded)")
    add("--- log ---")
    for _, l in ipairs(diag.log) do add(l) end
    return table.concat(L, "\n")
end

-- Remote logger: records which RemoteEvents/RemoteFunctions the game calls while you fish by hand.
local rlog = { on = false, hooked = false, data = {} }

local function recordRemote(self, method, ...)
    if typeof(self) ~= "Instance" then return end
    local key = self.Name .. ":" .. method
    local e = rlog.data[key]
    if not e then
        e = { n = 0, args = "" }
        rlog.data[key] = e
    end
    e.n += 1
    if e.n <= 3 or e.n % 20 == 0 then
        local parts = {}
        for i = 1, math.min(select("#", ...), 6) do
            local v = select(i, ...)
            parts[i] = typeof(v) == "table" and "{table}" or tostring(v)
        end
        e.args = table.concat(parts, ", ")
    end
end

local function setRemoteLog(on)
    rlog.on = on
    if not on or rlog.hooked then return end
    if not (hookmetamethod and getnamecallmethod) then
        rlog.on = false
        status = "hookmetamethod not available on this executor"
        return
    end
    local old
    local function hook(self, ...)
        local m = getnamecallmethod()
        if rlog.on and alive and (m == "FireServer" or m == "InvokeServer") then
            pcall(recordRemote, self, m, ...)
        end
        return old(self, ...)
    end
    old = hookmetamethod(game, "__namecall", newcclosure and newcclosure(hook) or hook)
    rlog.hooked = true
end

local function remoteLogText()
    local keys = {}
    for k in pairs(rlog.data) do keys[#keys + 1] = k end
    table.sort(keys)
    local L = {}
    for _, k in ipairs(keys) do
        L[#L + 1] = string.format("%s x%d  last args: %s", k, rlog.data[k].n, rlog.data[k].args)
    end
    return #L > 0 and table.concat(L, "\n") or "(no remote calls recorded)"
end

---------------------------------------------------------------------
-- UI
---------------------------------------------------------------------
local BG = Color3.fromRGB(10, 14, 24)
local PANEL = Color3.fromRGB(20, 28, 44)
local ACCENT = Color3.fromRGB(55, 145, 255)
local GREEN = Color3.fromRGB(20, 175, 130)
local RED = Color3.fromRGB(220, 65, 85)
local OFFC = Color3.fromRGB(39, 50, 70)
local TEXT = Color3.fromRGB(240, 245, 255)

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if o:IsA("GuiObject") then o.InputBegan:Connect(markOwn) end
    o.Parent = parent
    return o
end

local function mountGui(gui)
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then gui.Parent = h return end
    end
    local ok = pcall(function() gui.Parent = CoreGui end)
    if not ok or gui.Parent ~= CoreGui then
        gui.Parent = playerGui() or player:WaitForChild("PlayerGui")
    end
end

local function clampToScreen(frame, x, y)
    local v = workspace.CurrentCamera.ViewportSize
    local s = frame.AbsoluteSize
    return UDim2.fromOffset(math.clamp(x, 0, math.max(0, v.X - s.X)), math.clamp(y, 0, math.max(0, v.Y - s.Y)))
end

local function makeDraggable(handle, target, onTap)
    local dragging, startInput, startMouse, startPos, moved = false, nil, nil, nil, false
    handle.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            dragging, moved, startInput = true, false, input
            startMouse = Vector2.new(input.Position.X, input.Position.Y)
            startPos = Vector2.new(target.AbsolutePosition.X, target.AbsolutePosition.Y)
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    c:Disconnect()
                    dragging = false
                    if not moved and onTap then onTap() end
                end
            end)
        end
    end)
    conn(UIS.InputChanged, function(input)
        if not dragging then return end
        local isMove = input.UserInputType == Enum.UserInputType.MouseMovement or input == startInput
        if not isMove then return end
        local d = Vector2.new(input.Position.X, input.Position.Y) - startMouse
        if d.Magnitude > 6 then moved = true end
        if moved then
            target.Position = clampToScreen(target, startPos.X + d.X, startPos.Y + d.Y)
        end
    end)
end

sg = mk("ScreenGui", {
    Name = "NoirFisher", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
}, nil)
mountGui(sg)

local vp = workspace.CurrentCamera.ViewportSize
local W, H = math.min(320, vp.X - 20), math.min(480, vp.Y - 20)

win = mk("Frame", {
    Name = "Window", Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset(10, 10),
    BackgroundColor3 = BG, BorderSizePixel = 0, Active = true,
}, sg)
mk("UICorner", { CornerRadius = UDim.new(0, 10) }, win)
mk("UIStroke", { Color = ACCENT, Thickness = 1.5, Transparency = 0.15 }, win)
mk("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(13, 25, 45), Color3.fromRGB(20, 35, 58)), Rotation = 25 }, win)

local titleBar = mk("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = PANEL, BorderSizePixel = 0, Active = true }, win)
mk("UICorner", { CornerRadius = UDim.new(0, 10) }, titleBar)
mk("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(25, 65, 115), Color3.fromRGB(17, 29, 49)), Rotation = 0 }, titleBar)
mk("TextLabel", {
    Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
    Text = "Noir Fisher v3.0", TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local btnMin = mk("TextButton", {
    Size = UDim2.fromOffset(36, 30), Position = UDim2.new(1, -80, 0, 3), BackgroundColor3 = OFFC,
    Text = "-", TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 18,
}, titleBar)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, btnMin)
local btnClose = mk("TextButton", {
    Size = UDim2.fromOffset(36, 30), Position = UDim2.new(1, -40, 0, 3), BackgroundColor3 = RED,
    Text = "X", TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 15,
}, titleBar)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, btnClose)

bubble = mk("TextButton", {
    Name = "Bubble", Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(10, 10),
    BackgroundColor3 = BG, Text = "NF", TextColor3 = TEXT, Font = Enum.Font.GothamBlack, TextSize = 18,
    AutoButtonColor = false, Visible = false, Active = true,
}, sg)
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, bubble)
local bubbleStroke = mk("UIStroke", { Color = ACCENT, Thickness = 2 }, bubble)

local body = mk("ScrollingFrame", {
    Position = UDim2.fromOffset(4, 40), Size = UDim2.new(1, -8, 1, -44), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, win)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
mk("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, body)

local order = 0
local function nextOrder() order += 1 return order end

local function addLabel(h)
    local label = mk("TextLabel", {
        Size = UDim2.new(1, -4, 0, h), LayoutOrder = nextOrder(), BackgroundColor3 = PANEL,
        TextColor3 = TEXT, Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "",
    }, body)
    mk("UICorner", { CornerRadius = UDim.new(0, 9) }, label)
    mk("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 5) }, label)
    return label
end

local function addButton(text, fn, color)
    local b = mk("TextButton", {
        Size = UDim2.new(1, -4, 0, 40), LayoutOrder = nextOrder(), BackgroundColor3 = color or OFFC,
        Text = text, TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 13,
    }, body)
    mk("UICorner", { CornerRadius = UDim.new(0, 9) }, b)
    conn(b.Activated, function()
        local ok, e = pcall(fn)
        if not ok then status = "Error: " .. tostring(e) end
    end)
    return b
end

local function addToggle(label, key, onChange)
    local b = mk("TextButton", {
        Size = UDim2.new(1, -4, 0, 40), LayoutOrder = nextOrder(), BackgroundColor3 = OFFC,
        TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false, Text = "",
    }, body)
    mk("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
    local function refresh()
        b.Text = label .. ": " .. (S[key] and "ON" or "OFF")
        b.BackgroundColor3 = S[key] and GREEN or OFFC
    end
    refresh()
    conn(b.Activated, function()
        S[key] = not S[key]
        refresh()
        saveCfg()
        if onChange then onChange() end
    end)
end

local function addStepper(label, key, stepSize, lo, hi)
    local r = mk("Frame", { Size = UDim2.new(1, -4, 0, 40), LayoutOrder = nextOrder(), BackgroundTransparency = 1 }, body)
    mk("TextLabel", {
        Size = UDim2.new(0.44, 0, 1, 0), BackgroundTransparency = 1, Text = label, TextColor3 = TEXT,
        Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
    }, r)
    local function small(text, x)
        local b = mk("TextButton", {
            Position = UDim2.new(x, 0, 0, 0), Size = UDim2.new(0.16, 0, 1, 0), BackgroundColor3 = OFFC,
            Text = text, TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 18,
        }, r)
        mk("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
        return b
    end
    local minus = small("-", 0.46)
    local val = mk("TextLabel", {
        Position = UDim2.new(0.64, 0, 0, 0), Size = UDim2.new(0.2, 0, 1, 0), BackgroundTransparency = 1,
        TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 13, Text = "",
    }, r)
    local plus = small("+", 0.85)
    local function refresh() val.Text = tostring(S[key]) end
    local function change(d)
        S[key] = math.clamp(math.floor((S[key] + d) * 100 + 0.5) / 100, lo, hi)
        refresh()
        saveCfg()
    end
    refresh()
    conn(minus.Activated, function() change(-stepSize) end)
    conn(plus.Activated, function() change(stepSize) end)
end

-- Start / stop + status
local startBtn = addButton("START", function() setRunning(not running) end, GREEN)
refreshStart = function()
    startBtn.Text = running and "STOP" or "START"
    startBtn.BackgroundColor3 = running and RED or GREEN
    bubbleStroke.Color = running and GREEN or ACCENT
end

local statusLabel = addLabel(92)

addToggle("Auto Cast", "autoCast")
addToggle("Auto Shake", "autoShake")
addToggle("Auto Reel", "autoReel")
addToggle("Anti-AFK", "antiAfk")
addToggle("Humanize timing", "humanize")

-- Reel
addToggle("Auto-detect reel UI", "autoDetect")
local infoLabel = addLabel(76)
addButton("Detect reel now", function()
    local z, f = findCandidates(os.clock(), true)
    if z then
        status = string.format("Found %d zone / %d fish candidates", #z, #f)
        dlog(status)
        for _, o in ipairs(z) do dlog("  zone? " .. describeObj(o)) end
        for _, o in ipairs(f) do dlog("  fish? " .. describeObj(o)) end
    else
        status = "No zone + fish pair on screen"
    end
end, ACCENT)
local backendBtn = addButton("", function()
    S.backend = S.backend % #BACKENDS + 1
    S.backendOk = false
    saveCfg()
end)
addButton("Manual: pick zone (then tap it)", function() startPick("bar") end)
addButton("Manual: pick fish (then tap it)", function() startPick("fish") end)
addButton("Manual: next candidate", nextCandidate)
addButton("Manual: clear picks", function() S.barPath, S.fishPath = nil, nil saveCfg() end)

addStepper("Reel strength", "kp", 1, 2, 15)
addStepper("Cast hold (s)", "castHold", 0.1, 0.1, 3)
addStepper("Recast delay (s)", "recastDelay", 0.25, 0, 10)
addStepper("Recast timeout (s)", "recastTimeout", 5, 10, 90)
addStepper("Tap Y adjust (px)", "tapYAdjust", 4, -100, 100)
local shakeBtn = addButton("", function()
    S.shakeMode = S.shakeMode % 3 + 1
    saveCfg()
end)

-- Tools
addButton("Copy report", function()
    output(buildReport())
    status = "Report copied" .. (setclipboard and "" or " (console only)")
end, ACCENT)
addButton("Dump visible GUI", dumpGui)
local rlogBtn = addButton("", function() setRemoteLog(not rlog.on) end)
addButton("Copy remote log", function()
    output(remoteLogText())
    status = "Remote log copied"
end)

local rodRow = mk("Frame", { Size = UDim2.new(1, -4, 0, 40), LayoutOrder = nextOrder(), BackgroundTransparency = 1 }, body)
local rodBox = mk("TextBox", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = PANEL, TextColor3 = TEXT,
    PlaceholderText = "Rod name (empty = any Tool with 'rod')",
    PlaceholderColor3 = Color3.fromRGB(140, 145, 160), Text = S.rodName, ClearTextOnFocus = false,
    Font = Enum.Font.Gotham, TextSize = 12,
}, rodRow)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, rodBox)
conn(rodBox.FocusLost, function() S.rodName = rodBox.Text saveCfg() end)

-- Window behaviour
makeDraggable(titleBar, win)
makeDraggable(bubble, bubble, function()
    win.Position = clampToScreen(win, bubble.AbsolutePosition.X, bubble.AbsolutePosition.Y)
    bubble.Visible = false
    win.Visible = true
end)
conn(btnMin.Activated, function()
    bubble.Position = clampToScreen(bubble, win.AbsolutePosition.X, win.AbsolutePosition.Y)
    win.Visible = false
    bubble.Visible = true
end)

local function describePath(path, which)
    if not path then return "not set" end
    local obj = resolvePath(path)
    local extra = (pick.target == which and #pick.list > 0) and string.format(" [%d/%d]", pick.idx, #pick.list) or ""
    if not obj then return "saved, not on screen now" .. extra end
    return string.format("%s (%s) %.0fx%.0f%s", obj.Name, obj.ClassName, obj.AbsoluteSize.X, obj.AbsoluteSize.Y, extra)
end

local function reelInfo()
    local lines = {}
    if R.active and R.bar and R.fish then
        lines[1] = string.format("Zone: %s (%s) %.0fx%.0f", R.bar.Name, R.bar.ClassName, R.bar.AbsoluteSize.X, R.bar.AbsoluteSize.Y)
        lines[2] = string.format("Fish: %s (%s) %.0fx%.0f", R.fish.Name, R.fish.ClassName, R.fish.AbsoluteSize.X, R.fish.AbsoluteSize.Y)
    elseif R.active then
        lines[1] = string.format("Self-test: %d zone / %d fish candidates", #R.zc, #R.fc)
    elseif S.autoDetect then
        lines[1] = "Auto-detect: waiting for the reel UI to appear"
    else
        lines[1] = "Manual zone: " .. describePath(S.barPath, "bar")
        lines[2] = "Manual fish: " .. describePath(S.fishPath, "fish")
    end
    if pick.armed then lines[#lines + 1] = ">> TAP the " .. pick.target .. " on screen now" end
    return table.concat(lines, "\n")
end

task.spawn(function()
    while alive do
        pcall(function()
            if pick.armed and os.clock() > pick.deadline then pick.armed = false end
            statusLabel.Text = string.format("Status: %s\nCasts %d  Shakes %d  Reels %d\n%s",
                status, stats.casts, stats.shakes, stats.reels, reelDebug)
            infoLabel.Text = reelInfo()
            local modes = { "Shake: signal + tap", "Shake: tap only", "Shake: signal only" }
            shakeBtn.Text = modes[S.shakeMode] or modes[1]
            backendBtn.Text = "Input: " .. BACKENDS[S.backend].name .. (S.backendOk and " [verified]" or " [auto-test]")
            rlogBtn.Text = "Remote log: " .. (rlog.on and "ON" or "OFF")
        end)
        task.wait(0.2)
    end
end)
refreshStart()

-- Anti-AFK
conn(player.Idled, function()
    if not S.antiAfk then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

---------------------------------------------------------------------
-- Unload
---------------------------------------------------------------------
local function Unload()
    alive = false
    running = false
    rlog.on = false
    spoofHeld = false
    pressUp()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    if sg then pcall(function() sg:Destroy() end) end
    if getgenv then getgenv().NoirFisherUnload = nil end
end
conn(btnClose.Activated, Unload)
if getgenv then getgenv().NoirFisherUnload = Unload end

print("[NoirFisher v3.0] loaded. Press START, then fish. If the reel fails, use 'Copy report' while the reel bar is on screen.")
