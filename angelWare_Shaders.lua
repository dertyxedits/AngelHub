--[[
    ☁ angelWare Shaders ☁
    Draggable winged toggle • Presets • Time control • Effects • Extra (+)
    Toggle: click the winged halo  |  RightShift
]]

local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS          = game:GetService("UserInputService")
local RunService   = game:GetService("RunService")
local Lighting     = game:GetService("Lighting")
local CoreGui      = game:GetService("CoreGui")
local cam          = workspace.CurrentCamera

-- Cleanup old copy
local function getParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and ui then return ui end
    ok, ui = pcall(function() return CoreGui.Name and CoreGui end)
    if ok and ui then return ui end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end
local parent = getParent()
if parent:FindFirstChild("angelWareShaders") then parent.angelWareShaders:Destroy() end
for _, n in ipairs({"AW_CC","AW_Bloom","AW_Sun","AW_Blur","AW_DOF","AW_Atmo"}) do
    local o = Lighting:FindFirstChild(n) if o then o:Destroy() end
end

---------------------------------------------------------------- helpers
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

local WHITE  = Color3.fromRGB(255, 255, 255)
local ACCENT = Color3.fromRGB(170, 140, 255)
local accentItems = {} -- {inst, prop}
local function accent(inst, prop) table.insert(accentItems, {inst, prop}); inst[prop] = ACCENT end
local function setAccent(c)
    ACCENT = c
    for _, a in ipairs(accentItems) do if a[1].Parent then a[1][a[2]] = c end end
end

local conns = {}
local function connect(sig, fn) local c = sig:Connect(fn) table.insert(conns, c) return c end

