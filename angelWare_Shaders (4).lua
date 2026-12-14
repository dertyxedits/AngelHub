--[[
    ☁ angelWare Shaders v5 ☁
    Loading screen • winged draggable button • presets • time • effects
    + tab: Extras / Configs (create, save, load, delete, import, export) / Startup (auto-load, auto execute, silent) / UI
    Every slider & toggle has its own ↺ reset button.
    Toggle: tap the winged orb  |  RightShift

    Optional (set BEFORE running this script):
        getgenv().angelWareSilent = true   -- force silent execute
]]

local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS          = game:GetService("UserInputService")
local RunService   = game:GetService("RunService")
local Lighting     = game:GetService("Lighting")
local CoreGui      = game:GetService("CoreGui")
local HttpService  = game:GetService("HttpService")
local Debris       = game:GetService("Debris")
local lp           = Players.LocalPlayer
local function cam() return workspace.CurrentCamera end

local genv = (getgenv and getgenv()) or _G
if genv.__awDestroy then pcall(genv.__awDestroy) end

---------------------------------------------------------------- parent
local function getParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and ui then return ui end
    ok = pcall(function() local f = Instance.new("Folder") f.Parent = CoreGui f:Destroy() end)
    if ok then return CoreGui end
    return lp:WaitForChild("PlayerGui")
end
local parent = getParent()
for _, p in ipairs({parent, lp:FindFirstChild("PlayerGui")}) do
    if p then local o = p:FindFirstChild("angelWareShaders") if o then o:Destroy() end end
end
for _, n in ipairs({"AW_CC","AW_Bloom","AW_Sun","AW_Blur","AW_DOF","AW_Atmo"}) do
    local o = Lighting:FindFirstChild(n) if o then o:Destroy() end
end

---------------------------------------------------------------- helpers
local WHITE  = Color3.new(1, 1, 1)
local C = {card = Color3.fromRGB(26,22,46), card2 = Color3.fromRGB(40,33,70), muted = Color3.fromRGB(150,142,190)}
local DEFAULT_ACCENT = Color3.fromRGB(170,140,255)
local ACCENT = DEFAULT_ACCENT
local accentItems = {}
local MOBILE = UIS.TouchEnabled
local ROW = MOBILE and 44 or 38
local RB  = MOBILE and 30 or 26
local WIN_W, WIN_H = 420, 510

local function tw(o, props, t, style, dir)
    local tween = TweenService:Create(o, TweenInfo.new(t or 0.3, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tween:Play()
    return tween
end
local function new(class, props, kids)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    return o
end
local function corner(r) return new("UICorner", {CornerRadius = UDim.new(0, r)}) end
local function R(a, b) return a + math.random() * (b - a) end
local function accent(inst, prop, fn) table.insert(accentItems, {inst, prop, fn}); inst[prop] = fn and fn(ACCENT) or ACCENT end
local function setAccent(c)
    ACCENT = c
    for _, a in ipairs(accentItems) do if a[1].Parent then a[1][a[2]] = a[3] and a[3](c) or c end end
end
local function gradA(c) return ColorSequence.new(c:Lerp(WHITE, 0.4), c) end
local function gradB(c) return ColorSequence.new(c, c:Lerp(Color3.fromRGB(255,160,230), 0.55)) end
local function arr(c) return {c.R, c.G, c.B} end
local function col(a) return Color3.new(a[1], a[2], a[3]) end
local function rgb(r, g, b) return arr(Color3.fromRGB(r, g, b)) end

local conns = {}
local function connect(sig, fn) local c = sig:Connect(fn) table.insert(conns, c) return c end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function isMove(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

---------------------------------------------------------------- settings + config storage
local ROOT, CFG = "angelWareShaders", "angelWareShaders/configs"
local hasFS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
    and type(isfolder) == "function" and type(makefolder) == "function" and type(listfiles) == "function" and type(delfile) == "function"
local mem = genv.__awMem or {settings = nil, configs = {}}
genv.__awMem = mem
if hasFS then pcall(function()
    if not isfolder(ROOT) then makefolder(ROOT) end
    if not isfolder(CFG) then makefolder(CFG) end
end) end

local settings = {autoload = "", autoloadOn = false, silent = false, hideOrb = false, autoexec = false, url = "", favs = {}}
local function saveSettings()
    local ok, js = pcall(HttpService.JSONEncode, HttpService, settings)
    if not ok then return end
    if hasFS then pcall(writefile, ROOT .. "/settings.json", js) else mem.settings = js end
end
do
    local raw
    if hasFS then pcall(function() if isfile(ROOT .. "/settings.json") then raw = readfile(ROOT .. "/settings.json") end end) else raw = mem.settings end
    if raw then
        local ok, t = pcall(HttpService.JSONDecode, HttpService, raw)
        if ok and type(t) == "table" then for k, v in pairs(t) do if settings[k] ~= nil then settings[k] = v end end end
    end
    if genv.angelWareSilent ~= nil then settings.silent = genv.angelWareSilent and true or false end
end

local function cleanName(n)
    n = tostring(n or ""):gsub("[^%w%-_ ]", "")
    n = n:sub(1, 24)
    n = n:gsub("^%s+", "")
    n = n:gsub("%s+$", "")
    return n
end
local function listConfigs()
    local out = {}
    if hasFS then
        local ok, files = pcall(listfiles, CFG)
        if ok and type(files) == "table" then
            for _, p in ipairs(files) do local n = tostring(p):match("([^/\\]+)%.json$") if n then table.insert(out, n) end end
        end
    else
        for n in pairs(mem.configs) do table.insert(out, n) end
    end
    table.sort(out, function(a, b) return a:lower() < b:lower() end)
    return out
end
local function writeConfig(name, json)
    if hasFS then return (pcall(writefile, CFG .. "/" .. name .. ".json", json)) end
    mem.configs[name] = json
    return true
end
local function readConfig(name)
    if hasFS then
        local ok, r = pcall(readfile, CFG .. "/" .. name .. ".json")
        return ok and r or nil
    end
    return mem.configs[name]
end
local function deleteConfig(name)
    if hasFS then pcall(delfile, CFG .. "/" .. name .. ".json") else mem.configs[name] = nil end
end

---------------------------------------------------------------- lighting effects
local cc    = new("ColorCorrectionEffect", {Name = "AW_CC", Parent = Lighting})
local bloom = new("BloomEffect", {Name = "AW_Bloom", Intensity = 0, Size = 24, Threshold = 2, Parent = Lighting})
local sun   = new("SunRaysEffect", {Name = "AW_Sun", Intensity = 0, Spread = 0.5, Parent = Lighting})
local blur  = new("BlurEffect", {Name = "AW_Blur", Size = 0, Parent = Lighting})
local dof   = new("DepthOfFieldEffect", {Name = "AW_DOF", FarIntensity = 0, FocusDistance = 60, InFocusRadius = 40, NearIntensity = 0, Parent = Lighting})
local atmo  = new("Atmosphere", {Name = "AW_Atmo", Density = 0.3, Offset = 0.25, Color = Color3.fromRGB(199,199,199), Decay = Color3.fromRGB(106,112,125), Glare = 0, Haze = 0, Parent = Lighting})

local original = {
    Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, Exposure = Lighting.ExposureCompensation,
    Ambient = Lighting.Ambient, Outdoor = Lighting.OutdoorAmbient, FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows, FOV = cam().FieldOfView,
}
local state = {frozen = false, frozenTime = Lighting.ClockTime, lapse = false, lapseSpeed = 0.5, fullbright = false,
    nofog = false, rainbowAmb = false, rainbowUI = false, feathers = true, fov = nil,
    fxOn = true, fxInt = 1, fxList = {}, fxName = "", nv = 0, wingsOn = true, pstr = 1, presetName = "None", wind = 0, snap = true, min = false, trans = "Fade", cycle = false, cycleEvery = 12}

---------------------------------------------------------------- GUI root
local gui = new("ScreenGui", {Name = "angelWareShaders", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 999})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
gui.Parent = parent
RunService.RenderStepped:Wait()

local wingSets, shimmers = {}, {}

-- Wings: 6 feathers a side, fanned from the centre. Rotation pivots on the AnchorPoint (inner end).
local function buildWings(par, cx, cy, len, thick, gap, z, loadingMode)
    local set = {list = {}, u = loadingMode and 0 or 1, auto = loadingMode, parent = par}
    local ang  = {40, 28, 16, 4, -8, -20}
    local lens = {1, 0.95, 0.88, 0.8, 0.7, 0.58}
    for side = 1, 2 do
        local isL = side == 1
        for i = 1, 6 do
            local f = new("Frame", {
                Size = UDim2.fromOffset(len * lens[i], thick), AnchorPoint = Vector2.new(isL and 1 or 0, 0.5),
                Position = UDim2.new(cx.Scale, cx.Offset + (isL and -gap or gap), cy.Scale, cy.Offset + (i - 3) * thick * 0.3),
                BackgroundColor3 = WHITE, BackgroundTransparency = 0.02 + i * 0.035, BorderSizePixel = 0, ZIndex = z, Parent = par}, {corner(thick)})
            new("UIGradient", {Color = ColorSequence.new(WHITE, Color3.fromRGB(190,170,255)), Rotation = isL and 180 or 0, Parent = f})
            table.insert(set.list, {f = f, base = ang[i], left = isL, i = i})
        end
    end
    function set.update(t, amp, speed, dt)
        if set.auto then set.u = math.min(1, set.u + dt * 0.9) end
        local e = 1 - (1 - set.u) ^ 3
        for _, w in ipairs(set.list) do
            local a = w.base * e + math.sin(t * speed - w.i * 0.28) * amp * e * (set.ampMul or 1)
            w.f.Rotation = w.left and a or -a
        end
    end
    table.insert(wingSets, set)
    return set
end

---------------------------------------------------------------- LOADING SCREEN
local TextService = game:GetService("TextService")
local function makeLoading()
    local clock0 = os.clock()
    local vp = gui.AbsoluteSize
    local len = math.clamp(vp.X * 0.30, 90, 170)
    local orbS = len * 0.56
    local cy = 0.36
    local GOLD = Color3.fromRGB(255, 222, 140)

    local ov = new("CanvasGroup", {Name = "Loading", Size = UDim2.fromScale(1,1), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 100, Parent = gui})
    local ovScale = new("UIScale", {Scale = 1, Parent = ov})
    local sky = new("UIGradient", {Rotation = 90, Parent = ov})
    local function setSky(p)
        local function mix(a, b) return a:Lerp(b, p) end
        sky.Color = ColorSequence.new{
            ColorSequenceKeypoint.new(0, mix(Color3.fromRGB(58,42,130), Color3.fromRGB(96,78,200))),
            ColorSequenceKeypoint.new(0.55, mix(Color3.fromRGB(96,64,170), Color3.fromRGB(176,132,236))),
            ColorSequenceKeypoint.new(1, mix(Color3.fromRGB(150,90,170), Color3.fromRGB(255,200,230)))}
    end
    setSky(0)

    -- rising sun disc + soft color ribbons
    local sunD = new("Frame", {Size = UDim2.fromOffset(len * 2, len * 2), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5, cy + 0.55), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = 100, Parent = ov}, {corner(len * 2)})
    new("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(255,244,210), Color3.fromRGB(255,190,150)), Rotation = 90, Parent = sunD})
    tw(sunD, {Position = UDim2.fromScale(0.5, cy)}, 2.2, Enum.EasingStyle.Quint)
    for i = 1, 3 do
        local rb = new("Frame", {Size = UDim2.new(1.4,0,0,len * 0.5), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5, 0.12 + i * 0.1),
            BackgroundColor3 = (i == 2) and Color3.fromRGB(120,230,255) or Color3.fromRGB(255,150,220), BackgroundTransparency = 0.82, Rotation = -8 + i * 6, BorderSizePixel = 0, ZIndex = 100, Parent = ov})
        new("UIGradient", {Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0), NumberSequenceKeypoint.new(1,1)}, Parent = rb})
        TweenService:Create(rb, TweenInfo.new(R(4,7), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Position = UDim2.fromScale(0.5, 0.2 + i * 0.1 + R(-0.04,0.04)), Rotation = 4 + i * 4}):Play()
    end

    -- light rays (grow as the sun rises)
    local S = math.max(vp.X, vp.Y) * 1.7
    local rays = new("Frame", {Size = UDim2.fromOffset(S * 0.3, S * 0.3), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5, cy), BackgroundTransparency = 1, ZIndex = 100, Parent = ov})
    for i = 0, 9 do
        local b = new("Frame", {Size = UDim2.new(0, S * 0.07, 1, 0), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5), Rotation = i * 18,
            BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 100, Parent = rays})
        new("UIGradient", {Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0.84), NumberSequenceKeypoint.new(1,1)}, Parent = b})
    end
    -- twinkling stars
    for _ = 1, 32 do
        local sz = R(2, 4)
        local d = new("Frame", {Size = UDim2.fromOffset(sz, sz), Position = UDim2.fromScale(R(0,1), R(0,0.6)), BackgroundColor3 = WHITE, BackgroundTransparency = R(0.1,0.4), BorderSizePixel = 0, ZIndex = 101, Parent = ov}, {corner(4)})
        TweenService:Create(d, TweenInfo.new(R(0.8,2), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.95}):Play()
    end
    -- parallax cloud layers (far = slow/small, near = fast/big)
    for layer = 1, 3 do
        for _ = 1, 3 do
            local w = R(120, 200) * (0.7 + layer * 0.35)
            local y = R(0.70, 0.96) - (3 - layer) * 0.02
            local c = new("Frame", {Size = UDim2.fromOffset(w, w * 0.27), Position = UDim2.new(R(-0.3,1.0), 0, y, 0), BackgroundColor3 = WHITE,
                BackgroundTransparency = 0.82 - layer * 0.1, BorderSizePixel = 0, ZIndex = 100 + layer, Parent = ov}, {corner(w)})
            TweenService:Create(c, TweenInfo.new(60 - layer * 14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Position = UDim2.new(1.3, 0, y, 0)}):Play()
        end
    end

    -- glow, ripple rings, wings, orb, halo
    local glow = new("Frame", {Size = UDim2.fromOffset(len * 1.1, len * 1.1), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5, cy), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, ZIndex = 101, Parent = ov}, {corner(len)})
    for i = 0, 2 do
        local ring = new("Frame", {Size = UDim2.fromOffset(orbS, orbS), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5, cy), BackgroundTransparency = 1, Visible = false, ZIndex = 103, Parent = ov}, {corner(len * 2)})
        local rs = new("UIStroke", {Thickness = 2, Color = GOLD, Transparency = 0.2, Parent = ring})
        task.delay(1.0 + i * 0.55, function()
            ring.Visible = true
            local info = TweenInfo.new(1.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
            TweenService:Create(ring, info, {Size = UDim2.fromOffset(len * 2, len * 2)}):Play()
            TweenService:Create(rs, info, {Transparency = 1}):Play()
        end)
    end
    local lw = buildWings(ov, UDim.new(0.5,0), UDim.new(cy,0), len, len * 0.17, orbS * 0.5, 102, true)
    local orb = new("Frame", {Size = UDim2.fromOffset(0,0), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5, cy), BackgroundColor3 = WHITE, ZIndex = 104, Parent = ov}, {corner(orbS)})
    new("UIGradient", {Color = ColorSequence.new(WHITE, Color3.fromRGB(190,165,255)), Rotation = 90, Parent = orb})
    local os = new("UIStroke", {Thickness = 3, Color = WHITE, Parent = orb})
    local osg = new("UIGradient", {Color = ColorSequence.new{ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(1, GOLD)}, Parent = os})
    table.insert(shimmers, {g = osg, rot = true})
    new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "☁", TextSize = orbS * 0.55, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(100,68,190), ZIndex = 105, Parent = orb})
    task.delay(0.4, function() tw(orb, {Size = UDim2.fromOffset(orbS, orbS)}, 0.8, Enum.EasingStyle.Back) end)
    local haloBase = UDim2.new(0.5,0,cy,-orbS * 0.72)
    local halo = new("Frame", {Size = UDim2.fromOffset(orbS * 0.85, orbS * 0.22), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,0,cy,-orbS * 0.72 - 140), BackgroundTransparency = 1, ZIndex = 105, Parent = ov}, {corner(12)})
    new("UIStroke", {Thickness = 3.5, Color = GOLD, Parent = halo})
    local haloGlow = new("Frame", {Size = UDim2.fromScale(1.25,1.9), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5), BackgroundTransparency = 1, ZIndex = 104, Parent = halo}, {corner(16)})
    new("UIStroke", {Thickness = 7, Color = GOLD, Transparency = 0.75, Parent = haloGlow})
    task.delay(0.9, function() tw(halo, {Position = haloBase}, 0.8, Enum.EasingStyle.Bounce) end)

    -- progress dots orbiting the orb (light up as it loads)
    local dots, nDots, litCount = {}, 28, 0
    for i = 1, nDots do
        local a = (i - 1) / nDots * math.pi * 2 - math.pi / 2
        local r = orbS * 0.9
        dots[i] = new("Frame", {Size = UDim2.fromOffset(5,5), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5, math.cos(a) * r, cy, math.sin(a) * r),
            BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 104, Parent = ov}, {corner(4)})
    end

    -- title: letter-by-letter bounce reveal
    local ty = math.floor(len * 0.66)
    local tsize = math.clamp(vp.X * 0.075, 24, 40)
    local word = "angelWare Shaders"
    local row = new("Frame", {Size = UDim2.fromOffset(vp.X, tsize + 12), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(0.5,0,cy,ty), BackgroundTransparency = 1, ZIndex = 106, Parent = ov})
    new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = row})
    local letters = {}
    for i = 1, #word do
        local ch = word:sub(i, i)
        local w = tsize * 0.35
        if ch ~= " " then
            local ok, sz = pcall(function() return TextService:GetTextSize(ch, tsize, Enum.Font.GothamBold, Vector2.new(1000,1000)).X end)
            w = ok and sz or tsize * 0.6
        end
        local cell = new("Frame", {Size = UDim2.fromOffset(w, tsize + 12), BackgroundTransparency = 1, ZIndex = 106, Parent = row})
        local lb = new("TextLabel", {Size = UDim2.fromScale(1,1), Position = UDim2.fromOffset(0,34), BackgroundTransparency = 1, Text = ch, Font = Enum.Font.GothamBold, TextSize = tsize,
            TextColor3 = i > 10 and GOLD or WHITE, TextTransparency = 1, ZIndex = 106, Parent = cell})
        new("UIStroke", {Thickness = 2.5, Color = Color3.fromRGB(88,52,160), Transparency = 0.25, Parent = lb})
        table.insert(letters, lb)
    end
    task.spawn(function()
        task.wait(1.0)
        for _, lb in ipairs(letters) do
            tw(lb, {Position = UDim2.fromOffset(0,0), TextTransparency = 0}, 0.5, Enum.EasingStyle.Back)
            task.wait(0.045)
        end
    end)
    local tag = new("TextLabel", {Size = UDim2.fromOffset(vp.X, 18), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(0.5,0,cy,ty + tsize + 14), BackgroundTransparency = 1,
        Text = "d i v i n e   s h a d e r s   f o r   y o u r   w o r l d", Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Color3.fromRGB(255,240,255), TextTransparency = 1, ZIndex = 106, Parent = ov})
    task.delay(1.9, function() tw(tag, {TextTransparency = 0.1}, 0.6) end)

    -- status, progress capsule with shimmer + glowing knob, step log
    local status = new("TextLabel", {Size = UDim2.fromOffset(vp.X, 18), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(0.5,0,cy,ty + tsize + 44), BackgroundTransparency = 1,
        Text = "", Font = Enum.Font.GothamSemibold, TextSize = 13, TextColor3 = WHITE, ZIndex = 106, Parent = ov})
    local bw = math.clamp(vp.X * 0.6, 190, 300)
    local barY = ty + tsize + 70
    local bar = new("Frame", {Size = UDim2.fromOffset(bw, 10), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(0.5,0,cy,barY), BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, ZIndex = 106, Parent = ov},
        {corner(5), new("UIStroke", {Color = WHITE, Transparency = 0.6, Thickness = 1})})
    local fill = new("Frame", {Size = UDim2.fromScale(0,1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 107, Parent = bar}, {corner(5)})
    new("UIGradient", {Color = ColorSequence.new(WHITE, GOLD), Parent = fill})
    local shine = new("Frame", {Size = UDim2.fromOffset(40,14), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0,0,0.5,0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.5, Rotation = 20, BorderSizePixel = 0, ZIndex = 108, Parent = fill})
    TweenService:Create(shine, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1), {Position = UDim2.new(1,0,0.5,0)}):Play()
    local knob = new("Frame", {Size = UDim2.fromOffset(16,16), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0,0.5), BackgroundColor3 = WHITE, ZIndex = 109, Parent = bar},
        {corner(8), new("UIStroke", {Color = GOLD, Thickness = 3})})
    local pct = new("TextLabel", {Size = UDim2.fromOffset(100,16), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(0.5,0,cy,barY + 16), BackgroundTransparency = 1, Text = "0%",
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, ZIndex = 106, Parent = ov})
    local logLbl = {}
    for i = 1, 3 do
        logLbl[i] = new("TextLabel", {Size = UDim2.fromOffset(vp.X, 14), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(0.5,0,cy,barY + 36 + (i - 1) * 14), BackgroundTransparency = 1, Text = "",
            Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextTransparency = 0.25 + i * 0.2, ZIndex = 106, Parent = ov})
    end
    local tip = new("TextLabel", {Size = UDim2.fromOffset(vp.X, 16), AnchorPoint = Vector2.new(0.5,1), Position = UDim2.new(0.5,0,1,-18), BackgroundTransparency = 1, Text = "",
        Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = WHITE, ZIndex = 130, Parent = ov})
    local flashF = new("Frame", {Size = UDim2.fromScale(1,1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 140, Parent = ov})

    -- main animation loop
    local baseStatus, target, shown, t = "", 0, 0, 0
    task.spawn(function()
        while ov.Parent do
            local dt = RunService.RenderStepped:Wait()
            t += dt
            setSky(math.clamp(t / 1.8, 0, 1))
            local rp = math.clamp(t / 1.5, 0, 1)
            rays.Size = UDim2.fromOffset(S * (0.3 + 0.7 * rp), S * (0.3 + 0.7 * rp))
            rays.Rotation = t * 6
            glow.BackgroundTransparency = 0.8 + math.sin(t * 3) * 0.08
            if t > 1.8 then halo.Position = UDim2.new(0.5, 0, cy, -orbS * 0.72 + math.sin(t * 2) * 3) end
            shown += (target - shown) * math.min(1, dt * 6)
            fill.Size = UDim2.fromScale(shown, 1)
            knob.Position = UDim2.fromScale(shown, 0.5)
            pct.Text = math.floor(shown * 100 + 0.5) .. "%"
            local lit = math.floor(shown * nDots + 0.5)
            if lit > litCount then
                for i = litCount + 1, lit do tw(dots[i], {BackgroundTransparency = 0, BackgroundColor3 = GOLD, Size = UDim2.fromOffset(8,8)}, 0.25, Enum.EasingStyle.Back) end
                litCount = lit
            end
            status.Text = baseStatus .. string.rep(".", math.floor(t * 3) % 4)
        end
    end)
    -- drifting feathers + rising gold sparkles
    task.spawn(function()
        while ov.Parent do
            local x = math.random()
            local f = new("Frame", {Size = UDim2.fromOffset(6, math.random(12,18)), Position = UDim2.new(x,0,-0.05,0), Rotation = math.random(-60,60), BackgroundColor3 = WHITE, BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 102, Parent = ov}, {corner(6)})
            local d = math.random(45, 80) / 10
            tw(f, {Position = UDim2.new(x + R(-0.1,0.1), 0, 1.05, 0), Rotation = f.Rotation + math.random(-200,200), BackgroundTransparency = 1}, d, Enum.EasingStyle.Sine)
            Debris:AddItem(f, d + 0.1)
            local r = math.random(3, 6)
            local s = new("Frame", {Size = UDim2.fromOffset(r, r), Position = UDim2.new(math.random(), 0, 1, 0), BackgroundColor3 = GOLD, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 101, Parent = ov}, {corner(3)})
            local d2 = math.random(25, 45) / 10
            tw(s, {Position = UDim2.new(s.Position.X.Scale, 0, -0.05, 0), BackgroundTransparency = 1}, d2, Enum.EasingStyle.Linear)
            Debris:AddItem(s, d2 + 0.1)
            task.wait(0.14)
        end
    end)
    -- shooting stars
    task.spawn(function()
        while ov.Parent do
            task.wait(R(1.2, 2.6))
            local x, y = R(0.5, 1.0), R(0, 0.3)
            local m = new("Frame", {Size = UDim2.fromOffset(R(50,90), 2), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(x, y), Rotation = -28, BackgroundColor3 = WHITE, BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 102, Parent = ov})
            tw(m, {Position = UDim2.fromScale(x - 0.5, y + 0.3), BackgroundTransparency = 1}, 0.8, Enum.EasingStyle.Quad)
            Debris:AddItem(m, 0.9)
        end
    end)
    task.spawn(function()
        local tips = {"Tap the winged orb to open the menu", "88 presets with live weather + 6 transitions", "Every slider has its own Reset button", "Save your favorite look as a config", "Star ★ presets to find them fast"}
        local i = 1
        while ov.Parent do
            tip.Text = tips[i]
            tip.TextTransparency = 1
            tw(tip, {TextTransparency = 0.15}, 0.4)
            task.wait(1.5)
            i = i % #tips + 1
        end
    end)

    local function burst()
        for i = 1, 30 do
            local a = i / 30 * math.pi * 2
            local d = R(0.25, 0.6)
            local s = math.random(4, 9)
            local p = new("Frame", {Size = UDim2.fromOffset(s,s), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5, cy), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 125, Parent = ov}, {corner(9)})
            tw(p, {Position = UDim2.fromScale(0.5 + math.cos(a) * d * 0.7, cy + math.sin(a) * d), BackgroundTransparency = 1}, 0.9)
        end
    end

    local L = {t0 = clock0}
    local log = {}
    function L.set(p, txt)
        if baseStatus ~= "" and baseStatus ~= txt then
            table.insert(log, 1, "✓  " .. baseStatus)
            for i = 1, 3 do logLbl[i].Text = log[i] or "" end
        end
        baseStatus = txt
        target = p
    end
    function L.finish()
        lw.ampMul = 3
        for _, w in ipairs(lw.list) do
            local pos = w.f.Position
            tw(w.f, {Position = UDim2.new(pos.X.Scale, pos.X.Offset + (w.left and -320 or 320), pos.Y.Scale, pos.Y.Offset - 40), BackgroundTransparency = 1}, 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        end
        for i, lb in ipairs(letters) do
            task.delay(i * 0.02, function() tw(lb, {Position = UDim2.fromOffset(0,-30), TextTransparency = 1}, 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end)
        end
        burst()
        tw(flashF, {BackgroundTransparency = 0.15}, 0.45)
        task.delay(0.5, function()
            tw(flashF, {BackgroundTransparency = 0}, 0.3)
            tw(ovScale, {Scale = 2.2}, 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            tw(ov, {GroupTransparency = 1}, 0.8)
        end)
        Debris:AddItem(ov, 1.9)
    end
    return L
end

local silent = settings.silent
local L = (not silent) and makeLoading() or nil
local function step(p, txt) if L then L.set(p, txt) task.wait(0.3) end end
step(0.1, "Summoning wings…")

---------------------------------------------------------------- window shell
local winScale = new("UIScale", {Scale = 0})
local win = new("Frame", {Name = "Window", Size = UDim2.fromOffset(WIN_W, WIN_H), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromOffset(400, 300),
    BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, Parent = gui}, {corner(22), winScale})
local bgGrad = new("UIGradient", {Color = ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(30,22,56)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(14,12,28)), ColorSequenceKeypoint.new(1, Color3.fromRGB(32,18,50))}, Rotation = 45, Parent = win})
local stroke = new("UIStroke", {Thickness = 2, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = win})
local strokeGrad = new("UIGradient", {Color = ColorSequence.new{ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(170,140,255)), ColorSequenceKeypoint.new(1, WHITE)}, Parent = stroke})

