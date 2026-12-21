--[[
  Noir Fisher
  Auto equip rod / cast / shake / reel for the fishing mode of "Noir Voice-Chat CZ/SK" (Fisch-style).

  UI (mobile first):
    - drag the title bar to move the window
    - "-" collapses the window into a small draggable bubble; tap the bubble to open it again
    - "X" stops everything and unloads the script

  What is verified and what is not:
    - SHAKE: found as a visible GuiButton whose text is "SHAKE" (taken from your screenshot).
    - Reel bar / fish icon: the GUI paths of this game are UNKNOWN to me. Use the "Pick" buttons:
      press "Pick bar", then tap the bar on screen while the reel minigame is visible.
      Paths are saved to NoirFisher_cfg.json if your executor has writefile.
    - Cast hold time, recast timeout, deadzone and hold direction are UNCALIBRATED defaults.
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
local SAVE_FILE = "NoirFisher_cfg.json"

---------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------
local DEFAULTS = {
    autoCast = true,
    autoShake = true,
    autoReel = true,
    antiAfk = true,
    holdMovesRight = true, -- UNVERIFIED: does holding move the reel bar to the right?
    useTouch = false,      -- false = VIM mouse events, true = VIM touch events (UNVERIFIED on your executor)
    shakeMode = 1,         -- 1 = signal + tap, 2 = tap only, 3 = signal only
    castHold = 0.6,        -- UNCALIBRATED
    recastDelay = 1.5,
    recastTimeout = 25,    -- UNCALIBRATED
    deadzone = 6,          -- UNCALIBRATED, pixels
    tapYAdjust = 0,        -- pixels added to tap Y if taps land off target
    rodName = "",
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

local sg, win, bubble -- UI roots, assigned in the UI section
local running = false
local runId = 0
local status = "Stopped"
local reelDebug = ""
local stats = { casts = 0, shakes = 0, reels = 0 }

local held, heldPos = false, nil

---------------------------------------------------------------------
-- Input injection
---------------------------------------------------------------------
local function inject(down, pos)
    pcall(function()
        if S.useTouch then
            VIM:SendTouchEvent(1, down and 0 or 2, pos.X, pos.Y)
        else
            VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, down, game, 0)
        end
    end)
end

local function pressDown(pos)
    if held then return end
    inject(true, pos)
    held, heldPos = true, pos
end

local function pressUp()
    if not held then return end
    inject(false, heldPos)
    held, heldPos = false, nil
end

local function tap(pos)
    inject(true, pos)
    task.wait(0.04)
    inject(false, pos)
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

-- Screen position for injected taps. AbsolutePosition is assumed to exclude the top inset
-- when the ScreenGui respects it (UNVERIFIED on your device; use "Tap Y adjust" if taps are off).
local function centerOf(obj)
    local screenGui = obj:FindFirstAncestorWhichIsA("ScreenGui")
    local inset = Vector2.new(0, 0)
    if screenGui and not screenGui.IgnoreGuiInset then inset = GuiService:GetGuiInset() end
    local a, s = obj.AbsolutePosition, obj.AbsoluteSize
    return Vector2.new(a.X + s.X / 2 + inset.X, a.Y + s.Y / 2 + inset.Y + S.tapYAdjust)
end

-- Own-UI input tracking, so Pick mode ignores taps on this script's own window.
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

-- A point for casting / holding that is not under this script's own window.
local function safePoint()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
    local cands = { { .5, .5 }, { .5, .3 }, { .3, .5 }, { .7, .5 }, { .5, .7 } }
    for _, c in ipairs(cands) do
        local p = Vector2.new(vp.X * c[1], vp.Y * c[2])
        if not insideOwn(p) then return p end
    end
    return Vector2.new(vp.X * .5, vp.Y * .5)
end

-- Path = list of {n = name, i = index among same-named siblings}, relative to PlayerGui.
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
    for _, step in ipairs(path) do
        if not node then return nil end
        local k, found = 0, nil
        for _, c in ipairs(node:GetChildren()) do
            if c.Name == step.n then
                k += 1
                if k == (step.i or 1) then found = c break end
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
    -- No tool matched the rod filter: if the player holds something, assume it is the rod (UNVERIFIED).
    return equipped ~= nil
end

---------------------------------------------------------------------
-- Shake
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
-- Reel
---------------------------------------------------------------------
local function reelTick()
    if not (S.barPath and S.fishPath) then
        reelDebug = "Reel paths not set: use Pick bar / Pick fish"
        return false
    end
    local bar, fish = resolvePath(S.barPath), resolvePath(S.fishPath)
    if not (bar and fish and isShown(bar) and isShown(fish)) then
        reelDebug = ""
        return false
    end
    local bc = bar.AbsolutePosition.X + bar.AbsoluteSize.X * 0.5
    local fc = fish.AbsolutePosition.X + fish.AbsoluteSize.X * 0.5
    local diff = fc - bc
    local wantHold
    if diff > S.deadzone then
        wantHold = S.holdMovesRight
    elseif diff < -S.deadzone then
        wantHold = not S.holdMovesRight
    end
    if wantHold == true then
        pressDown(safePoint())
    elseif wantHold == false then
        pressUp()
    end
    reelDebug = string.format("fish %+.0fpx from bar center, %s", diff, held and "holding" or "released")
    return true
end

---------------------------------------------------------------------
-- Main state machine
---------------------------------------------------------------------
local needCast, endedAt, castedAt, lastActivity, reeling, lastShake = true, 0, 0, 0, false, 0
local SHAKE_INTERVAL = 0.1

local function cast()
    if not ensureRod() then
        status = "No rod found (set Rod name)"
        return false
    end
    status = "Casting"
    local p = safePoint()
    pressDown(p)
    task.wait(S.castHold)
    pressUp()
    stats.casts += 1
    return true
end

local function step()
    local now = os.clock()

    if S.autoReel and reelTick() then
        reeling = true
        lastActivity = now
        status = "Reeling"
        return
    end
    if reeling then
        reeling = false
        pressUp()
        stats.reels += 1
        needCast, endedAt = true, now
    end
    if held then pressUp() end

    if S.autoShake and now - lastShake >= SHAKE_INTERVAL then
        local b = findShake(now)
        if b then
            activateShake(b)
            lastShake, lastActivity = now, now
            stats.shakes += 1
            status = "Shaking"
            return
        end
    end

    if S.autoCast then
        if needCast then
            if now - endedAt >= S.recastDelay then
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
                needCast, endedAt = true, now - S.recastDelay
            end
        end
    else
        status = "Idle (auto cast off)"
    end
end

local refreshStart -- assigned in the UI section

local function mainLoop(id)
    needCast, endedAt, reeling = true, 0, false
    castedAt, lastActivity = os.clock(), os.clock()
    while alive and running and id == runId do
        local ok, err = pcall(step)
        if not ok then
            status = "Error: " .. tostring(err)
            task.wait(0.5)
        end
        task.wait()
    end
    pressUp()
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
-- Pick tool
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
    local out = table.concat(lines, "\n")
    print(out)
    if setclipboard then pcall(setclipboard, out) end
    status = string.format("Dumped %d GUI objects%s", #lines, setclipboard and " (clipboard)" or " (console)")
end

---------------------------------------------------------------------
-- UI
---------------------------------------------------------------------
local BG = Color3.fromRGB(18, 20, 28)
local PANEL = Color3.fromRGB(30, 34, 48)
local ACCENT = Color3.fromRGB(80, 120, 255)
local GREEN = Color3.fromRGB(46, 160, 90)
local RED = Color3.fromRGB(190, 60, 60)
local OFFC = Color3.fromRGB(62, 66, 84)
local TEXT = Color3.fromRGB(235, 238, 245)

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
local W, H = 250, math.min(350, vp.Y - 20)

win = mk("Frame", {
    Name = "Window", Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset(10, 10),
    BackgroundColor3 = BG, BorderSizePixel = 0, Active = true,
}, sg)
mk("UICorner", { CornerRadius = UDim.new(0, 10) }, win)
mk("UIStroke", { Color = ACCENT, Thickness = 1 }, win)

local titleBar = mk("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = PANEL, BorderSizePixel = 0, Active = true }, win)
mk("UICorner", { CornerRadius = UDim.new(0, 10) }, titleBar)
mk("TextLabel", {
    Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
    Text = "Noir Fisher", TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local btnMin = mk("TextButton", {
    Size = UDim2.fromOffset(34, 28), Position = UDim2.new(1, -78, 0, 4), BackgroundColor3 = OFFC,
    Text = "-", TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 18,
}, titleBar)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, btnMin)
local btnClose = mk("TextButton", {
    Size = UDim2.fromOffset(34, 28), Position = UDim2.new(1, -40, 0, 4), BackgroundColor3 = RED,
    Text = "X", TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 15,
}, titleBar)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, btnClose)

bubble = mk("TextButton", {
    Name = "Bubble", Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(10, 10),
    BackgroundColor3 = BG, Text = "N", TextColor3 = TEXT, Font = Enum.Font.GothamBlack, TextSize = 22,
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
    return mk("TextLabel", {
        Size = UDim2.new(1, -4, 0, h), LayoutOrder = nextOrder(), BackgroundColor3 = PANEL,
        TextColor3 = TEXT, Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "",
    }, body)
end

local function addButton(text, fn, color)
    local b = mk("TextButton", {
        Size = UDim2.new(1, -4, 0, 36), LayoutOrder = nextOrder(), BackgroundColor3 = color or OFFC,
        Text = text, TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 14,
    }, body)
    mk("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
    conn(b.Activated, function()
        local ok, e = pcall(fn)
        if not ok then status = "Error: " .. tostring(e) end
    end)
    return b
end

local function addToggle(label, key)
    local b = mk("TextButton", {
        Size = UDim2.new(1, -4, 0, 36), LayoutOrder = nextOrder(), BackgroundColor3 = OFFC,
        TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false, Text = "",
    }, body)
    mk("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
    local function refresh()
        b.Text = label .. ": " .. (S[key] and "ON" or "OFF")
        b.BackgroundColor3 = S[key] and GREEN or OFFC
    end
    refresh()
    conn(b.Activated, function() S[key] = not S[key] refresh() saveCfg() end)
end

local function addStepper(label, key, stepSize, lo, hi)
    local r = mk("Frame", { Size = UDim2.new(1, -4, 0, 36), LayoutOrder = nextOrder(), BackgroundTransparency = 1 }, body)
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

-- Start / stop
local startBtn = addButton("START", function() setRunning(not running) end, GREEN)
refreshStart = function()
    startBtn.Text = running and "STOP" or "START"
    startBtn.BackgroundColor3 = running and RED or GREEN
    bubbleStroke.Color = running and GREEN or ACCENT
end

local statusLabel = addLabel(58)

addToggle("Auto Cast", "autoCast")
addToggle("Auto Shake", "autoShake")
addToggle("Auto Reel", "autoReel")
addToggle("Anti-AFK", "antiAfk")

local infoLabel = addLabel(74)
addButton("Pick bar (then tap it)", function() startPick("bar") end, ACCENT)
addButton("Pick fish (then tap it)", function() startPick("fish") end, ACCENT)
addButton("Next candidate", nextCandidate)
addButton("Clear picks", function() S.barPath, S.fishPath = nil, nil saveCfg() end)
addButton("Dump visible GUI", dumpGui)

addToggle("Hold moves bar right", "holdMovesRight")
addToggle("Touch input", "useTouch")
local shakeBtn = addButton("", function()
    S.shakeMode = S.shakeMode % 3 + 1
    saveCfg()
end)
addStepper("Cast hold (s)", "castHold", 0.1, 0.1, 3)
addStepper("Recast delay (s)", "recastDelay", 0.25, 0, 10)
addStepper("Recast timeout (s)", "recastTimeout", 5, 10, 90)
addStepper("Deadzone (px)", "deadzone", 2, 0, 60)
addStepper("Tap Y adjust (px)", "tapYAdjust", 4, -100, 100)

local rodRow = mk("Frame", { Size = UDim2.new(1, -4, 0, 36), LayoutOrder = nextOrder(), BackgroundTransparency = 1 }, body)
local rodBox = mk("TextBox", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = PANEL, TextColor3 = TEXT, PlaceholderText = "Rod name (empty = any Tool with 'rod')",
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

local function describe(path, which)
    if not path then return "not set" end
    local obj = resolvePath(path)
    local extra = (pick.target == which and #pick.list > 0) and string.format(" [%d/%d]", pick.idx, #pick.list) or ""
    if not obj then return "saved, not on screen now" .. extra end
    return string.format("%s (%s) %.0fx%.0f%s", obj.Name, obj.ClassName, obj.AbsoluteSize.X, obj.AbsoluteSize.Y, extra)
end

task.spawn(function()
    while alive do
        pcall(function()
            if pick.armed and os.clock() > pick.deadline then pick.armed = false end
            statusLabel.Text = string.format("Status: %s\nCasts %d  Shakes %d  Reels %d\n%s",
                status, stats.casts, stats.shakes, stats.reels, reelDebug)
            local info = "Bar: " .. describe(S.barPath, "bar") .. "\nFish: " .. describe(S.fishPath, "fish")
            if pick.armed then info = info .. "\n>> TAP the " .. pick.target .. " on screen now" end
            infoLabel.Text = info
            local modes = { "Shake: signal + tap", "Shake: tap only", "Shake: signal only" }
            shakeBtn.Text = modes[S.shakeMode] or modes[1]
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
    pressUp()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    if sg then pcall(function() sg:Destroy() end) end
    if getgenv then getgenv().NoirFisherUnload = nil end
end
conn(btnClose.Activated, Unload)
if getgenv then getgenv().NoirFisherUnload = Unload end

print("[NoirFisher] loaded. Pick the reel bar and fish first, then press START.")