local function draggable(handle, target, onClick)
    local dragging, startPos, startInput, moved
    connect(handle.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            startInput = i.Position
            startPos = target.Position
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            if d.Magnitude > 5 then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
    connect(UIS.InputEnded, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if not moved and onClick then onClick() end
        end
    end)
end

---------------------------------------------------------------- effects
local cc    = new("ColorCorrectionEffect", {Name="AW_CC", Parent=Lighting})
local bloom = new("BloomEffect", {Name="AW_Bloom", Intensity=0, Size=24, Threshold=2, Parent=Lighting})
local sun   = new("SunRaysEffect", {Name="AW_Sun", Intensity=0, Spread=0.5, Parent=Lighting})
local blur  = new("BlurEffect", {Name="AW_Blur", Size=0, Parent=Lighting})
local dof   = new("DepthOfFieldEffect", {Name="AW_DOF", FarIntensity=0, FocusDistance=60, InFocusRadius=40, NearIntensity=0, Parent=Lighting})
local atmo  = new("Atmosphere", {Name="AW_Atmo", Density=0.3, Offset=0.25, Color=Color3.fromRGB(199,199,199), Decay=Color3.fromRGB(106,112,125), Glare=0, Haze=0, Parent=Lighting})

local original = {
    Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
    Exposure = Lighting.ExposureCompensation, Ambient = Lighting.Ambient,
    Outdoor = Lighting.OutdoorAmbient, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart,
    FOV = cam.FieldOfView, GlobalShadows = Lighting.GlobalShadows,
}

local state = { frozen=false, frozenTime=Lighting.ClockTime, lapse=false, lapseSpeed=0.5,
    fullbright=false, nofog=false, rainbowUI=false, rainbowAmb=false, feathers=true }

---------------------------------------------------------------- presets
local presets = {
    {name="Default",   icon="🌍", Time=original.ClockTime, Brightness=original.Brightness, Exposure=0, Ambient=original.Ambient, Outdoor=original.Outdoor,
        sat=0, con=0, bri=0, tint=WHITE, bloom=0, sun=0, blur=0, dof=0, density=0.3, haze=0, glare=0, atmoColor=Color3.fromRGB(199,199,199)},
    {name="Angelic",   icon="👼", Time=12, Brightness=3, Exposure=0.4, Ambient=Color3.fromRGB(190,190,220), Outdoor=Color3.fromRGB(220,220,255),
        sat=0.15, con=0.05, bri=0.05, tint=Color3.fromRGB(255,245,255), bloom=1.2, sun=0.35, blur=0, dof=0.15, density=0.35, haze=1.2, glare=0.6, atmoColor=Color3.fromRGB(235,225,255)},
    {name="Sunset",    icon="🌅", Time=17.6, Brightness=2.5, Exposure=0.2, Ambient=Color3.fromRGB(120,70,60), Outdoor=Color3.fromRGB(190,110,80),
        sat=0.3, con=0.1, bri=0, tint=Color3.fromRGB(255,215,185), bloom=0.8, sun=0.3, blur=0, dof=0.1, density=0.4, haze=1.5, glare=0.8, atmoColor=Color3.fromRGB(255,170,120)},
    {name="Cyberpunk", icon="🌆", Time=0, Brightness=2, Exposure=0.3, Ambient=Color3.fromRGB(60,0,120), Outdoor=Color3.fromRGB(0,120,200),
        sat=0.5, con=0.25, bri=0, tint=Color3.fromRGB(230,180,255), bloom=1.6, sun=0, blur=0, dof=0.2, density=0.45, haze=2, glare=0, atmoColor=Color3.fromRGB(150,60,255)},
    {name="Noir",      icon="🎞", Time=14, Brightness=2, Exposure=0, Ambient=Color3.fromRGB(90,90,90), Outdoor=Color3.fromRGB(110,110,110),
        sat=-1, con=0.35, bri=-0.02, tint=WHITE, bloom=0.4, sun=0.1, blur=0, dof=0.15, density=0.35, haze=1, glare=0, atmoColor=Color3.fromRGB(180,180,180)},
    {name="Dreamy",    icon="☁", Time=9, Brightness=3, Exposure=0.5, Ambient=Color3.fromRGB(200,170,220), Outdoor=Color3.fromRGB(230,200,240),
        sat=0.2, con=-0.05, bri=0.08, tint=Color3.fromRGB(255,230,250), bloom=2, sun=0.2, blur=2, dof=0.4, density=0.5, haze=2.5, glare=0.3, atmoColor=Color3.fromRGB(255,210,245)},
    {name="Realistic", icon="📷", Time=13.5, Brightness=3, Exposure=0, Ambient=Color3.fromRGB(110,115,125), Outdoor=Color3.fromRGB(140,145,155),
        sat=0.1, con=0.12, bri=0, tint=Color3.fromRGB(255,252,245), bloom=0.5, sun=0.15, blur=0, dof=0.1, density=0.3, haze=0.6, glare=0.2, atmoColor=Color3.fromRGB(199,210,225)},
    {name="Vibrant",   icon="🌈", Time=12, Brightness=3, Exposure=0.2, Ambient=Color3.fromRGB(130,130,130), Outdoor=Color3.fromRGB(160,160,160),
        sat=0.7, con=0.2, bri=0.02, tint=WHITE, bloom=0.8, sun=0.2, blur=0, dof=0, density=0.25, haze=0.4, glare=0, atmoColor=Color3.fromRGB(190,210,255)},
    {name="Frozen",    icon="❄", Time=11, Brightness=3, Exposure=0.2, Ambient=Color3.fromRGB(120,150,190), Outdoor=Color3.fromRGB(150,190,230),
        sat=-0.15, con=0.1, bri=0.03, tint=Color3.fromRGB(200,230,255), bloom=1, sun=0.2, blur=0, dof=0.15, density=0.45, haze=1.8, glare=0.2, atmoColor=Color3.fromRGB(200,230,255)},
    {name="Nightmare", icon="💀", Time=2, Brightness=0.6, Exposure=-0.3, Ambient=Color3.fromRGB(40,0,0), Outdoor=Color3.fromRGB(70,10,10),
        sat=-0.2, con=0.4, bri=-0.05, tint=Color3.fromRGB(255,170,170), bloom=0.6, sun=0, blur=0, dof=0.3, density=0.6, haze=3, glare=0, atmoColor=Color3.fromRGB(120,20,20)},
}

---------------------------------------------------------------- GUI root
local gui = new("ScreenGui", {Name="angelWareShaders", ResetOnSpawn=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, IgnoreGuiInset=true})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
gui.Parent = parent

-- Window
local win = new("Frame", {Name="Window", Size=UDim2.fromOffset(400, 440), Position=UDim2.new(0.5,-200,0.5,-220),
    BackgroundColor3=Color3.fromRGB(16,14,28), BorderSizePixel=0, ClipsDescendants=true, Visible=false, Parent=gui})
corner(16).Parent = win
local scale = new("UIScale", {Scale=0, Parent=win})
local bgGrad = new("UIGradient", {Color=ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(28,20,52)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(14,12,26)), ColorSequenceKeypoint.new(1, Color3.fromRGB(30,18,48))},
    Rotation=45, Parent=win})