-- wings + halo that frame the open window (sit behind it, synced every frame)
local rig = new("Frame", {Name = "WingRig", Size = UDim2.fromOffset(WIN_W, WIN_H), AnchorPoint = Vector2.new(0.5,0.5), Position = win.Position, BackgroundTransparency = 1, ZIndex = 0, Visible = false, Parent = gui})
local rigScale = new("UIScale", {Scale = 0, Parent = rig})
local rigWings = buildWings(rig, UDim.new(0.5,0), UDim.new(0.3,0), 150, 34, WIN_W / 2 - 10, 0, true)
local rigHalo = new("Frame", {Size = UDim2.fromOffset(110,26), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,0,0,-6), BackgroundTransparency = 1, ZIndex = 0, Parent = rig}, {corner(13)})
new("UIStroke", {Thickness = 4, Color = Color3.fromRGB(255,225,150), Parent = rigHalo})

local openVal = new("NumberValue", {Value = 0})
local uiMul = 1
local function baseScale()
    local vp = gui.AbsoluteSize
    if vp.X < 10 then return 1 end
    return math.clamp(math.min((vp.X - 16) / WIN_W, (vp.Y - 16) / WIN_H, 1.15), 0.4, 1.15)
end
local function applyScale() winScale.Scale = openVal.Value * baseScale() * uiMul end
connect(openVal.Changed, applyScale)

local function clampPos(t, p)
    local vp = gui.AbsoluteSize
    local hw, hh = t.AbsoluteSize.X / 2, t.AbsoluteSize.Y / 2
    return Vector2.new(math.clamp(p.X, math.min(hw, vp.X / 2), math.max(vp.X - hw, vp.X / 2)),
                       math.clamp(p.Y, math.min(hh, vp.Y / 2), math.max(vp.Y - hh, vp.Y / 2)))
end
local function reclamp(t)
    local p = clampPos(t, Vector2.new(t.Position.X.Offset, t.Position.Y.Offset))
    t.Position = UDim2.fromOffset(p.X, p.Y)
end

local function draggable(handle, target, onClick, onDrop)
    local dragging, moved, startIn, startPos = false, false, nil, nil
    connect(handle.InputBegan, function(i)
        if isPress(i) then
            dragging, moved = true, false
            startIn = i.Position
            startPos = Vector2.new(target.Position.X.Offset, target.Position.Y.Offset)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and isMove(i) then
            local d = i.Position - startIn
            if d.Magnitude > (MOBILE and 10 or 5) then moved = true end
            if moved then
                local p = clampPos(target, startPos + Vector2.new(d.X, d.Y))
                target.Position = UDim2.fromOffset(p.X, p.Y)
            end
        end
    end)
    connect(UIS.InputEnded, function(i)
        if dragging and isPress(i) then
            dragging = false
            if not moved and onClick then onClick() elseif moved and onDrop then onDrop() end
        end
    end)
end

-- falling feathers (window background)
local featherLayer = new("Frame", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, ZIndex = 1, Parent = win})
local function spawnFeather(delay)
    task.spawn(function()
        task.wait(delay)
        while gui.Parent do
            if state.feathers and win.Visible then
                local f = new("Frame", {Size = UDim2.fromOffset(math.random(5,9), math.random(10,16)), BackgroundColor3 = WHITE, BackgroundTransparency = 0.78,
                    Position = UDim2.new(math.random(), 0, 0, -20), Rotation = math.random(-60,60), BorderSizePixel = 0, Parent = featherLayer}, {corner(8)})
                local t = math.random(40, 80) / 10
                tw(f, {Position = UDim2.new(f.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1, 20), Rotation = f.Rotation + math.random(-120,120), BackgroundTransparency = 1}, t, Enum.EasingStyle.Sine)
                Debris:AddItem(f, t + 0.1)
            end
            task.wait(math.random(4, 9) / 10)
        end
    end)
end
spawnFeather(0) spawnFeather(0.3)

-- header
local top = new("Frame", {Size = UDim2.new(1,0,0,56), BackgroundTransparency = 1, ZIndex = 2, Parent = win})
local dragHandle = new("TextButton", {Size = UDim2.new(1,-60,1,0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2, Parent = top})
local badge = new("Frame", {Size = UDim2.fromOffset(36,36), Position = UDim2.fromOffset(14,10), BackgroundColor3 = WHITE, ZIndex = 3, Parent = top}, {corner(12)})
accent(new("UIGradient", {Rotation = 45, Parent = badge}), "Color", gradA)
new("UIStroke", {Color = WHITE, Transparency = 0.6, Thickness = 1, Parent = badge})
new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "☁", TextSize = 20, Font = Enum.Font.GothamBold, TextColor3 = WHITE, ZIndex = 4, Parent = badge})
local title = new("TextLabel", {Size = UDim2.fromOffset(160,22), Position = UDim2.fromOffset(58,8), BackgroundTransparency = 1, Text = "angelWare",
    Font = Enum.Font.GothamBold, TextSize = 19, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = top})
table.insert(shimmers, {g = new("UIGradient", {Color = ColorSequence.new{ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255,232,170)), ColorSequenceKeypoint.new(1, WHITE)}, Parent = title})})
local subT = new("TextLabel", {Size = UDim2.fromOffset(160,14), Position = UDim2.fromOffset(58,31), BackgroundTransparency = 1, Text = "S H A D E R S", Font = Enum.Font.GothamBold,
    TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = top})
accent(subT, "TextColor3")
local clockChip = new("Frame", {Size = UDim2.fromOffset(64,24), Position = UDim2.new(1,-172,0,16), BackgroundColor3 = Color3.fromRGB(20,17,38), ZIndex = 3, Parent = top}, {corner(12), new("UIStroke", {Color = WHITE, Transparency = 0.9, Thickness = 1})})
local clockLbl = new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "12:00", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, ZIndex = 4, Parent = clockChip})
local closeBtn = new("TextButton", {Size = UDim2.fromOffset(32,32), Position = UDim2.new(1,-46,0,12), BackgroundColor3 = C.card2, Text = "✕", Font = Enum.Font.GothamBold, TextSize = 14,
    TextColor3 = WHITE, AutoButtonColor = false, ZIndex = 4, Parent = top}, {corner(16)})
closeBtn.MouseEnter:Connect(function() tw(closeBtn, {BackgroundColor3 = Color3.fromRGB(200,70,100)}, 0.15) end)
closeBtn.MouseLeave:Connect(function() tw(closeBtn, {BackgroundColor3 = C.card2}, 0.15) end)
local minBtn = new("TextButton", {Size = UDim2.fromOffset(32,32), Position = UDim2.new(1,-84,0,12), BackgroundColor3 = C.card2, Text = "–", Font = Enum.Font.GothamBold, TextSize = 16,
    TextColor3 = WHITE, AutoButtonColor = false, ZIndex = 4, Parent = top}, {corner(16)})
minBtn.MouseEnter:Connect(function() tw(minBtn, {BackgroundColor3 = Color3.fromRGB(78,62,140)}, 0.15) end)
minBtn.MouseLeave:Connect(function() tw(minBtn, {BackgroundColor3 = C.card2}, 0.15) end)
local function setMin(v)
    state.min = v
    local h = v and 62 or WIN_H
    local dy = (h - win.Size.Y.Offset) / 2 * winScale.Scale
    tw(win, {Size = UDim2.fromOffset(WIN_W, h), Position = UDim2.fromOffset(win.Position.X.Offset, win.Position.Y.Offset + dy)}, 0.4, Enum.EasingStyle.Quint)
    minBtn.Text = v and "▢" or "–"
end
minBtn.MouseButton1Click:Connect(function() setMin(not state.min) end)
local divider = new("Frame", {Size = UDim2.new(1,-28,0,2), Position = UDim2.fromOffset(14,56), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3, Parent = win}, {corner(1)})
accent(new("UIGradient", {Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0.1), NumberSequenceKeypoint.new(1,1)}, Parent = divider}), "Color", gradA)

-- footer
local footerH = 26
local footer = new("Frame", {Size = UDim2.new(1,0,0,footerH), AnchorPoint = Vector2.new(0,1), Position = UDim2.fromScale(0,1), BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 5, Parent = win})
local function footLbl(x, ax, text)
    return new("TextLabel", {Size = UDim2.new(0.4,0,1,0), AnchorPoint = Vector2.new(ax,0), Position = UDim2.new(x,ax == 0 and 14 or (ax == 1 and -14 or 0),0,0), BackgroundTransparency = 1, Text = text,
        Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = C.muted, TextXAlignment = ax == 0 and Enum.TextXAlignment.Left or (ax == 1 and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center), ZIndex = 6, Parent = footer})
end
footLbl(0, 0, "angelWare v5  •  [ ] presets")
local presetLbl = footLbl(0.5, 0.5, "Preset: none")
local fpsLbl = footLbl(1, 1, "-- fps")

-- toast
local toastF = new("Frame", {Size = UDim2.new(0.86,0,0,38), AnchorPoint = Vector2.new(0.5,1), Position = UDim2.new(0.5,0,1,70), BackgroundColor3 = Color3.fromRGB(34,28,66), ZIndex = 40, Parent = win}, {corner(14)})
local toastStroke = new("UIStroke", {Thickness = 1.5, Color = ACCENT, Parent = toastF})
local toastDot = new("Frame", {Size = UDim2.fromOffset(8,8), Position = UDim2.new(0,12,0.5,-4), BackgroundColor3 = ACCENT, ZIndex = 41, Parent = toastF}, {corner(4)})
local toastLbl = new("TextLabel", {Size = UDim2.new(1,-36,1,0), Position = UDim2.fromOffset(28,0), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamSemibold, TextSize = 13,
    TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 41, Parent = toastF})
local toastId = 0
local function toast(msg, good)
    toastId += 1
    local id = toastId
    local c = (good == false) and Color3.fromRGB(255,110,130) or ACCENT
    toastLbl.Text = msg
    toastStroke.Color = c
    toastDot.BackgroundColor3 = c
    tw(toastF, {Position = UDim2.new(0.5,0,1,-(footerH + 10))}, 0.35, Enum.EasingStyle.Back)
    task.delay(2.4, function() if id == toastId then tw(toastF, {Position = UDim2.new(0.5,0,1,70)}, 0.3) end end)
end

