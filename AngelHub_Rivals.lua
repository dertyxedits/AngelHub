--[[
    AngelHub | Rivals
    UI: LinoriaLib (violin-suzutsuki)
    STATUS: written without access to Roblox/executor, NOT tested in-game.
    Rivals-specific parts (team detection, hit parts) are generic Roblox API
    guesses -> see the UNVERIFIED notes in the comments.
]]

if getgenv and getgenv().AngelHubLoaded then return end
if getgenv then getgenv().AngelHubLoaded = true end

local repo = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"
local Library      = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera
local IS_MOBILE   = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local HAS_DRAWING = typeof(Drawing) == "table" or typeof(Drawing) == "userdata"

local Connections, DrawObjects = {}, {}
local function track(c) Connections[#Connections + 1] = c return c end

---------------------------------------------------------------------
-- Window
---------------------------------------------------------------------
local Window = Library:CreateWindow({
    Title = "Angelhub | Rivals",
    Center = true,
    AutoShow = true,
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

local Tabs = {
    Legit    = Window:AddTab("Legit"),
    Visuals  = Window:AddTab("Visuals"),
    Rage     = Window:AddTab("Rage"),
    Misc     = Window:AddTab("Miscellaneous"),
    Settings = Window:AddTab("Settings"),
}

---------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------
-- UNVERIFIED for Rivals: uses standard Roblox Team property. If Rivals
-- assigns teams another way, enemies may be misdetected -> toggle Team Check off.
local function isEnemy(plr)
    if plr == LocalPlayer then return false end
    if not (Toggles.TeamCheck and Toggles.TeamCheck.Value) then return true end
    if plr.Team == nil or LocalPlayer.Team == nil then return true end
    return plr.Team ~= LocalPlayer.Team
end

local function getChar(plr)
    local ch = plr.Character
    if not ch then return end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    local root = ch:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end
    return ch, hum, root
end

local function screenCenter()
    local vp = Camera.ViewportSize
    return Vector2.new(vp.X / 2, vp.Y / 2)
end

local function aimOrigin()
    if IS_MOBILE then return screenCenter() end
    return UserInputService:GetMouseLocation()
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function isVisible(part, ch)
    rayParams.FilterDescendantsInstances = { LocalPlayer.Character, Camera }
    local origin = Camera.CFrame.Position
    local res = workspace:Raycast(origin, part.Position - origin, rayParams)
    return res == nil or res.Instance:IsDescendantOf(ch)
end

local function pickPart(ch, name)
    if name == "Head" then return ch:FindFirstChild("Head") end
    if name == "Torso" then
        return ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
    end
    return ch:FindFirstChild("HumanoidRootPart")
end

-- returns part, screenPos for the best target inside fovPixels of the origin
local function getTarget(fovPixels, partName, wallCheck, nearest3D)
    local best, bestScore, bestPos
    local origin = aimOrigin()
    for _, plr in ipairs(Players:GetPlayers()) do
        if isEnemy(plr) then
            local ch = getChar(plr)
            if ch then
                local part = pickPart(ch, partName)
                if part then
                    local sp, on = Camera:WorldToViewportPoint(part.Position)
                    if on then
                        local d2 = (Vector2.new(sp.X, sp.Y) - origin).Magnitude
                        if d2 <= fovPixels and (not wallCheck or isVisible(part, ch)) then
                            local score = nearest3D and (part.Position - Camera.CFrame.Position).Magnitude or d2
                            if not bestScore or score < bestScore then
                                best, bestScore, bestPos = part, score, sp
                            end
                        end
                    end
                end
            end
        end
    end
    return best, bestPos
end

local function newDraw(kind, props)
    if not HAS_DRAWING then return nil end
    local o = Drawing.new(kind)
    for k, v in pairs(props or {}) do o[k] = v end
    DrawObjects[#DrawObjects + 1] = o
    return o
end

---------------------------------------------------------------------
-- LEGIT TAB
---------------------------------------------------------------------
local LegitAim = Tabs.Legit:AddLeftGroupbox("Aim Assist")
LegitAim:AddToggle("LegitAim", { Text = "Enable Aim Assist", Default = false })
    :AddKeyPicker("LegitAimKey", { Default = "MB2", SyncToggleState = false, Mode = "Hold", Text = "Aim Assist Key", NoUI = false })
LegitAim:AddToggle("LegitAimAlways", { Text = "Always Active (mobile)", Default = IS_MOBILE,
    Tooltip = "No key needed: aims whenever a target is inside the FOV. Use this on mobile." })
LegitAim:AddToggle("TeamCheck", { Text = "Team Check", Default = true })
LegitAim:AddToggle("LegitWall", { Text = "Visible Check", Default = true })
LegitAim:AddDropdown("LegitPart", { Values = { "Head", "Torso", "Root" }, Default = 1, Multi = false, Text = "Target Part" })
LegitAim:AddSlider("LegitFOV", { Text = "FOV Radius", Default = 120, Min = 10, Max = 500, Rounding = 0, Suffix = "px" })
LegitAim:AddSlider("LegitSmooth", { Text = "Smoothing", Default = 8, Min = 1, Max = 50, Rounding = 0, Suffix = "x" })

local LegitFovBox = Tabs.Legit:AddRightGroupbox("FOV Circle")
LegitFovBox:AddToggle("LegitShowFOV", { Text = "Show FOV Circle", Default = true })
    :AddColorPicker("LegitFOVColor", { Default = Color3.fromRGB(255, 255, 255), Title = "FOV Color" })

local LegitTrig = Tabs.Legit:AddRightGroupbox("Triggerbot")
LegitTrig:AddToggle("Trigger", { Text = "Enable Triggerbot", Default = false,
    Tooltip = "Needs mouse1click() from your executor." })
LegitTrig:AddSlider("TriggerDelay", { Text = "Delay", Default = 40, Min = 0, Max = 300, Rounding = 0, Suffix = "ms" })

---------------------------------------------------------------------
-- VISUALS TAB (layout mirrors the screenshot)
---------------------------------------------------------------------
local EspTabbox = Tabs.Visuals:AddLeftTabbox()
local EspTab  = EspTabbox:AddTab("Enemy ESP")
local EspSet  = EspTabbox:AddTab("ESP Settings")

EspTab:AddToggle("EspName", { Text = "Nametags", Default = false })
    :AddColorPicker("EspNameColor", { Default = Color3.new(1, 1, 1), Title = "Name Color" })
EspTab:AddToggle("EspDist", { Text = "Display Distance", Default = false })
EspTab:AddToggle("EspBox", { Text = "Boxes", Default = false })
    :AddColorPicker("EspBoxColor", { Default = Color3.new(1, 1, 1), Title = "Box Color" })
EspTab:AddToggle("EspHealth", { Text = "Healthbars", Default = false })
    :AddColorPicker("EspHealthColor", { Default = Color3.fromRGB(140, 170, 255), Title = "Health Color" })
EspTab:AddToggle("EspArrows", { Text = "Offscreen Arrows", Default = false })
    :AddColorPicker("EspArrowColor", { Default = Color3.fromRGB(255, 0, 255), Title = "Arrow Color" })

EspSet:AddSlider("EspMaxDist", { Text = "Max Distance", Default = 1000, Min = 50, Max = 5000, Rounding = 0, Suffix = " studs" })
EspSet:AddSlider("EspTextSize", { Text = "Text Size", Default = 13, Min = 8, Max = 24, Rounding = 0 })
EspSet:AddSlider("ArrowRadius", { Text = "Arrow Radius", Default = 150, Min = 50, Max = 400, Rounding = 0, Suffix = "px" })

local CrossBox = Tabs.Visuals:AddRightGroupbox("Crosshair")
CrossBox:AddToggle("Cross", { Text = "Enable Crosshair", Default = false })
    :AddColorPicker("CrossColor", { Default = Color3.fromRGB(130, 0, 255), Title = "Crosshair Color" })
CrossBox:AddToggle("CrossMouse", { Text = "Attach to Mouse", Default = false })
CrossBox:AddToggle("CrossDot", { Text = "Show Crosshair Dot", Default = false })
CrossBox:AddSlider("CrossSize", { Text = "Crosshair Size", Default = 7, Min = 1, Max = 100, Rounding = 0, Suffix = "px" })
CrossBox:AddSlider("CrossGap", { Text = "Crosshair Spacing", Default = 2, Min = 0, Max = 20, Rounding = 0, Suffix = "px" })

local ChamsTabbox = Tabs.Visuals:AddLeftTabbox()
local ChamsLocal = ChamsTabbox:AddTab("Local")
local ChamsEnemy = ChamsTabbox:AddTab("Enemy")

ChamsLocal:AddToggle("LocalChams", { Text = "Local Player Chams", Default = false,
    Tooltip = "Highlight on your own character." })
    :AddColorPicker("LocalChamsColor", { Default = Color3.fromRGB(120, 60, 255), Title = "Local Chams" })
ChamsLocal:AddSlider("LocalChamsTrans", { Text = "Local Chams Transparency", Default = 33, Min = 0, Max = 100, Rounding = 0, Suffix = "%" })

ChamsEnemy:AddToggle("EnemyChams", { Text = "Enemy Chams", Default = false })
    :AddColorPicker("EnemyChamsColor", { Default = Color3.fromRGB(255, 60, 60), Title = "Enemy Chams" })
ChamsEnemy:AddToggle("EnemyChamsWall", { Text = "Visible Through Walls", Default = true })
ChamsEnemy:AddSlider("EnemyChamsTrans", { Text = "Enemy Chams Transparency", Default = 33, Min = 0, Max = 100, Rounding = 0, Suffix = "%" })

local WorldTabbox = Tabs.Visuals:AddRightTabbox()
local RenderTab = WorldTabbox:AddTab("Render")
local WorldTab  = WorldTabbox:AddTab("World")

RenderTab:AddToggle("ColorCorr", { Text = "Color Correction", Default = false })
    :AddColorPicker("ColorCorrTint", { Default = Color3.fromRGB(180, 160, 220), Title = "Tint" })
RenderTab:AddSlider("CCBrightness", { Text = "Brightness", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%" })
RenderTab:AddSlider("CCContrast", { Text = "Contrast", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%" })
RenderTab:AddSlider("CCSaturation", { Text = "Saturation", Default = 50, Min = 0, Max = 100, Rounding = 0, Suffix = "%" })

WorldTab:AddToggle("Bloom", { Text = "Bloom", Default = false })
WorldTab:AddSlider("BloomIntensity", { Text = "Intensity", Default = 12, Min = 0, Max = 40, Rounding = 0 })
WorldTab:AddSlider("BloomSize", { Text = "Size", Default = 24, Min = 0, Max = 56, Rounding = 0 })
WorldTab:AddSlider("BloomThreshold", { Text = "Threshold", Default = 8, Min = 0, Max = 40, Rounding = 0 })
WorldTab:AddToggle("FullBright", { Text = "Fullbright", Default = false })

---------------------------------------------------------------------
-- RAGE TAB
---------------------------------------------------------------------
local RageBox = Tabs.Rage:AddLeftGroupbox("Rage Aimbot")
RageBox:AddToggle("RageAim", { Text = "Enable Rage Aimbot", Default = false })
    :AddKeyPicker("RageAimKey", { Default = "MB2", SyncToggleState = false, Mode = "Hold", Text = "Rage Key" })
RageBox:AddToggle("RageAlways", { Text = "Always Active (mobile)", Default = IS_MOBILE })
RageBox:AddToggle("RageWall", { Text = "Visible Check", Default = false })
RageBox:AddToggle("RageNearest", { Text = "Closest To Me (3D) Instead Of Crosshair", Default = true })
RageBox:AddDropdown("RagePart", { Values = { "Head", "Torso", "Root" }, Default = 1, Multi = false, Text = "Target Part" })
RageBox:AddSlider("RageFOV", { Text = "FOV Radius", Default = 500, Min = 50, Max = 2000, Rounding = 0, Suffix = "px" })
RageBox:AddSlider("RageSmooth", { Text = "Smoothing (1 = instant snap)", Default = 1, Min = 1, Max = 20, Rounding = 0 })

local RageFov = Tabs.Rage:AddRightGroupbox("Rage Visuals")
RageFov:AddToggle("RageShowFOV", { Text = "Show Rage FOV", Default = false })
    :AddColorPicker("RageFOVColor", { Default = Color3.fromRGB(255, 60, 60), Title = "Rage FOV Color" })
RageFov:AddLabel("Silent aim is not included: it needs Rivals' shot\nremote/raycast path, which I don't have.", true)

---------------------------------------------------------------------
-- MISC TAB
---------------------------------------------------------------------
local MiscBox = Tabs.Misc:AddLeftGroupbox("Player")
MiscBox:AddToggle("CustomFOV", { Text = "Camera FOV Changer", Default = false })
MiscBox:AddSlider("CamFOV", { Text = "Camera FOV", Default = 90, Min = 40, Max = 120, Rounding = 0 })
MiscBox:AddToggle("SpeedOn", { Text = "WalkSpeed", Default = false,
    Tooltip = "May be overridden or flagged by the game's server checks." })
MiscBox:AddSlider("SpeedVal", { Text = "Speed", Default = 24, Min = 16, Max = 100, Rounding = 0 })

local MiscBox2 = Tabs.Misc:AddRightGroupbox("Utility")
MiscBox2:AddToggle("AntiAFK", { Text = "Anti AFK", Default = true })
MiscBox2:AddButton({ Text = "Rejoin Server", Func = function()
    game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
end })

---------------------------------------------------------------------
-- Highlights (chams)
---------------------------------------------------------------------
local Highlights = {}
local function setHighlight(key, ch, enabled, color, trans, wall)
    local h = Highlights[key]
    if not enabled or not ch then
        if h then h.Enabled = false end
        return
    end
    if not h or h.Parent == nil then
        h = Instance.new("Highlight")
        h.Name = "AngelHubCham"
        Highlights[key] = h
    end
    h.Adornee = ch
    h.Parent = CoreGui
    h.FillColor = color
    h.OutlineColor = color
    h.FillTransparency = trans
    h.OutlineTransparency = 0
    h.DepthMode = wall and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
    h.Enabled = true
end

---------------------------------------------------------------------
-- ESP objects
---------------------------------------------------------------------
local Esp = {}
local function makeEsp(plr)
    if not HAS_DRAWING or Esp[plr] then return end
    Esp[plr] = {
        box    = newDraw("Square", { Thickness = 1, Filled = false, Visible = false }),
        name   = newDraw("Text", { Center = true, Outline = true, Visible = false }),
        dist   = newDraw("Text", { Center = true, Outline = true, Visible = false }),
        hpBack = newDraw("Line", { Thickness = 3, Color = Color3.new(0, 0, 0), Visible = false }),
        hp     = newDraw("Line", { Thickness = 1, Visible = false }),
        arrow  = newDraw("Triangle", { Filled = true, Visible = false }),
    }
end
local function hideEsp(e)
    for _, o in pairs(e) do o.Visible = false end
end
local function removeEsp(plr)
    local e = Esp[plr]
    if not e then return end
    for _, o in pairs(e) do pcall(function() o:Remove() end) end
    Esp[plr] = nil
end
for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer then makeEsp(p) end end
track(Players.PlayerAdded:Connect(function(p) if p ~= LocalPlayer then makeEsp(p) end end))
track(Players.PlayerRemoving:Connect(function(p)
    removeEsp(p)
    local h = Highlights[p]; if h then h:Destroy(); Highlights[p] = nil end
end))

local function updateEsp()
    local camPos = Camera.CFrame.Position
    for plr, e in pairs(Esp) do
        local ch, hum, root = getChar(plr)
        local enemy = isEnemy(plr)

        setHighlight(plr, ch, enemy and Toggles.EnemyChams.Value and ch ~= nil,
            Options.EnemyChamsColor.Value, Options.EnemyChamsTrans.Value / 100, Toggles.EnemyChamsWall.Value)

        if not (ch and enemy) then hideEsp(e) continue end

        local dist = (root.Position - camPos).Magnitude
        if dist > Options.EspMaxDist.Value then hideEsp(e) continue end

        local head = ch:FindFirstChild("Head")
        local top3 = (head and head.Position or root.Position + Vector3.new(0, 2, 0)) + Vector3.new(0, 0.7, 0)
        local bot3 = root.Position - Vector3.new(0, 3, 0)
        local tp, onT = Camera:WorldToViewportPoint(top3)
        local bp, onB = Camera:WorldToViewportPoint(bot3)
        local onScreen = onT and onB and tp.Z > 0 and bp.Z > 0

        -- offscreen arrow
        if Toggles.EspArrows.Value and not onScreen then
            local rel = Camera.CFrame:PointToObjectSpace(root.Position)
            local dir = Vector2.new(rel.X, -rel.Y)
            if dir.Magnitude < 1e-4 then dir = Vector2.new(0, -1) end
            dir = dir.Unit
            local c = screenCenter()
            local r = Options.ArrowRadius.Value
            local tip = c + dir * r
            local perp = Vector2.new(-dir.Y, dir.X)
            e.arrow.PointA = tip
            e.arrow.PointB = tip - dir * 14 + perp * 8
            e.arrow.PointC = tip - dir * 14 - perp * 8
            e.arrow.Color = Options.EspArrowColor.Value
            e.arrow.Visible = true
        else
            e.arrow.Visible = false
        end

        if not onScreen then
            e.box.Visible, e.name.Visible, e.dist.Visible, e.hp.Visible, e.hpBack.Visible = false, false, false, false, false
            continue
        end

        local h = math.abs(bp.Y - tp.Y)
        local w = h / 2
        local x, y = tp.X - w / 2, tp.Y

        e.box.Visible = Toggles.EspBox.Value
        e.box.Color = Options.EspBoxColor.Value
        e.box.Position = Vector2.new(x, y)
        e.box.Size = Vector2.new(w, h)

        local ts = Options.EspTextSize.Value
        e.name.Visible = Toggles.EspName.Value
        e.name.Text = plr.DisplayName
        e.name.Size = ts
        e.name.Color = Options.EspNameColor.Value
        e.name.Position = Vector2.new(tp.X, y - ts - 2)

        e.dist.Visible = Toggles.EspDist.Value
        e.dist.Text = string.format("[%dm]", math.floor(dist))
        e.dist.Size = ts
        e.dist.Color = Options.EspNameColor.Value
        e.dist.Position = Vector2.new(tp.X, y + h + 2)

        local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        e.hpBack.Visible = Toggles.EspHealth.Value
        e.hpBack.From = Vector2.new(x - 5, y + h)
        e.hpBack.To = Vector2.new(x - 5, y)
        e.hp.Visible = Toggles.EspHealth.Value
        e.hp.Color = Options.EspHealthColor.Value
        e.hp.From = Vector2.new(x - 5, y + h)
        e.hp.To = Vector2.new(x - 5, y + h - h * frac)
    end
end

---------------------------------------------------------------------
-- FOV circles + crosshair
---------------------------------------------------------------------
local LegitCircle = newDraw("Circle", { Thickness = 1, NumSides = 64, Filled = false, Visible = false })
local RageCircle  = newDraw("Circle", { Thickness = 1, NumSides = 64, Filled = false, Visible = false })
local CrossH      = newDraw("Line", { Thickness = 1, Visible = false })
local CrossH2     = newDraw("Line", { Thickness = 1, Visible = false })
local CrossV      = newDraw("Line", { Thickness = 1, Visible = false })
local CrossV2     = newDraw("Line", { Thickness = 1, Visible = false })
local CrossDot    = newDraw("Circle", { Radius = 1.5, Filled = true, NumSides = 12, Visible = false })

local function updateOverlays()
    if not HAS_DRAWING then return end
    local o = aimOrigin()
    LegitCircle.Visible = Toggles.LegitShowFOV.Value
    LegitCircle.Position = o
    LegitCircle.Radius = Options.LegitFOV.Value
    LegitCircle.Color = Options.LegitFOVColor.Value
    RageCircle.Visible = Toggles.RageShowFOV.Value
    RageCircle.Position = o
    RageCircle.Radius = Options.RageFOV.Value
    RageCircle.Color = Options.RageFOVColor.Value

    local on = Toggles.Cross.Value
    local c = (Toggles.CrossMouse.Value and not IS_MOBILE) and UserInputService:GetMouseLocation() or screenCenter()
    local s, g, col = Options.CrossSize.Value, Options.CrossGap.Value, Options.CrossColor.Value
    for _, l in ipairs({ CrossH, CrossH2, CrossV, CrossV2 }) do l.Visible = on; l.Color = col end
    CrossH.From,  CrossH.To  = c + Vector2.new(g, 0),  c + Vector2.new(g + s, 0)
    CrossH2.From, CrossH2.To = c - Vector2.new(g, 0),  c - Vector2.new(g + s, 0)
    CrossV.From,  CrossV.To  = c + Vector2.new(0, g),  c + Vector2.new(0, g + s)
    CrossV2.From, CrossV2.To = c - Vector2.new(0, g),  c - Vector2.new(0, g + s)
    CrossDot.Visible = on and Toggles.CrossDot.Value
    CrossDot.Position = c
    CrossDot.Color = col
end

---------------------------------------------------------------------
-- Aimbot
---------------------------------------------------------------------
local function aimAt(part, smooth)
    local cf = Camera.CFrame
    local goal = CFrame.new(cf.Position, part.Position)
    Camera.CFrame = smooth <= 1 and goal or cf:Lerp(goal, 1 / smooth)
end

local function updateAim()
    -- Legit
    local legitActive = Toggles.LegitAim.Value and (Toggles.LegitAimAlways.Value or Options.LegitAimKey:GetState())
    -- Rage has priority when active
    local rageActive = Toggles.RageAim.Value and (Toggles.RageAlways.Value or Options.RageAimKey:GetState())

    if rageActive then
        local part = getTarget(Options.RageFOV.Value, Options.RagePart.Value, Toggles.RageWall.Value, Toggles.RageNearest.Value)
        if part then aimAt(part, Options.RageSmooth.Value) end
    elseif legitActive then
        local part = getTarget(Options.LegitFOV.Value, Options.LegitPart.Value, Toggles.LegitWall.Value, false)
        if part then aimAt(part, Options.LegitSmooth.Value) end
    end
end

-- Triggerbot: fires while an enemy is under the screen center
local lastTrig = 0
local function updateTrigger()
    if not Toggles.Trigger.Value or typeof(mouse1click) ~= "function" then return end
    if (os.clock() - lastTrig) * 1000 < Options.TriggerDelay.Value then return end
    rayParams.FilterDescendantsInstances = { LocalPlayer.Character, Camera }
    local ray = Camera:ViewportPointToRay(screenCenter().X, screenCenter().Y)
    local res = workspace:Raycast(ray.Origin, ray.Direction * 1000, rayParams)
    if res then
        for _, plr in ipairs(Players:GetPlayers()) do
            if isEnemy(plr) and plr.Character and res.Instance:IsDescendantOf(plr.Character) and getChar(plr) then
                lastTrig = os.clock()
                mouse1click()
                return
            end
        end
    end
end

---------------------------------------------------------------------
-- World effects
---------------------------------------------------------------------
local cc = Instance.new("ColorCorrectionEffect"); cc.Name = "AngelHubCC"; cc.Enabled = false; cc.Parent = Lighting
local bloom = Instance.new("BloomEffect"); bloom.Name = "AngelHubBloom"; bloom.Enabled = false; bloom.Parent = Lighting
local savedLighting = { Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, ClockTime = Lighting.ClockTime }

local function updateWorld()
    cc.Enabled = Toggles.ColorCorr.Value
    if cc.Enabled then
        cc.TintColor = Options.ColorCorrTint.Value
        cc.Brightness = Options.CCBrightness.Value / 100
        cc.Contrast = Options.CCContrast.Value / 100
        cc.Saturation = (Options.CCSaturation.Value - 50) / 50
    end
    bloom.Enabled = Toggles.Bloom.Value
    if bloom.Enabled then
        bloom.Intensity = Options.BloomIntensity.Value / 10
        bloom.Size = Options.BloomSize.Value
        bloom.Threshold = Options.BloomThreshold.Value / 10
    end
    if Toggles.FullBright.Value then
        Lighting.Brightness = 2
        Lighting.Ambient = Color3.new(1, 1, 1)
    else
        Lighting.Brightness = savedLighting.Brightness
        Lighting.Ambient = savedLighting.Ambient
    end
end

---------------------------------------------------------------------
-- Main loop
---------------------------------------------------------------------
track(RunService.RenderStepped:Connect(function()
    Camera = workspace.CurrentCamera
    if not Camera then return end

    local ok, err = pcall(function()
        updateOverlays()
        updateEsp()
        updateAim()
        updateTrigger()
        updateWorld()

        local ch = LocalPlayer.Character
        setHighlight("local", ch, Toggles.LocalChams.Value and ch ~= nil,
            Options.LocalChamsColor.Value, Options.LocalChamsTrans.Value / 100, false)

        if Toggles.CustomFOV.Value then Camera.FieldOfView = Options.CamFOV.Value end

        if Toggles.SpeedOn.Value and ch then
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = Options.SpeedVal.Value end
        end
    end)
    if not ok then warn("[AngelHub] loop error: " .. tostring(err)) end
end))

-- Anti AFK
track(LocalPlayer.Idled:Connect(function()
    if Toggles.AntiAFK.Value then
        local vu = game:GetService("VirtualUser")
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end
end))

---------------------------------------------------------------------
-- Settings tab
---------------------------------------------------------------------
local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu")
MenuGroup:AddLabel("Menu Keybind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu Keybind" })
Library.ToggleKeybind = Options.MenuKeybind

MenuGroup:AddButton({ Text = "Unload", Func = function() Library:Unload() end })

Library:OnUnload(function()
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    for _, o in ipairs(DrawObjects) do pcall(function() o:Remove() end) end
    for _, h in pairs(Highlights) do pcall(function() h:Destroy() end) end
    pcall(function() cc:Destroy() end)
    pcall(function() bloom:Destroy() end)
    Lighting.Brightness = savedLighting.Brightness
    Lighting.Ambient = savedLighting.Ambient
    if getgenv then getgenv().AngelHubLoaded = nil end
end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("AngelHub")
SaveManager:SetFolder("AngelHub/Rivals")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)
SaveManager:LoadAutoloadConfig()

---------------------------------------------------------------------
-- Mobile: on-screen button to open/close the menu
---------------------------------------------------------------------
if IS_MOBILE then
    local gui = Instance.new("ScreenGui")
    gui.Name = "AngelHubMobileToggle"
    gui.ResetOnSpawn = false
    pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(56, 56)
    btn.Position = UDim2.new(0, 12, 0.5, -28)
    btn.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    btn.BorderColor3 = Color3.fromRGB(0, 170, 255)
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Text = "AH"
    btn.Font = Enum.Font.Code
    btn.TextSize = 18
    btn.Parent = gui

    -- UNVERIFIED: Library:Toggle() exists in current LinoriaLib; fallback flips the ScreenGui.
    btn.MouseButton1Click:Connect(function()
        local ok = pcall(function() Library:Toggle() end)
        if not ok and Library.ScreenGui then
            Library.ScreenGui.Enabled = not Library.ScreenGui.Enabled
        end
    end)

    Library:OnUnload(function() gui:Destroy() end)
end

Library:Notify("Angelhub | Rivals loaded" .. (HAS_DRAWING and "" or " (no Drawing lib: ESP/FOV/crosshair disabled)"), 5)