local stroke = new("UIStroke", {Thickness=2, Transparency=0.15, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=win})
local strokeGrad = new("UIGradient", {Color=ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255,255,255)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(170,140,255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255,255,255))}, Parent=stroke})

-- falling feathers background
local featherLayer = new("Frame", {Size=UDim2.fromScale(1,1), BackgroundTransparency=1, ZIndex=0, Parent=win})
local function spawnFeather(delay)
    task.spawn(function()
        task.wait(delay)
        while gui.Parent do
            if state.feathers and win.Visible then
                local f = new("Frame", {Size=UDim2.fromOffset(math.random(5,9), math.random(10,16)), BackgroundColor3=WHITE,
                    BackgroundTransparency=0.75, Position=UDim2.new(math.random(), 0, 0, -20), Rotation=math.random(-60,60), BorderSizePixel=0, Parent=featherLayer}, {corner(8)})
                local t = math.random(40,80)/10
                tw(f, {Position=UDim2.new(f.Position.X.Scale + (math.random()-0.5)*0.2, 0, 1, 20), Rotation=f.Rotation+math.random(-120,120), BackgroundTransparency=1}, t, Enum.EasingStyle.Sine)
                game:GetService("Debris"):AddItem(f, t + 0.1)
            end
            task.wait(math.random(4,9)/10)
        end
    end)
end
spawnFeather(0); spawnFeather(0.3)

-- Title bar
local top = new("Frame", {Size=UDim2.new(1,0,0,46), BackgroundTransparency=1, ZIndex=2, Parent=win})
local title = new("TextLabel", {Size=UDim2.new(1,-60,1,0), Position=UDim2.fromOffset(16,0), BackgroundTransparency=1,
    Text="☁  angelWare <font color='#aa8cff'>Shaders</font>", RichText=true, Font=Enum.Font.GothamBold, TextSize=19, TextColor3=WHITE,
    TextXAlignment=Enum.TextXAlignment.Left, ZIndex=3, Parent=top})
local closeBtn = new("TextButton", {Size=UDim2.fromOffset(30,30), Position=UDim2.new(1,-40,0,8), BackgroundColor3=Color3.fromRGB(40,34,66),
    Text="✕", Font=Enum.Font.GothamBold, TextSize=14, TextColor3=WHITE, AutoButtonColor=false, ZIndex=3, Parent=top}, {corner(15)})
local sub = new("TextLabel", {Size=UDim2.new(1,0,0,14), Position=UDim2.fromOffset(0,44), BackgroundTransparency=1, Text="", Parent=win})