-- tabs (sliding indicator)
local tabH = MOBILE and 42 or 36
local pageTop = 64 + tabH + 10
local tabBar = new("Frame", {Size = UDim2.new(1,-24,0,tabH), Position = UDim2.fromOffset(12,64), BackgroundColor3 = Color3.fromRGB(20,17,38), ZIndex = 2, Parent = win},
    {corner(14), new("UIStroke", {Color = WHITE, Transparency = 0.92, Thickness = 1})})
local tabInd = new("Frame", {Size = UDim2.new(0.23,-6,1,-6), Position = UDim2.new(0,3,0,3), BackgroundColor3 = WHITE, ZIndex = 2, Parent = tabBar}, {corner(11)})
accent(new("UIGradient", {Rotation = 0, Parent = tabInd}), "Color", gradB)
local pages, tabBtns, tabRect = {}, {}, {}
local function lockScroll(b) for _, p in pairs(pages) do p.ScrollingEnabled = not b end end

local function makePage(name)
    local p = new("ScrollingFrame", {Name = name, Size = UDim2.new(1,-24,1,-(pageTop + footerH + 8)), Position = UDim2.fromOffset(12,pageTop), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 2, Parent = win})
    new("UIListLayout", {Padding = UDim.new(0,8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = p})
    new("UIPadding", {PaddingRight = UDim.new(0,6), PaddingBottom = UDim.new(0,14), Parent = p})
    accent(p, "ScrollBarImageColor3")
    pages[name] = p
    return p
end
local function selectTab(name)
    local r = tabRect[name]
    if r then tw(tabInd, {Position = UDim2.new(r[1],3,0,3), Size = UDim2.new(r[2],-6,1,-6)}, 0.4, Enum.EasingStyle.Quint) end
    for n, p in pairs(pages) do
        if n == name then
            p.Visible = true
            p.Position = UDim2.fromOffset(12, pageTop + 16)
            tw(p, {Position = UDim2.fromOffset(12, pageTop)}, 0.35, Enum.EasingStyle.Quint)
        else p.Visible = false end
    end
    for n, b in pairs(tabBtns) do tw(b, {TextColor3 = n == name and WHITE or C.muted}, 0.25) end
end
do
    local acc = 0
    for _, d in ipairs({{"Presets",0.19},{"Time",0.14},{"Effects",0.17},{"Weather",0.18},{"Real",0.15},{"+",0.17}}) do
        local n, w = d[1], d[2]
        makePage(n)
        tabRect[n] = {acc, w}
        local b = new("TextButton", {Size = UDim2.fromScale(w,1), Position = UDim2.fromScale(acc,0), BackgroundTransparency = 1, Text = n, Font = Enum.Font.GothamBold,
            TextSize = n == "+" and 20 or 12, TextColor3 = C.muted, AutoButtonColor = false, ZIndex = 4, Parent = tabBar})
        tabBtns[n] = b
        b.MouseButton1Click:Connect(function() selectTab(n) end)
        acc += w
    end
end
step(0.3, "Building interface…")

---------------------------------------------------------------- control registry + widgets
local controls = {}
local function reg(key, default, getf, setf) controls[key] = {default = default, get = getf, set = setf} end

local RW, RH = MOBILE and 56 or 50, MOBILE and 28 or 24

local function ripple(btn, x, y)
    local s = math.max(winScale.Scale, 0.01)
    local lx, ly = (x - btn.AbsolutePosition.X) / s, (y - btn.AbsolutePosition.Y) / s
    local d = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) / s * 2.2
    local r = new("Frame", {Size = UDim2.fromOffset(0,0), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromOffset(lx, ly), BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = btn.ZIndex + 1, Parent = btn}, {corner(999)})
    tw(r, {Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1}, 0.5)
    Debris:AddItem(r, 0.55)
end

local function section(page, text)
    local f = new("Frame", {Size = UDim2.new(1,0,0,24), BackgroundTransparency = 1, ZIndex = 3, Parent = page})
    local bar = new("Frame", {Size = UDim2.fromOffset(3,12), Position = UDim2.fromOffset(2,6), BorderSizePixel = 0, ZIndex = 4, Parent = f}, {corner(2)})
    accent(bar, "BackgroundColor3")
    new("TextLabel", {Size = UDim2.new(1,-14,1,0), Position = UDim2.fromOffset(12,0), BackgroundTransparency = 1, Text = text:upper(), Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = f})
    return f
end

local function newRow(page, h)
    local f = new("Frame", {Size = UDim2.new(1,0,0,h), BackgroundColor3 = C.card, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 3, Parent = page},
        {corner(14), new("UIStroke", {Color = WHITE, Transparency = 0.92, Thickness = 1})})
    new("UIGradient", {Color = ColorSequence.new(WHITE, Color3.fromRGB(205,200,225)), Rotation = 90, Parent = f})
    return f
end

local function button(page, text, cb, primary)
    local b = new("TextButton", {Size = UDim2.new(1,0,0,ROW), BackgroundColor3 = primary and WHITE or C.card2, Text = text, Font = Enum.Font.GothamBold, TextSize = 13,
        TextColor3 = WHITE, AutoButtonColor = false, ClipsDescendants = true, ZIndex = 3, Parent = page}, {corner(13)})
    if primary then
        accent(new("UIGradient", {Rotation = 0, Parent = b}), "Color", gradB)
        new("UIStroke", {Color = WHITE, Transparency = 0.7, Thickness = 1, Parent = b})
    else
        new("UIStroke", {Color = WHITE, Transparency = 0.9, Thickness = 1, Parent = b})
        b.MouseEnter:Connect(function() tw(b, {BackgroundColor3 = Color3.fromRGB(62,50,108)}, 0.15) end)
        b.MouseLeave:Connect(function() tw(b, {BackgroundColor3 = C.card2}, 0.15) end)
    end
    b.MouseButton1Down:Connect(function(x, y) ripple(b, x, y) end)
    b.MouseButton1Click:Connect(function() cb(b) end)
    return b
end

local function textbox(page, ph, default)
    local f = newRow(page, ROW)
    local b = new("TextBox", {Size = UDim2.new(1,-24,1,0), Position = UDim2.fromOffset(12,0), BackgroundTransparency = 1, PlaceholderText = ph, PlaceholderColor3 = C.muted,
        Text = default or "", Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true, ZIndex = 5, Parent = f})
    local st = new("UIStroke", {Thickness = 0, Parent = f}) accent(st, "Color")
    b.Focused:Connect(function() tw(st, {Thickness = 2}, 0.15) end)
    b.FocusLost:Connect(function() tw(st, {Thickness = 0}, 0.15) end)
    return b
end

local function resetBtn(row, xOff, yOff)
    local b = new("TextButton", {Size = UDim2.fromOffset(RW, RH), AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1, xOff, 0, yOff), BackgroundColor3 = Color3.fromRGB(46,38,82),
        Text = "Reset", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.muted, AutoButtonColor = false, ClipsDescendants = true, ZIndex = 6, Parent = row},
        {corner(9), new("UIStroke", {Color = WHITE, Transparency = 0.9, Thickness = 1})})
    b.MouseEnter:Connect(function() tw(b, {BackgroundColor3 = Color3.fromRGB(78,62,140), TextColor3 = WHITE}, 0.15) end)
    b.MouseLeave:Connect(function() tw(b, {BackgroundColor3 = Color3.fromRGB(46,38,82), TextColor3 = C.muted}, 0.15) end)
    b.MouseButton1Down:Connect(function(x, y) ripple(b, x, y) end)
    return b
end

local function slider(page, key, text, min, max, def, dec, cb)
    local row = newRow(page, MOBILE and 78 or 70)
    new("TextLabel", {Size = UDim2.new(1,-(RW + 96),0,22), Position = UDim2.fromOffset(14,9), BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamMedium, TextSize = 13,
        TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = row})
    local rb = resetBtn(row, -10, 8)
    local chip = new("Frame", {Size = UDim2.fromOffset(60, RH), AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1, -(RW + 18), 0, 8), BackgroundColor3 = Color3.fromRGB(18,15,34), ZIndex = 4, Parent = row}, {corner(9)})
    local val = new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 5, Parent = chip})
    accent(val, "TextColor3")
    local hit = new("TextButton", {Size = UDim2.new(1,-28,0,28), Position = UDim2.new(0,14,1,-36), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4, Parent = row})
    local bar = new("Frame", {Size = UDim2.new(1,0,0,8), AnchorPoint = Vector2.new(0,0.5), Position = UDim2.fromScale(0,0.5), BackgroundColor3 = Color3.fromRGB(44,38,76), ZIndex = 4, Parent = hit}, {corner(4)})
    local fill = new("Frame", {Size = UDim2.fromScale(0,1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5, Parent = bar}, {corner(4)})
    accent(new("UIGradient", {Rotation = 0, Parent = fill}), "Color", gradA)
    local ks = MOBILE and 24 or 20
    local knob = new("Frame", {Size = UDim2.fromOffset(ks,ks), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0,0.5), BackgroundColor3 = WHITE, ZIndex = 6, Parent = bar}, {corner(ks)})
    local kst = new("UIStroke", {Thickness = 3, Parent = knob}) accent(kst, "Color")
    local cur = def
    local function set(v, silentSet)
        v = math.clamp(v, min, max)
        local m = 10 ^ dec
        v = math.floor(v * m + 0.5) / m
        cur = v
        local r = (v - min) / (max - min)
        fill.Size = UDim2.fromScale(r, 1)
        knob.Position = UDim2.fromScale(r, 0.5)
        val.Text = string.format("%." .. dec .. "f", v)
        if not silentSet then cb(v) end
    end
    local dragging = false
    local function fromX(x) set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)) end
    connect(hit.InputBegan, function(i)
        if isPress(i) then dragging = true lockScroll(true) fromX(i.Position.X) tw(knob, {Size = UDim2.fromOffset(ks + 6, ks + 6)}, 0.12, Enum.EasingStyle.Back) end
    end)
    connect(UIS.InputChanged, function(i) if dragging and isMove(i) then fromX(i.Position.X) end end)
    connect(UIS.InputEnded, function(i)
        if dragging and isPress(i) then dragging = false lockScroll(false) tw(knob, {Size = UDim2.fromOffset(ks, ks)}, 0.12) end
    end)
    rb.MouseButton1Click:Connect(function()
        set(def)
        tw(chip, {BackgroundColor3 = ACCENT}, 0.1)
        task.delay(0.25, function() tw(chip, {BackgroundColor3 = Color3.fromRGB(18,15,34)}, 0.3) end)
    end)
    set(def, true)
    reg(key, def, function() return cur end, set)
    return set
end