-- Tab bar
local tabBar = new("Frame", {Size=UDim2.new(1,-24,0,34), Position=UDim2.fromOffset(12,50), BackgroundColor3=Color3.fromRGB(26,22,46), ZIndex=2, Parent=win}, {corner(10)})
new("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,4), HorizontalAlignment=Enum.HorizontalAlignment.Center, VerticalAlignment=Enum.VerticalAlignment.Center, Parent=tabBar})
new("UIPadding", {PaddingLeft=UDim.new(0,4), PaddingRight=UDim.new(0,4), Parent=tabBar})

local pages, tabBtns = {}, {}
local function makePage(name)
    local p = new("ScrollingFrame", {Name=name, Size=UDim2.new(1,-24,1,-100), Position=UDim2.fromOffset(12,92), BackgroundTransparency=1,
        BorderSizePixel=0, ScrollBarThickness=3, CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y, Visible=false, ZIndex=2, Parent=win})
    new("UIListLayout", {Padding=UDim.new(0,8), SortOrder=Enum.SortOrder.LayoutOrder, Parent=p})
    new("UIPadding", {PaddingRight=UDim.new(0,6), PaddingBottom=UDim.new(0,10), Parent=p})
    p.ScrollBarImageColor3 = ACCENT
    pages[name] = p
    return p
end
local function selectTab(name)
    for n, p in pairs(pages) do p.Visible = (n == name) end
    for n, b in pairs(tabBtns) do
        local on = n == name
        tw(b, {BackgroundTransparency = on and 0 or 1, TextColor3 = on and WHITE or Color3.fromRGB(170,165,200)}, 0.2)
    end
end
local tabNames = {"Presets", "Time", "Effects", "+"}
for _, n in ipairs(tabNames) do
    makePage(n)
    local b = new("TextButton", {Size=UDim2.new(n=="+" and 0.14 or 0.28,-4,1,-8), BackgroundTransparency=1, Text=n, Font=Enum.Font.GothamBold,
        TextSize=n=="+" and 20 or 13, TextColor3=Color3.fromRGB(170,165,200), AutoButtonColor=false, ZIndex=3, Parent=tabBar}, {corner(8)})
    accent(b, "BackgroundColor3")
    tabBtns[n] = b
    b.MouseButton1Click:Connect(function() selectTab(n) end)
end

---------------------------------------------------------------- widgets
local function section(page, text)
    new("TextLabel", {Size=UDim2.new(1,0,0,20), BackgroundTransparency=1, Text=text:upper(), Font=Enum.Font.GothamBold, TextSize=11,
        TextColor3=Color3.fromRGB(150,140,190), TextXAlignment=Enum.TextXAlignment.Left, ZIndex=3, Parent=page})
end

local function button(page, text, cb)
    local b = new("TextButton", {Size=UDim2.new(1,0,0,36), BackgroundColor3=Color3.fromRGB(34,28,60), Text=text, Font=Enum.Font.GothamSemibold,
        TextSize=14, TextColor3=WHITE, AutoButtonColor=false, ZIndex=3, Parent=page}, {corner(10)})
    b.MouseEnter:Connect(function() tw(b, {BackgroundColor3=Color3.fromRGB(52,42,92)}, 0.15) end)
    b.MouseLeave:Connect(function() tw(b, {BackgroundColor3=Color3.fromRGB(34,28,60)}, 0.15) end)
    b.MouseButton1Click:Connect(cb)
    return b
end

local function toggle(page, text, default, cb)
    local row = new("TextButton", {Size=UDim2.new(1,0,0,36), BackgroundColor3=Color3.fromRGB(26,22,46), Text="", AutoButtonColor=false, ZIndex=3, Parent=page}, {corner(10)})
    new("TextLabel", {Size=UDim2.new(1,-70,1,0), Position=UDim2.fromOffset(12,0), BackgroundTransparency=1, Text=text, Font=Enum.Font.GothamMedium,
        TextSize=14, TextColor3=WHITE, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4, Parent=row})
    local pill = new("Frame", {Size=UDim2.fromOffset(40,20), Position=UDim2.new(1,-52,0.5,-10), BackgroundColor3=Color3.fromRGB(55,50,80), ZIndex=4, Parent=row}, {corner(10)})
    local knob = new("Frame", {Size=UDim2.fromOffset(16,16), Position=UDim2.fromOffset(2,2), BackgroundColor3=WHITE, ZIndex=5, Parent=pill}, {corner(8)})
    local on = default
    local function render(anim)
        local d = anim and 0.2 or 0
        tw(knob, {Position = on and UDim2.fromOffset(22,2) or UDim2.fromOffset(2,2)}, d, Enum.EasingStyle.Back)
        tw(pill, {BackgroundColor3 = on and ACCENT or Color3.fromRGB(55,50,80)}, d)
    end
    render(false)
    row.MouseButton1Click:Connect(function() on = not on render(true) cb(on) end)
    return function(v) on = v render(true) end
end

local sliderSetters = {}
local function slider(page, key, text, min, max, def, dec, cb)
    local f = new("Frame", {Size=UDim2.new(1,0,0,50), BackgroundColor3=Color3.fromRGB(26,22,46), ZIndex=3, Parent=page}, {corner(10)})
    new("TextLabel", {Size=UDim2.new(0.6,0,0,22), Position=UDim2.fromOffset(12,4), BackgroundTransparency=1, Text=text, Font=Enum.Font.GothamMedium,
        TextSize=13, TextColor3=WHITE, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4, Parent=f})
    local val = new("TextLabel", {Size=UDim2.new(0.3,0,0,22), Position=UDim2.new(0.7,-12,0,4), BackgroundTransparency=1, Text="", Font=Enum.Font.GothamBold,
        TextSize=13, TextColor3=ACCENT, TextXAlignment=Enum.TextXAlignment.Right, ZIndex=4, Parent=f})
    accent(val, "TextColor3")
    local bar = new("TextButton", {Size=UDim2.new(1,-24,0,6), Position=UDim2.fromOffset(12,34), BackgroundColor3=Color3.fromRGB(50,44,80), Text="", AutoButtonColor=false, ZIndex=4, Parent=f}, {corner(3)})
    local fill = new("Frame", {Size=UDim2.fromScale(0,1), BorderSizePixel=0, ZIndex=5, Parent=bar}, {corner(3)})
    accent(fill, "BackgroundColor3")
    local knob = new("Frame", {Size=UDim2.fromOffset(14,14), AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0,0.5), BackgroundColor3=WHITE, ZIndex=6, Parent=bar}, {corner(7)})
    local function set(v, silent)
        v = math.clamp(v, min, max)
        local m = 10 ^ dec
        v = math.floor(v * m + 0.5) / m
        local r = (v - min) / (max - min)
        fill.Size = UDim2.fromScale(r, 1)
        knob.Position = UDim2.fromScale(r, 0.5)
        val.Text = tostring(v)
        if not silent then cb(v) end
    end
    local dragging = false
    local function fromInput(x) set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)) end
    connect(bar.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true fromInput(i.Position.X) tw(knob, {Size=UDim2.fromOffset(18,18)}, 0.1)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then fromInput(i.Position.X) end
    end)
    connect(UIS.InputEnded, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false tw(knob, {Size=UDim2.fromOffset(14,14)}, 0.1)
        end
    end)
    set(def, true)
    sliderSetters[key] = set
    return set
end

---------------------------------------------------------------- PAGE: Presets
local pPre = pages["Presets"]
section(pPre, "Shader presets")
local grid = new("Frame", {Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, ZIndex=3, Parent=pPre})
new("UIGridLayout", {CellSize=UDim2.new(0.5,-4,0,46), CellPadding=UDim2.fromOffset(8,8), Parent=grid})

local function applyPreset(p)
    state.frozenTime = p.Time
    Lighting.ClockTime = p.Time
    tw(Lighting, {Brightness=p.Brightness, ExposureCompensation=p.Exposure, Ambient=p.Ambient, OutdoorAmbient=p.Outdoor}, 1.2)
    tw(cc, {Saturation=p.sat, Contrast=p.con, Brightness=p.bri, TintColor=p.tint}, 1.2)
    tw(bloom, {Intensity=p.bloom}, 1.2)
    tw(sun, {Intensity=p.sun}, 1.2)
    tw(blur, {Size=p.blur}, 1.2)
    tw(dof, {FarIntensity=p.dof}, 1.2)
    tw(atmo, {Density=p.density, Haze=p.haze, Glare=p.glare, Color=p.atmoColor}, 1.2)
    local s = sliderSetters
    s.time(p.Time, true) s.bright(p.Brightness, true) s.exposure(p.Exposure, true)
    s.sat(p.sat, true) s.con(p.con, true) s.bloom(p.bloom, true) s.sun(p.sun, true)
    s.blur(p.blur, true) s.dof(p.dof, true) s.haze(p.haze, true)
end