local function toggle(page, key, text, default, cb, opts)
    local row = newRow(page, ROW + 6)
    local click = new("TextButton", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4, Parent = row})
    new("TextLabel", {Size = UDim2.new(1,-(RW + 80),1,0), Position = UDim2.fromOffset(14,0), BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamMedium, TextSize = 13,
        TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5, Parent = row})
    local rb = resetBtn(row, -10, (ROW + 6 - RH) / 2)
    local pill = new("Frame", {Size = UDim2.fromOffset(48,26), AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1, -(RW + 18), 0.5, 0), BackgroundColor3 = Color3.fromRGB(46,40,80), ZIndex = 5, Parent = row}, {corner(13)})
    local onFill = new("Frame", {Size = UDim2.fromScale(1,1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 5, Parent = pill}, {corner(13)})
    accent(new("UIGradient", {Rotation = 0, Parent = onFill}), "Color", gradB)
    local knob = new("Frame", {Size = UDim2.fromOffset(22,22), Position = UDim2.fromOffset(2,2), BackgroundColor3 = WHITE, ZIndex = 6, Parent = pill}, {corner(11)})
    local on = default
    if opts and opts.initial ~= nil then on = opts.initial end
    local function render(anim)
        local d = anim and 0.22 or 0
        tw(knob, {Position = on and UDim2.fromOffset(24,2) or UDim2.fromOffset(2,2)}, d, Enum.EasingStyle.Back)
        tw(onFill, {BackgroundTransparency = on and 0 or 1}, d)
    end
    local function set(v, silentSet)
        on = v and true or false
        render(true)
        if not silentSet then cb(on) end
    end
    render(false)
    click.MouseButton1Down:Connect(function(x, y) ripple(row, x, y) end)
    click.MouseButton1Click:Connect(function() set(not on) end)
    rb.MouseButton1Click:Connect(function() set(default) end)
    if not (opts and opts.noReg) then reg(key, default, function() return on end, set) end
    return set
end

---------------------------------------------------------------- hidden color controls
local amb = {cur = arr(original.Ambient), out = arr(original.Outdoor)}
local function applyAmb()
    if state.fullbright then Lighting.Ambient = WHITE Lighting.OutdoorAmbient = WHITE
    elseif not state.rainbowAmb then
        Lighting.Ambient = col(amb.cur):Lerp(WHITE, state.nv * 0.7)
        Lighting.OutdoorAmbient = col(amb.out):Lerp(WHITE, state.nv * 0.7)
    end
end
reg("ambient", arr(original.Ambient), function() return amb.cur end, function(v) amb.cur = v applyAmb() end)
reg("outdoor", arr(original.Outdoor), function() return amb.out end, function(v) amb.out = v applyAmb() end)
reg("tint", {1,1,1}, function() return arr(cc.TintColor) end, function(v) cc.TintColor = col(v) end)
reg("atmoColor", arr(atmo.Color), function() return arr(atmo.Color) end, function(v) atmo.Color = col(v) end)

---------------------------------------------------------------- animateTo (smooth preset / config apply)
local animToken = 0
local function animateTo(targets, dur)
    animToken += 1
    local token = animToken
    local starts = {}
    for k, v in pairs(targets) do
        local c = controls[k]
        if c then
            if dur > 0 and (type(v) == "number" or type(v) == "table") then starts[k] = c.get() else c.set(v) end
        end
    end
    if dur <= 0 then return end
    task.spawn(function()
        local t = 0
        while t < dur and token == animToken and gui.Parent do
            t += RunService.RenderStepped:Wait()
            local a = TweenService:GetValue(math.min(t / dur, 1), Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
            for k, s in pairs(starts) do
                local v = targets[k]
                if k == "time" then controls[k].set((s + (((v - s + 12) % 24) - 12) * a) % 24)
                elseif type(v) == "number" then controls[k].set(s + (v - s) * a)
                else controls[k].set({s[1] + (v[1] - s[1]) * a, s[2] + (v[2] - s[2]) * a, s[3] + (v[3] - s[3]) * a}) end
            end
        end
        if token == animToken then for k in pairs(starts) do controls[k].set(targets[k]) end end
    end)
end

---------------------------------------------------------------- PAGE: Presets
---------------------------------------------------------------- WEATHER ENGINE
local weatherLayer = new("Frame", {Name = "Weather", Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, ZIndex = 0, Parent = gui})
local fxExtras = new("Frame", {Name = "Extras", Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, ZIndex = 0, Parent = weatherLayer})
local fxCount = 0
local function U(x, y) return UDim2.fromScale(x, y) end

local function P(o)
    if fxCount > (MOBILE and 80 or 130) then return end
    fxCount += 1
    local p
    if o.text then
        p = new("TextLabel", {Text = o.text, TextSize = o.size, Font = Enum.Font.GothamBold, TextColor3 = o.color or WHITE, BackgroundTransparency = 1,
            TextTransparency = o.t0 or 0, Size = UDim2.fromOffset(o.size, o.size)})
    else
        p = new("Frame", {Size = o.sz or UDim2.fromOffset(o.w or o.size, o.h or o.size), BackgroundColor3 = o.color or WHITE, BackgroundTransparency = o.t0 or 0, BorderSizePixel = 0})
        if o.round then corner(999).Parent = p end
    end
    p.AnchorPoint = Vector2.new(0.5, 0.5)
    p.Position = o.from
    p.Rotation = o.rot0 or 0
    p.ZIndex = 2
    p.Parent = weatherLayer
    local to = o.to
    if math.abs(o.to.X.Scale - o.from.X.Scale) > 0.0001 then to = UDim2.new(o.to.X.Scale + state.wind * 0.3, o.to.X.Offset, o.to.Y.Scale, o.to.Y.Offset) end
    local goal = {Position = to, Rotation = o.rot1 or p.Rotation}
    local prop = o.text and "TextTransparency" or "BackgroundTransparency"
    goal[prop] = o.t1 or 1
    tw(p, goal, o.dur, Enum.EasingStyle.Linear)
    if o.bounce then task.delay(o.dur, function() if p.Parent then tw(p, {[prop] = 1}, 0.6) end end) end
    task.delay(o.dur + (o.bounce and 0.7 or 0.05), function() fxCount -= 1 p:Destroy() end)
end

local function flash(color, a, t)
    local f = new("Frame", {Size = UDim2.fromScale(1,1), BackgroundColor3 = color, BackgroundTransparency = a, BorderSizePixel = 0, ZIndex = 4, Parent = weatherLayer})
    tw(f, {BackgroundTransparency = 1}, t)
    Debris:AddItem(f, t + 0.1)
end

local fxDefs = {}
local function rainDef(rate, len, dur, color, tr)
    return {rate = rate, spawn = function()
        local x = R(-0.1, 1.1)
        P{w = 1.5, h = R(len * 0.7, len), color = color, t0 = tr, t1 = tr, from = U(x, -0.06), to = U(x - 0.07, 1.06), dur = R(dur * 0.85, dur * 1.15), rot0 = 7}
    end}
end
fxDefs.rain = rainDef(0.03, 18, 0.7, Color3.fromRGB(190,215,255), 0.45)
fxDefs.downpour = rainDef(0.014, 22, 0.55, Color3.fromRGB(185,210,250), 0.35)
fxDefs.blood = rainDef(0.02, 20, 0.65, Color3.fromRGB(205,40,55), 0.25)
local rainSpawn = fxDefs.downpour.spawn
fxDefs.storm = {rate = 0.014, spawn = function()
    rainSpawn()
    if math.random() < 0.006 then
        flash(Color3.fromRGB(235,240,255), 0.35, 0.5)
        task.delay(0.18, function() flash(WHITE, 0.5, 0.35) end)
    end
end}
fxDefs.snow = {rate = 0.07, spawn = function()
    local x = R(0, 1)
    if math.random() < 0.12 then
        P{text = "❄", size = R(10,16), color = Color3.fromRGB(220,240,255), t0 = 0.1, t1 = 0.6, from = U(x,-0.05), to = U(x + R(-0.1,0.1), 1.05), dur = R(6,9), rot1 = R(-180,180)}
    else
        P{size = R(3,7), round = true, color = WHITE, t0 = 0.1, t1 = 0.4, from = U(x,-0.05), to = U(x + R(-0.08,0.08), 1.05), dur = R(4,7)}
    end
end}
fxDefs.blizzard = {rate = 0.025, spawn = function()
    local x = R(0.2, 1.3)
    P{w = R(10,22), h = 2, color = WHITE, t0 = 0.25, t1 = 0.5, from = U(x, R(-0.1,0.5)), to = U(x - 0.6, R(0.6,1.1)), dur = R(0.6,1), rot0 = -35}
end}
fxDefs.fireflies = {rate = 0.22, spawn = function()
    local x, y = R(0.05,0.95), R(0.3,0.95)
    P{size = R(3,6), round = true, color = Color3.fromRGB(235,255,140), t0 = 0.05, t1 = 1, from = U(x,y), to = U(x + R(-0.1,0.1), y + R(-0.15,0.05)), dur = R(2.5,4.5)}
end}
fxDefs.spores = {rate = 0.2, spawn = function()
    local x, y = R(0,1), R(0.4,1)
    P{size = R(2,5), round = true, color = Color3.fromRGB(190,255,170), t0 = 0.3, t1 = 1, from = U(x,y), to = U(x + R(-0.06,0.1), y - R(0.1,0.35)), dur = R(4,7)}
end}
fxDefs.embers = {rate = 0.06, spawn = function()
    local x = R(0, 1)
    P{size = R(2,5), round = true, color = Color3.fromRGB(255, math.floor(R(90,190)), 40), t0 = 0, t1 = 1, from = U(x,1.05), to = U(x + R(-0.15,0.15), R(0.15,0.6)), dur = R(2.5,4.5)}
end}
fxDefs.ash = {rate = 0.09, spawn = function()
    local x = R(0, 1)
    P{size = R(2,4), round = true, color = Color3.fromRGB(180,180,180), t0 = 0.3, t1 = 0.85, from = U(x,-0.03), to = U(x + R(-0.1,0.2), 1.03), dur = R(5,8)}
end}
fxDefs.sparkle = {rate = 0.12, spawn = function()
    local x, y = R(0,1), R(0.1,1)
    P{text = "✦", size = R(8,15), color = Color3.fromRGB(255,235,160), t0 = 0.1, t1 = 1, from = U(x,y), to = U(x + R(-0.03,0.03), y - R(0.03,0.1)), dur = R(1.5,2.6), rot1 = R(-90,90)}
end}
fxDefs.feathers = {rate = 0.16, spawn = function()
    local x = R(0, 1)
    P{w = 6, h = R(12,18), round = true, color = WHITE, t0 = 0.45, t1 = 1, from = U(x,-0.05), to = U(x + R(-0.1,0.1), 1.05), dur = R(5,8), rot0 = R(-60,60), rot1 = R(-200,200)}
end}
fxDefs.clouds = {rate = 1.2, spawn = function()
    local w, y = R(140,260), R(0.03,0.35)
    P{w = w, h = w * 0.25, round = true, color = WHITE, t0 = 0.82, t1 = 0.9, from = U(-0.25,y), to = U(1.25,y), dur = R(26,40)}
end}
fxDefs.bubbles = {rate = 0.15, spawn = function()
    local x = R(0, 1)
    P{size = R(6,18), round = true, color = Color3.fromRGB(200,235,255), t0 = 0.6, t1 = 0.9, from = U(x,1.05), to = U(x + R(-0.05,0.05), -0.05), dur = R(5,8)}
end}
fxDefs.pollen = {rate = 0.12, spawn = function()
    local x, y = R(0,1), R(0.4,1)
    P{size = R(2,4), round = true, color = Color3.fromRGB(255,245,170), t0 = 0.2, t1 = 1, from = U(x,y), to = U(x + R(0.05,0.2), y - R(0.1,0.3)), dur = R(4,7)}
end}
fxDefs.petals = {rate = 0.1, spawn = function()
    local x = R(0, 1)
    P{text = "✿", size = R(10,16), color = Color3.fromRGB(255,175,205), t0 = 0, t1 = 0.4, from = U(x,-0.05), to = U(x + R(0.1,0.3), 1.05), dur = R(5,8), rot0 = R(0,90), rot1 = R(-200,200)}
end}
fxDefs.leaves = {rate = 0.1, spawn = function()
    local x = R(0, 1)
    P{text = math.random() < 0.5 and "🍂" or "🍁", size = R(14,22), color = WHITE, t0 = 0, t1 = 0.4, from = U(x,-0.05), to = U(x + R(0.05,0.3), 1.05), dur = R(5,8), rot0 = R(0,90), rot1 = R(-250,250)}
end}
fxDefs.dust = {rate = 0.05, spawn = function()
    local x, y = R(0,1), R(0,1)
    P{size = 2, round = true, color = Color3.fromRGB(230,200,150), t0 = 0.5, t1 = 1, from = U(x,y), to = U(x + 0.15, y + R(-0.05,0.05)), dur = R(4,7)}
end}
fxDefs.sandstorm = {rate = 0.015, spawn = function()
    local y = R(0, 1)
    P{w = R(14,30), h = 2, color = Color3.fromRGB(225,185,125), t0 = 0.5, t1 = 0.7, from = U(-0.05,y), to = U(1.05, y + R(-0.1,0.1)), dur = R(0.7,1.2)}
end}
fxDefs.glitch = {rate = 0.25, spawn = function()
    local x, y = R(0.2,0.8), R(0,1)
    local c = math.random() < 0.5 and Color3.fromRGB(80,255,255) or Color3.fromRGB(255,80,220)
    P{sz = UDim2.new(R(0.1,0.5), 0, 0, R(2,8)), color = c, t0 = 0.4, t1 = 0.4, from = U(x,y), to = U(x,y), dur = 0.12}
end}
fxDefs.lines = {rate = 0.4, spawn = function()
    local c = math.random() < 0.5 and Color3.fromRGB(255,80,200) or Color3.fromRGB(80,220,255)
    P{sz = UDim2.new(1, 0, 0, 2), color = c, t0 = 0.6, t1 = 0.85, from = U(0.5,-0.02), to = U(0.5,1.02), dur = 3}
end}
local mchars = {"0","1","ｱ","ｲ","ｳ","ｴ","ｶ","ｷ","ﾊ","ﾐ"}
fxDefs.matrix = {rate = 0.04, spawn = function()
    local x = R(0, 1)
    P{text = mchars[math.random(#mchars)], size = 14, color = Color3.fromRGB(80,255,140), t0 = 0, t1 = 0.9, from = U(x,-0.05), to = U(x,1.05), dur = R(1.2,2.2)}
end}
fxDefs.fog = {rate = 1.5, spawn = function()
    local s, y = R(180,360), R(0.2,0.95)
    P{size = s, round = true, color = Color3.fromRGB(225,230,240), t0 = 0.92, t1 = 0.97, from = U(-0.3,y), to = U(1.3,y), dur = R(18,28)}
end}
fxDefs.bats = {rate = 1.1, spawn = function()
    local y = R(0.05, 0.5)
    P{text = "🦇", size = R(18,28), color = Color3.fromRGB(30,20,40), t0 = 0, t1 = 0.2, from = U(-0.1,y), to = U(1.1, y + R(-0.15,0.15)), dur = R(3,5)}
end}
fxDefs.meteors = {rate = 0.9, spawn = function()
    local x = R(0.4, 1.1)
    P{text = "☄", size = 28, color = Color3.fromRGB(255,170,80), t0 = 0, t1 = 0.3, from = U(x,-0.1), to = U(x - 0.6, 1.1), dur = R(1.4,2.2)}
end}
fxDefs.hearts = {rate = 0.15, spawn = function()
    local x = R(0, 1)
    P{text = "♥", size = R(10,20), color = Color3.fromRGB(255,100,140), t0 = 0.1, t1 = 1, from = U(x,1.05), to = U(x + R(-0.1,0.1), R(0,0.4)), dur = R(3,5), rot1 = R(-30,30)}
end}
fxDefs.confetti = {rate = 0.03, spawn = function()
    local x = R(0, 1)
    P{w = R(5,8), h = R(8,12), color = Color3.fromHSV(math.random(), 0.7, 1), t0 = 0, t1 = 0.3, from = U(x,-0.05), to = U(x + R(-0.1,0.1), 1.05), dur = R(3,5), rot0 = R(0,180), rot1 = R(-400,400)}
end}
fxDefs.lanterns = {rate = 0.5, spawn = function()
    local x = R(0, 1)
    P{w = 14, h = 18, round = true, color = Color3.fromRGB(255,170,80), t0 = 0.2, t1 = 0.8, from = U(x,1.05), to = U(x + R(-0.05,0.05), -0.05), dur = R(9,14)}
end}
fxDefs.fireworks = {rate = 1.3, spawn = function()
    local cx, cy = R(0.15,0.85), R(0.1,0.45)
    local c = Color3.fromHSV(math.random(), 0.7, 1)
    for i = 1, 14 do
        local a = i / 14 * math.pi * 2
        local d = R(0.07, 0.12)
        P{size = 4, round = true, color = c, t0 = 0, t1 = 1, from = U(cx,cy), to = U(cx + math.cos(a) * d * 0.6, cy + math.sin(a) * d + 0.05), dur = 1.1}
    end
end}
fxDefs.stars = {rate = 0.1, spawn = function()
    local x, y = R(0,1), R(0,0.6)
    P{size = R(1.5,3.5), round = true, color = WHITE, t0 = 1, t1 = 0.05, from = U(x,y), to = U(x,y), dur = R(1.2,2.4), bounce = true}
end}
fxDefs.shooting = {rate = 2.2, spawn = function()
    local x, y = R(0.5,1.1), R(0,0.35)
    P{w = R(40,70), h = 2, color = WHITE, t0 = 0.05, t1 = 1, from = U(x,y), to = U(x - 0.6, y + 0.35), dur = R(0.6,0.9), rot0 = -28}
end}
fxDefs.godrays = {rate = 9999, spawn = function() end, setup = function()
    for i = 1, 5 do
        local b = new("Frame", {Size = UDim2.new(0, R(50,110), 1.7, 0), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new((i - 0.5) / 5 + R(-0.05,0.05), 0, -0.1, 0),
            Rotation = 18, BackgroundColor3 = Color3.fromRGB(255,240,200), BorderSizePixel = 0, ZIndex = 1, Parent = fxExtras})
        new("UIGradient", {Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0,0.82), NumberSequenceKeypoint.new(1,1)}, Rotation = 90, Parent = b})
        TweenService:Create(b, TweenInfo.new(R(3,6), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Rotation = 28, BackgroundTransparency = 0.4}):Play()
    end
end}
fxDefs.aurora = {rate = 9999, spawn = function() end, setup = function()
    local cols = {Color3.fromRGB(90,255,170), Color3.fromRGB(100,210,255), Color3.fromRGB(180,130,255)}
    for i = 1, 3 do
        local bx = 0.2 + i * 0.2
        local b = new("Frame", {Size = UDim2.new(0.5,0,0.4,0), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(bx,0,0,0), BackgroundColor3 = cols[i], BorderSizePixel = 0, ZIndex = 1, Parent = fxExtras})
        new("UIGradient", {Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0,0.35), NumberSequenceKeypoint.new(1,1)}, Rotation = 90, Parent = b})
        TweenService:Create(b, TweenInfo.new(R(4,7), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
            {Position = UDim2.new(bx + R(-0.12,0.12), 0, 0, 0), Size = UDim2.new(R(0.4,0.7), 0, R(0.3,0.5), 0)}):Play()
    end
end}

local function setFx(str)
    str = str or ""
    state.fxName = str
    for _, c in ipairs(fxExtras:GetChildren()) do c:Destroy() end
    state.fxList = {}
    for name in string.gmatch(str, "[^+]+") do
        local d = fxDefs[name]
        if d then
            table.insert(state.fxList, name)
            if d.setup then d.setup() end
        end
    end
end
local function fxUpdate(dt)
    if not state.fxOn then return end
    local mul = state.fxInt * (MOBILE and 0.65 or 1)
    for _, name in ipairs(state.fxList) do
        local d = fxDefs[name]
        if d then
            d.acc = (d.acc or 0) + dt
            local r = d.rate / mul
            local n = 0
            while d.acc >= r and n < 4 do d.acc -= r d.spawn() n += 1 end
            if n == 4 then d.acc = 0 end
        end
    end
end
reg("fx", "", function() return state.fxName or "" end, setFx)

---------------------------------------------------------------- PRESETS (58)
-- {name, icon, category, time, bright, exposure, sat, con, bloom, sun, blur, dof, density, haze, ambient, outdoor, tint, atmoColor, weather}
local presetRaw = {
 {"Angelic","👼","Mood",12,3,0.4,0.15,0.05,1.2,0.35,0,0.15,0.35,1.2,{190,190,220},{220,220,255},{255,245,255},{235,225,255},"feathers+sparkle"},
 {"Heaven","☁","Mood",13,3.2,0.6,0.1,0,1.8,0.5,0,0.1,0.3,1.5,{210,210,235},{235,235,255},{255,250,240},{255,245,225},"clouds+sparkle"},
 {"Dreamy","💭","Mood",9,3,0.5,0.2,-0.05,2,0.2,2,0.4,0.5,2.5,{200,170,220},{230,200,240},{255,230,250},{255,210,245},"sparkle+bubbles"},
 {"Love","❤","Mood",18,2.6,0.3,0.4,0.05,1,0.4,0,0.2,0.4,1.5,{190,110,130},{230,140,160},{255,210,225},{255,170,200},"hearts"},
 {"Party","🎉","Mood",21,2.4,0.5,0.6,0.2,1,0,0,0,0.2,0.6,{130,80,170},{190,100,160},{255,220,255},{220,150,255},"confetti+fireworks"},
 {"Fireworks","🎆","Mood",22,2.2,0.7,0.3,0.15,1.2,0,0,0.1,0.3,0.8,{95,100,155},{125,130,190},{200,210,255},{120,130,200},"fireworks+stars"},
 {"Lantern Fest","🏮","Mood",20,2.3,0.5,0.3,0.1,1.2,0,0,0.2,0.4,1.4,{155,100,65},{205,135,75},{255,215,160},{255,170,90},"lanterns+stars"},
 {"Pastel","🎀","Mood",12,3,0.4,0.2,-0.05,0.6,0.1,0,0.1,0.3,0.9,{200,180,180},{230,210,205},{255,230,225},{255,225,215},"sparkle"},
 {"Christmas","🎅","Mood",20,2.4,0.5,0.25,0.1,1.2,0,0,0.1,0.4,1.2,{160,90,90},{110,160,115},{255,235,235},{200,230,215},"snow+sparkle"},
 {"Sunset","🌅","Time",17.6,2.5,0.2,0.3,0.1,0.8,0.3,0,0.1,0.4,1.5,{140,85,75},{190,110,80},{255,215,185},{255,170,120},"godrays"},
 {"Golden Hour","🌇","Time",18,2.8,0.3,0.25,0.12,1,0.4,0,0.1,0.3,1.2,{150,100,70},{210,150,90},{255,225,170},{255,200,130},"pollen"},
 {"Sunrise","🌄","Time",6,2.5,0.3,0.25,0.08,1,0.35,0,0.12,0.4,1.8,{140,110,120},{210,150,130},{255,220,200},{255,190,160},"godrays+clouds"},
 {"Blue Hour","🌆","Time",19,2.2,0.4,0.1,0.15,0.8,0.1,0,0.1,0.4,1.4,{90,105,160},{120,145,210},{200,215,255},{150,170,230},"stars"},
 {"Midday","☀","Time",12,3.2,0.1,0.2,0.1,0.5,0.25,0,0,0.2,0.4,{135,135,140},{165,165,170},{255,255,255},{190,210,255},"clouds"},
 {"Summer","🏖","Time",12.5,3.4,0.2,0.4,0.15,0.8,0.3,0,0.05,0.25,0.6,{150,150,150},{180,180,175},{255,248,225},{200,225,255},"clouds"},
 {"Moonlight","🌙","Time",0,2.4,0.8,-0.05,0.15,0.9,0,0,0.1,0.35,1.2,{100,110,155},{130,140,190},{190,205,255},{120,135,200},"stars"},
 {"Starry Night","✨","Time",1,2.4,0.9,0.1,0.15,1,0,0,0.1,0.3,0.8,{95,100,155},{125,130,190},{200,205,255},{110,120,200},"stars+shooting"},
 {"Light Rain","🌦","Weather",14,2.2,0.2,-0.05,0.05,0.4,0.05,0,0.2,0.5,1.2,{100,110,125},{125,135,150},{225,235,245},{170,185,205},"rain"},
 {"Heavy Rain","🌧","Weather",13,1.9,0.3,-0.1,0.1,0.3,0,0,0.25,0.6,2,{90,100,115},{110,120,135},{205,220,235},{140,155,175},"downpour"},
 {"Thunderstorm","⛈","Weather",15,1.8,0.4,-0.15,0.25,0.5,0,0,0.3,0.7,3,{90,95,115},{110,115,135},{190,200,225},{110,120,150},"storm"},
 {"Rainy Night","🌃","Weather",22,2.2,0.7,0.05,0.15,1,0,0,0.3,0.5,1.5,{100,105,140},{130,135,175},{190,200,245},{120,130,190},"rain"},
 {"Rain Sunset","🌇","Weather",17.8,2.2,0.3,0.2,0.1,0.8,0.1,0,0.3,0.5,1.8,{125,90,95},{165,120,115},{255,215,195},{235,160,130},"rain+godrays"},
 {"Foggy Morning","🌫","Weather",7,2.6,0.3,-0.2,0,0.4,0,1,0.3,0.9,3.5,{150,155,165},{175,180,190},{240,245,255},{225,230,238},"fog"},
 {"Snowfall","❄","Weather",11,3,0.3,-0.15,0.1,1,0.2,0,0.2,0.5,1.8,{130,160,200},{160,200,240},{210,235,255},{210,235,255},"snow"},
 {"Frozen","🧊","Weather",11,3,0.2,-0.15,0.1,1,0.2,0,0.15,0.45,1.8,{120,150,190},{150,190,230},{200,230,255},{200,230,255},"snow+sparkle"},
 {"Blizzard","🌨","Weather",12,2.6,0.3,-0.3,0.15,0.6,0.1,1,0.4,0.8,4,{150,165,185},{180,195,215},{225,240,255},{220,230,245},"blizzard"},
 {"Winter Night","🎄","Weather",21,2.2,0.6,0,0.15,1,0,0,0.2,0.4,1.4,{100,120,170},{130,150,200},{200,225,255},{140,170,220},"snow+stars"},
 {"Sandstorm","🌪","Weather",13,2.4,0.2,0.1,0.15,0.5,0,1,0.3,0.75,4,{160,125,85},{190,150,100},{255,220,160},{220,180,120},"sandstorm"},
 {"Aurora","🌌","Nature",23,2.4,0.9,0.3,0.15,1.3,0,0,0.15,0.3,1,{85,125,145},{110,170,180},{200,255,235},{120,230,200},"aurora+stars"},
 {"Sakura","🌸","Nature",15,3,0.3,0.25,0.05,1.3,0.3,0,0.1,0.3,1,{200,160,175},{235,190,205},{255,225,240},{255,205,225},"petals"},
 {"Autumn","🍂","Nature",16,2.6,0.2,0.3,0.15,0.7,0.3,0,0.1,0.3,1,{150,100,60},{200,140,80},{255,225,185},{245,190,130},"leaves"},
 {"Spring","🌷","Nature",11,3.2,0.3,0.4,0.05,0.9,0.3,0,0.15,0.3,0.8,{140,160,130},{180,205,160},{255,245,230},{200,230,230},"pollen+petals"},
 {"Enchanted Forest","🌲","Nature",10,2.4,0.3,0.3,0.1,1,0.4,0,0.3,0.55,2,{90,130,100},{120,170,130},{225,255,225},{150,210,160},"fireflies+spores"},
 {"Jungle","🌴","Nature",11,2.6,0.2,0.45,0.15,0.8,0.5,0,0.3,0.6,2.5,{90,130,80},{120,170,100},{235,255,215},{170,220,150},"spores"},
 {"Deep Sea","🌊","Nature",12,2.4,0.2,0.2,0.15,1,0.3,0,0.3,0.7,2.5,{60,120,160},{80,160,200},{170,235,255},{60,160,200},"bubbles+godrays"},
 {"Desert","🏜","Nature",13,3.4,0.2,0.2,0.2,0.6,0.2,0,0.1,0.25,1.2,{170,140,100},{210,175,120},{255,235,190},{240,210,160},"dust"},
 {"Fireflies Dusk","🪲","Nature",19,2.3,0.5,0.15,0.1,0.8,0.2,0,0.2,0.4,1.4,{105,100,135},{145,130,155},{255,225,200},{190,165,200},"fireflies"},
 {"Cyberpunk","🤖","Sci-Fi",21,2.4,0.6,0.5,0.25,1.6,0,0,0.2,0.45,2,{100,40,170},{40,150,230},{230,180,255},{150,60,255},"rain+glitch"},
 {"Synthwave","🕹","Sci-Fi",19,2.4,0.5,0.5,0.25,1.4,0.1,0,0.1,0.4,1.8,{140,60,170},{230,90,160},{255,170,235},{255,110,200},"lines+sparkle"},
 {"Vaporwave","💿","Sci-Fi",17,2.6,0.5,0.4,0.1,1.2,0.1,0,0.1,0.4,1.6,{170,130,200},{200,160,230},{255,200,250},{190,230,255},"lines+bubbles"},
 {"Matrix","💊","Sci-Fi",21,2,0.6,-0.3,0.3,1,0,0,0.2,0.4,1.5,{40,120,60},{60,150,80},{150,255,170},{50,200,100},"matrix"},
 {"Neon Tokyo","🏯","Sci-Fi",21,2.4,0.6,0.45,0.25,1.4,0.1,0,0.15,0.4,1.4,{120,55,155},{200,70,130},{255,180,235},{255,100,170},"rain+sparkle"},
 {"Space","🚀","Sci-Fi",0,2.2,0.8,0.1,0.2,0.6,0,0,0.1,0.1,0.3,{90,90,130},{120,120,170},{200,210,255},{90,100,170},"stars+shooting"},
 {"Alien World","👽","Sci-Fi",14,2.4,0.4,0.5,0.2,1,0.1,0,0.3,0.6,2,{100,150,90},{110,190,140},{200,255,210},{140,255,180},"spores+stars"},
 {"Hologram","💠","Sci-Fi",12,2.4,0.4,0.2,0.3,1.2,0,0,0.1,0.2,0.8,{110,160,200},{130,190,230},{190,240,255},{130,220,255},"glitch+sparkle"},
 {"Noir","🎞","Cinema",14,2,0,-1,0.35,0.4,0.1,0,0.15,0.35,1,{90,90,90},{110,110,110},{255,255,255},{180,180,180},"ash"},
 {"Realistic","📷","Cinema",13.5,3,0,0.1,0.12,0.5,0.15,0,0.1,0.3,0.6,{110,115,125},{140,145,155},{255,252,245},{199,210,225},""},
 {"Cinematic","🎬","Cinema",16,2.6,0.1,0.15,0.25,0.9,0.2,0,0.25,0.3,1,{110,115,125},{150,150,160},{255,235,210},{200,200,225},"dust"},
 {"Vibrant","🌈","Cinema",12,3,0.2,0.7,0.2,0.8,0.2,0,0,0.25,0.4,{130,130,130},{160,160,160},{255,255,255},{190,210,255},""},
 {"Faded Film","📼","Cinema",14,2.4,0.1,-0.3,-0.1,0.4,0,0,0.1,0.3,0.8,{140,135,130},{165,160,150},{255,240,220},{210,200,190},"dust"},
 {"Nightmare","💀","Spooky",20,2,0.7,-0.2,0.3,0.6,0,0,0.2,0.5,2.5,{125,45,50},{175,70,75},{255,180,180},{170,50,60},"blood"},
 {"Haunted","👻","Spooky",22,2.2,0.8,-0.3,0.2,0.8,0,0,0.25,0.6,2.5,{105,120,140},{135,150,175},{200,225,230},{150,180,190},"fog+spores"},
 {"Halloween","🎃","Spooky",19.5,2.3,0.5,0.3,0.2,1,0,0,0.2,0.5,1.8,{145,75,35},{195,105,45},{255,190,130},{255,130,40},"bats+embers"},
 {"Graveyard","⚰","Spooky",21,2.2,0.7,-0.4,0.2,0.5,0,0,0.25,0.6,2.2,{105,110,125},{130,135,150},{210,220,230},{140,150,165},"fog+ash"},
 {"Blood Moon","🩸","Spooky",23,2.2,0.8,0.1,0.3,1.2,0,0,0.15,0.4,1.8,{145,55,60},{195,75,75},{255,160,160},{200,60,60},"ash+stars"},
 {"Inferno","🔥","Spooky",19,2.2,0.6,0.5,0.35,1.6,0,0,0.2,0.6,2.5,{155,55,35},{215,85,45},{255,170,120},{255,90,40},"embers"},
 {"Volcano","🌋","Spooky",20,2.1,0.5,0.4,0.3,1.2,0.1,0,0.25,0.6,3,{145,55,35},{195,85,45},{255,180,130},{230,100,60},"embers+ash"},
 {"Apocalypse","☄","Spooky",17,2.1,0.5,0.2,0.3,1,0.1,0,0.3,0.7,3,{135,90,65},{175,115,80},{255,190,140},{210,130,80},"meteors+ash"},
 {"Crystal Cave","💎","Fantasy",12,2.4,0.5,0.4,0.2,1.6,0.2,0,0.2,0.5,2,{110,150,200},{140,190,235},{200,235,255},{150,210,255},"sparkle+bubbles"},
 {"Candy Land","🍭","Fantasy",12,3.2,0.5,0.8,0.1,1.2,0.3,0,0.1,0.3,1,{220,160,200},{250,190,220},{255,225,245},{255,200,230},"confetti+sparkle"},
 {"Mystic Purple","🔮","Fantasy",20,2.3,0.6,0.5,0.2,1.5,0.2,0,0.2,0.5,2,{115,70,170},{150,100,210},{225,190,255},{170,110,255},"sparkle+spores"},
 {"Fairy Garden","🧚","Fantasy",10,2.6,0.4,0.4,0.1,1.4,0.4,0,0.2,0.4,1.4,{130,160,130},{170,210,160},{240,255,235},{190,240,200},"fireflies+petals"},
 {"Divine Light","😇","Fantasy",12,3.2,0.7,0.1,0.1,2.2,0.6,0,0.15,0.3,1.8,{220,215,235},{245,240,255},{255,250,235},{255,240,210},"godrays+feathers"},
 {"Dragon Lair","🐉","Fantasy",19,2.1,0.5,0.4,0.3,1.3,0,0,0.25,0.6,2.5,{150,60,40},{200,90,50},{255,170,110},{240,100,50},"embers+ash"},
 {"Sun Shower","🌦","Weather",14,3,0.3,0.3,0.1,0.8,0.4,0,0.1,0.3,0.8,{140,150,155},{175,185,190},{255,250,235},{200,225,245},"rain+godrays"},
 {"Autumn Rain","🍁","Weather",15,2.2,0.3,0.1,0.15,0.5,0,0,0.2,0.5,1.5,{120,100,80},{155,125,95},{240,215,185},{190,160,120},"rain+leaves"},
 {"Spring Rain","🌱","Weather",13,2.6,0.3,0.25,0.1,0.6,0.1,0,0.2,0.5,1.4,{120,150,125},{150,185,150},{230,250,235},{170,215,185},"rain+petals"},
 {"Moonlit Snow","🌨","Weather",22,2.2,0.8,-0.1,0.15,1.2,0,0,0.15,0.4,1.4,{110,125,175},{140,160,210},{200,220,255},{150,175,230},"snow+stars"},
 {"Retro VHS","📼","Sci-Fi",16,2.4,0.3,0.2,0.2,0.8,0,0,0.1,0.3,1,{150,130,150},{180,160,185},{255,225,240},{210,190,220},"lines+glitch"},
 {"Toxic Waste","☢","Sci-Fi",15,2.2,0.4,0.6,0.25,1,0,0,0.3,0.6,2.8,{100,140,60},{140,190,70},{210,255,150},{160,230,70},"spores+ash"},
 {"Ice Cave","🏔","Nature",12,2.4,0.4,-0.1,0.15,1.4,0.1,0,0.2,0.5,2.2,{110,150,200},{140,190,235},{190,230,255},{160,215,255},"sparkle"},
 {"Tropical","🥥","Nature",12,3.4,0.3,0.5,0.15,0.8,0.3,0,0.05,0.25,0.7,{150,160,150},{190,205,185},{255,250,225},{180,235,245},"clouds+pollen"},
 {"Misty Forest","🌲","Nature",8,2.4,0.3,0,0.1,0.8,0.2,1,0.25,0.7,3,{110,135,115},{140,170,145},{225,240,225},{190,215,200},"fog+fireflies"},
 {"Steampunk","⚙","Cinema",16,2.4,0.2,0.1,0.25,0.8,0.1,0,0.2,0.5,1.6,{140,110,75},{185,145,95},{255,225,170},{215,175,115},"dust+embers"},
 {"Gothic","🕸","Spooky",21,2.1,0.6,-0.2,0.3,0.8,0,0,0.25,0.55,2,{100,80,125},{130,105,160},{215,195,240},{130,100,170},"fog+bats"},
 {"Twilight","🌆","Time",19.3,2.3,0.5,0.3,0.15,1,0.2,0,0.15,0.4,1.6,{110,90,150},{160,115,170},{230,195,240},{190,140,200},"stars+clouds"},
 {"Magic Hour","📸","Time",17.9,2.9,0.3,0.3,0.15,1.2,0.5,0,0.15,0.35,1.3,{165,115,85},{225,160,100},{255,230,185},{255,205,140},"godrays+pollen"},
 {"Dawn Fog","🌁","Time",5.8,2.4,0.4,-0.1,0.05,0.8,0.3,1,0.2,0.7,3,{145,140,160},{185,170,190},{250,235,245},{235,205,215},"fog+godrays"},
 {"Ocean Sunset","🌊","Time",18,2.6,0.3,0.35,0.12,1,0.4,0,0.1,0.35,1.4,{110,100,140},{190,130,130},{255,210,190},{255,170,140},"clouds+godrays"},
 {"Cherry Night","🌸","Nature",21,2.4,0.6,0.3,0.1,1.2,0,0,0.2,0.4,1.4,{150,105,140},{190,130,170},{255,205,235},{255,170,215},"petals+stars"},
 {"Storm Night","🌩","Weather",23,1.9,0.6,-0.1,0.25,0.5,0,0,0.3,0.6,2.5,{85,90,120},{105,110,145},{180,190,230},{100,115,170},"storm"},
 {"Pink Sky","🩷","Mood",16,3,0.4,0.45,0.05,1.2,0.3,0,0.1,0.3,1.2,{200,150,175},{240,180,205},{255,215,235},{255,190,220},"clouds+hearts"},
 {"Emerald Realm","💚","Fantasy",13,2.5,0.4,0.5,0.15,1.2,0.3,0,0.2,0.5,1.8,{90,150,110},{120,200,140},{200,255,215},{130,240,170},"sparkle+fireflies"},
 {"Ruby Dusk","♦","Fantasy",19,2.3,0.5,0.5,0.2,1.2,0.2,0,0.2,0.5,1.8,{150,70,90},{200,90,110},{255,190,200},{240,100,130},"embers+sparkle"},
 {"Silver Frost","🪞","Cinema",10,3,0.3,-0.4,0.2,1,0.2,0,0.15,0.4,1.2,{150,160,175},{185,195,210},{230,240,255},{205,215,235},"snow"},
 {"Sapphire Deep","💙","Fantasy",12,2.4,0.4,0.4,0.2,1.3,0.2,0,0.3,0.6,2.2,{70,100,170},{90,140,220},{170,210,255},{80,150,255},"bubbles+sparkle"},
 {"Wasteland","🏚","Sci-Fi",15,2.4,0.2,0.1,0.25,0.5,0.1,0,0.25,0.5,1.8,{140,120,95},{175,150,115},{235,210,170},{200,170,125},"dust+ash"},
 {"Zen Garden","🪷","Nature",9,2.8,0.3,0.1,0.05,0.8,0.3,0,0.15,0.4,1.2,{150,165,140},{185,205,170},{245,250,235},{215,235,215},"petals+fog"},
}
local presets = {{name = "Default", icon = "🌍", cat = "All", defaults = true}}
for _, r in ipairs(presetRaw) do
    table.insert(presets, {name = r[1], icon = r[2], cat = r[3], time = r[4], bright = r[5], exposure = r[6], sat = r[7], con = r[8], bloom = r[9], sun = r[10],
        blur = r[11], dof = r[12], density = r[13], haze = r[14], ambient = rgb(unpack(r[15])), outdoor = rgb(unpack(r[16])), tint = rgb(unpack(r[17])),
        atmoColor = rgb(unpack(r[18])), fx = r[19]})
end
local lookKeys = {"time","bright","exposure","sat","con","bloom","sun","blur","dof","density","haze","ambient","outdoor","tint","atmoColor","fx"}

---------------------------------------------------------------- TRANSITIONS
local transLayer = new("Frame", {Name = "Trans", Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, ZIndex = 60, Parent = gui})
local transFx = {}
local function pc(p) return p.atmoColor and col(p.atmoColor) or WHITE end
transFx.Fade = function(p) flash(pc(p), 0.55, 0.9) end
transFx.Wipe = function(p)
    local f = new("Frame", {Size = UDim2.new(0.35,0,1,0), Position = UDim2.new(-0.4,0,0,0), BackgroundColor3 = pc(p), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 61, Parent = transLayer})
    new("UIGradient", {Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0), NumberSequenceKeypoint.new(1,1)}, Parent = f})
    tw(f, {Position = UDim2.new(1.05,0,0,0)}, 0.9, Enum.EasingStyle.Quad)
    Debris:AddItem(f, 1)