for _, p in ipairs(presets) do
    local b = new("TextButton", {BackgroundColor3=Color3.fromRGB(34,28,60), Text="", AutoButtonColor=false, ZIndex=3, Parent=grid}, {corner(12)})
    new("TextLabel", {Size=UDim2.fromOffset(34,46), BackgroundTransparency=1, Text=p.icon, TextSize=20, Font=Enum.Font.GothamBold, TextColor3=WHITE, Position=UDim2.fromOffset(6,0), ZIndex=4, Parent=b})
    new("TextLabel", {Size=UDim2.new(1,-46,1,0), Position=UDim2.fromOffset(42,0), BackgroundTransparency=1, Text=p.name, TextXAlignment=Enum.TextXAlignment.Left,
        Font=Enum.Font.GothamSemibold, TextSize=14, TextColor3=WHITE, ZIndex=4, Parent=b})
    local st = new("UIStroke", {Color=ACCENT, Thickness=0, Transparency=0.2, Parent=b})
    accent(st, "Color")
    b.MouseEnter:Connect(function() tw(b, {BackgroundColor3=Color3.fromRGB(56,44,98)}, 0.15) tw(st, {Thickness=1.5}, 0.15) end)
    b.MouseLeave:Connect(function() tw(b, {BackgroundColor3=Color3.fromRGB(34,28,60)}, 0.15) tw(st, {Thickness=0}, 0.15) end)
    b.MouseButton1Click:Connect(function()
        tw(b, {Size=UDim2.new(0.5,-12,0,40)}, 0.08) task.delay(0.08, function() tw(b, {Size=UDim2.new(0.5,-4,0,46)}, 0.15, Enum.EasingStyle.Back) end)
        applyPreset(p)
    end)
end

---------------------------------------------------------------- PAGE: Time
local pTime = pages["Time"]
section(pTime, "Time of day")
slider(pTime, "time", "Clock Time (0-24)", 0, 24, original.ClockTime, 2, function(v)
    state.frozenTime = v Lighting.ClockTime = v
end)
local timeBtns = new("Frame", {Size=UDim2.new(1,0,0,36), BackgroundTransparency=1, ZIndex=3, Parent=pTime})
new("UIGridLayout", {CellSize=UDim2.new(0.25,-6,1,0), CellPadding=UDim2.fromOffset(8,0), Parent=timeBtns})
for _, t in ipairs({{"🌅 Dawn",6},{"☀ Noon",12},{"🌇 Dusk",18},{"🌙 Night",0}}) do
    local b = new("TextButton", {BackgroundColor3=Color3.fromRGB(34,28,60), Text=t[1], Font=Enum.Font.GothamSemibold, TextSize=11, TextColor3=WHITE, AutoButtonColor=false, ZIndex=3, Parent=timeBtns}, {corner(10)})
    b.MouseButton1Click:Connect(function() sliderSetters.time(t[2]) end)
end
toggle(pTime, "Freeze time", false, function(v) state.frozen = v state.frozenTime = Lighting.ClockTime end)
toggle(pTime, "Time lapse (day/night cycle)", false, function(v) state.lapse = v end)
slider(pTime, "lapse", "Lapse speed", 0.05, 5, 0.5, 2, function(v) state.lapseSpeed = v end)

---------------------------------------------------------------- PAGE: Effects
local pFx = pages["Effects"]
section(pFx, "Lighting")
slider(pFx, "bright", "Brightness", 0, 6, Lighting.Brightness, 2, function(v) Lighting.Brightness = v end)
slider(pFx, "exposure", "Exposure", -3, 3, 0, 2, function(v) Lighting.ExposureCompensation = v end)
section(pFx, "Color")
slider(pFx, "sat", "Saturation", -1, 2, 0, 2, function(v) cc.Saturation = v end)
slider(pFx, "con", "Contrast", -1, 1, 0, 2, function(v) cc.Contrast = v end)
section(pFx, "Post-processing")
slider(pFx, "bloom", "Bloom", 0, 5, 0, 2, function(v) bloom.Intensity = v end)
slider(pFx, "sun", "Sun rays", 0, 1, 0, 2, function(v) sun.Intensity = v end)
slider(pFx, "blur", "Blur", 0, 30, 0, 1, function(v) blur.Size = v end)
slider(pFx, "dof", "Depth of field", 0, 1, 0, 2, function(v) dof.FarIntensity = v end)
slider(pFx, "haze", "Atmosphere haze", 0, 10, 0, 1, function(v) atmo.Haze = v end)

---------------------------------------------------------------- PAGE: Extra (+)
local pEx = pages["+"]
section(pEx, "Extra")
toggle(pEx, "Fullbright", false, function(v)
    state.fullbright = v
    if v then Lighting.Ambient = Color3.new(1,1,1) Lighting.OutdoorAmbient = Color3.new(1,1,1) Lighting.GlobalShadows = false
    else Lighting.Ambient = original.Ambient Lighting.OutdoorAmbient = original.Outdoor Lighting.GlobalShadows = original.GlobalShadows end
end)
toggle(pEx, "Remove fog", false, function(v)
    state.nofog = v
    atmo.Density = v and 0 or 0.3
    Lighting.FogEnd = v and 1e6 or original.FogEnd
end)
toggle(pEx, "Rainbow ambient", false, function(v) state.rainbowAmb = v end)
slider(pEx, "fov", "Field of view", 30, 120, cam.FieldOfView, 0, function(v) cam.FieldOfView = v end)
section(pEx, "Interface")
toggle(pEx, "Rainbow UI accent", false, function(v) state.rainbowUI = v if not v then setAccent(Color3.fromRGB(170,140,255)) end end)
toggle(pEx, "Falling feathers", true, function(v) state.feathers = v end)
slider(pEx, "uit", "Window transparency", 0, 0.7, 0, 2, function(v) win.BackgroundTransparency = v end)
local themes = new("Frame", {Size=UDim2.new(1,0,0,34), BackgroundTransparency=1, ZIndex=3, Parent=pEx})
new("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,8), Parent=themes})
for _, c in ipairs({Color3.fromRGB(170,140,255), Color3.fromRGB(255,140,200), Color3.fromRGB(110,200,255), Color3.fromRGB(255,215,120), Color3.fromRGB(120,255,180)}) do
    local sw = new("TextButton", {Size=UDim2.fromOffset(34,34), BackgroundColor3=c, Text="", AutoButtonColor=false, ZIndex=3, Parent=themes}, {corner(17)})
    sw.MouseButton1Click:Connect(function() state.rainbowUI = false setAccent(c) end)
end
section(pEx, "Manage")

---------------------------------------------------------------- winged toggle
local holder = new("Frame", {Name="WingToggle", Size=UDim2.fromOffset(150,76), Position=UDim2.new(0,20,0.5,-38), BackgroundTransparency=1, Parent=gui})
local wingsL, wingsR = {}, {}
local feathers = {{34,13,-8,0},{30,12,10,10},{26,11,28,18},{22,10,46,24}}
for side = 1, 2 do
    for i, f in ipairs(feathers) do
        local isL = side == 1
        local w = new("Frame", {Size=UDim2.fromOffset(f[1]+8, f[2]), AnchorPoint=Vector2.new(isL and 1 or 0, 0.5),
            Position=UDim2.new(0.5, isL and -16 or 16, 0.5, f[4]-8), BackgroundColor3=WHITE, BackgroundTransparency=0.05+(i*0.04),
            BorderSizePixel=0, Rotation=(isL and -1 or 1)*f[3]*-1, ZIndex=1, Parent=holder}, {corner(7)})
        new("UIGradient", {Color=ColorSequence.new(WHITE, Color3.fromRGB(200,185,255)), Rotation=isL and 180 or 0, Parent=w})
        table.insert(isL and wingsL or wingsR, {w, w.Rotation, i})
    end
end
local halo = new("Frame", {Size=UDim2.fromOffset(34,10), AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.1), BackgroundTransparency=1, ZIndex=4, Parent=holder})
local haloStroke = new("UIStroke", {Thickness=2.5, Parent=halo}) accent(haloStroke, "Color")
corner(5).Parent = halo
local orb = new("TextButton", {Size=UDim2.fromOffset(46,46), AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.55),
    BackgroundColor3=Color3.fromRGB(24,18,44), Text="☁", Font=Enum.Font.GothamBold, TextSize=22, TextColor3=WHITE, AutoButtonColor=false, ZIndex=3, Parent=holder}, {corner(23)})