end
transFx.Pulse = function(p)
    local c = pc(p)
    for i = 0, 1 do
        task.delay(i * 0.18, function()
            local r = new("Frame", {Size = UDim2.fromOffset(40,40), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5), BackgroundTransparency = 1, ZIndex = 61, Parent = transLayer}, {corner(999)})
            local st = new("UIStroke", {Thickness = 6, Color = c, Transparency = 0.2, Parent = r})
            local big = math.max(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) * 1.6
            tw(r, {Size = UDim2.fromOffset(big, big)}, 1, Enum.EasingStyle.Quad)
            tw(st, {Transparency = 1, Thickness = 30}, 1, Enum.EasingStyle.Quad)
            Debris:AddItem(r, 1.1)
        end)
    end
end
transFx.Burst = function(p)
    local c1 = pc(p)
    local c2 = p.ambient and col(p.ambient):Lerp(WHITE, 0.4) or WHITE
    for i = 1, 40 do
        local a = i / 40 * math.pi * 2 + R(-0.1, 0.1)
        local d = R(0.3, 0.75)
        local sz = math.random(5, 12)
        local f = new("Frame", {Size = UDim2.fromOffset(sz,sz), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5), BackgroundColor3 = (i % 2 == 0) and c1 or c2, BorderSizePixel = 0, ZIndex = 61, Parent = transLayer}, {corner(12)})
        tw(f, {Position = UDim2.fromScale(0.5 + math.cos(a) * d * 0.8, 0.5 + math.sin(a) * d), BackgroundTransparency = 1, Size = UDim2.fromOffset(2,2)}, R(0.7, 1.1), Enum.EasingStyle.Quad)
        Debris:AddItem(f, 1.2)
    end
end
transFx.Card = function(p)
    local cg = new("CanvasGroup", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 61, Parent = transLayer})
    for _, topBar in ipairs({true, false}) do
        new("Frame", {Size = UDim2.new(1,0,0.13,0), AnchorPoint = Vector2.new(0, topBar and 0 or 1), Position = UDim2.fromScale(0, topBar and 0 or 1), BackgroundColor3 = Color3.new(0,0,0), BorderSizePixel = 0, Parent = cg})
    end
    new("TextLabel", {Size = UDim2.fromOffset(200,70), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.42), BackgroundTransparency = 1, Text = p.icon, TextSize = 54, Font = Enum.Font.GothamBold, TextColor3 = WHITE, Parent = cg})
    local nm = new("TextLabel", {Size = UDim2.fromOffset(400,36), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.53), BackgroundTransparency = 1, Text = p.name, TextSize = 28, Font = Enum.Font.GothamBold, TextColor3 = WHITE, Parent = cg})
    new("UIStroke", {Thickness = 2, Color = Color3.fromRGB(30,20,60), Transparency = 0.3, Parent = nm})
    new("TextLabel", {Size = UDim2.fromOffset(400,18), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.58), BackgroundTransparency = 1, Text = string.upper(p.cat or ""), TextSize = 11, Font = Enum.Font.GothamBold, TextColor3 = pc(p), Parent = cg})
    tw(cg, {GroupTransparency = 0}, 0.3)
    task.delay(1.1, function() tw(cg, {GroupTransparency = 1}, 0.5) end)
    Debris:AddItem(cg, 1.7)
end
local function runTransition(p)
    local kind = state.trans
    if kind == "Random" then local o = {"Fade","Wipe","Pulse","Burst","Card"} kind = o[math.random(#o)] end
    local fn = transFx[kind]
    if fn then fn(p) end
    return kind
end

local function blend(d, v, s)
    if type(v) == "number" then return d + (v - d) * s end
    if type(v) == "table" then return {d[1] + (v[1] - d[1]) * s, d[2] + (v[2] - d[2]) * s, d[3] + (v[3] - d[3]) * s} end
    return v
end
local function applyPreset(p)
    local t = {}
    local s = state.pstr
    if p.defaults then
        for _, k in ipairs(lookKeys) do t[k] = controls[k].default end
        state.presetName = "Default"
    else
        for _, k in ipairs(lookKeys) do
            if k ~= "fx" and p[k] ~= nil then t[k] = blend(controls[k].default, p[k], s) end
        end
        t.fx = (s > 0.15) and (p.fx or "") or ""
        state.presetName = p.name
    end
    local kind = runTransition(p)
    task.delay(kind == "Card" and 0.4 or 0, function() animateTo(t, 1.2) end)
end

---------------------------------------------------------------- PRESETS PAGE
local pPre = pages["Presets"]
local favSet = {}
for _, n in ipairs(settings.favs or {}) do favSet[n] = true end
local function saveFavs()
    local l = {}
    for n in pairs(favSet) do table.insert(l, n) end
    settings.favs = l
    saveSettings()
end
local function chipRow(parent)
    local sc = new("ScrollingFrame", {Size = UDim2.new(1,0,0,MOBILE and 38 or 34), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 3, Parent = parent})
    new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0,6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = sc})
    return sc