local orbStroke = new("UIStroke", {Thickness=2, Parent=orb}) accent(orbStroke, "Color")
local glow = new("Frame", {Size=UDim2.fromOffset(70,70), AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.55), BackgroundTransparency=0.85, ZIndex=2, Parent=holder}, {corner(35)})
accent(glow, "BackgroundColor3")

---------------------------------------------------------------- open / close
local open = false
local function setOpen(v)
    open = v
    if v then
        win.Visible = true
        tw(scale, {Scale=1}, 0.4, Enum.EasingStyle.Back)
        tw(orb, {Rotation=360}, 0.5, Enum.EasingStyle.Back)
    else
        tw(scale, {Scale=0}, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        tw(orb, {Rotation=0}, 0.4)
        task.delay(0.26, function() if not open then win.Visible = false end end)
    end
end
draggable(holder, holder, function() setOpen(not open) end)
draggable(top, win)
closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)
connect(UIS.InputBegan, function(i, gp)
    if not gp and i.KeyCode == Enum.KeyCode.RightShift then setOpen(not open) end
end)

-- manage buttons (need setOpen)
button(pEx, "↺  Reset everything", function()
    applyPreset(presets[1])
    cam.FieldOfView = original.FOV sliderSetters.fov(original.FOV, true)
    Lighting.FogEnd = original.FogEnd
end)
button(pEx, "✖  Destroy angelWare", function()
    applyPreset(presets[1])
    task.wait(0.3)
    for _, c in ipairs(conns) do c:Disconnect() end
    for _, o in ipairs({cc, bloom, sun, blur, dof, atmo}) do o:Destroy() end
    Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = original.Brightness, original.Ambient, original.Outdoor
    Lighting.FogEnd, Lighting.GlobalShadows, Lighting.ExposureCompensation = original.FogEnd, original.GlobalShadows, 0
    cam.FieldOfView = original.FOV
    gui:Destroy()
end)
new("TextLabel", {Size=UDim2.new(1,0,0,20), BackgroundTransparency=1, Text="angelWare Shaders • RightShift to toggle", Font=Enum.Font.Gotham, TextSize=11,
    TextColor3=Color3.fromRGB(120,110,160), ZIndex=3, Parent=pEx})

selectTab("Presets")

---------------------------------------------------------------- animation loop
local t0, hue = 0, 0
connect(RunService.RenderStepped, function(dt)
    t0 += dt
    -- wing flap
    local flap = math.sin(t0 * (open and 5 or 2)) * (open and 9 or 4)
    for _, w in ipairs(wingsL) do w[1].Rotation = w[2] - flap * (w[3] * 0.35 + 0.4) end
    for _, w in ipairs(wingsR) do w[1].Rotation = w[2] + flap * (w[3] * 0.35 + 0.4) end
    -- halo bob + glow pulse
    halo.Position = UDim2.new(0.5, 0, 0.1, math.sin(t0 * 2) * 2)
    glow.BackgroundTransparency = 0.85 + math.sin(t0 * 3) * 0.08
    -- animated window gradients
    strokeGrad.Rotation = (t0 * 60) % 360
    bgGrad.Rotation = 45 + math.sin(t0 * 0.5) * 25
    -- rainbow accent
    if state.rainbowUI then hue = (hue + dt * 0.2) % 1 setAccent(Color3.fromHSV(hue, 0.55, 1)) end
    if state.rainbowAmb then
        local c = Color3.fromHSV((t0 * 0.1) % 1, 0.5, 1)
        Lighting.Ambient = c Lighting.OutdoorAmbient = c
    end
    -- time control
    if state.lapse then
        local nt = (Lighting.ClockTime + dt * state.lapseSpeed) % 24
        Lighting.ClockTime = nt
        state.frozenTime = nt
        if open then sliderSetters.time(nt, true) end
    elseif state.frozen then
        Lighting.ClockTime = state.frozenTime
    end
end)

print("[angelWare Shaders] loaded ☁")