end
local function mkChip(row, text, w, cb)
    local b = new("TextButton", {Size = UDim2.fromOffset(w, MOBILE and 32 or 28), BackgroundColor3 = Color3.fromRGB(34,29,62), Text = text, Font = Enum.Font.GothamBold, TextSize = 12,
        TextColor3 = C.muted, AutoButtonColor = false, ClipsDescendants = true, ZIndex = 3, Parent = row}, {corner(14), new("UIStroke", {Color = WHITE, Transparency = 0.92, Thickness = 1})})
    b.MouseButton1Down:Connect(function(x, y) ripple(b, x, y) end)
    b.MouseButton1Click:Connect(cb)
    return b
end

section(pPre, "Shader presets  •  " .. (#presets - 1) .. " looks")
local searchBox = textbox(pPre, "🔍  Search presets…")
local catChips = {}
local curCat, curQ = "All", ""
local cards, recentList = {}, {}
local function refilter()
    local rs = {}
    for _, n in ipairs(recentList) do rs[n] = true end
    for _, e in ipairs(cards) do
        local p = e.p
        local okc = p.defaults or curCat == "All" or (curCat == "★" and favSet[p.name]) or (curCat == "Recent" and rs[p.name]) or p.cat == curCat
        local okq = curQ == "" or p.name:lower():find(curQ, 1, true) ~= nil
        e.b.Visible = (okc and okq) and true or false
    end
    for n, b in pairs(catChips) do
        local on = n == curCat
        tw(b, {BackgroundColor3 = on and ACCENT or Color3.fromRGB(34,29,62), TextColor3 = on and WHITE or C.muted}, 0.2)
    end
end
local catRow = chipRow(pPre)
for _, n in ipairs({"All","★","Recent","Mood","Time","Weather","Nature","Fantasy","Sci-Fi","Cinema","Spooky"}) do
    catChips[n] = mkChip(catRow, n, n == "All" and 48 or (n == "★" and 44 or (n == "Recent" and 70 or 78)), function() curCat = n refilter() end)
end
searchBox:GetPropertyChangedSignal("Text"):Connect(function() curQ = searchBox.Text:lower() refilter() end)

slider(pPre, "pstr", "Preset strength", 0, 1, 1, 2, function(v) state.pstr = v end)
section(pPre, "Transition style")
local transChips = {}
local function updTrans()
    for n, b in pairs(transChips) do
        local on = n == state.trans
        tw(b, {BackgroundColor3 = on and ACCENT or Color3.fromRGB(34,29,62), TextColor3 = on and WHITE or C.muted}, 0.2)
    end
end
reg("trans", "Fade", function() return state.trans end, function(v) state.trans = v updTrans() end)
local trRow = chipRow(pPre)
for _, n in ipairs({"Fade","Wipe","Pulse","Burst","Card","Random","None"}) do
    transChips[n] = mkChip(trRow, n, 66, function() controls.trans.set(n) toast("Transition: " .. n) end)
end
updTrans()

local activeStroke, activeBadge
local curIdx = 1
local function clearActive()
    if activeStroke then tw(activeStroke, {Thickness = 0}, 0.2) activeStroke = nil end
    if activeBadge then activeBadge.Visible = false activeBadge = nil end
    state.presetName = "Custom"
end
local function selectPreset(e)
    if activeStroke then tw(activeStroke, {Thickness = 0}, 0.2) end
    if activeBadge then activeBadge.Visible = false end
    activeStroke, activeBadge = e.st, e.badge
    e.badge.Visible = true
    tw(e.st, {Thickness = 2}, 0.2)
    curIdx = e.idx
    for i, n in ipairs(recentList) do if n == e.p.name then table.remove(recentList, i) break end end
    table.insert(recentList, 1, e.p.name)
    if #recentList > 8 then table.remove(recentList) end
    applyPreset(e.p)
    toast(e.p.icon .. "  " .. e.p.name .. " applied")
    if curCat == "Recent" then refilter() end
end
local function stepPreset(dir)
    local n = #cards
    for i = 1, n do
        local j = ((curIdx - 1 + dir * i) % n) + 1
        local e = cards[j]
        if not e.p.defaults and e.b.Visible then selectPreset(e) return end
    end
end
local navRow = new("Frame", {Size = UDim2.new(1,0,0,ROW), BackgroundTransparency = 1, ZIndex = 3, Parent = pPre})
new("UIGridLayout", {CellSize = UDim2.new(0.5,-4,1,0), CellPadding = UDim2.fromOffset(8,0), Parent = navRow})
button(navRow, "◀   Previous", function() stepPreset(-1) end)
button(navRow, "Next   ▶", function() stepPreset(1) end)
toggle(pPre, "cycle", "Auto-cycle presets (slideshow)", false, function(v) state.cycle = v end)
slider(pPre, "cycleEvery", "Cycle every (seconds)", 4, 60, 12, 0, function(v) state.cycleEvery = v end)
button(pPre, "🎲   Surprise me", function()
    if #cards > 1 then selectPreset(cards[math.random(2, #cards)]) end
end, true)

local grid = new("Frame", {Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 3, Parent = pPre})
local cardH = MOBILE and 66 or 60
new("UIGridLayout", {CellSize = UDim2.new(0.5,-4,0,cardH), CellPadding = UDim2.fromOffset(8,8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid})
for idx, p in ipairs(presets) do
    local b = new("TextButton", {BackgroundColor3 = C.card, Text = "", AutoButtonColor = false, LayoutOrder = idx, ZIndex = 3, ClipsDescendants = true, Parent = grid},
        {corner(14), new("UIStroke", {Color = WHITE, Transparency = 0.92, Thickness = 1})})
    local c1 = p.atmoColor and col(p.atmoColor) or Color3.fromRGB(190,190,190)
    local c2 = p.ambient and col(p.ambient) or Color3.fromRGB(110,110,110)
    local tile = new("Frame", {Size = UDim2.fromOffset(cardH - 16, cardH - 16), Position = UDim2.fromOffset(8,8), BackgroundColor3 = WHITE, ZIndex = 4, Parent = b}, {corner(12)})
    new("UIGradient", {Color = ColorSequence.new(c1, c2), Rotation = 135, Parent = tile})
    new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = p.icon, TextSize = 22, Font = Enum.Font.GothamBold, TextColor3 = WHITE, ZIndex = 5, Parent = tile})
    new("TextLabel", {Size = UDim2.new(1,-(cardH + 34),0,20), Position = UDim2.fromOffset(cardH + 2, 11), BackgroundTransparency = 1, Text = p.name, TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = b})
    local sub = p.defaults and "restore everything" or (p.cat .. ((p.fx and p.fx ~= "") and ("  •  " .. p.fx:gsub("%+", " + ")) or ""))
    new("TextLabel", {Size = UDim2.new(1,-(cardH + 8),0,16), Position = UDim2.fromOffset(cardH + 2, 32), BackgroundTransparency = 1, Text = sub, TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = b})
    local badge = new("TextLabel", {Size = UDim2.fromOffset(44,14), AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1,-8,1,-6), BackgroundColor3 = WHITE, Text = "ACTIVE", Font = Enum.Font.GothamBold,
        TextSize = 8, TextColor3 = WHITE, Visible = false, ZIndex = 5, Parent = b}, {corner(7)})
    accent(new("UIGradient", {Rotation = 0, Parent = badge}), "Color", gradB)
    local st = new("UIStroke", {Thickness = 0, Parent = b}) accent(st, "Color")
    if not p.defaults then
        local fav = new("TextButton", {Size = UDim2.fromOffset(24,24), AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1,-4,0,4), BackgroundTransparency = 1, Text = favSet[p.name] and "★" or "☆",
            Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.fromRGB(255,210,110), AutoButtonColor = false, ZIndex = 6, Parent = b})
        fav.MouseButton1Click:Connect(function()
            favSet[p.name] = not favSet[p.name] or nil
            fav.Text = favSet[p.name] and "★" or "☆"
            saveFavs()
            if curCat == "★" then refilter() end
            toast(favSet[p.name] and ("★ Added " .. p.name) or ("Removed " .. p.name))
        end)
    end
    b.MouseEnter:Connect(function() tw(b, {BackgroundColor3 = Color3.fromRGB(44,37,80)}, 0.15) end)
    b.MouseLeave:Connect(function() tw(b, {BackgroundColor3 = C.card}, 0.15) end)
    b.MouseButton1Down:Connect(function(x, y) ripple(b, x, y) end)
    local e = {b = b, st = st, p = p, badge = badge, idx = idx}
    table.insert(cards, e)
    b.MouseButton1Click:Connect(function() selectPreset(e) end)
end
refilter()

-- slideshow + keyboard shortcuts ( [ and ] )
task.spawn(function()
    local acc = 0
    while gui.Parent do
        task.wait(0.5)
        if state.cycle then
            acc += 0.5
            if acc >= state.cycleEvery then acc = 0 stepPreset(1) end
        else acc = 0 end
    end
end)
connect(UIS.InputBegan, function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightBracket then stepPreset(1)
    elseif i.KeyCode == Enum.KeyCode.LeftBracket then stepPreset(-1) end
end)

---------------------------------------------------------------- WEATHER PAGE
local pWx = pages["Weather"]
section(pWx, "Live weather overlay")
toggle(pWx, "fxOn", "Weather effects", true, function(v) state.fxOn = v weatherLayer.Visible = v end)
slider(pWx, "fxInt", "Intensity", 0.2, 2.5, 1, 2, function(v) state.fxInt = v end)
slider(pWx, "wind", "Wind  ( ← 0 → )", -1, 1, 0, 2, function(v) state.wind = v end)
section(pWx, "Pick weather")
local wxGrid = new("Frame", {Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 3, Parent = pWx})
new("UIGridLayout", {CellSize = UDim2.new(0.5,-4,0,MOBILE and 42 or 36), CellPadding = UDim2.fromOffset(8,8), Parent = wxGrid})
local wxList = {{"✖ None",""},{"❄ Snow","snow"},{"🌨 Blizzard","blizzard"},{"🌧 Rain","rain"},{"⛈ Downpour","downpour"},{"⚡ Storm","storm"},{"🩸 Blood rain","blood"},
    {"🌫 Fog","fog"},{"☁ Clouds","clouds"},{"🌅 Light rays","godrays"},{"🌌 Aurora","aurora"},{"✨ Stars","stars"},{"🌠 Shooting stars","shooting"},{"🪽 Feathers","feathers"},
    {"✦ Sparkles","sparkle"},{"🌸 Petals","petals"},{"🍂 Leaves","leaves"},{"🌼 Pollen","pollen"},{"🪲 Fireflies","fireflies"},{"🍄 Spores","spores"},{"🫧 Bubbles","bubbles"},
    {"🔥 Embers","embers"},{"🌋 Ash","ash"},{"🏜 Dust","dust"},{"🌪 Sandstorm","sandstorm"},{"🦇 Bats","bats"},{"☄ Meteors","meteors"},{"❤ Hearts","hearts"},
    {"🎉 Confetti","confetti"},{"🎆 Fireworks","fireworks"},{"🏮 Lanterns","lanterns"},{"💊 Matrix","matrix"},{"📺 Glitch","glitch"},{"🌈 Neon lines","lines"}}
local wxBtns = {}
local function wxHighlight()
    for key, e in pairs(wxBtns) do
        local on = (state.fxName == key)
        tw(e.st, {Thickness = on and 2 or 0}, 0.2)
        tw(e.b, {BackgroundColor3 = on and Color3.fromRGB(58,46,104) or C.card2}, 0.2)
    end
end
local baseFxSet = controls.fx.set
controls.fx.set = function(v) baseFxSet(v) wxHighlight() end
for _, w in ipairs(wxList) do
    local b = new("TextButton", {BackgroundColor3 = C.card2, Text = w[1], Font = Enum.Font.GothamSemibold, TextSize = 12, TextColor3 = WHITE, AutoButtonColor = false,
        ClipsDescendants = true, ZIndex = 3, Parent = wxGrid}, {corner(12)})
    local st = new("UIStroke", {Thickness = 0, Parent = b}) accent(st, "Color")
    wxBtns[w[2]] = {b = b, st = st}
    b.MouseEnter:Connect(function() if state.fxName ~= w[2] then tw(b, {BackgroundColor3 = Color3.fromRGB(62,50,108)}, 0.15) end end)
    b.MouseLeave:Connect(function() if state.fxName ~= w[2] then tw(b, {BackgroundColor3 = C.card2}, 0.15) end end)
    b.MouseButton1Down:Connect(function(x, y) ripple(b, x, y) end)
    b.MouseButton1Click:Connect(function() controls.fx.set(w[2]) toast(w[2] == "" and "Weather cleared" or (w[1] .. " on")) end)
end
wxHighlight()
step(0.45, "Loading presets…")

---------------------------------------------------------------- REALISM PAGE
local realRestore
do
local pRe = pages["Real"]
local terrain = workspace:FindFirstChildOfClass("Terrain")
local origRe = {shadow = Lighting.ShadowSoftness, spec = Lighting.EnvironmentSpecularScale, diff = Lighting.EnvironmentDiffuseScale, wref = terrain and terrain.WaterReflectance or 0}
local origTech, origQ
pcall(function() origTech = gethiddenproperty(Lighting, "Technology") end)
pcall(function() origQ = settings().Rendering.QualityLevel end)

section(pRe, "Engine quality")
toggle(pRe, "future", "Future lighting (best shadows & light)", false, function(v)
    if not sethiddenproperty then toast("This executor can't switch the lighting engine", false) return end
    local ok = pcall(sethiddenproperty, Lighting, "Technology", v and Enum.Technology.Future or (origTech or Enum.Technology.ShadowMap))
    if not ok then toast("Could not switch lighting engine", false) end
end)
slider(pRe, "shadowSoft", "Shadow softness", 0, 1, origRe.shadow, 2, function(v) Lighting.ShadowSoftness = v end)
slider(pRe, "specScale", "Reflections (environment)", 0, 1, origRe.spec, 2, function(v) Lighting.EnvironmentSpecularScale = v end)
slider(pRe, "diffScale", "Ambient bounce light", 0, 1, origRe.diff, 2, function(v) Lighting.EnvironmentDiffuseScale = v end)
if terrain then slider(pRe, "waterRefl", "Water reflections", 0, 1, origRe.wref, 2, function(v) terrain.WaterReflectance = v end) end
toggle(pRe, "maxQ", "Max graphics quality", false, function(v)
    pcall(function() settings().Rendering.QualityLevel = v and Enum.QualityLevel.Level21 or origQ end)
end)

---- world materials
section(pRe, "Real-life materials")
local matBackup = {}
local function pickMaterial(c, cur)
    local h, s, v = c:ToHSV()
    if v < 0.14 then return Enum.Material.Asphalt end
    if s < 0.14 then
        if v > 0.82 then return Enum.Material.Marble end
        if v > 0.5 then return Enum.Material.Concrete end
        return Enum.Material.Slate
    end
    if h > 0.2 and h < 0.45 and s > 0.2 then return Enum.Material.Grass end
    if h < 0.04 or h > 0.96 then return Enum.Material.Brick end
    if h >= 0.04 and h < 0.13 then return (v < 0.6) and Enum.Material.Wood or Enum.Material.Sand end
    return cur
end
local function upgradeMaterials()
    local n = 0
    local list = workspace:GetDescendants()
    for i, d in ipairs(list) do
        if d:IsA("BasePart") and not d:IsA("Terrain") then
            local m = d.Material
            if m == Enum.Material.Plastic or m == Enum.Material.SmoothPlastic then
                local mdl = d:FindFirstAncestorOfClass("Model")
                if not (mdl and mdl:FindFirstChildOfClass("Humanoid")) then
                    local nm = pickMaterial(d.Color, m)
                    if nm ~= m then
                        if not matBackup[d] then matBackup[d] = m end
                        d.Material = nm
                        n += 1
                    end
                end
            end
        end
        if i % 400 == 0 then task.wait() end
    end
    return n
end
local function restoreMaterials()
    local n = 0
    for d, m in pairs(matBackup) do
        if d.Parent then d.Material = m n += 1 end
    end
    matBackup = {}
    return n
end
button(pRe, "🧱   Upgrade world materials (grass, brick, wood…)", function()
    toast("Upgrading materials…")
    task.spawn(function() toast("Upgraded " .. upgradeMaterials() .. " parts") end)
end)
button(pRe, "↺   Restore original materials", function() toast("Restored " .. restoreMaterials() .. " parts") end)

---- character (local only)
section(pRe, "Your character  (visible to you only)")
local cb = {colors = nil, hidden = {}, clothes = {}, scale = {}}
local function char() return lp.Character end
local function setSkin(c)
    local ch = char() if not ch then return end
    local bc = ch:FindFirstChildOfClass("BodyColors")
    if bc then
        if not cb.colors then cb.colors = {bc.HeadColor3, bc.LeftArmColor3, bc.RightArmColor3, bc.TorsoColor3, bc.LeftLegColor3, bc.RightLegColor3} end
        bc.HeadColor3, bc.LeftArmColor3, bc.RightArmColor3 = c, c, c
    end
    for _, d in ipairs(ch:GetChildren()) do
        if d:IsA("BasePart") and (d.Name:find("Head") or d.Name:find("Arm") or d.Name:find("Hand")) then d.Color = c end
    end
end
local function setOutfit(torso, legs)
    local ch = char() if not ch then return end
    local bc = ch:FindFirstChildOfClass("BodyColors")
    if bc then
        if not cb.colors then cb.colors = {bc.HeadColor3, bc.LeftArmColor3, bc.RightArmColor3, bc.TorsoColor3, bc.LeftLegColor3, bc.RightLegColor3} end
        bc.TorsoColor3, bc.LeftLegColor3, bc.RightLegColor3 = torso, legs, legs
    end
end
local skins = {{"Fair",Color3.fromRGB(255,224,200)},{"Light",Color3.fromRGB(240,200,165)},{"Tan",Color3.fromRGB(214,168,125)},{"Olive",Color3.fromRGB(190,140,100)},{"Brown",Color3.fromRGB(141,95,67)},{"Deep",Color3.fromRGB(94,62,44)}}
local skinRow = new("Frame", {Size = UDim2.new(1,0,0,ROW), BackgroundTransparency = 1, ZIndex = 3, Parent = pRe})
new("UIGridLayout", {CellSize = UDim2.new(1/6,-6,1,0), CellPadding = UDim2.fromOffset(6,0), Parent = skinRow})
for _, s in ipairs(skins) do
    local b = new("TextButton", {BackgroundColor3 = s[2], Text = "", AutoButtonColor = false, ZIndex = 3, Parent = skinRow}, {corner(12), new("UIStroke", {Color = WHITE, Transparency = 0.6, Thickness = 1})})
    b.MouseButton1Click:Connect(function() state.skin = s[2] setSkin(s[2]) toast("Skin tone: " .. s[1]) end)
end
local outfits = {{"Street",Color3.fromRGB(28,28,32),Color3.fromRGB(52,74,110)},{"Suit",Color3.fromRGB(30,30,38),Color3.fromRGB(30,30,38)},{"Summer",Color3.fromRGB(240,240,235),Color3.fromRGB(196,170,125)},{"Tactical",Color3.fromRGB(72,80,58),Color3.fromRGB(62,66,50)}}
local outRow = new("Frame", {Size = UDim2.new(1,0,0,ROW), BackgroundTransparency = 1, ZIndex = 3, Parent = pRe})
new("UIGridLayout", {CellSize = UDim2.new(0.25,-6,1,0), CellPadding = UDim2.fromOffset(8,0), Parent = outRow})
for _, o in ipairs(outfits) do
    local b = button(outRow, o[1], function() state.outfit = o setOutfit(o[2], o[3]) toast("Outfit: " .. o[1]) end)
    b.TextSize = 11
end
toggle(pRe, "noCloth", "Remove cartoon shirt & pants", false, function(v)
    local ch = char() if not ch then return end
    if v then
        for _, c in ipairs(ch:GetChildren()) do
            if c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then table.insert(cb.clothes, c) c.Parent = nil end
        end
    else
        for _, c in ipairs(cb.clothes) do c.Parent = ch end
        cb.clothes = {}
    end
end)
toggle(pRe, "noAcc", "Hide cartoon accessories", false, function(v)
    local ch = char() if not ch then return end
    for _, a in ipairs(ch:GetChildren()) do
        if a:IsA("Accessory") then
            for _, d in ipairs(a:GetDescendants()) do
                if d:IsA("BasePart") then
                    if v then cb.hidden[d] = d.Transparency d.Transparency = 1
                    elseif cb.hidden[d] then d.Transparency = cb.hidden[d] end
                end
            end
        end
    end
    if not v then cb.hidden = {} end
end)
local function setScale(name, v)
    local ch = char() local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local nv = hum and hum:FindFirstChild(name)
    if nv and nv:IsA("NumberValue") then
        if cb.scale[name] == nil then cb.scale[name] = nv.Value end
        nv.Value = v
    end
end
local function realisticBody() setScale("HeadScale", 0.9) setScale("BodyWidthScale", 0.9) setScale("BodyDepthScale", 0.9) setScale("BodyHeightScale", 1.05) end
local function resetBody() for n, v in pairs(cb.scale) do setScale(n, v) end end
button(pRe, "🧍   Realistic body proportions (R15)", function() realisticBody() toast("Proportions applied") end)
button(pRe, "↺   Reset body proportions", function() resetBody() toast("Proportions reset") end)

section(pRe, "Your own asset IDs  (paste from the Roblox catalog)")
local idFace = textbox(pRe, "Face ID (realistic face)…")
local idShirt = textbox(pRe, "Shirt ID…")
local idPants = textbox(pRe, "Pants ID…")
local idAcc = textbox(pRe, "Hair / accessory ID…")
local function rid(x)
    local n = tostring(x):gsub("%D", "")
    return n ~= "" and n or nil
end
button(pRe, "✔   Apply IDs to my character", function()
    local ch = char() local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not ch or not hum then toast("No character found", false) return end
    local f, sh, pa, ac = rid(idFace.Text), rid(idShirt.Text), rid(idPants.Text), rid(idAcc.Text)
    if f then
        local head = ch:FindFirstChild("Head")
        local d = head and head:FindFirstChildOfClass("Decal")
        if d then d.Texture = "rbxassetid://" .. f end
    end
    if sh then local o = ch:FindFirstChildOfClass("Shirt") or Instance.new("Shirt", ch) o.ShirtTemplate = "rbxassetid://" .. sh end
    if pa then local o = ch:FindFirstChildOfClass("Pants") or Instance.new("Pants", ch) o.PantsTemplate = "rbxassetid://" .. pa end
    if ac then
        local ok = pcall(function()
            local o = game:GetObjects("rbxassetid://" .. ac)[1]
            if o and o:IsA("Accessory") then hum:AddAccessory(o) end
        end)
        if not ok then toast("Couldn't load that accessory", false) return end
    end
    toast("Applied (only you can see it)")
end)
connect(lp.CharacterAdded, function()
    task.wait(1.5)
    if state.skin then setSkin(state.skin) end
    if state.outfit then setOutfit(state.outfit[2], state.outfit[3]) end
end)

---- one-tap realistic looks (GTA-style grading)
section(pRe, "Realistic looks  (one tap)")
local realLooks = {
 {"🌇  GTA Sunset", {time=17.9, bright=2.6, exposure=0.35, sat=0.35, con=0.22, bloom=1, sun=0.5, blur=0, dof=0.2, density=0.42, haze=1.8, ambient=rgb(140,100,95), outdoor=rgb(210,140,100), tint=rgb(255,225,190), atmoColor=rgb(255,175,125), shadowSoft=0.3, specScale=0.9, diffScale=0.8, future=true, fx="godrays"}},
 {"☀  GTA Day", {time=13, bright=3, exposure=0.2, sat=0.28, con=0.2, bloom=0.6, sun=0.3, blur=0, dof=0.15, density=0.35, haze=1.2, ambient=rgb(150,150,155), outdoor=rgb(185,185,190), tint=rgb(255,248,235), atmoColor=rgb(190,215,245), shadowSoft=0.25, specScale=1, diffScale=1, future=true, fx="clouds"}},
 {"📷  Real Life", {time=14, bright=3, exposure=0, sat=0.05, con=0.18, bloom=0.3, sun=0.2, blur=0, dof=0.1, density=0.3, haze=0.8, ambient=rgb(120,122,128), outdoor=rgb(150,152,158), tint=rgb(255,252,245), atmoColor=rgb(199,210,225), shadowSoft=0.35, specScale=0.8, diffScale=0.9, future=true, fx=""}},
 {"🌃  Gritty Night", {time=21.5, bright=2.2, exposure=0.7, sat=0.1, con=0.35, bloom=1.2, sun=0, blur=0, dof=0.25, density=0.45, haze=1.8, ambient=rgb(95,100,135), outdoor=rgb(120,125,165), tint=rgb(215,225,255), atmoColor=rgb(110,125,180), shadowSoft=0.2, specScale=1, diffScale=0.7, future=true, fx="rain"}},
 {"🌴  Vice Neon", {time=19, bright=2.4, exposure=0.5, sat=0.6, con=0.28, bloom=1.5, sun=0.2, blur=0, dof=0.15, density=0.4, haze=1.6, ambient=rgb(140,70,170), outdoor=rgb(230,100,170), tint=rgb(255,190,240), atmoColor=rgb(255,120,200), shadowSoft=0.3, specScale=1, diffScale=0.8, future=true, fx="sparkle"}},
}
local lookGrid = new("Frame", {Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 3, Parent = pRe})
new("UIGridLayout", {CellSize = UDim2.new(0.5,-4,0,ROW), CellPadding = UDim2.fromOffset(8,8), Parent = lookGrid})
for _, l in ipairs(realLooks) do
    local b = button(lookGrid, l[1], function() state.presetName = l[1] animateTo(l[2], 1.3) toast(l[1] .. " applied") end)
    b.TextSize = 12
end
button(pRe, "✨   MAKE EVERYTHING REALISTIC", function()
    animateTo(realLooks[2][2], 1.3)
    realisticBody()
    toast("Applying realism…")
    task.spawn(function() toast("Done • " .. upgradeMaterials() .. " parts upgraded") end)
end, true)
new("TextLabel", {Size = UDim2.new(1,0,0,64), BackgroundTransparency = 1, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
    Text = "Roblox can't load real photo textures or new characters from a script. This tab maxes out the engine's lighting, reflections and materials, and lets you dress your own character locally with asset IDs you choose.",
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = pRe})

function realRestore()
    restoreMaterials()
    resetBody()
    pcall(function() Lighting.ShadowSoftness = origRe.shadow Lighting.EnvironmentSpecularScale = origRe.spec Lighting.EnvironmentDiffuseScale = origRe.diff end)
    if terrain then pcall(function() terrain.WaterReflectance = origRe.wref end) end
    if sethiddenproperty and origTech then pcall(sethiddenproperty, Lighting, "Technology", origTech) end
    pcall(function() settings().Rendering.QualityLevel = origQ end)
end
step(0.5, "Polishing realism…")
end

---------------------------------------------------------------- PAGE: Time
local pTime = pages["Time"]
section(pTime, "Time of day")
slider(pTime, "time", "Clock time (0-24)", 0, 24, original.ClockTime, 2, function(v) state.frozenTime = v Lighting.ClockTime = v end)
local timeBtns = new("Frame", {Size = UDim2.new(1,0,0,ROW), BackgroundTransparency = 1, ZIndex = 3, Parent = pTime})
new("UIGridLayout", {CellSize = UDim2.new(0.25,-6,1,0), CellPadding = UDim2.fromOffset(8,0), Parent = timeBtns})
for _, t in ipairs({{"Dawn",6},{"Noon",12},{"Dusk",18},{"Night",0}}) do
    local b = new("TextButton", {BackgroundColor3 = C.card2, Text = t[1], Font = Enum.Font.GothamSemibold, TextSize = 12, TextColor3 = WHITE, AutoButtonColor = false, ZIndex = 3, Parent = timeBtns}, {corner(10)})
    b.MouseButton1Click:Connect(function() animateTo({time = t[2]}, 0.8) end)
end
toggle(pTime, "frozen", "Freeze time", false, function(v) state.frozen = v state.frozenTime = Lighting.ClockTime end)
toggle(pTime, "lapse", "Time lapse (day/night cycle)", false, function(v) state.lapse = v end)
slider(pTime, "lapseSpd", "Lapse speed", 0.05, 5, 0.5, 2, function(v) state.lapseSpeed = v end)

---------------------------------------------------------------- PAGE: Effects
local pFx = pages["Effects"]
section(pFx, "Lighting")
slider(pFx, "bright", "Brightness", 0, 6, original.Brightness, 2, function(v) Lighting.Brightness = v end)
slider(pFx, "exposure", "Exposure", -3, 3, 0, 2, function(v) Lighting.ExposureCompensation = v end)
slider(pFx, "nv", "Night vision (brightens dark scenes)", 0, 1, 0, 2, function(v) state.nv = v applyAmb() end)
section(pFx, "Color")
slider(pFx, "sat", "Saturation", -1, 2, 0, 2, function(v) cc.Saturation = v end)
slider(pFx, "con", "Contrast", -1, 1, 0, 2, function(v) cc.Contrast = v end)
section(pFx, "Post-processing")
slider(pFx, "bloom", "Bloom", 0, 5, 0, 2, function(v) bloom.Intensity = v end)
slider(pFx, "sun", "Sun rays", 0, 1, 0, 2, function(v) sun.Intensity = v end)
slider(pFx, "blur", "Blur", 0, 30, 0, 1, function(v) blur.Size = v end)
slider(pFx, "dof", "Depth of field", 0, 1, 0, 2, function(v) dof.FarIntensity = v end)
section(pFx, "Atmosphere")
slider(pFx, "density", "Density", 0, 1, 0.3, 2, function(v) if not state.nofog then atmo.Density = v end end)
slider(pFx, "haze", "Haze", 0, 10, 0, 1, function(v) atmo.Haze = v end)
step(0.6, "Tuning shaders…")

---------------------------------------------------------------- PAGE: + (sub pages)
local pEx = pages["+"]
local chipBar = new("Frame", {Size = UDim2.new(1,0,0,MOBILE and 36 or 32), BackgroundTransparency = 1, LayoutOrder = 0, ZIndex = 3, Parent = pEx})
new("UIGridLayout", {CellSize = UDim2.new(0.25,-6,1,0), CellPadding = UDim2.fromOffset(8,0), Parent = chipBar})
local subs, chips = {}, {}
local function makeSub(name)
    local f = new("Frame", {Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Visible = false, ZIndex = 3, Parent = pEx})
    new("UIListLayout", {Padding = UDim.new(0,8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f})
    subs[name] = f
    local b = new("TextButton", {BackgroundColor3 = C.card, Text = name, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.muted, AutoButtonColor = false, ZIndex = 3, Parent = chipBar}, {corner(10)})
    chips[name] = b
    return f
end
local function selectSub(name)
    for n, f in pairs(subs) do f.Visible = (n == name) end
    for n, b in pairs(chips) do
        tw(b, {BackgroundColor3 = n == name and ACCENT or C.card, TextColor3 = n == name and WHITE or C.muted}, 0.2)
    end
end
local sEx, sCfg, sSt, sUI = makeSub("Extras"), makeSub("Configs"), makeSub("Startup"), makeSub("UI")
for n, b in pairs(chips) do b.MouseButton1Click:Connect(function() selectSub(n) end) end

-- cinematic bars (behind the UI)
local barTop = new("Frame", {Size = UDim2.new(1,0,0,0), BackgroundColor3 = Color3.new(0,0,0), BorderSizePixel = 0, ZIndex = 0, Parent = gui})
local barBot = new("Frame", {Size = UDim2.new(1,0,0,0), AnchorPoint = Vector2.new(0,1), Position = UDim2.fromScale(0,1), BackgroundColor3 = Color3.new(0,0,0), BorderSizePixel = 0, ZIndex = 0, Parent = gui})

---- Extras
section(sEx, "Visual extras")
toggle(sEx, "fullbright", "Fullbright", false, function(v)
    state.fullbright = v
    if v then Lighting.GlobalShadows = false else Lighting.GlobalShadows = original.GlobalShadows end
    applyAmb()
end)
toggle(sEx, "nofog", "Remove fog", false, function(v)
    state.nofog = v
    atmo.Density = v and 0 or controls.density.get()
    Lighting.FogEnd = v and 1e6 or original.FogEnd
end)
toggle(sEx, "rainbowAmb", "Rainbow ambient", false, function(v) state.rainbowAmb = v if not v then applyAmb() end end)
toggle(sEx, "bars", "Cinematic bars", false, function(v)
    tw(barTop, {Size = UDim2.new(1,0,v and 0.11 or 0,0)}, 0.5)
    tw(barBot, {Size = UDim2.new(1,0,v and 0.11 or 0,0)}, 0.5)
end)
local vigFrames = {}
for _, d in ipairs({{UDim2.new(1,0,0.22,0), UDim2.fromScale(0,0), 90}, {UDim2.new(1,0,0.22,0), UDim2.fromScale(0,0.78), 270}, {UDim2.new(0.18,0,1,0), UDim2.fromScale(0,0), 0}, {UDim2.new(0.18,0,1,0), UDim2.fromScale(0.82,0), 180}}) do
    local f = new("Frame", {Size = d[1], Position = d[2], BackgroundColor3 = Color3.new(0,0,0), BorderSizePixel = 0, ZIndex = 0, Visible = false, Parent = gui})
    table.insert(vigFrames, {f = f, g = new("UIGradient", {Rotation = d[3], Parent = f})})
end
local vigOn, vigStr = false, 0.6
local function applyVig()
    for _, v in ipairs(vigFrames) do
        v.f.Visible = vigOn
        v.g.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 1 - vigStr), NumberSequenceKeypoint.new(1, 1)}
    end
end
toggle(sEx, "vig", "Vignette (cinematic edges)", false, function(v) vigOn = v applyVig() end)
slider(sEx, "vigStr", "Vignette strength", 0, 1, 0.6, 2, function(v) vigStr = v applyVig() end)
slider(sEx, "fov", "Field of view", 30, 120, original.FOV, 0, function(v) state.fov = (math.abs(v - original.FOV) > 0.5) and v or nil cam().FieldOfView = v end)
section(sEx, "Manage")
button(sEx, "↺   Reset everything", function()
    local t = {}
    for k, c in pairs(controls) do t[k] = c.default end
    animateTo(t, 0.8)
    clearActive()
    toast("Everything reset")
end)

---- UI
section(sUI, "Interface")
toggle(sUI, "rainbowUI", "Rainbow accent", false, function(v) state.rainbowUI = v if not v then setAccent(DEFAULT_ACCENT) end end)
toggle(sUI, "feathers", "Falling feathers", true, function(v) state.feathers = v end)
toggle(sUI, "wingsOn", "Window wings", true, function(v) state.wingsOn = v end)
toggle(sUI, "snap", "Snap button to screen edge", true, function(v) state.snap = v end)
slider(sUI, "winT", "Window transparency", 0, 0.7, 0, 2, function(v) win.BackgroundTransparency = v end)
slider(sUI, "uiScale", "UI size", 0.6, 1.4, 1, 2, function(v) uiMul = v applyScale() end)
section(sUI, "Accent color")
local swRow = new("Frame", {Size = UDim2.new(1,0,0,MOBILE and 40 or 34), BackgroundTransparency = 1, ZIndex = 3, Parent = sUI})
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0,10), Parent = swRow})
for _, c in ipairs({Color3.fromRGB(170,140,255), Color3.fromRGB(255,140,200), Color3.fromRGB(110,200,255), Color3.fromRGB(255,215,120), Color3.fromRGB(120,255,180), Color3.fromRGB(255,120,120)}) do
    local sw = new("TextButton", {Size = UDim2.fromOffset(MOBILE and 38 or 32, MOBILE and 38 or 32), BackgroundColor3 = c, Text = "", AutoButtonColor = false, ZIndex = 3, Parent = swRow}, {corner(20)})
    sw.MouseButton1Click:Connect(function() state.rainbowUI = false setAccent(c) end)
end

---------------------------------------------------------------- Configs
local function encodeCurrent()
    local t = {}
    for k, c in pairs(controls) do local v = c.get() if v ~= nil then t[k] = v end end
    return HttpService:JSONEncode(t)
end
local function loadConfig(name, instant)
    local raw = readConfig(name)
    if not raw then return false end
    local ok, t = pcall(HttpService.JSONDecode, HttpService, raw)
    if not ok or type(t) ~= "table" then return false end
    animateTo(t, instant and 0 or 1)
    return true
end

section(sCfg, "Config manager")
if not hasFS then
    new("TextLabel", {Size = UDim2.new(1,0,0,34), BackgroundTransparency = 1, Text = "⚠ No file access in this executor — configs live in memory until you leave the game.",
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(255,190,120), TextWrapped = true, ZIndex = 3, Parent = sCfg})
end
local nameBox = textbox(sCfg, "Config name…")
local cfgList, autoLbl
local refreshConfigs
button(sCfg, "＋   Save current as new config", function()
    local n = cleanName(nameBox.Text)
    if n == "" then toast("Type a name first", false) return end
    if writeConfig(n, encodeCurrent()) then nameBox.Text = "" refreshConfigs() toast("Saved “" .. n .. "”") else toast("Could not write file", false) end
end)
autoLbl = new("TextLabel", {Size = UDim2.new(1,0,0,20), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = sCfg})
accent(autoLbl, "TextColor3")
cfgList = new("Frame", {Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 3, Parent = sCfg})
new("UIListLayout", {Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = cfgList})

function refreshConfigs()
    for _, c in ipairs(cfgList:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
    local names = listConfigs()
    autoLbl.Text = "★ Auto-load config: " .. (settings.autoload ~= "" and settings.autoload or "none")
    if #names == 0 then
        new("TextLabel", {Size = UDim2.new(1,0,0,30), BackgroundTransparency = 1, Text = "No configs yet — save one above.", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.muted, ZIndex = 3, Parent = cfgList})
        return
    end
    for idx, name in ipairs(names) do
        local row = new("Frame", {Size = UDim2.new(1,0,0,ROW + 4), BackgroundColor3 = C.card, LayoutOrder = idx, ZIndex = 3, Parent = cfgList}, {corner(12)})
        new("TextLabel", {Size = UDim2.new(1,-190,1,0), Position = UDim2.fromOffset(12,0), BackgroundTransparency = 1, Text = name, Font = Enum.Font.GothamSemibold, TextSize = 13, TextColor3 = WHITE,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = row})
        local function small(txt, x, w, cb)
            local b = new("TextButton", {Size = UDim2.fromOffset(w, ROW - 10), AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,x,0.5,0), BackgroundColor3 = C.card2, Text = txt,
                Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, AutoButtonColor = false, ZIndex = 5, Parent = row}, {corner(8)})
            b.MouseButton1Click:Connect(function() cb(b) end)
            return b
        end
        local armed = false
        small("✕", -8, 30, function(b)
            if not armed then
                armed = true b.Text = "?" b.BackgroundColor3 = Color3.fromRGB(190,60,80)
                task.delay(2, function() if b.Parent then armed = false b.Text = "✕" b.BackgroundColor3 = C.card2 end end)
            else
                deleteConfig(name)
                if settings.autoload == name then settings.autoload = "" saveSettings() end
                refreshConfigs() toast("Deleted “" .. name .. "”")
            end
        end)
        local star = small("★", -42, 30, function()
            settings.autoload = (settings.autoload == name) and "" or name
            saveSettings() refreshConfigs()
            toast(settings.autoload ~= "" and ("Auto-load set to “" .. name .. "”") or "Auto-load cleared")
        end)
        if settings.autoload == name then star.BackgroundColor3 = ACCENT end
        small("Save", -76, 44, function() if writeConfig(name, encodeCurrent()) then toast("Overwrote “" .. name .. "”") end end)
        small("Load", -124, 48, function() if loadConfig(name) then toast("Loaded “" .. name .. "”") else toast("Config is corrupted", false) end end)
    end
end

button(sCfg, "⧉   Copy current config (JSON)", function()
    if setclipboard then setclipboard(encodeCurrent()) toast("Copied to clipboard") else toast("Clipboard not supported here", false) end
end)
local importBox = textbox(sCfg, "Paste config JSON…")
button(sCfg, "⇩   Import JSON (saves under the name above)", function()
    local ok, t = pcall(HttpService.JSONDecode, HttpService, importBox.Text)
    if not ok or type(t) ~= "table" then toast("Invalid JSON", false) return end
    animateTo(t, 0.8)
    local n = cleanName(nameBox.Text)
    if n ~= "" then writeConfig(n, importBox.Text) refreshConfigs() end
    importBox.Text = ""
    toast(n ~= "" and ("Imported as “" .. n .. "”") or "Imported & applied")
end)
button(sCfg, "⟳   Refresh list", function() refreshConfigs() toast("Refreshed") end)
step(0.75, "Reading configs…")

---------------------------------------------------------------- Startup (auto execute / silent)
local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
local function loaderCode() return 'loadstring(game:HttpGet("' .. settings.url .. '"))()' end
local function queueAuto() if settings.autoexec and settings.url ~= "" and qot then pcall(qot, loaderCode()) end end

section(sSt, "On execute")
toggle(sSt, nil, "Auto-load selected config", false, function(v) settings.autoloadOn = v saveSettings() toast(v and "Config will auto-load" or "Auto-load off") end, {noReg = true, initial = settings.autoloadOn})
new("TextLabel", {Size = UDim2.new(1,0,0,26), BackgroundTransparency = 1, Text = "Pick which config in Configs → ★", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = sSt})
toggle(sSt, nil, "Silent execute (no loading screen, UI closed)", false, function(v) settings.silent = v saveSettings() toast(v and "Silent execute on" or "Silent execute off") end, {noReg = true, initial = settings.silent})
toggle(sSt, nil, "Hide button when silent (RightShift shows it)", false, function(v) settings.hideOrb = v saveSettings() toast(v and "Button hidden next run" or "Button stays visible") end, {noReg = true, initial = settings.hideOrb})
section(sSt, "Auto execute (re-run on teleport / join)")
toggle(sSt, nil, "Auto execute", false, function(v) settings.autoexec = v saveSettings() queueAuto() toast(v and "Auto execute on" or "Auto execute off") end, {noReg = true, initial = settings.autoexec})
local urlBox = textbox(sSt, "Raw script URL (for the loader)…", settings.url)
urlBox.FocusLost:Connect(function() settings.url = urlBox.Text saveSettings() queueAuto() end)
button(sSt, "⧉   Copy loader line", function()
    settings.url = urlBox.Text saveSettings()
    if settings.url == "" then toast("Enter the script URL first", false) return end
    if setclipboard then setclipboard(loaderCode()) toast("Loader copied") else toast("Clipboard not supported", false) end
end)
button(sSt, "⬇   Install autoexec file", function()
    settings.url = urlBox.Text saveSettings()
    if settings.url == "" then toast("Enter the script URL first", false) return end
    if not hasFS then toast("No file access in this executor", false) return end
    local ok1 = pcall(writefile, "../autoexec/angelWareShaders.lua", loaderCode())
    local ok2 = pcall(writefile, "../autoexecute/angelWareShaders.lua", loaderCode())
    if ok1 or ok2 then toast("Autoexec file written")
    else
        pcall(writefile, ROOT .. "/autoexec.lua", loaderCode())
        toast("Saved to workspace/" .. ROOT .. "/autoexec.lua — move it to your autoexec folder", false)
    end
end)
new("TextLabel", {Size = UDim2.new(1,0,0,48), BackgroundTransparency = 1, TextWrapped = true, Text = "Auto execute re-queues the loader on every teleport. For launch-time execution, put the loader file in your executor's autoexec folder.",
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = sSt})
connect(lp.OnTeleport, function() queueAuto() end)
queueAuto()

selectSub("Extras")
selectTab("Presets")
refreshConfigs()

---------------------------------------------------------------- winged toggle button
local GOLD = Color3.fromRGB(255, 222, 140)
local holderBase = MOBILE and 0.9 or 0.8
local holderHover = false
local holder = new("Frame", {Name = "WingToggle", Size = UDim2.fromOffset(200,116), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromOffset(110,300), BackgroundTransparency = 1, ZIndex = 10, Parent = gui})
local hs = new("UIScale", {Scale = 0, Parent = holder})
local CY = 0.58
local holderWings = buildWings(holder, UDim.new(0.5,0), UDim.new(CY,0), 62, 12, 33, 11, false)

-- pulsing aura rings
for i = 0, 1 do
    local aura = new("Frame", {Size = UDim2.fromOffset(64,64), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,CY), BackgroundTransparency = 1, ZIndex = 9, Parent = holder}, {corner(80)})
    local st = new("UIStroke", {Thickness = 2, Transparency = 0.3, Parent = aura}) accent(st, "Color")
    task.delay(i * 0.9, function()
        local info = TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
        TweenService:Create(aura, info, {Size = UDim2.fromOffset(116,116)}):Play()
        TweenService:Create(st, info, {Transparency = 1}):Play()
    end)
end
local glow = new("Frame", {Size = UDim2.fromOffset(86,86), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,CY), BackgroundTransparency = 0.85, ZIndex = 10, Parent = holder}, {corner(44)})
accent(glow, "BackgroundColor3")

-- rotating ring of gold dots
local ring = new("Frame", {Size = UDim2.fromOffset(88,88), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,CY), BackgroundTransparency = 1, ZIndex = 12, Parent = holder})
for i = 1, 14 do
    local a = i / 14 * math.pi * 2
    local big = i % 2 == 0
    local d = big and 5 or 3
    new("Frame", {Size = UDim2.fromOffset(d,d), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5, math.cos(a) * 41, 0.5, math.sin(a) * 41), BackgroundColor3 = GOLD,
        BackgroundTransparency = big and 0.1 or 0.5, BorderSizePixel = 0, ZIndex = 12, Parent = ring}, {corner(5)})
end

-- golden halo with glow
local halo = new("Frame", {Size = UDim2.fromOffset(42,12), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.1), BackgroundTransparency = 1, ZIndex = 14, Parent = holder}, {corner(6)})
new("UIStroke", {Thickness = 3, Color = GOLD, Parent = halo})
local haloGlow = new("Frame", {Size = UDim2.fromScale(1.3,1.9), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5), BackgroundTransparency = 1, ZIndex = 13, Parent = halo}, {corner(10)})
new("UIStroke", {Thickness = 7, Color = GOLD, Transparency = 0.75, Parent = haloGlow})

-- pearl orb
local orb = new("Frame", {Size = UDim2.fromOffset(56,56), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,CY), BackgroundColor3 = WHITE, ZIndex = 13, Parent = holder}, {corner(28)})
new("UIGradient", {Color = ColorSequence.new(WHITE, Color3.fromRGB(172,142,255)), Rotation = 90, Parent = orb})
local orbStroke = new("UIStroke", {Thickness = 3, Color = WHITE, Parent = orb})
local orbGrad = new("UIGradient", {Color = ColorSequence.new{ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(1, GOLD)}, Parent = orbStroke})
table.insert(shimmers, {g = orbGrad, rot = true})
new("Frame", {Size = UDim2.fromOffset(22,9), Position = UDim2.fromScale(0.18,0.13), Rotation = -25, BackgroundColor3 = WHITE, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 15, Parent = orb}, {corner(5)})
new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "☁", TextSize = 26, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(92,62,176), ZIndex = 14, Parent = orb})

-- weather-active badge
local weatherBadge = new("Frame", {Size = UDim2.fromOffset(14,14), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,22,CY,-22), BackgroundColor3 = Color3.fromRGB(110,240,170), Visible = false, ZIndex = 16, Parent = holder},
    {corner(7), new("UIStroke", {Color = WHITE, Thickness = 2})})

-- label
local tag = new("TextLabel", {Size = UDim2.fromOffset(120,14), AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(0.5,0,CY,38), BackgroundTransparency = 1, Text = "angelWare",
    Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE, ZIndex = 14, Parent = holder})
new("UIStroke", {Thickness = 1, Color = Color3.fromRGB(40,25,80), Transparency = 0.4, Parent = tag})
table.insert(shimmers, {g = new("UIGradient", {Color = ColorSequence.new{ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, GOLD), ColorSequenceKeypoint.new(1, WHITE)}, Parent = tag})})

-- orbiting sparkles
local orbiters = {}
for i = 1, 3 do
    orbiters[i] = new("TextLabel", {Size = UDim2.fromOffset(12,12), AnchorPoint = Vector2.new(0.5,0.5), BackgroundTransparency = 1, Text = "✦", TextSize = 12, Font = Enum.Font.GothamBold,
        TextColor3 = GOLD, ZIndex = 15, Parent = holder})
end

-- tooltip bubble
local tipBubble = new("Frame", {Size = UDim2.fromOffset(112,26), AnchorPoint = Vector2.new(0.5,1), Position = UDim2.new(0.5,0,0,6), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 20, Parent = holder}, {corner(13)})
local tipTxt = new("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "Tap to open ✦", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(92,62,176), TextTransparency = 1, ZIndex = 21, Parent = tipBubble})
local function showTip()
    tw(tipBubble, {BackgroundTransparency = 0.05}, 0.3) tw(tipTxt, {TextTransparency = 0}, 0.3)
    task.delay(4, function() tw(tipBubble, {BackgroundTransparency = 1}, 0.4) tw(tipTxt, {TextTransparency = 1}, 0.4) end)
end

local hit = new("TextButton", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 30, Parent = holder})
hit.MouseEnter:Connect(function() holderHover = true tw(hs, {Scale = holderBase * 1.1}, 0.25, Enum.EasingStyle.Back) end)
hit.MouseLeave:Connect(function() holderHover = false tw(hs, {Scale = holderBase}, 0.25) end)
hit.MouseButton1Down:Connect(function() tw(hs, {Scale = holderBase * 0.92}, 0.1) end)
hit.MouseButton1Up:Connect(function() tw(hs, {Scale = holderBase * (holderHover and 1.1 or 1)}, 0.2, Enum.EasingStyle.Back) end)

---------------------------------------------------------------- open / close
local open = false
local function setOpen(v)
    open = v
    if v then
        local c = holder.AbsolutePosition + holder.AbsoluteSize / 2
        local rf = new("Frame", {Size = UDim2.fromOffset(30,30), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromOffset(c.X, c.Y), BackgroundTransparency = 1, ZIndex = 61, Parent = gui}, {corner(200)})
        local rs = new("UIStroke", {Thickness = 3, Color = Color3.fromRGB(255,222,140), Parent = rf})
        tw(rf, {Size = UDim2.fromOffset(240,240)}, 0.7, Enum.EasingStyle.Quad)
        tw(rs, {Transparency = 1, Thickness = 8}, 0.7)
        Debris:AddItem(rf, 0.8)
    end
    tw(orb, {Size = UDim2.fromOffset(42,42)}, 0.08)
    task.delay(0.08, function() tw(orb, {Size = UDim2.fromOffset(52,52)}, 0.25, Enum.EasingStyle.Back) end)
    if v then
        reclamp(win)
        rigWings.u = 0
        win.Visible = true
        tw(openVal, {Value = 1}, 0.45, Enum.EasingStyle.Back)
    else
        tw(openVal, {Value = 0}, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.delay(0.27, function() if not open then win.Visible = false end end)
    end
end
local function snapHolder()
    if not state.snap then return end
    local vp = gui.AbsoluteSize
    local hw = holder.AbsoluteSize.X / 2
    local x = holder.Position.X.Offset
    local tx = (x < vp.X / 2) and (hw + 6) or (vp.X - hw - 6)
    tw(holder, {Position = UDim2.fromOffset(tx, holder.Position.Y.Offset)}, 0.4, Enum.EasingStyle.Back)
end
draggable(hit, holder, function() setOpen(not open) end, snapHolder)
draggable(dragHandle, win)
closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)
connect(UIS.InputBegan, function(i, gp)
    if gp or i.KeyCode ~= Enum.KeyCode.RightShift then return end
    if not holder.Visible then holder.Visible = true setOpen(true) else setOpen(not open) end
end)
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
    applyScale() reclamp(holder) if open then reclamp(win) end
end)

-- initial placement
do
    local vp = gui.AbsoluteSize
    win.Position = UDim2.fromOffset(vp.X / 2, vp.Y / 2)
    holder.Position = UDim2.fromOffset(math.clamp(90, 80, math.max(80, vp.X - 80)), vp.Y * 0.5)
end

---------------------------------------------------------------- main animation loop
local t0, hue = 0, 0
local fpsAcc, fpsN = 0, 0
connect(RunService.RenderStepped, function(dt)
    t0 += dt
    for i = #wingSets, 1, -1 do
        local s = wingSets[i]
        if not s.parent.Parent then table.remove(wingSets, i)
        elseif s == holderWings then s.update(t0, open and 9 or (holderHover and 7 or 4), (open or holderHover) and 5 or 2, dt)
        elseif s == rigWings then s.update(t0, open and 6 or 2, 3, dt)
        else s.update(t0, 7, 3.5, dt) end
    end
    for i = #shimmers, 1, -1 do
        local s = shimmers[i]
        if not s.g.Parent then table.remove(shimmers, i)
        elseif s.rot then s.g.Rotation = (t0 * (open and 140 or 70)) % 360
        else s.g.Offset = Vector2.new(math.sin(t0 * 1.5) * 0.6, 0) end
    end
    halo.Position = UDim2.new(0.5, 0, 0.1, math.sin(t0 * 2) * 2)
    for i, o in ipairs(orbiters) do
        local a = t0 * 1.6 + i * 2.094
        o.Position = UDim2.new(0.5, math.cos(a) * 42, 0.56, math.sin(a) * 15)
        o.ZIndex = math.sin(a) > 0 and 15 or 8
        o.TextTransparency = 0.05 + (1 - (math.sin(a) + 1) / 2) * 0.5
    end
    ring.Rotation = t0 * 40
    weatherBadge.Visible = state.fxOn and state.fxName ~= ""
    fpsAcc += dt fpsN += 1
    if fpsAcc >= 0.5 then
        fpsLbl.Text = math.floor(fpsN / fpsAcc + 0.5) .. " fps"
        presetLbl.Text = "Preset: " .. state.presetName
        fpsAcc, fpsN = 0, 0
    end
    rig.Position = win.Position
    rig.Visible = win.Visible and state.wingsOn and not state.min
    rigScale.Scale = winScale.Scale
    fxUpdate(dt)
    glow.BackgroundTransparency = 0.85 + math.sin(t0 * 3) * 0.07
    strokeGrad.Rotation = (t0 * 60) % 360
    bgGrad.Rotation = 45 + math.sin(t0 * 0.5) * 25

    if state.rainbowUI then hue = (hue + dt * 0.2) % 1 setAccent(Color3.fromHSV(hue, 0.55, 1)) end
    if state.rainbowAmb then
        local c = Color3.fromHSV((t0 * 0.1) % 1, 0.5, 1)
        Lighting.Ambient = c Lighting.OutdoorAmbient = c
    end
    if state.fullbright then Lighting.Ambient = WHITE Lighting.OutdoorAmbient = WHITE end
    if state.fov then local c = cam() if c and math.abs(c.FieldOfView - state.fov) > 0.01 then c.FieldOfView = state.fov end end

    if state.lapse then
        local nt = (Lighting.ClockTime + dt * state.lapseSpeed) % 24
        Lighting.ClockTime = nt
        state.frozenTime = nt
        if open and controls.time then controls.time.set(nt, true) end
    elseif state.frozen then
        Lighting.ClockTime = state.frozenTime
    end
    if open then
        local ct = Lighting.ClockTime
        clockLbl.Text = string.format("%02d:%02d", math.floor(ct) % 24, math.floor((ct % 1) * 60))
    end
end)

---------------------------------------------------------------- cleanup
local function destroyAll()
    pcall(realRestore)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for _, o in ipairs({cc, bloom, sun, blur, dof, atmo}) do pcall(function() o:Destroy() end) end
    pcall(function()
        Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = original.Brightness, original.Ambient, original.Outdoor
        Lighting.FogEnd, Lighting.GlobalShadows, Lighting.ExposureCompensation = original.FogEnd, original.GlobalShadows, 0
        cam().FieldOfView = original.FOV
    end)
    pcall(function() gui:Destroy() end)
    genv.__awDestroy = nil
end
genv.__awDestroy = destroyAll
button(sEx, "📸   Screenshot mode (hide UI 5s)", function()
    setOpen(false)
    holder.Visible = false
    task.delay(5, function() holder.Visible = true end)
end)
button(sEx, "✖   Destroy angelWare", function()
    local t = {}
    for _, k in ipairs(lookKeys) do t[k] = controls[k].default end
    animateTo(t, 0.4)
    task.wait(0.5)
    destroyAll()
end)

---------------------------------------------------------------- boot finish
if settings.autoloadOn and settings.autoload ~= "" then
    step(0.9, "Applying config “" .. settings.autoload .. "”…")
    loadConfig(settings.autoload, true)
end
if L then
    L.set(1, "Welcome, angel ☁")
    task.wait(math.max(4.2 - (os.clock() - L.t0), 0.8))
    L.finish()
    task.wait(0.6)
end
if silent and settings.hideOrb then
    holder.Visible = false
else
    tw(hs, {Scale = holderBase}, 0.6, Enum.EasingStyle.Back)
    if silent then task.delay(1.2, showTip) end
end
if not silent then
    task.wait(0.25)
    setOpen(true)
end
print("[angelWare Shaders v5] loaded ☁" .. (silent and " (silent)" or ""))
