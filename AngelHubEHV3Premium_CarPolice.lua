--[[
    AngelHub | Premium - Emergency Hamburg (Roblox) - PC + Mobile (Delta / Arceus X Neo style executors)
    UI library: WindUI (Footagesus)
    Tabs: AngelHub (Discord), Aimbot (+ Combat, Silent Aim), Gun (mods + hit sounds), Visual, Police, Misc, Settings
    V3: Drawing API removed (ESP is Instance based: boxes, labels, health bar, chams). New Police tab. New watermark.
        New Misc extras: Fullbright, No Fog, Unlock Zoom, Rejoin.
    Discord: https://discord.gg/Zsnq3DtYR3

    PREMIUM additions: Skeleton ESP + Tracers (Visual and Police), Radar, Target HUD, Fly, Teleport to player,
        config export/import (clipboard JSON), Police quick panel (draggable on-screen buttons, built for touch),
        Police skeleton/tracers, spectate-next-police, "Police Watch" preset, 3 extra color themes.
    Settings are stored in the executor workspace under AngelHubPremium/ (separate from the free version).

    V3.1 additions: Police tab > Auto Taser and Speed Fine (captures the game's own fine remote from one manual fine and
        replays it for speeders); new Car tab > Boost, Fly, VehicleSeat max speed, set upright, stop, launch.
        All of them are blocked while Safe Mode is on and are never restored from a config.

    STATUS: written without access to the game or an executor. Untested. Nothing here was compiled or run.
        Team names, remotes and gun field names of Emergency Hamburg are NOT hardcoded: they are detected at runtime.

    Aim modes (no on-screen button): Auto / While Touching / Key (PC).
    Gun mods are HEURISTIC: they scan the equipped tool (attributes, Value objects, ModuleScript tables)
    for field names such as recoil/spread/ammo, report what they found, and restore on unequip/unload.
    Client-side only: a server-authoritative game will ignore changes the server does not read from the client.
    Hit sounds are HEURISTIC: played when another player's health drops while you are shooting.
    Safe Mode (default ON) caps aggressive values and blocks the riskiest features. It reduces obvious
    signals; it is NOT a guarantee against bans.
]]

local env = (getgenv and getgenv()) or _G
if env.AngelHub then
    warn("[AngelHub] Already loaded. Use Settings > Unload, then execute again.")
    return
end

--------------------------------------------------------------------------------
-- Services
--------------------------------------------------------------------------------
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local Workspace         = game:GetService("Workspace")
local CoreGui           = game:GetService("CoreGui")
local VirtualUser       = game:GetService("VirtualUser")
local SoundService      = game:GetService("SoundService")
local Debris            = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Mouse       = LocalPlayer:GetMouse()
local Camera      = Workspace.CurrentCamera

local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

--------------------------------------------------------------------------------
-- Executor capability checks
--------------------------------------------------------------------------------
local HAS_CHECKCALLER = type(checkcaller) == "function"
local HAS_HOOK = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"

local function randName()
    local t = {}
    for i = 1, math.random(8, 14) do
        t[i] = string.char(math.random(0, 1) == 0 and math.random(97, 122) or math.random(65, 90))
    end
    return table.concat(t)
end

local function resolveGuiParent()
    if type(gethui) == "function" then
        local ok, ui = pcall(gethui)
        if ok and typeof(ui) == "Instance" then return ui end
    end
    local okCore = pcall(function()
        local f = Instance.new("Folder")
        f.Parent = CoreGui
        f:Destroy()
    end)
    if okCore then return CoreGui end
    return LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 10)
end
local GuiParent = resolveGuiParent()

--------------------------------------------------------------------------------
-- Settings (single source of truth for every feature)
--------------------------------------------------------------------------------
local S = {
    Safe = { Enabled = true },
    Combat = {
        Priority = "Crosshair",   -- "Crosshair", "Distance" or "Lowest Health"
        OnlyTeam = "All",         -- "All" or the exact name of a team in game.Teams
        IgnoreFF = true,          -- skip targets that have a ForceField
        MinHealth = 0,            -- skip targets below this health (0 = off)
        Trigger = false, TriggerDelay = 70, TriggerRange = 300,
        TeamCheckAll = true,      -- never target your own team (aimbot, silent aim, triggerbot)
        SkipFriends = true,       -- never target Roblox friends
        Whitelist = "",           -- usernames / display names never targeted, comma separated
    },
    Cross = { Enabled = false, Size = 10, Gap = 5, Thick = 2, Color = Color3.fromRGB(110, 170, 255) },
    Theme = { Accent = Color3.fromRGB(110, 170, 255), Watermark = true, AutoLoad = true },
    Keys = { Aimbot = "None", ESP = "None", Panic = "End" },
    Aimbot = {
        Enabled = false,
        Mode = IS_MOBILE and "Auto" or "Key (PC)",
        Key = "Right Mouse",
        Part = "Head",
        Strength = 30,       -- 1..100, share of the remaining angle closed per 1/60 s
        Prediction = 0,      -- milliseconds of target velocity added to the aim point
        Humanize = 25,       -- 0..100: reaction delay + aim wobble
        Sticky = true, Deadzone = 0, FillFOV = false, FillAlpha = 85,
        FOV = 120, ShowFOV = true, FOVColor = Color3.fromRGB(255, 255, 255),
        TeamCheck = false, WallCheck = true, MaxDistance = 500,
    },
    Silent = {
        Enabled = false, Part = "Head", HitChance = 80, Prediction = 0, FillFOV = false, FillAlpha = 85,
        FOV = 120, ShowFOV = false, FOVColor = Color3.fromRGB(255, 80, 80),
        TeamCheck = false, WallCheck = true, MaxDistance = 500,
        MinRayLength = 20,
        LogRemotes = false,
        RemoteRedirect = false,
        RemoteArgIndex = 0,
    },
    Gun = {
        NoRecoil = false, NoSpread = false, FastReload = false, FullAuto = false,
        RapidFire = false, RapidMult = 2, InfAmmo = false,
    },
    Hit = {
        Enabled = false, Preset = "Ping (built-in)", CustomId = "",
        Volume = 3, Pitch = 100, KillPitch = 140,
        OnlyWhenShooting = true, MaxDistance = 500, MinDamage = 1,
        -- headshot sound (CS2 style): plays instead of the normal hit sound on a detected headshot
        HeadshotPreset = "Ping (built-in)", HeadshotCustom = "",
        HeadshotVolume = 5, HeadshotPitch = 170,
        CrosshairHead = true,   -- headshot if the victim's head is the body part nearest the crosshair
        HeadRadius = 40,        -- pixels around the crosshair/cursor that count as "on the head"
        HeadshotDamagePct = 0,  -- also headshot if one hit removes >= this % of max health (0 = off)
    },
    Visual = {
        Enabled = false, Boxes = true, Names = true, Health = true, Distance = true,
        Chams = false, TeamCheck = false, UseTeamColor = false,
        MaxDistance = 1500, Color = Color3.fromRGB(255, 60, 60),
        HeldItem = true,
        VisCheck = false, VisColor = Color3.fromRGB(80, 255, 120),
        Skeleton = false, SkeletonDistance = 300,   -- PREMIUM
        Tracers = false, TracerOrigin = "Bottom",   -- PREMIUM: "Bottom", "Center" or "Top"
    },
    Police = {
        TeamMode = "Auto",          -- "Auto" (keyword match on team names) or the exact name of a team in game.Teams
        Keywords = "polizei, police", -- Auto mode: a team whose name contains any of these counts as police
        ESP = false, Boxes = true, Names = true, Health = true, Distance = true, HeldItem = true, Chams = true,
        Color = Color3.fromRGB(70, 130, 255), MaxDistance = 1500,
        Hud = false, Alert = false, AlertRange = 150, AlertSound = true,
        Spectate = false,
        CombatFilter = "Default",   -- "Default", "Only police" or "Never police" (Aimbot, Silent Aim, Triggerbot)
        Skeleton = false, SkeletonDistance = 300, Tracers = false, TracerOrigin = "Bottom", -- PREMIUM
        QuickPanel = IS_MOBILE,     -- PREMIUM: floating touch-friendly panel (ESP / Alert / HUD / Spectate / Panic)
    },
    Misc = {
        WalkSpeed = false, WalkSpeedValue = 22,
        JumpPower = false, JumpPowerValue = 55,
        InfiniteJump = false, Noclip = false,
        FOV = false, FOVValue = 90,
        AntiAFK = true,
        SpeedMethod = "WalkSpeed", -- "WalkSpeed" or "CFrame"
        RainbowCar = false, RainbowSpeed = 15, RainbowAll = false,
        Fullbright = false, NoFog = false, UnlockZoom = false,
        Fly = false, FlySpeed = 50,   -- PREMIUM (blocked while Safe Mode is on)
    },
    Radar = {                         -- PREMIUM
        Enabled = false, Size = IS_MOBILE and 110 or 150, Range = 200,
        Position = "Top Right", OnlyPolice = false,
    },
    Target = { Enabled = false },     -- PREMIUM: locked-target readout under the watermark
    -- V3.1: Police automation + Car tweaks. All three are blocked while Safe Mode is on.
    Taser = {
        Enabled = false,
        ToolKeywords = "taser",     -- ASSUMPTION: the tool's name contains this. Use "List my tools" in the Police tab to check.
        AutoEquip = true,
        Range = 40,                 -- studs
        CooldownMs = 1500,          -- minimum time between shots
        TargetCooldown = 5,         -- seconds before the same player is tased again
        OnlyWhenPolice = true,
        TeamKeywords = "",          -- empty = every non-police player; otherwise only teams whose name contains one of these
        SkipSeated = true,
        WallCheck = true,
    },
    Fine = {
        Enabled = false,
        SpeedLimit = 100,           -- km/h (see Calib)
        Calib = 100,                -- percent. 100 = 1 stud/s counts as 1.008 km/h (1 stud = 0.28 m). UNCALIBRATED for this game.
        Range = 200,                -- studs from you
        Cooldown = 30,              -- seconds before the same player can be fined again
        MaxPerMinute = 6,
        OnlyWhenPolice = true,
        SkipPolice = true,
        SpeedArgIndex = 0,          -- 0 = off; otherwise the numeric argument of the captured call to overwrite with the speed
        Notify = true,
    },
    Car = {
        Boost = false, BoostMode = IS_MOBILE and "Always" or "Hold key", BoostKey = "Left Shift",
        BoostAccel = 60,            -- studs/s^2 added along the direction of travel
        BoostMax = 120,             -- studs/s ceiling for the boost
        Fly = false, FlySpeed = 80,
        SeatMax = false, SeatMaxValue = 150,  -- VehicleSeat.MaxSpeed override (only cars that use a VehicleSeat)
        LaunchPower = 60,
    },
}

-- Caps applied only while Safe Mode is on.
local SAFE = { AimFOV = 160, SilentFOV = 150, Strength = 35, HitChance = 85, WalkSpeed = 24, JumpPower = 60 }

local function eff(v, cap)
    if S.Safe.Enabled then return math.min(v, cap) end
    return v
end

local AimKeys = {
    ["Right Mouse"] = Enum.UserInputType.MouseButton2,
    ["Left Mouse"]  = Enum.UserInputType.MouseButton1,
    ["Q"]           = Enum.KeyCode.Q,
    ["E"]           = Enum.KeyCode.E,
    ["Left Shift"]  = Enum.KeyCode.LeftShift,
    ["Left Alt"]    = Enum.KeyCode.LeftAlt,
}

--------------------------------------------------------------------------------
-- Lifetime bookkeeping + error isolation
--------------------------------------------------------------------------------
local Connections = {}
local Unloaded = false
local Window -- WindUI window, assigned below
local notify = nil -- assigned after WindUI loads

local function track(conn)
    table.insert(Connections, conn)
    return conn
end

-- Runs one feature step; a failure disables nothing else and is reported once.
local warned = {}
local function safe(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok and not warned[name] then
        warned[name] = true
        warn("[AngelHub] " .. name .. " error: " .. tostring(err))
        if notify then notify(name .. " error: " .. tostring(err), 8) end
    end
end

--------------------------------------------------------------------------------
-- Targeting helpers
--------------------------------------------------------------------------------
local AH = {
    DISCORD = "https://discord.gg/Zsnq3DtYR3",
    visCache = setmetatable({}, { __mode = "k" }),
    pickers = {},
    presets = {
        ["Angel Blue"] = Color3.fromRGB(110, 170, 255),
        ["Crimson"] = Color3.fromRGB(235, 60, 70),
        ["Purple Haze"] = Color3.fromRGB(160, 100, 255),
        ["Emerald"] = Color3.fromRGB(60, 220, 140),
        ["Sunset"] = Color3.fromRGB(255, 140, 60),
        ["Hot Pink"] = Color3.fromRGB(255, 90, 190),
        ["Snow"] = Color3.fromRGB(240, 240, 240),
        ["Gold"] = Color3.fromRGB(255, 200, 60),
        ["Cyber Cyan"] = Color3.fromRGB(0, 230, 230),
        ["Blood Moon"] = Color3.fromRGB(180, 20, 40),
    },
    presetNames = { "Angel Blue", "Crimson", "Purple Haze", "Emerald", "Sunset", "Hot Pink", "Snow", "Gold", "Cyber Cyan",
        "Blood Moon" },
    fps = 60, markAccum = 0, triggerAt = nil, lastTrigger = 0,
    rollAt = 0, rollVal = false, polDrawn = {}, ranges = {}, specPick = nil, Lines = {}, PLines = {},
    els = {}, binds = {}, mem = {}, delUntil = 0, cfgName = "",
    Http = game:GetService("HttpService"),
    keyNames = { "None", "X", "Z", "C", "V", "B", "G", "H", "J", "K", "L", "F5", "F6", "F7", "F8", "End", "Delete",
        "Insert", "Home", "PageUp", "PageDown" },
    friends = setmetatable({}, { __mode = "k" }), wlRaw = nil, wlSet = {},
    AIM_MODES = { "Auto", "While Touching", "Key (PC)", "On Fire or Scope", "Only On Fire", "Only On Scope" },
}

function AH.teamNames()
    local out = { "All" }
    local ok, teams = pcall(function() return game:GetService("Teams"):GetTeams() end)
    if ok and teams then
        for _, t in ipairs(teams) do table.insert(out, t.Name) end
    end
    return out
end

function AH.policeTeamNames()
    local out = { "Auto" }
    local ok, teams = pcall(function() return game:GetService("Teams"):GetTeams() end)
    if ok and teams then
        for _, t in ipairs(teams) do table.insert(out, t.Name) end
    end
    return out
end

-- Police detection is name based (team names are read at runtime, nothing about the game is hardcoded).
function AH.teamIsPolice(team)
    if not team then return false end
    local P = S.Police
    if P.TeamMode ~= "Auto" then return team.Name == P.TeamMode end
    if P.Keywords ~= AH.policeKwRaw then
        AH.policeKwRaw = P.Keywords
        AH.policeKw = {}
        for kw in string.gmatch(string.lower(tostring(P.Keywords)), "[^,;]+") do
            kw = kw:match("^%s*(.-)%s*$")
            if kw ~= "" then table.insert(AH.policeKw, kw) end
        end
    end
    local name = string.lower(team.Name)
    for _, kw in ipairs(AH.policeKw or {}) do
        if string.find(name, kw, 1, true) then return true end
    end
    return false
end

function AH.isPolice(plr)
    return plr.Team ~= nil and AH.teamIsPolice(plr.Team)
end

function AH.copyDiscord()
    if type(setclipboard) == "function" then
        pcall(setclipboard, AH.DISCORD)
        notify("Discord invite copied: " .. AH.DISCORD, 6)
    else
        notify("Discord: " .. AH.DISCORD, 10)
    end
end

-- One accent color drives ESP, aim FOV circle, crosshair, watermark and (best effort) the menu theme.
function AH.applyAccent(c, force)
    if AH.syncing and not force then return end
    if not force and os.clock() < (AH.noAccentUntil or 0) then return end
    if not force and c == S.Theme.Accent then return end
    S.Theme.Accent = c
    S.Visual.Color = c
    S.Aimbot.FOVColor = c
    S.Cross.Color = c
    if AH.markStroke then AH.markStroke.Color = c end
    for _, hook in ipairs(AH.accentHooks or {}) do pcall(hook, c) end
    for _, el in pairs(AH.pickers) do pcall(function() el:Set(c) end) end
    if AH.windTheme then pcall(AH.windTheme, c) end
end

-- Friend status needs a network call, so it is fetched once per player in the background.
-- Until the answer arrives the player is treated as NOT a friend.
function AH.isFriend(plr)
    local v = AH.friends[plr]
    if v == nil then
        AH.friends[plr] = false
        task.spawn(function()
            local ok, res = pcall(function() return LocalPlayer:IsFriendsWith(plr.UserId) end)
            if ok then AH.friends[plr] = (res == true) end
        end)
        return false
    end
    return v
end

function AH.whitelisted(plr)
    local raw = S.Combat.Whitelist
    if raw ~= AH.wlRaw then
        AH.wlRaw = raw
        AH.wlSet = {}
        for name in string.gmatch(string.lower(tostring(raw)), "[^,;%s]+") do AH.wlSet[name] = true end
    end
    return AH.wlSet[string.lower(plr.Name)] == true or AH.wlSet[string.lower(plr.DisplayName)] == true
end

local function isAlive(char)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    return (hum ~= nil and hum.Health > 0), hum
end

local function isEnemy(plr, teamCheck, combat)
    if plr == LocalPlayer then return false end
    local C = S.Combat
    if (teamCheck or (combat and C.TeamCheckAll)) and LocalPlayer.Team ~= nil and plr.Team ~= nil
        and LocalPlayer.Team == plr.Team then
        return false
    end
    if combat then
        if C.SkipFriends and AH.isFriend(plr) then return false end
        if C.Whitelist ~= "" and AH.whitelisted(plr) then return false end
        local only = C.OnlyTeam
        if only ~= "All" and not (plr.Team ~= nil and plr.Team.Name == only) then return false end
        local pf = S.Police.CombatFilter
        if pf ~= "Default" then
            local cop = AH.isPolice(plr)
            if pf == "Only police" and not cop then return false end
            if pf == "Never police" and cop then return false end
        end
    end
    return true
end

local function getPart(char, name)
    if name == "Torso" then
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    end
    return char:FindFirstChild(name)
end

-- Reference point for "closest to crosshair": cursor on PC, screen center on mobile.
local function getAimPoint()
    if IS_MOBILE then
        local vs = Camera.ViewportSize
        return Vector2.new(vs.X / 2, vs.Y / 2)
    end
    return UserInputService:GetMouseLocation()
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local inInternal = false -- true while OUR code raycasts, so the silent-aim hooks never touch it

local function isVisible(part)
    local origin = Camera.CFrame.Position
    local ignore = { Camera }
    if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
    rayParams.FilterDescendantsInstances = ignore
    inInternal = true
    -- plain call (not ':'), so the __namecall hook is not even involved
    local ok, result = pcall(Workspace.Raycast, Workspace, origin, part.Position - origin, rayParams)
    inInternal = false
    if not ok then return true end
    return result == nil or result.Instance:IsDescendantOf(part.Parent)
end

local function partOf(plr, partName, teamCheck)
    if not isEnemy(plr, teamCheck, true) then return nil end
    local char = plr.Character
    if not char then return nil end
    local alive, hum = isAlive(char)
    if not alive then return nil end
    if hum.Health < S.Combat.MinHealth then return nil end
    if S.Combat.IgnoreFF and char:FindFirstChildOfClass("ForceField") then return nil end
    local part = getPart(char, partName)
    if part and part:IsA("BasePart") then return part end
    return nil
end

-- Returns pixel distance to `point` when the part is a valid target, else nil.
local function checkPart(part, point, fov, wallCheck, maxDistance)
    local sp, onScreen = Camera:WorldToViewportPoint(part.Position)
    if not onScreen then return nil end
    local d = (Vector2.new(sp.X, sp.Y) - point).Magnitude
    if d > fov then return nil end
    if (part.Position - Camera.CFrame.Position).Magnitude > maxDistance then return nil end
    if wallCheck and not isVisible(part) then return nil end
    return d
end

AH.SMART = { "Head", "Torso", "HumanoidRootPart" }
AH.TRACER_ORIGINS = { "Bottom", "Center", "Top" }
AH.RADAR_POS = { "Top Right", "Top Left", "Bottom Right", "Bottom Left" }

-- Returns (part, pixelDistance) for the best visible body part of one player, or nil.
-- "Smart" tries head, then torso, then root, so a covered head falls back to an exposed body.
local function evalPlayer(plr, point, cfg, fov)
    local names = (cfg.Part == "Smart") and AH.SMART or { cfg.Part }
    for _, name in ipairs(names) do
        local part = partOf(plr, name, cfg.TeamCheck)
        if part then
            local d = checkPart(part, point, fov, cfg.WallCheck, cfg.MaxDistance)
            if d then return part, d end
        end
    end
    return nil
end

local function getClosestTarget(point, cfg, fov)
    local best, bestPlr, bestScore = nil, nil, math.huge
    local prio = S.Combat.Priority
    local camPos = Camera.CFrame.Position
    for _, plr in ipairs(Players:GetPlayers()) do
        local part, d = evalPlayer(plr, point, cfg, fov)
        if part then
            local score = d
            if prio == "Distance" then
                score = (part.Position - camPos).Magnitude
            elseif prio == "Lowest Health" then
                local hum = part.Parent and part.Parent:FindFirstChildOfClass("Humanoid")
                score = hum and hum.Health or math.huge
            end
            if score < bestScore then best, bestPlr, bestScore = part, plr, score end
        end
    end
    return best, bestPlr
end

-- state = { Player = <locked player or nil> }
local function acquire(state, point, cfg, sticky, fov)
    if sticky and state.Player then
        local part = evalPlayer(state.Player, point, cfg, fov * 1.4)
        if part then return part end
        state.Player = nil
    end
    local part, plr = getClosestTarget(point, cfg, fov)
    state.Player = plr
    return part
end

local function predicted(part, ms)
    if ms <= 0 then return part.Position end
    return part.Position + part.AssemblyLinearVelocity * (ms / 1000)
end

--------------------------------------------------------------------------------
-- Overlay ScreenGui (FOV circle fallback)
--------------------------------------------------------------------------------
local Overlay = Instance.new("ScreenGui")
Overlay.Name = randName()
Overlay.ResetOnSpawn = false
Overlay.IgnoreGuiInset = true -- so offsets match viewport coordinates
Overlay.DisplayOrder = 100
Overlay.Parent = GuiParent

local function newFOVCircle()
    -- GUI circle on every executor (Drawing circles were unreliable on mobile)
    local f = Instance.new("Frame")
    f.Name = randName()
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.Visible = false
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = f
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Parent = f
    f.Parent = Overlay
    return {
        Update = function(visible, pos, radius, color, fillAlpha)
            f.Visible = visible
            f.Position = UDim2.fromOffset(pos.X, pos.Y)
            f.Size = UDim2.fromOffset(radius * 2, radius * 2)
            stroke.Color = color
            if fillAlpha then
                f.BackgroundColor3 = color
                f.BackgroundTransparency = math.clamp(fillAlpha / 100, 0, 1)
            else
                f.BackgroundTransparency = 1
            end
        end,
        Remove = function() pcall(function() f:Destroy() end) end,
    }
end

local AimCircle = newFOVCircle()
local SilentCircle = newFOVCircle()

AH.crossLines = {}
for i = 1, 4 do
    local f = Instance.new("Frame")
    f.Name = randName()
    f.BorderSizePixel = 0
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Visible = false
    f.Parent = Overlay
    AH.crossLines[i] = f
end

AH.accentHooks = {}

-- Watermark: one compact pill (accent dot, name, PREMIUM tag, FPS, ping, clock, Discord on PC).
do
    local H = IS_MOBILE and 24 or 28
    local root = Instance.new("Frame")
    root.Name = randName()
    root.AnchorPoint = Vector2.new(0.5, 0)
    root.Position = UDim2.new(0.5, 0, 0, 8)
    root.AutomaticSize = Enum.AutomaticSize.X
    root.Size = UDim2.fromOffset(0, H)
    root.BackgroundColor3 = Color3.new(1, 1, 1)
    root.BackgroundTransparency = 0.08
    root.BorderSizePixel = 0
    local bg = Instance.new("UIGradient")
    bg.Color = ColorSequence.new(Color3.fromRGB(28, 28, 40), Color3.fromRGB(12, 12, 18))
    bg.Rotation = 90
    bg.Parent = root
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = root
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.2
    stroke.Transparency = 0.2
    stroke.Color = S.Theme.Accent
    stroke.Parent = root
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.Parent = root
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 8)
    layout.Parent = root

    local order = 0
    local function nextOrder()
        order = order + 1
        return order
    end
    local function label(text, color, font)
        local l = Instance.new("TextLabel")
        l.Name = randName()
        l.BackgroundTransparency = 1
        l.AutomaticSize = Enum.AutomaticSize.X
        l.Size = UDim2.fromOffset(0, H)
        l.Font = font or Enum.Font.GothamMedium
        l.TextSize = IS_MOBILE and 11 or 13
        l.TextColor3 = color
        l.Text = text
        l.LayoutOrder = nextOrder()
        l.Parent = root
        return l
    end
    local function divider()
        local d = Instance.new("Frame")
        d.Name = randName()
        d.Size = UDim2.fromOffset(1, H - 12)
        d.BackgroundColor3 = Color3.fromRGB(70, 70, 88)
        d.BorderSizePixel = 0
        d.LayoutOrder = nextOrder()
        d.Parent = root
    end

    local dot = Instance.new("Frame")
    dot.Name = randName()
    dot.Size = UDim2.fromOffset(8, 8)
    dot.BackgroundColor3 = S.Theme.Accent
    dot.BorderSizePixel = 0
    dot.LayoutOrder = nextOrder()
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = dot
    dot.Parent = root

    label("ANGELHUB", Color3.new(1, 1, 1), Enum.Font.GothamBlack)

    local tag = label("PREMIUM", Color3.fromRGB(12, 12, 18), Enum.Font.GothamBold)
    tag.Size = UDim2.fromOffset(0, 16)
    tag.TextSize = IS_MOBILE and 9 or 10
    tag.BackgroundTransparency = 0
    tag.BackgroundColor3 = S.Theme.Accent
    local tagCorner = Instance.new("UICorner")
    tagCorner.CornerRadius = UDim.new(0, 4)
    tagCorner.Parent = tag
    local tagPad = Instance.new("UIPadding")
    tagPad.PaddingLeft = UDim.new(0, 6)
    tagPad.PaddingRight = UDim.new(0, 6)
    tagPad.Parent = tag

    divider()
    AH.mkFps = label("-- FPS", Color3.fromRGB(120, 230, 150))
    divider()
    AH.mkPing = label("-- ms", Color3.fromRGB(205, 205, 220))
    divider()
    AH.mkTime = label(os.date("%H:%M"), Color3.fromRGB(205, 205, 220))
    if not IS_MOBILE then
        divider()
        label("discord.gg/Zsnq3DtYR3", Color3.fromRGB(130, 130, 150))
    end

    root.Parent = Overlay
    AH.mark = root
    AH.markStroke = stroke
    table.insert(AH.accentHooks, function(c)
        dot.BackgroundColor3 = c
        tag.BackgroundColor3 = c
    end)
end

-- Police HUD: second pill under the watermark, driven by the Police tab.
do
    local l = Instance.new("TextLabel")
    l.Name = randName()
    l.AnchorPoint = Vector2.new(0.5, 0)
    l.Position = UDim2.new(0.5, 0, 0, IS_MOBILE and 38 or 42)
    l.AutomaticSize = Enum.AutomaticSize.X
    l.Size = UDim2.fromOffset(0, IS_MOBILE and 22 or 24)
    l.BackgroundColor3 = Color3.fromRGB(14, 14, 22)
    l.BackgroundTransparency = 0.12
    l.BorderSizePixel = 0
    l.TextColor3 = Color3.new(1, 1, 1)
    l.Font = Enum.Font.GothamBold
    l.TextSize = IS_MOBILE and 11 or 12
    l.Text = "Police: --"
    l.Visible = false
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = l
    local p = Instance.new("UIPadding")
    p.PaddingLeft = UDim.new(0, 10)
    p.PaddingRight = UDim.new(0, 10)
    p.Parent = l
    local st = Instance.new("UIStroke")
    st.Thickness = 1.2
    st.Color = Color3.fromRGB(70, 130, 255)
    st.Parent = l
    l.TextTruncate = Enum.TextTruncate.AtEnd
    local vsx = (Camera and Camera.ViewportSize.X > 100) and Camera.ViewportSize.X or 640
    local cap = Instance.new("UISizeConstraint")   -- phones: keep the pill inside the screen
    cap.MaxSize = Vector2.new(math.max(vsx - 24, 160), 60)
    cap.Parent = l
    l.Parent = Overlay
    AH.policeHud = l
    AH.policeHudStroke = st
end

-- PREMIUM: target HUD (second pill under the Police HUD, shows the locked Aimbot / Silent Aim target).
do
    local l = Instance.new("TextLabel")
    l.Name = randName()
    l.AnchorPoint = Vector2.new(0.5, 0)
    l.Position = UDim2.new(0.5, 0, 0, IS_MOBILE and 64 or 70)
    l.AutomaticSize = Enum.AutomaticSize.X
    l.Size = UDim2.fromOffset(0, IS_MOBILE and 22 or 24)
    l.BackgroundColor3 = Color3.fromRGB(14, 14, 22)
    l.BackgroundTransparency = 0.12
    l.BorderSizePixel = 0
    l.TextColor3 = Color3.new(1, 1, 1)
    l.Font = Enum.Font.GothamBold
    l.TextSize = IS_MOBILE and 11 or 12
    l.Text = "Target: --"
    l.TextTruncate = Enum.TextTruncate.AtEnd
    l.Visible = false
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = l
    local p = Instance.new("UIPadding")
    p.PaddingLeft = UDim.new(0, 10)
    p.PaddingRight = UDim.new(0, 10)
    p.Parent = l
    local st = Instance.new("UIStroke")
    st.Thickness = 1.2
    st.Color = S.Theme.Accent
    st.Parent = l
    local vsx = (Camera and Camera.ViewportSize.X > 100) and Camera.ViewportSize.X or 640
    local cap = Instance.new("UISizeConstraint")
    cap.MaxSize = Vector2.new(math.max(vsx - 24, 160), 60)
    cap.Parent = l
    l.Parent = Overlay
    AH.targetHud = l
    table.insert(AH.accentHooks, function(col) st.Color = col end)
end

-- PREMIUM: radar (round minimap of other players, rotates with the camera, police dots use the Police color).
do
    local root = Instance.new("Frame")
    root.Name = randName()
    root.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
    root.BackgroundTransparency = 0.25
    root.BorderSizePixel = 0
    root.Visible = false
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = root
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.5
    stroke.Color = S.Theme.Accent
    stroke.Parent = root
    local function axis(horizontal)
        local f = Instance.new("Frame")
        f.Name = randName()
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Position = UDim2.fromScale(0.5, 0.5)
        f.Size = horizontal and UDim2.new(1, -12, 0, 1) or UDim2.new(0, 1, 1, -12)
        f.BackgroundColor3 = Color3.new(1, 1, 1)
        f.BackgroundTransparency = 0.85
        f.BorderSizePixel = 0
        f.Parent = root
    end
    axis(true)
    axis(false)
    local me = Instance.new("Frame")   -- you, always in the center, forward = up
    me.Name = randName()
    me.AnchorPoint = Vector2.new(0.5, 0.5)
    me.Position = UDim2.fromScale(0.5, 0.5)
    me.Size = UDim2.fromOffset(7, 7)
    me.BackgroundColor3 = Color3.new(1, 1, 1)
    me.BorderSizePixel = 0
    local meCorner = Instance.new("UICorner")
    meCorner.CornerRadius = UDim.new(1, 0)
    meCorner.Parent = me
    me.Parent = root
    root.Parent = Overlay
    AH.radar = { Root = root }
    AH.radarDots = {}
    table.insert(AH.accentHooks, function(col) stroke.Color = col end)
end

-- PREMIUM: Police quick panel. Big touch targets, always on screen, drag the top bar to move it.
-- Buttons flip the same settings as the Police tab (the menu toggles stay in sync through AH.flip).
do
    local width = IS_MOBILE and 62 or 66
    local btnH = IS_MOBILE and 36 or 28
    local panel = Instance.new("Frame")
    panel.Name = randName()
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.Size = UDim2.fromOffset(width, 0)
    panel.BackgroundColor3 = Color3.fromRGB(14, 14, 22)
    panel.BackgroundTransparency = 0.12
    panel.BorderSizePixel = 0
    panel.Visible = false
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    corner.Parent = panel
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.2
    stroke.Color = Color3.fromRGB(70, 130, 255)
    stroke.Parent = panel
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
    pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
    pad.Parent = panel
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
    layout.Parent = panel

    local order = 0
    local function mk(text, onClick)
        order = order + 1
        local b = Instance.new("TextButton")
        b.Name = randName()
        b.Size = UDim2.new(1, 0, 0, btnH)
        b.BackgroundColor3 = Color3.fromRGB(38, 38, 50)
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.GothamBold
        b.TextSize = IS_MOBILE and 11 or 12
        b.Text = text
        b.LayoutOrder = order
        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 6)
        bc.Parent = b
        b.Parent = panel
        if onClick then b.Activated:Connect(onClick) end
        return b
    end

    local handle = mk("::::", nil)   -- drag handle
    handle.Size = UDim2.new(1, 0, 0, IS_MOBILE and 24 or 18)
    handle.AutoButtonColor = false
    handle.BackgroundColor3 = Color3.fromRGB(26, 26, 36)

    AH.qpBtns = {}
    local function toggleBtn(text, flag, key, label)
        local b = mk(text, function() AH.flip(flag, S.Police, key, label) end)
        table.insert(AH.qpBtns, { b = b, key = key })
    end
    toggleBtn("ESP", "pol_esp", "ESP", "Police ESP")
    toggleBtn("ALERT", "pol_alert", "Alert", "Police alert")
    toggleBtn("HUD", "pol_hud", "Hud", "Police HUD")
    toggleBtn("SPEC", "pol_spectate", "Spectate", "Spectate")
    mk("NEXT", function() AH.specCycle() end)
    local panic = mk("PANIC", function() AH.panicToggle() end)
    panic.BackgroundColor3 = Color3.fromRGB(150, 40, 50)

    function AH.resetQuickPanel()
        local vs = Camera and Camera.ViewportSize or Vector2.new(800, 600)
        if vs.X < 100 then vs = Vector2.new(800, 600) end
        panel.Position = UDim2.fromOffset(vs.X - width - 8, vs.Y * 0.30)
    end
    AH.resetQuickPanel()

    local dragging, dragInput, dragStart, startAbs = false, nil, nil, nil
    handle.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
            dragging, dragInput = true, input
            dragStart, startAbs = input.Position, panel.AbsolutePosition
            local conn
            conn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if conn then conn:Disconnect() end
                end
            end)
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.Touch then
            if input ~= dragInput then return end   -- ignore other fingers
        elseif t ~= Enum.UserInputType.MouseMovement then
            return
        end
        local vs = Camera.ViewportSize
        local sz = panel.AbsoluteSize
        local x = math.clamp(startAbs.X + (input.Position.X - dragStart.X), 0, math.max(vs.X - sz.X, 0))
        local y = math.clamp(startAbs.Y + (input.Position.Y - dragStart.Y), 0, math.max(vs.Y - sz.Y, 0))
        panel.Position = UDim2.fromOffset(x, y)
    end))

    panel.Parent = Overlay
    AH.qp = panel
end

function AH.stepUI(dt)
    local X = S.Cross
    local vs = Camera.ViewportSize
    local cx, cy = vs.X / 2, vs.Y / 2
    local off = X.Gap + X.Size / 2
    local specs = {
        { 0, -off, X.Thick, X.Size }, { 0, off, X.Thick, X.Size },
        { -off, 0, X.Size, X.Thick }, { off, 0, X.Size, X.Thick },
    }
    for i, f in ipairs(AH.crossLines) do
        f.Visible = X.Enabled
        if X.Enabled then
            local s = specs[i]
            f.Position = UDim2.fromOffset(cx + s[1], cy + s[2])
            f.Size = UDim2.fromOffset(s[3], s[4])
            f.BackgroundColor3 = X.Color
        end
    end
    AH.mark.Visible = S.Theme.Watermark
    AH.fps = AH.fps * 0.9 + (1 / math.max(dt, 1 / 240)) * 0.1
    AH.markAccum = AH.markAccum + dt
    if AH.markAccum >= 0.5 then
        AH.markAccum = 0
        local fps = math.floor(AH.fps + 0.5)
        AH.mkFps.Text = string.format("%d FPS", fps)
        AH.mkFps.TextColor3 = fps >= 55 and Color3.fromRGB(120, 230, 150)
            or (fps >= 30 and Color3.fromRGB(255, 205, 90) or Color3.fromRGB(255, 100, 100))
        local okP, ping = pcall(function()
            return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
        end)
        AH.mkPing.Text = (okP and type(ping) == "number") and string.format("%d ms", math.floor(ping + 0.5)) or "-- ms"
        AH.mkTime.Text = os.date("%H:%M")
    end
end

--------------------------------------------------------------------------------
-- Aim activation: Auto / While Touching / Key (PC)   (no on-screen button)
--------------------------------------------------------------------------------
local aimHeld = false
local activeTouches = {} -- [InputObject] = true, only touches the GUI did not consume
local touchCount = 0
local lastFire = 0       -- os.clock() of the last click/tap anywhere (used by hit sounds)

local function matchesAimKey(input)
    local key = AimKeys[S.Aimbot.Key]
    return key ~= nil and (input.UserInputType == key or input.KeyCode == key)
end

local function isAiming()
    local mode = S.Aimbot.Mode
    if mode == "Auto" then return true end
    if mode == "While Touching" then return touchCount > 0 end
    if mode == "Only On Fire" then return AH.firing() end
    if mode == "Only On Scope" then return AH.scoped() end
    if mode == "On Fire or Scope" then return AH.firing() or AH.scoped() end
    return aimHeld
end

local function releaseAim()
    aimHeld = false
    activeTouches = {}
    touchCount = 0
end

track(UserInputService.InputBegan:Connect(function(input, processed)
    local t = input.UserInputType
    if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
        lastFire = os.clock()
    end
    if processed then return end
    if t == Enum.UserInputType.Touch and not activeTouches[input] then
        activeTouches[input] = true
        touchCount = touchCount + 1
    end
    if matchesAimKey(input) then aimHeld = true end
end))
track(UserInputService.InputEnded:Connect(function(input)
    if activeTouches[input] then
        activeTouches[input] = nil
        touchCount = math.max(touchCount - 1, 0)
    end
    if matchesAimKey(input) then aimHeld = false end
end))
track(UserInputService.WindowFocusReleased:Connect(releaseAim))

-- Fire / scope detection (heuristic, see status notes):
--   firing = left mouse held (not over a GUI) OR the equipped Tool is Activated (covers mobile fire buttons)
--   scoped = right mouse held OR camera FOV dropped >= 10% below its recent maximum
AH.lmb, AH.rmb, AH.toolActive, AH.fireUntil = false, false, false, 0
AH.toolConns, AH.boundTools = {}, setmetatable({}, { __mode = "k" })

function AH.firing()
    return AH.lmb or AH.toolActive or os.clock() < AH.fireUntil
end

function AH.scoped()
    if AH.rmb then return true end
    return AH.fovScoped == true
end

track(UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        AH.lmb = true
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        AH.rmb = true
    end
end))
track(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        if AH.lmb then AH.fireUntil = os.clock() + 0.2 end
        AH.lmb = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        AH.rmb = false
    end
end))
track(UserInputService.WindowFocusReleased:Connect(function()
    AH.lmb, AH.rmb = false, false
end))

function AH.bindChar(char)
    for _, c in ipairs(AH.toolConns) do pcall(function() c:Disconnect() end) end
    AH.toolConns = {}
    AH.boundTools = setmetatable({}, { __mode = "k" })
    AH.toolActive = false
    local function bindTool(t)
        if not t:IsA("Tool") or AH.boundTools[t] then return end
        AH.boundTools[t] = true
        table.insert(AH.toolConns, t.Activated:Connect(function() AH.toolActive = true end))
        table.insert(AH.toolConns, t.Deactivated:Connect(function()
            AH.toolActive = false
            AH.fireUntil = os.clock() + 0.2
        end))
    end
    for _, ch in ipairs(char:GetChildren()) do bindTool(ch) end
    table.insert(AH.toolConns, char.ChildAdded:Connect(bindTool))
    table.insert(AH.toolConns, char.ChildRemoved:Connect(function(ch)
        if ch:IsA("Tool") then AH.toolActive = false end
    end))
end
track(LocalPlayer.CharacterAdded:Connect(AH.bindChar))
if LocalPlayer.Character then AH.bindChar(LocalPlayer.Character) end

track(UserInputService.InputBegan:Connect(function(input, processed)
    if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local K, name = S.Keys, input.KeyCode.Name
    if K.Panic ~= "None" and name == K.Panic then
        AH.panicToggle()
    elseif K.Aimbot ~= "None" and name == K.Aimbot then
        AH.flip("aim_enabled", S.Aimbot, "Enabled", "Aimbot")
    elseif K.ESP ~= "None" and name == K.ESP then
        AH.flip("esp_enabled", S.Visual, "Enabled", "ESP")
    end
end))

--------------------------------------------------------------------------------
-- Silent aim: hooks (installed lazily), remote logger, remote redirect
--------------------------------------------------------------------------------
local SilentTarget = nil  -- BasePart
local SilentPos = nil     -- Vector3 (with prediction applied)
local HOOKS_OK = false
local hooksTried = false
local oldIndex, oldNamecall

local RedirectRemote = nil
local RemoteLog = {}   -- [remote] = { [signature] = entry }
local RemoteList = {}  -- array of entries { Remote, Sig, Count }

local RayMethods = {
    Raycast = true,
    FindPartOnRay = true,
    FindPartOnRayWithIgnoreList = true,
    FindPartOnRayWithWhitelist = true,
}

-- One roll per 80 ms window: Mouse.Hit, Mouse.Target, camera rays and raycasts of the same shot now agree
-- (before, each hook rolled on its own, so one shot could get a redirected Hit but the original Target).
local function silentRoll()
    local now = os.clock()
    if now - AH.rollAt > 0.08 then
        AH.rollAt = now
        local chance = eff(S.Silent.HitChance, SAFE.HitChance)
        AH.rollVal = chance >= 100 or math.random(1, 100) <= chance
    end
    return AH.rollVal
end

local function isOurCall()
    if inInternal then return true end
    return HAS_CHECKCALLER and checkcaller() or false
end

local function logRemote(remote, args)
    local types = {}
    for i = 1, args.n do types[i] = typeof(args[i]) end
    local sig = table.concat(types, ",")
    local byRemote = RemoteLog[remote]
    if not byRemote then
        byRemote = {}
        RemoteLog[remote] = byRemote
    end
    local e = byRemote[sig]
    if not e then
        if #RemoteList >= 80 then return end
        e = { Remote = remote, Sig = sig, Count = 0 }
        byRemote[sig] = e
        table.insert(RemoteList, e)
    end
    e.Count = e.Count + 1
end

-- Rewrites aim-related arguments in place. Returns true when something changed.
local function redirectArgs(args)
    local idx = S.Silent.RemoteArgIndex
    local first, last = 1, args.n
    if idx > 0 then first, last = idx, math.min(idx, args.n) end
    local changed = false
    for i = first, last do
        local v = args[i]
        local t = typeof(v)
        if t == "Vector3" then
            if v.Magnitude > 1.5 then
                args[i] = SilentPos                       -- looks like a position
                changed = true
            else
                local delta = SilentPos - Camera.CFrame.Position -- looks like a direction
                if delta.Magnitude > 0 then
                    args[i] = delta.Unit
                    changed = true
                end
            end
        elseif t == "CFrame" then
            args[i] = CFrame.new(SilentPos)
            changed = true
        elseif t == "Instance" and idx > 0 and SilentTarget then
            local ok, isPart = pcall(function() return v:IsA("BasePart") end)
            if ok and isPart then
                args[i] = SilentTarget
                changed = true
            else
                local okH, isHum = pcall(function() return v:IsA("Humanoid") end)
                if okH and isHum and SilentTarget.Parent then
                    local hum = SilentTarget.Parent:FindFirstChildOfClass("Humanoid")
                    if hum then
                        args[i] = hum
                        changed = true
                    end
                end
            end
        end
    end
    return changed
end

local function installHooks()
    if hooksTried then return HOOKS_OK end
    hooksTried = true
    if not HAS_HOOK then return false end

    local wrap = (type(newcclosure) == "function") and newcclosure or function(f) return f end

    local function callOld(self, method, ...)
        if type(setnamecallmethod) == "function" then setnamecallmethod(method) end
        return oldNamecall(self, ...)
    end

    local ok, err = pcall(function()
        oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
            -- Auto Taser: only active during the ~0.3 s window of a shot
            if AH.taserPos and self == Mouse and (key == "Hit" or key == "Target" or key == "UnitRay")
                and not isOurCall() then
                if key == "Hit" then return CFrame.new(AH.taserPos) end
                if key == "Target" then return AH.taserPart end
                local origin = Camera.CFrame.Position
                local delta = AH.taserPos - origin
                if delta.Magnitude > 0 then return Ray.new(origin, delta.Unit) end
            end
            if SilentPos and S.Silent.Enabled and self == Mouse
                and (key == "Hit" or key == "Target" or key == "UnitRay")
                and not isOurCall() and silentRoll() then
                if key == "Hit" then return CFrame.new(SilentPos) end
                if key == "Target" then return SilentTarget end
                local origin = Camera.CFrame.Position
                local delta = SilentPos - origin
                if delta.Magnitude > 0 then return Ray.new(origin, delta.Unit) end
            end
            return oldIndex(self, key)
        end))

        oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            local method = getnamecallmethod()

            -- Remotes: logger + optional redirect of the chosen remote
            if method == "FireServer" or method == "InvokeServer" then
                if AH.fineCapturing and not isOurCall() then
                    pcall(AH.fineCaptureCall, self, method, table.pack(...))
                end
                local wantLog = S.Silent.LogRemotes
                local wantRedirect = S.Silent.RemoteRedirect and SilentPos ~= nil
                    and RedirectRemote ~= nil and self == RedirectRemote
                if (wantLog or wantRedirect) and not isOurCall() then
                    local args = table.pack(...)
                    if wantLog then logRemote(self, args) end
                    if wantRedirect and silentRoll() and redirectArgs(args) then
                        return callOld(self, method, table.unpack(args, 1, args.n))
                    end
                end
                return callOld(self, method, ...)
            end

            if SilentPos and S.Silent.Enabled then
                -- Camera ray helpers (gun scripts that aim from the screen center)
                if self == Camera and (method == "ViewportPointToRay" or method == "ScreenPointToRay")
                    and not isOurCall() and silentRoll() then
                    local r = callOld(self, method, ...)
                    local delta = SilentPos - r.Origin
                    if delta.Magnitude > 0 then
                        return Ray.new(r.Origin, delta.Unit * r.Direction.Magnitude)
                    end
                    return r
                end

                -- Workspace raycasts
                if self == Workspace and RayMethods[method] and not isOurCall() then
                    local args = table.pack(...)
                    local first = args[1]
                    local minLen = S.Silent.MinRayLength
                    local changed = false
                    if method == "Raycast" then
                        local dir = args[2]
                        if typeof(first) == "Vector3" and typeof(dir) == "Vector3"
                            and dir.Magnitude >= minLen and silentRoll() then
                            local delta = SilentPos - first
                            if delta.Magnitude > 0 then
                                args[2] = delta.Unit * dir.Magnitude
                                changed = true
                            end
                        end
                    elseif typeof(first) == "Ray" and first.Direction.Magnitude >= minLen
                        and silentRoll() then
                        local delta = SilentPos - first.Origin
                        if delta.Magnitude > 0 then
                            args[1] = Ray.new(first.Origin, delta.Unit * first.Direction.Magnitude)
                            changed = true
                        end
                    end
                    if changed then
                        return callOld(self, method, table.unpack(args, 1, args.n))
                    end
                end
            end

            return callOld(self, method, ...)
        end))
    end)

    if ok then
        HOOKS_OK = true
    else
        warn("[AngelHub] Hook install failed: " .. tostring(err))
        -- roll back a half-installed hook set
        if oldIndex then pcall(hookmetamethod, game, "__index", oldIndex) end
        if oldNamecall then pcall(hookmetamethod, game, "__namecall", oldNamecall) end
        oldIndex, oldNamecall = nil, nil
    end
    return HOOKS_OK
end

local function remotePath(remote)
    local ok, path = pcall(function() return remote:GetFullName() end)
    if ok and path then return path end
    return tostring(remote)
end

local function buildRemoteLabels()
    local sorted = {}
    for _, e in ipairs(RemoteList) do table.insert(sorted, e) end
    table.sort(sorted, function(a, b) return a.Count > b.Count end)
    local labels, map = {}, {}
    for i = 1, math.min(#sorted, 40) do
        local e = sorted[i]
        local label = string.format("%d) %s (%s) x%d", i, remotePath(e.Remote),
            e.Sig == "" and "no args" or e.Sig, e.Count)
        table.insert(labels, label)
        map[label] = e
    end
    return labels, map
end

--------------------------------------------------------------------------------
-- ESP: Instance based (BillboardGui labels + health bar, SelectionBox boxes, Highlight chams). No Drawing API.
--------------------------------------------------------------------------------
local Fallback = {}   -- BillboardGui + SelectionBox per player (Visual tab ESP)
local PFallback = {}  -- same, for the Police tab ESP
local Chams = {}      -- Highlight per player (Visual tab ESP)
local PChams = {}     -- Highlight per player (Police tab ESP)

-- PREMIUM: skeleton + tracers. Plain GUI frames rotated into lines (no Drawing API, works on every executor).
-- Stores: AH.Lines (Visual tab ESP) and AH.PLines (Police tab ESP), one record per player.
AH.R15 = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
AH.R6 = {
    { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
    { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

function AH.newLine()
    local f = Instance.new("Frame")
    f.Name = randName()
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.BorderSizePixel = 0
    f.Visible = false
    f.Parent = Overlay
    return f
end

-- a, b: Vector2 viewport points (the overlay ignores the GUI inset, same space as WorldToViewportPoint)
function AH.setLine(f, a, b, color, thickness)
    local d = b - a
    local len = d.Magnitude
    if len < 1 then
        f.Visible = false
        return
    end
    f.Size = UDim2.fromOffset(len, thickness)
    f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    f.Rotation = math.deg(math.atan2(d.Y, d.X))
    f.BackgroundColor3 = color
    f.Visible = true
end

function AH.hideLines(rec)
    if not rec then return end
    for _, f in ipairs(rec.skel) do
        if f.Visible then f.Visible = false end
    end
    if rec.tracer.Visible then rec.tracer.Visible = false end
end

-- char = nil hides everything of that player. cfg supplies Skeleton / SkeletonDistance / Tracers / TracerOrigin.
function AH.updateLines(store, plr, char, hum, dist, color, cfg)
    local rec = store[plr]
    local wantSkel = char ~= nil and cfg.Skeleton and dist <= (cfg.SkeletonDistance or 300)
    local wantTracer = char ~= nil and cfg.Tracers
    if not (wantSkel or wantTracer) then
        AH.hideLines(rec)
        return
    end
    if not rec then
        rec = { skel = {}, tracer = AH.newLine() }
        for i = 1, 14 do rec.skel[i] = AH.newLine() end
        store[plr] = rec
    end

    if wantSkel then
        local list = (hum.RigType == Enum.HumanoidRigType.R15) and AH.R15 or AH.R6
        for i, pair in ipairs(list) do
            local line = rec.skel[i]
            local a, b = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
            if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
                local pa = Camera:WorldToViewportPoint(a.Position)
                local pb = Camera:WorldToViewportPoint(b.Position)
                if pa.Z > 0 and pb.Z > 0 then   -- both ends in front of the camera
                    AH.setLine(line, Vector2.new(pa.X, pa.Y), Vector2.new(pb.X, pb.Y), color, 1.5)
                else
                    line.Visible = false
                end
            else
                line.Visible = false
            end
        end
        for i = #list + 1, 14 do rec.skel[i].Visible = false end
    else
        for _, f in ipairs(rec.skel) do f.Visible = false end
    end

    if wantTracer then
        local root = char:FindFirstChild("HumanoidRootPart")
        local p = root and Camera:WorldToViewportPoint(root.Position)
        if p and p.Z > 0 then
            local vs = Camera.ViewportSize
            local o = cfg.TracerOrigin
            local from = (o == "Top" and Vector2.new(vs.X / 2, 0))
                or (o == "Center" and Vector2.new(vs.X / 2, vs.Y / 2))
                or Vector2.new(vs.X / 2, vs.Y)
            AH.setLine(rec.tracer, from, Vector2.new(p.X, p.Y), color, 1.2)
        else
            rec.tracer.Visible = false
        end
    else
        rec.tracer.Visible = false
    end
end

-- Drops everything the premium widgets keep per player (called when a player leaves).
function AH.dropPlayerExtras(plr)
    for _, store in ipairs({ AH.Lines, AH.PLines }) do
        local rec = store[plr]
        if rec then
            for _, f in ipairs(rec.skel) do pcall(function() f:Destroy() end) end
            pcall(function() rec.tracer:Destroy() end)
            store[plr] = nil
        end
    end
    local d = AH.radarDots and AH.radarDots[plr]
    if d then
        pcall(function() d:Destroy() end)
        AH.radarDots[plr] = nil
    end
    AH.polDrawn[plr] = nil
    if AH.specPick == plr then AH.specPick = nil end
end

local function newFallback()
    local gui = Instance.new("BillboardGui")
    gui.Name = randName()
    gui.AlwaysOnTop = true
    gui.Size = UDim2.fromOffset(170, 46)
    gui.StudsOffset = Vector3.new(0, 2.8, 0)
    gui.Enabled = false

    local label = Instance.new("TextLabel")
    label.Name = randName()
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, 0, 0, 34)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextYAlignment = Enum.TextYAlignment.Bottom
    label.TextStrokeTransparency = 0.4
    label.Parent = gui

    local barBack = Instance.new("Frame")
    barBack.Name = randName()
    barBack.AnchorPoint = Vector2.new(0.5, 0)
    barBack.Position = UDim2.new(0.5, 0, 0, 38)
    barBack.Size = UDim2.fromOffset(70, 5)
    barBack.BackgroundColor3 = Color3.new(0, 0, 0)
    barBack.BackgroundTransparency = 0.35
    barBack.BorderSizePixel = 0
    local backCorner = Instance.new("UICorner")
    backCorner.CornerRadius = UDim.new(1, 0)
    backCorner.Parent = barBack
    barBack.Parent = gui

    local barFill = Instance.new("Frame")
    barFill.Name = randName()
    barFill.Size = UDim2.fromScale(1, 1)
    barFill.BorderSizePixel = 0
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = barFill
    barFill.Parent = barBack

    gui.Parent = GuiParent

    local box = Instance.new("SelectionBox")
    box.Name = randName()
    box.LineThickness = 0.03
    box.SurfaceTransparency = 1
    box.Parent = GuiParent

    return { Gui = gui, Label = label, BarBack = barBack, BarFill = barFill, Box = box }
end

local function hideFallback(f)
    f.Gui.Enabled = false
    f.Box.Adornee = nil
end

local function removeFallback(f)
    pcall(function() f.Gui:Destroy() end)
    pcall(function() f.Box:Destroy() end)
end

local function getESPInfo(plr)
    local V = S.Visual
    if not (V.Enabled and isEnemy(plr, V.TeamCheck)) then return nil end
    local char = plr.Character
    local alive, hum = isAlive(char)
    if not alive then return nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    if not (root and head) then return nil end
    local dist = (root.Position - Camera.CFrame.Position).Magnitude
    if dist > V.MaxDistance then return nil end
    return char, hum, root, head, dist
end

local function updateCham(store, plr, char, enabled, color)
    local h = store[plr]
    if char and enabled then
        if not h then
            h = Instance.new("Highlight")
            h.Name = randName()
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.FillTransparency = 0.5
            h.Parent = GuiParent
            store[plr] = h
        end
        h.Adornee = char
        h.FillColor = color
        h.OutlineColor = color
        h.Enabled = true
    elseif h then
        h.Enabled = false
    end
end

-- cfg supplies Boxes / Names / Health / Distance / HeldItem (S.Visual and S.Police both do).
local function updateFallback(store, plr, char, hum, head, dist, color, cfg)
    local f = store[plr]
    if not char then
        if f then hideFallback(f) end
        return
    end
    if not f then
        f = newFallback()
        store[plr] = f
    end
    local lines = {}
    if cfg.Names then table.insert(lines, plr.DisplayName) end
    local parts = {}
    if cfg.Health then table.insert(parts, string.format("%d HP", math.floor(hum.Health))) end
    if cfg.Distance then table.insert(parts, string.format("%d studs", math.floor(dist))) end
    if cfg.HeldItem then
        local tool = char:FindFirstChildOfClass("Tool")
        if tool then table.insert(parts, tool.Name) end
    end
    if #parts > 0 then table.insert(lines, table.concat(parts, " | ")) end

    f.Gui.Adornee = head
    f.Gui.Enabled = #lines > 0 or cfg.Health
    local text = table.concat(lines, "\n")
    if f.Text ~= text then
        f.Text = text
        f.Label.Text = text
    end
    f.Label.TextColor3 = color
    f.BarBack.Visible = cfg.Health
    if cfg.Health then
        local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        f.BarFill.Size = UDim2.fromScale(frac, 1)
        f.BarFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(70, 230, 110), frac)
    end
    f.Box.Adornee = cfg.Boxes and char or nil
    f.Box.Color3 = color
end

local function updateVisuals()
    local V = S.Visual
    local policeEsp = S.Police.ESP
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char, hum, root, head, dist = getESPInfo(plr)
            -- with Police ESP on, the Police tab draws police players instead (no double ESP)
            -- (only when the Police tab is really drawing that player: out of its range the Visual ESP keeps them)
            if char and policeEsp and AH.polDrawn[plr] then char = nil end
            local color = V.Color
            if V.UseTeamColor and plr.Team ~= nil then color = plr.TeamColor.Color end
            if char and V.VisCheck then color = AH.pickColor(plr, head, color) end
            updateCham(Chams, plr, char, V.Chams, color)
            updateFallback(Fallback, plr, char, hum, head, dist, color, V)
            AH.updateLines(AH.Lines, plr, char, hum, dist, color, V)
        end
    end
end

--------------------------------------------------------------------------------
-- Hit sounds (heuristic: another player's health drops while you are shooting)
--------------------------------------------------------------------------------
-- Built-in client sounds; availability on your client version is UNVERIFIED. Use "Custom ID" otherwise.
local HitPresets = {
    ["Ping (built-in)"]  = "rbxasset://sounds/electronicpingshort.wav",
    ["Click (built-in)"] = "rbxasset://sounds/clickfast.wav",
}

-- Accepts: a number (asset id), an "rbxassetid://..." / "rbxasset://..." string, or the name of an
-- audio file inside the executor workspace folder (needs isfile + getcustomasset).
local function resolveCustom(id)
    if id == nil or id == "" then return nil end
    if tonumber(id) then return "rbxassetid://" .. id end
    if string.sub(id, 1, 3) == "rbx" then return id end
    if type(isfile) == "function" and type(getcustomasset) == "function" then
        local okF, exists = pcall(isfile, id)
        if okF and exists then
            local okA, asset = pcall(getcustomasset, id)
            if okA and asset then return asset end
        end
    end
    return nil
end

local function resolveSoundId()
    local H = S.Hit
    if H.Preset == "Custom ID" then return resolveCustom(H.CustomId) end
    return HitPresets[H.Preset]
end

local function resolveHeadshotId()
    local H = S.Hit
    if H.HeadshotPreset == "Custom ID" then return resolveCustom(H.HeadshotCustom) end
    return HitPresets[H.HeadshotPreset]
end

local function playHit(kill, headshot)
    local H = S.Hit
    local id, volume, pitch
    if headshot then
        id = resolveHeadshotId() or resolveSoundId() -- fall back to the normal sound if no headshot sound resolves
        volume, pitch = H.HeadshotVolume, H.HeadshotPitch
    else
        id = resolveSoundId()
        volume, pitch = H.Volume, (kill and H.KillPitch or H.Pitch)
    end
    if not id then return end
    local snd = Instance.new("Sound")
    snd.Name = randName()
    snd.SoundId = id
    snd.Volume = volume
    snd.PlaybackSpeed = pitch / 100
    snd.Parent = SoundService
    snd:Play()
    Debris:AddItem(snd, 5)
end

local HitConns = {} -- [plr] = { Char = conn, Hum = conn }
local lastHitPlay = 0

-- Heuristic: the game does not tell us which body part was hit, so we infer a headshot from
-- (a) the head being the body part nearest the crosshair, and/or (b) one hit removing a large share of health.
local function isHeadshot(plr, delta, maxHealth)
    local H = S.Hit
    if H.HeadshotDamagePct > 0 and maxHealth > 0 and (delta / maxHealth) * 100 >= H.HeadshotDamagePct then
        return true
    end
    if H.CrosshairHead then
        local char = plr.Character
        local head = char and char:FindFirstChild("Head")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if head and root and Camera then
            local point = getAimPoint()
            local hp, headOnScreen = Camera:WorldToViewportPoint(head.Position)
            local rp = Camera:WorldToViewportPoint(root.Position)
            if headOnScreen then
                local headDist = (Vector2.new(hp.X, hp.Y) - point).Magnitude
                local rootDist = (Vector2.new(rp.X, rp.Y) - point).Magnitude
                if headDist <= H.HeadRadius and headDist < rootDist then return true end
            end
        end
    end
    return false
end

local function onEnemyDamaged(plr, delta, killed, maxHealth)
    local H = S.Hit
    if not H.Enabled or not Camera then return end
    local now = os.clock()
    if H.OnlyWhenShooting and now - lastFire > 0.6 then return end
    if delta < H.MinDamage then return end
    local char = plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root or (root.Position - Camera.CFrame.Position).Magnitude > H.MaxDistance then return end
    if now - lastHitPlay < 0.04 then return end
    lastHitPlay = now
    playHit(killed, isHeadshot(plr, delta, maxHealth or 100))
end

local function hookPlayerHealth(plr)
    if plr == LocalPlayer or HitConns[plr] then return end
    local rec = {}
    HitConns[plr] = rec

    local function bindChar(char)
        task.spawn(function()
            local hum = char:WaitForChild("Humanoid", 10)
            if not hum or Unloaded or HitConns[plr] ~= rec then return end
            if rec.Hum then rec.Hum:Disconnect() end
            local last = hum.Health
            rec.Hum = hum.HealthChanged:Connect(function(h)
                local delta = last - h
                last = h
                if delta > 0 then onEnemyDamaged(plr, delta, h <= 0, hum.MaxHealth) end
            end)
        end)
    end

    rec.Char = plr.CharacterAdded:Connect(bindChar)
    if plr.Character then bindChar(plr.Character) end
end

local function unhookPlayerHealth(plr)
    local rec = HitConns[plr]
    if not rec then return end
    HitConns[plr] = nil
    for _, c in pairs(rec) do pcall(function() c:Disconnect() end) end
end

track(Players.PlayerAdded:Connect(hookPlayerHealth))
for _, plr in ipairs(Players:GetPlayers()) do hookPlayerHealth(plr) end

track(Players.PlayerRemoving:Connect(function(plr)
    unhookPlayerHealth(plr)
    local f = Fallback[plr]
    if f then removeFallback(f) Fallback[plr] = nil end
    local pf = PFallback[plr]
    if pf then removeFallback(pf) PFallback[plr] = nil end
    local h = Chams[plr]
    if h then pcall(function() h:Destroy() end) Chams[plr] = nil end
    local ph = PChams[plr]
    if ph then pcall(function() ph:Destroy() end) PChams[plr] = nil end
    AH.dropPlayerExtras(plr)
end))

--------------------------------------------------------------------------------
-- Gun mods (heuristic scan of the equipped tool; restores originals)
--------------------------------------------------------------------------------
local GunEntries = {}
local scannedTool = nil

local function norm(s)
    return (string.lower(tostring(s)):gsub("[^%w]", ""))
end

local function has(n, list)
    for _, s in ipairs(list) do
        if string.find(n, s, 1, true) then return true end
    end
    return false
end

local RuleLists = {
    Recoil      = { "recoil" },
    Spread      = { "spread", "inaccuracy", "bloom" },
    Reload      = { "reloadtime", "reloadduration", "reloaddelay" },
    DelayDown   = { "firedelay", "shootdelay", "shotdelay", "cooldown", "timebetweenshots", "firecooldown" },
    RateUp      = { "firerate", "rateoffire", "rpm", "shotspersecond" },
    Ammo        = { "ammo", "clip", "magazine" },
    AmmoExclude = { "type", "damage", "pickup", "box", "cost", "price" },
}
local FullAutoKeys = { auto = true, automatic = true, fullauto = true, isautomatic = true, autofire = true, isauto = true }

local function addEntry(out, kind, container, key, leafName, parentKey, value, label)
    if #out >= 400 then return end
    table.insert(out, {
        Kind = kind, Container = container, Key = key,
        Leaf = norm(leafName), Norm = norm(parentKey .. leafName),
        Orig = value, Applied = false, NoRestore = false, Label = label,
    })
end

local function collectTable(tbl, parentKey, depth, visited, out, label)
    if depth > 3 or visited[tbl] or #out >= 400 then return end
    visited[tbl] = true
    pcall(function()
        for k, v in pairs(tbl) do
            if type(k) == "string" then
                local t = type(v)
                if t == "number" or t == "boolean" then
                    addEntry(out, "table", tbl, k, k, parentKey, v, label .. "." .. k)
                elseif t == "table" then
                    collectTable(v, k, depth + 1, visited, out, label .. "." .. k)
                end
            end
        end
    end)
end

local function collectInstance(inst, out, visited)
    local okA, attrs = pcall(function() return inst:GetAttributes() end)
    if okA and type(attrs) == "table" then
        for name, v in pairs(attrs) do
            local t = type(v)
            if t == "number" or t == "boolean" then
                addEntry(out, "attr", inst, name, name, "", v, inst.Name .. "@" .. name)
            end
        end
    end
    if inst:IsA("NumberValue") or inst:IsA("IntValue") or inst:IsA("BoolValue") then
        addEntry(out, "value", inst, "Value", inst.Name, "", inst.Value, inst:GetFullName())
    elseif inst:IsA("ModuleScript") then
        local ok, mod = pcall(require, inst)
        if ok and type(mod) == "table" then
            collectTable(mod, "", 1, visited, out, inst.Name)
        end
    end
end

local function getEntry(e)
    local ok, v = pcall(function()
        if e.Kind == "attr" then return e.Container:GetAttribute(e.Key) end
        if e.Kind == "value" then return e.Container.Value end
        return e.Container[e.Key]
    end)
    if ok then return v end
    return nil
end

local function setEntry(e, v)
    pcall(function()
        if e.Kind == "attr" then e.Container:SetAttribute(e.Key, v)
        elseif e.Kind == "value" then e.Container.Value = v
        else e.Container[e.Key] = v end
    end)
end

local function matchCategory(e)
    local n, orig = e.Norm, e.Orig
    local isNum = type(orig) == "number"
    if isNum and has(n, RuleLists.Recoil) then return "NoRecoil" end
    if isNum and has(n, RuleLists.Spread) then return "NoSpread" end
    if isNum and has(n, RuleLists.Reload) then return "FastReload" end
    if isNum and (has(n, RuleLists.DelayDown) or has(n, RuleLists.RateUp)) then return "RapidFire" end
    if isNum and has(n, RuleLists.Ammo) and not has(n, RuleLists.AmmoExclude) then return "InfAmmo" end
    if type(orig) == "boolean" and FullAutoKeys[e.Leaf] then return "FullAuto" end
    return nil
end

local function categoryEnabled(cat)
    local G = S.Gun
    if cat == "NoRecoil" then return G.NoRecoil end
    if cat == "NoSpread" then return G.NoSpread end
    if cat == "FastReload" then return G.FastReload end
    if cat == "FullAuto" then return G.FullAuto end
    if cat == "RapidFire" then return G.RapidFire and not S.Safe.Enabled end
    if cat == "InfAmmo" then return G.InfAmmo and not S.Safe.Enabled end
    return false
end

local function valueFor(cat, e)
    local orig = e.Orig
    if cat == "NoRecoil" or cat == "NoSpread" then return 0 end
    if cat == "FastReload" then return orig * 0.1 end
    if cat == "RapidFire" then
        local mult = math.max(S.Gun.RapidMult, 1)
        local isDelay = has(e.Norm, RuleLists.DelayDown)
            or (has(e.Norm, RuleLists.RateUp) and orig < 2 and not string.find(e.Norm, "rpm", 1, true))
        if isDelay then return orig / mult end
        return orig * mult
    end
    if cat == "InfAmmo" then return math.max(orig, 999) end
    if cat == "FullAuto" then return true end
    return nil
end

local function restoreGun()
    for _, e in ipairs(GunEntries) do
        if e.Applied and not e.NoRestore then setEntry(e, e.Orig) end
        e.Applied = false
    end
end

local function applyEntry(e)
    local cat = matchCategory(e)
    if cat and categoryEnabled(cat) then
        local want = valueFor(cat, e)
        if want ~= nil and getEntry(e) ~= want then setEntry(e, want) end
        e.Applied = true
        if cat == "InfAmmo" then e.NoRestore = true end
    elseif e.Applied then
        if not e.NoRestore then setEntry(e, e.Orig) end
        e.Applied = false
    end
end

local function anyGunMod()
    local G = S.Gun
    return G.NoRecoil or G.NoSpread or G.FastReload or G.FullAuto
        or (G.RapidFire and not S.Safe.Enabled) or (G.InfAmmo and not S.Safe.Enabled)
end

local function scanTool(tool)
    local out, visited = {}, {}
    collectInstance(tool, out, visited)
    for _, d in ipairs(tool:GetDescendants()) do
        if #out >= 400 then break end
        collectInstance(d, out, visited)
    end
    local lname = string.lower(tool.Name)
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if #out >= 400 then break end
        if d:IsA("ModuleScript") and string.lower(d.Name) == lname then
            collectInstance(d, out, visited)
        end
    end
    GunEntries = out
    local matched = 0
    for _, e in ipairs(out) do
        if matchCategory(e) then matched = matched + 1 end
    end
    if notify then
        notify(string.format("Gun scan: %d fields in '%s', %d match mod rules.", #out, tool.Name, matched), 6)
    end
end

local gunAccum = 0
local function stepGun(dt)
    gunAccum = gunAccum + dt
    if gunAccum < 0.25 then return end
    gunAccum = 0

    local char = LocalPlayer.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool ~= scannedTool then
        restoreGun()
        GunEntries = {}
        scannedTool = nil
    end
    if tool and not scannedTool and anyGunMod() then
        scannedTool = tool
        scanTool(tool)
    end
    for _, e in ipairs(GunEntries) do applyEntry(e) end
end

local function rescanGun()
    restoreGun()
    GunEntries = {}
    scannedTool = nil
end

local function gunFieldLines()
    local lines = {}
    for _, e in ipairs(GunEntries) do
        table.insert(lines, string.format("%s = %s [%s]", e.Label, tostring(e.Orig), matchCategory(e) or "-"))
    end
    return lines
end

--------------------------------------------------------------------------------
-- Frame steps
--------------------------------------------------------------------------------
local aimState = { Player = nil }
local silentState = { Player = nil }
local lastAimPart, aimAcquiredAt = nil, 0

local function stepCircles(point)
    local A, Si = S.Aimbot, S.Silent
    -- shown whenever "Show FOV Circle" is on, even if the feature itself is still off
    AimCircle.Update(A.ShowFOV, point, eff(A.FOV, SAFE.AimFOV), A.FOVColor, A.FillFOV and A.FillAlpha or nil)
    SilentCircle.Update(Si.ShowFOV, point, eff(Si.FOV, SAFE.SilentFOV), Si.FOVColor, Si.FillFOV and Si.FillAlpha or nil)
end

local function stepAimbot(point, dt)
    local A = S.Aimbot
    if not (A.Enabled and isAiming()) then
        aimState.Player = nil
        lastAimPart = nil
        return
    end
    local part = acquire(aimState, point, A, A.Sticky, eff(A.FOV, SAFE.AimFOV))
    if not part then
        lastAimPart = nil
        return
    end

    local now = os.clock()
    if part ~= lastAimPart then
        lastAimPart = part
        aimAcquiredAt = now
    end
    local h = math.clamp(A.Humanize, 0, 100) / 100
    if now - aimAcquiredAt < h * 0.25 then return end -- human-like reaction delay

    local pos = predicted(part, A.Prediction)
    if A.Deadzone > 0 then
        local sp = Camera:WorldToViewportPoint(pos)
        if (Vector2.new(sp.X, sp.Y) - point).Magnitude < A.Deadzone then return end
    end
    if h > 0 then
        pos = pos + Vector3.new(
            math.noise(now * 2.3, 1.7), math.noise(now * 1.9, 8.1), math.noise(now * 2.7, 4.4)
        ) * (h * 1.2)
    end

    local goal = CFrame.lookAt(Camera.CFrame.Position, pos)
    local s = math.clamp(eff(A.Strength, SAFE.Strength) / 100, 0.01, 1)
    local alpha = 1 - (1 - s) ^ (dt * 60) -- frame-rate independent smoothing
    Camera.CFrame = Camera.CFrame:Lerp(goal, math.clamp(alpha, 0, 1))
end

local function stepSilent(point)
    local Si = S.Silent
    if Si.Enabled and HOOKS_OK then
        SilentTarget = acquire(silentState, point, Si, true, eff(Si.FOV, SAFE.SilentFOV))
        SilentPos = SilentTarget and predicted(SilentTarget, Si.Prediction) or nil
    else
        SilentTarget, SilentPos = nil, nil
        silentState.Player = nil
    end
end

function AH.pickColor(plr, head, base)
    local now = os.clock()
    local e = AH.visCache[plr]
    if not e or now - e.t > 0.12 then
        e = { t = now, v = isVisible(head) }
        AH.visCache[plr] = e
    end
    return e.v and S.Visual.VisColor or base
end

-- Triggerbot: clicks when the crosshair ray hits a valid enemy, after a randomized delay.
-- Needs the executor's mouse1click; blocked while Safe Mode is on.
function AH.stepTrigger(point)
    local C = S.Combat
    if not C.Trigger or S.Safe.Enabled or UserInputService:GetFocusedTextBox() then
        AH.triggerAt = nil
        return
    end
    if type(mouse1click) ~= "function" then
        if not AH.noClickWarned then
            AH.noClickWarned = true
            if notify then notify("Triggerbot needs mouse1click, which this executor does not provide.", 7) end
        end
        return
    end
    local ignore = { Camera }
    if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
    rayParams.FilterDescendantsInstances = ignore
    inInternal = true
    local ok, result = pcall(function()
        local ray = Camera:ViewportPointToRay(point.X, point.Y)
        return Workspace:Raycast(ray.Origin, ray.Direction * C.TriggerRange, rayParams)
    end)
    inInternal = false

    local valid = false
    if ok and result then
        local model = result.Instance:FindFirstAncestorOfClass("Model")
        local plr = model and Players:GetPlayerFromCharacter(model)
        if plr and isEnemy(plr, S.Aimbot.TeamCheck, true) then
            local alive, hum = isAlive(model)
            valid = alive and hum.Health >= C.MinHealth
                and not (C.IgnoreFF and model:FindFirstChildOfClass("ForceField") ~= nil)
        end
    end
    if not valid then
        AH.triggerAt = nil
        return
    end
    local now = os.clock()
    if not AH.triggerAt then
        AH.triggerAt = now + (C.TriggerDelay / 1000) * (0.8 + math.random() * 0.4)
    elseif now >= AH.triggerAt and now - AH.lastTrigger >= 0.12 then
        AH.lastTrigger = now
        AH.triggerAt = nil
        lastFire = now
        pcall(mouse1click)
    end
end

-- PREMIUM: scope detection that survives the Misc "Camera FOV" override.
-- Our own FOV writes are remembered (AH.lastFovWritten); only values the GAME wrote count for the zoom check.
function AH.trackFov(dt)
    local cur = Camera.FieldOfView
    if AH.lastFovWritten and math.abs(cur - AH.lastFovWritten) < 0.01 then return end
    if not AH.fovBase or cur > AH.fovBase then
        AH.fovBase = cur
    elseif cur >= AH.fovBase * 0.9 then
        AH.fovBase = AH.fovBase + (cur - AH.fovBase) * math.min(dt * 0.5, 1)
    end
    AH.fovScoped = cur < AH.fovBase * 0.9
end

-- PREMIUM: radar. Forward is up; players beyond the range are pinned to the edge (dimmed).
function AH.stepRadar(dt)
    local R, rd = S.Radar, AH.radar
    if not rd then return end
    if not R.Enabled then
        if rd.Root.Visible then
            rd.Root.Visible = false
            for _, d in pairs(AH.radarDots) do d.Visible = false end
        end
        return
    end
    AH.radarAccum = (AH.radarAccum or 0) + dt
    if rd.Root.Visible and AH.radarAccum < 1 / 30 then return end
    AH.radarAccum = 0

    local size = math.clamp(R.Size, 60, 400)
    local root = rd.Root
    local pos = R.Position
    local ax = (pos == "Top Right" or pos == "Bottom Right") and 1 or 0
    local ay = (pos == "Bottom Left" or pos == "Bottom Right") and 1 or 0
    root.Visible = true
    root.Size = UDim2.fromOffset(size, size)
    root.AnchorPoint = Vector2.new(ax, ay)
    root.Position = UDim2.new(ax, ax == 1 and -10 or 10, ay, ay == 1 and -10 or 56) -- 56: clear of the Roblox top bar

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local origin = myRoot and myRoot.Position or Camera.CFrame.Position
    local look = Camera.CFrame.LookVector
    local fl = Vector3.new(look.X, 0, look.Z)
    if fl.Magnitude < 0.01 then
        fl = AH.lastFwd or Vector3.new(0, 0, -1)   -- looking straight up/down: keep the last heading
    else
        fl = fl.Unit
        AH.lastFwd = fl
    end
    local rl = Vector3.new(-fl.Z, 0, fl.X)         -- right of the flat forward vector (Y up, right handed)
    local half = size / 2
    local range = math.max(R.Range, 10)
    local seen = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local cop = AH.isPolice(plr)
            local char = plr.Character
            local alive = isAlive(char)
            local tRoot = char and char:FindFirstChild("HumanoidRootPart")
            if alive and tRoot and (cop or not R.OnlyPolice) then
                local d = tRoot.Position - origin
                local x, y = d:Dot(rl), d:Dot(fl)
                local m = math.sqrt(x * x + y * y)
                local k = (m > range) and (range / m) or 1
                local dot = AH.radarDots[plr]
                if not dot then
                    dot = Instance.new("Frame")
                    dot.Name = randName()
                    dot.AnchorPoint = Vector2.new(0.5, 0.5)
                    dot.Size = UDim2.fromOffset(7, 7)
                    dot.BorderSizePixel = 0
                    local dc = Instance.new("UICorner")
                    dc.CornerRadius = UDim.new(1, 0)
                    dc.Parent = dot
                    dot.Parent = root
                    AH.radarDots[plr] = dot
                end
                dot.Position = UDim2.fromOffset(half + (x * k / range) * (half - 5), half - (y * k / range) * (half - 5))
                dot.BackgroundColor3 = cop and S.Police.Color or S.Visual.Color
                dot.BackgroundTransparency = (m > range) and 0.5 or 0
                dot.Visible = true
                seen[plr] = true
            end
        end
    end
    for plr, dot in pairs(AH.radarDots) do
        if not seen[plr] then dot.Visible = false end
    end
end

function AH.stepTargetHud(dt)
    local lbl = AH.targetHud
    if not lbl then return end
    if not S.Target.Enabled then
        lbl.Visible = false
        return
    end
    AH.targetAccum = (AH.targetAccum or 0) + dt
    if AH.targetAccum < 0.1 then return end
    AH.targetAccum = 0
    local plr = (S.Aimbot.Enabled and aimState.Player) or (S.Silent.Enabled and silentState.Player) or nil
    local char = plr and plr.Character
    local alive, hum = isAlive(char)
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not (plr and alive and root) then
        lbl.Visible = false
        return
    end
    local dist = (root.Position - Camera.CFrame.Position).Magnitude
    lbl.Text = string.format("Target: %s | %d HP | %d studs", plr.DisplayName, math.floor(hum.Health), math.floor(dist))
    lbl.Visible = true
end

function AH.stepQuickPanel(dt)
    local qp = AH.qp
    if not qp then return end
    local want = S.Police.QuickPanel == true
    if qp.Visible ~= want then qp.Visible = want end
    if not want then return end
    AH.qpAccum = (AH.qpAccum or 0) + dt
    if AH.qpAccum < 0.25 then return end
    AH.qpAccum = 0
    for _, e in ipairs(AH.qpBtns) do
        e.b.BackgroundColor3 = S.Police[e.key] and S.Police.Color or Color3.fromRGB(38, 38, 50)
    end
end

-- Cycles the spectate target through live police players (turns Spectate on if it was off).
function AH.specCycle()
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and AH.isPolice(plr) and (isAlive(plr.Character)) then
            table.insert(list, plr)
        end
    end
    if #list == 0 then
        notify("No live police players to spectate.", 3)
        return
    end
    table.sort(list, function(a, b) return a.UserId < b.UserId end)
    local idx = 0
    for i, plr in ipairs(list) do
        if plr == AH.specPick then idx = i break end
    end
    AH.specPick = list[idx % #list + 1]
    if not S.Police.Spectate then AH.flip("pol_spectate", S.Police, "Spectate", "Spectate") end
    notify("Spectating " .. AH.specPick.DisplayName, 2)
end

local RENDER_NAME = randName()

local function onFrame(dt)
    if Unloaded then return end
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    safe("fov tracker", AH.trackFov, dt)
    local point = getAimPoint()
    safe("fov circles", stepCircles, point)
    safe("aimbot", stepAimbot, point, dt)
    safe("silent aim target", stepSilent, point)
    safe("triggerbot", AH.stepTrigger, point)
    safe("overlay ui", AH.stepUI, dt)
    safe("visuals", updateVisuals)
    if AH.stepPolice then safe("police", AH.stepPolice, dt) end
    if AH.stepTaser then safe("auto taser", AH.stepTaser, dt) end
    safe("radar", AH.stepRadar, dt)
    safe("target hud", AH.stepTargetHud, dt)
    safe("quick panel", AH.stepQuickPanel, dt)
    if S.Misc.FOV then
        if AH.fovScoped then
            AH.lastFovWritten = nil   -- the game is zooming (scope): leave its value alone
        else
            Camera.FieldOfView = S.Misc.FOVValue
            AH.lastFovWritten = Camera.FieldOfView
        end
    end
end

RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, onFrame)

--------------------------------------------------------------------------------
-- Misc features
--------------------------------------------------------------------------------
local Orig = { WalkSpeed = 16, JumpPower = 50, UseJumpPower = true }

local function getHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

-- CFrame speed: pushes the root part along the move direction (extra studs/s on top of normal speed).
local function stepCFrameSpeed(dt)
    local M = S.Misc
    if not (M.WalkSpeed and M.SpeedMethod == "CFrame") then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 or hum.SeatPart ~= nil then return end -- seated: vehicle handles motion
    local dir = hum.MoveDirection
    if dir.Magnitude < 0.1 then return end
    local extra = math.max(eff(M.WalkSpeedValue, SAFE.WalkSpeed) - Orig.WalkSpeed, 0)
    root.CFrame = root.CFrame + dir * (extra * dt)
end

-- Rainbow car: client-side recolor of the vehicle you are seated in (other players do not see it).
local Car = { Model = nil, Parts = {}, Orig = {} }

local function getVehicleModel()
    local hum = getHumanoid()
    local seat = hum and hum.SeatPart
    if not seat then return nil end
    local m = seat:FindFirstAncestorOfClass("Model")
    if not m then return nil end
    while m.Parent and m.Parent:IsA("Model") do m = m.Parent end
    return m
end

local function carRestore()
    for part, col in pairs(Car.Orig) do
        pcall(function() part.Color = col end)
    end
    Car.Model, Car.Parts, Car.Orig = nil, {}, {}
end

local function carCollect(model)
    Car.Parts, Car.Orig = {}, {}
    for _, d in ipairs(model:GetDescendants()) do
        if #Car.Parts >= 600 then break end
        if d:IsA("BasePart") then
            local skip = false
            if not S.Misc.RainbowAll then
                local mat = d.Material
                skip = d.Transparency >= 0.5 or mat == Enum.Material.Glass or mat == Enum.Material.Neon
                    or mat == Enum.Material.ForceField
                    or has(string.lower(d.Name), { "wheel", "tire", "light", "glass", "window", "siren", "lamp" })
            end
            if not skip then
                Car.Orig[d] = d.Color
                table.insert(Car.Parts, d)
            end
        end
    end
end

local carAccum = 0
local function stepRainbowCar(dt)
    if not S.Misc.RainbowCar then
        if Car.Model then carRestore() end
        return
    end
    carAccum = carAccum + dt
    if carAccum < 0.05 then return end
    carAccum = 0

    local model = getVehicleModel()
    if model ~= Car.Model then
        carRestore()
        if not model then return end
        Car.Model = model
        carCollect(model)
    end
    if not model then return end

    local color = Color3.fromHSV((os.clock() * S.Misc.RainbowSpeed / 20) % 1, 1, 1)
    for _, part in ipairs(Car.Parts) do
        if part.Parent then part.Color = color end
    end
end

-- Environment extras: Fullbright, No Fog, Unlock Zoom. Every property we change is remembered and restored.
AH.envOrig = {}
AH.envAccum = 0

function AH.envApply(group, items)
    local saved = AH.envOrig[group]
    if not saved then
        saved = {}
        AH.envOrig[group] = saved
    end
    for _, it in ipairs(items) do
        local inst, prop, value = it[1], it[2], it[3]
        local rec = saved[inst]
        if not rec then
            rec = {}
            saved[inst] = rec
        end
        if rec[prop] == nil then rec[prop] = inst[prop] end
        if inst[prop] ~= value then inst[prop] = value end
    end
end

function AH.envRevert(group)
    local saved = AH.envOrig[group]
    if not saved then return end
    AH.envOrig[group] = nil
    for inst, props in pairs(saved) do
        for prop, v in pairs(props) do
            pcall(function() inst[prop] = v end)
        end
    end
end

function AH.stepEnv(dt)
    AH.envAccum = AH.envAccum + dt
    if AH.envAccum < 0.25 then return end
    AH.envAccum = 0
    local M = S.Misc
    local L = game:GetService("Lighting")
    if M.Fullbright then
        local bright = Color3.fromRGB(178, 178, 178)
        AH.envApply("fullbright", {
            { L, "Brightness", 2 }, { L, "GlobalShadows", false },
            { L, "Ambient", bright }, { L, "OutdoorAmbient", bright },
        })
    else
        AH.envRevert("fullbright")
    end
    if M.NoFog then
        local items = { { L, "FogEnd", 1e6 } }
        for _, child in ipairs(L:GetChildren()) do
            if child:IsA("Atmosphere") then
                table.insert(items, { child, "Density", 0 })
                table.insert(items, { child, "Haze", 0 })
            end
        end
        AH.envApply("nofog", items)
    else
        AH.envRevert("nofog")
    end
    if M.UnlockZoom then
        if AH.zoomOrig == nil then AH.zoomOrig = LocalPlayer.CameraMaxZoomDistance end
        LocalPlayer.CameraMaxZoomDistance = 400
    elseif AH.zoomOrig ~= nil then
        LocalPlayer.CameraMaxZoomDistance = AH.zoomOrig
        AH.zoomOrig = nil
    end
end

-- PREMIUM: fly. Velocity based (no body movers to clean up). Horizontal = Humanoid.MoveDirection, which on touch is the
-- thumbstick; vertical = camera pitch while moving (PC also: Space up, Left Ctrl down).
-- UNTESTED in Emergency Hamburg: a server that checks movement may rubber-band or kick. Blocked in Safe Mode.
function AH.stepFly(dt)
    local M = S.Misc
    if not M.Fly or S.Safe.Enabled then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and root) or hum.Health <= 0 or hum.SeatPart ~= nil then return end -- seated: the vehicle moves you
    local speed = math.clamp(M.FlySpeed, 1, 300)
    local dir = hum.MoveDirection
    local look = Camera.CFrame.LookVector
    local up = 0
    if not UserInputService:GetFocusedTextBox() then
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then up = up + 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then up = up - 1 end
    end
    local flat = Vector3.new(look.X, 0, look.Z)
    local pitch = 0
    if dir.Magnitude > 0.1 and flat.Magnitude > 0.05 then
        pitch = look.Y * dir:Dot(flat.Unit)
    end
    local vy = math.clamp(up + pitch, -1, 1) * speed
    root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, vy, dir.Z * speed)
end

function AH.playerLabels()
    local list, map = {}, {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local label = (plr.DisplayName == plr.Name) and plr.Name or string.format("%s (@%s)", plr.DisplayName, plr.Name)
            table.insert(list, label)
            map[label] = plr
        end
    end
    table.sort(list, function(a, b) return string.lower(a) < string.lower(b) end)
    if #list == 0 then list = { "(no other players)" } end
    return list, map
end

function AH.teleportToSelected()
    if S.Safe.Enabled then
        notify("Teleport is blocked while Safe Mode is ON (Settings tab).", 5)
        return
    end
    local plr = AH.tpMap and AH.tpMap[AH.tpSelected]
    if not plr or plr.Parent ~= Players then
        notify("Pick a player first (Refresh player list).", 4)
        return
    end
    local hum = getHumanoid()
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local tRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if not (hum and myRoot and tRoot) or hum.Health <= 0 then
        notify("Cannot teleport right now (a character is missing).", 4)
        return
    end
    if hum.SeatPart ~= nil then
        notify("Leave the seat / vehicle first.", 4)
        return
    end
    myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 4)
    notify("Teleported next to " .. plr.DisplayName .. ".", 3)
end

track(RunService.Heartbeat:Connect(function(dt)
    if Unloaded then return end
    local M = S.Misc
    local hum = getHumanoid()
    if hum then
        if M.WalkSpeed and M.SpeedMethod == "WalkSpeed" then
            hum.WalkSpeed = eff(M.WalkSpeedValue, SAFE.WalkSpeed)
        end
        if M.JumpPower then
            hum.UseJumpPower = true
            hum.JumpPower = eff(M.JumpPowerValue, SAFE.JumpPower)
        end
    end
    safe("gun mods", stepGun, dt)
    safe("cframe speed", stepCFrameSpeed, dt)
    safe("rainbow car", stepRainbowCar, dt)
    safe("environment", AH.stepEnv, dt)
    safe("fly", AH.stepFly, dt)
    if AH.stepFine then safe("speed fine", AH.stepFine, dt) end
    if AH.stepCarBoost then safe("car boost", AH.stepCarBoost, dt) end
    if AH.stepCarFly then safe("car fly", AH.stepCarFly, dt) end
    if AH.stepCarSeat then safe("car seat", AH.stepCarSeat, dt) end
end))

track(RunService.Stepped:Connect(function()
    if Unloaded or not S.Misc.Noclip or S.Safe.Enabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
    end
end))

track(UserInputService.JumpRequest:Connect(function()
    if Unloaded or not S.Misc.InfiniteJump or S.Safe.Enabled then return end
    local hum = getHumanoid()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end))

track(LocalPlayer.Idled:Connect(function()
    if Unloaded or not S.Misc.AntiAFK then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end))

local function setWalkSpeed(on)
    local hum = getHumanoid()
    if on and not S.Misc.WalkSpeed and hum then Orig.WalkSpeed = hum.WalkSpeed end
    S.Misc.WalkSpeed = on
    if not on and hum then hum.WalkSpeed = Orig.WalkSpeed end
    if on and S.Safe.Enabled and S.Misc.WalkSpeedValue > SAFE.WalkSpeed then
        notify(string.format("Safe Mode caps speed at %d. Turn Safe Mode off (Settings) for more.", SAFE.WalkSpeed), 6)
    end
end

local function setSpeedMethod(method)
    S.Misc.SpeedMethod = method
    local hum = getHumanoid()
    if method == "CFrame" and hum then hum.WalkSpeed = Orig.WalkSpeed end -- stop WalkSpeed override
end

local function setJumpPower(on)
    local hum = getHumanoid()
    if on and not S.Misc.JumpPower and hum then
        Orig.JumpPower = hum.JumpPower
        Orig.UseJumpPower = hum.UseJumpPower
    end
    S.Misc.JumpPower = on
    if not on and hum then
        hum.UseJumpPower = Orig.UseJumpPower
        hum.JumpPower = Orig.JumpPower
    end
end

local function setCameraFOV(on)
    if on and not S.Misc.FOV and Camera then AH.origFOV = Camera.FieldOfView end
    S.Misc.FOV = on
    AH.lastFovWritten = nil
    if not on and Camera then Camera.FieldOfView = AH.origFOV or 70 end
end

--------------------------------------------------------------------------------
-- Police tab: team based police awareness (ESP, HUD, proximity alert, spectate)
-- Client side only. Uses Players/Teams data, no game specific remotes or names.
--------------------------------------------------------------------------------
AH.policeSeen = setmetatable({}, { __mode = "k" })
AH.policeHudAccum = 0
AH.policeActive = false
AH.spectating = false

function AH.beep()
    local id = HitPresets["Ping (built-in)"]
    if not id then return end
    local snd = Instance.new("Sound")
    snd.Name = randName()
    snd.SoundId = id
    snd.Volume = 2
    snd.Parent = SoundService
    snd:Play()
    Debris:AddItem(snd, 3)
end

function AH.stopSpectate()
    if not AH.spectating then return end
    AH.spectating = false
    local mine = getHumanoid()
    if mine and Camera then Camera.CameraSubject = mine end
end

function AH.policeDetectReport()
    local matched, all = {}, {}
    local ok, teams = pcall(function() return game:GetService("Teams"):GetTeams() end)
    if ok and teams then
        for _, t in ipairs(teams) do
            table.insert(all, t.Name)
            if AH.teamIsPolice(t) then
                local n = 0
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr.Team == t then n = n + 1 end
                end
                table.insert(matched, string.format("%s (%d player%s)", t.Name, n, n == 1 and "" or "s"))
            end
        end
    end
    if #all == 0 then
        notify("This game has no Teams service teams, so team based police detection cannot work here.", 8)
    elseif #matched == 0 then
        notify("No team matched. Teams here: " .. table.concat(all, ", ") .. ". Pick the police team in the dropdown.", 10)
    else
        notify("Police team(s): " .. table.concat(matched, ", "), 8)
    end
end

function AH.stepPolice(dt)
    local P = S.Police
    if not (P.ESP or P.Hud or P.Alert or P.Spectate) then
        if AH.policeActive then
            AH.policeActive = false
            for _, f in pairs(PFallback) do hideFallback(f) end
            for _, h in pairs(PChams) do h.Enabled = false end
            for _, rec in pairs(AH.PLines) do AH.hideLines(rec) end
            for k in pairs(AH.polDrawn) do AH.polDrawn[k] = nil end
            AH.policeHud.Visible = false
            AH.policeSeen = setmetatable({}, { __mode = "k" })
            AH.specPick = nil
            AH.stopSpectate()
        end
        return
    end
    AH.policeActive = true
    for k in pairs(AH.polDrawn) do AH.polDrawn[k] = nil end

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local origin = myRoot and myRoot.Position or Camera.CFrame.Position

    local count, nearest, nearestDist, pickLive = 0, nil, math.huge, false
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local cop = AH.isPolice(plr)
            if cop then count = count + 1 end
            local char = cop and plr.Character or nil
            local alive, hum = isAlive(char)
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local head = char and char:FindFirstChild("Head")
            local live = cop and alive and root ~= nil and head ~= nil
            local dist = live and (root.Position - origin).Magnitude or nil

            if live and P.ESP and dist <= P.MaxDistance then
                updateCham(PChams, plr, char, P.Chams, P.Color)
                updateFallback(PFallback, plr, char, hum, head, dist, P.Color, P)
                AH.updateLines(AH.PLines, plr, char, hum, dist, P.Color, P)
                AH.polDrawn[plr] = true
            else
                updateCham(PChams, plr, nil, false, P.Color)
                updateFallback(PFallback, plr, nil)
                AH.updateLines(AH.PLines, plr, nil, nil, 0, P.Color, P)
            end

            if live then
                if dist < nearestDist then nearest, nearestDist = plr, dist end
                if plr == AH.specPick then pickLive = true end
                if P.Alert then
                    if dist <= P.AlertRange then
                        if not AH.policeSeen[plr] then
                            AH.policeSeen[plr] = true
                            notify(string.format("Police nearby: %s (%d studs)", plr.DisplayName, math.floor(dist)), 3)
                            if P.AlertSound then AH.beep() end
                        end
                    elseif dist > P.AlertRange * 1.15 then
                        AH.policeSeen[plr] = nil
                    end
                end
            else
                AH.policeSeen[plr] = nil
            end
        end
    end

    -- HUD (4 updates per second). Shorter text on phones so the pill stays on screen.
    AH.policeHud.Visible = P.Hud
    if P.Hud then
        AH.policeHudAccum = AH.policeHudAccum + dt
        if AH.policeHudAccum >= 0.25 then
            AH.policeHudAccum = 0
            local text
            if count == 0 then
                text = IS_MOBILE and "Police: 0" or "Police: none online"
            elseif nearest then
                text = string.format(IS_MOBILE and "Police %d | %s %d" or "Police: %d online | nearest %s, %d studs",
                    count, nearest.DisplayName, math.floor(nearestDist))
            else
                text = IS_MOBILE and string.format("Police %d | none alive", count)
                    or string.format("Police: %d online | no live police character", count)
            end
            AH.policeHud.Text = text
            local close = nearest ~= nil and nearestDist <= P.AlertRange
            AH.policeHudStroke.Color = close and Color3.fromRGB(255, 90, 90) or P.Color
        end
    end

    -- Spectate: the player picked with "Next police" (if still alive), else the nearest live police player.
    -- Camera subject only; restored when switched off.
    local subject = (pickLive and AH.specPick) or nearest
    if P.Spectate and subject then
        local h = subject.Character and subject.Character:FindFirstChildOfClass("Humanoid")
        if h then
            if Camera.CameraSubject ~= h then Camera.CameraSubject = h end
            AH.spectating = true
        end
    elseif AH.spectating then
        AH.stopSpectate()
    end
    if not P.Spectate then AH.specPick = nil end
end

--------------------------------------------------------------------------------
-- V3.1: Police automation (Auto Taser, Speed Fine) + Car tweaks
-- Nothing about Emergency Hamburg is hardcoded here: the taser tool is found by name keywords,
-- and the fine remote is CAPTURED from one manual fine you perform yourself, then replayed.
--------------------------------------------------------------------------------
AH.listCache, AH.listCacheN = {}, 0
function AH.parseList(raw)
    raw = string.lower(tostring(raw or ""))
    local c = AH.listCache[raw]
    if c then return c end
    if AH.listCacheN > 50 then AH.listCache, AH.listCacheN = {}, 0 end
    c = {}
    for item in string.gmatch(raw, "[^,;]+") do
        item = item:match("^%s*(.-)%s*$")
        if item ~= "" then table.insert(c, item) end
    end
    AH.listCache[raw] = c
    AH.listCacheN = AH.listCacheN + 1
    return c
end

function AH.nameMatches(name, list)
    name = string.lower(tostring(name))
    for _, k in ipairs(list) do
        if string.find(name, k, 1, true) then return true end
    end
    return false
end

--------------------------------------------------------------------------------
-- Auto Taser
-- Flow: pick the nearest valid non-police player in range -> make sure the taser tool is equipped -> for ~0.3 s point the
-- camera at the target, make Mouse.Hit/Target/UnitRay report the target (needs hookmetamethod) and call Tool:Activate().
-- HEURISTIC: works only if the game's taser is a normal Tool that reacts to Activated and aims by camera or mouse.
-- Does not lead moving targets. Not verified in Emergency Hamburg.
--------------------------------------------------------------------------------
AH.taserNext, AH.taserWarnAt = 0, -1e9
AH.taserLast = setmetatable({}, { __mode = "k" })

function AH.taserCancel()
    local h = AH.taserHold
    AH.taserPos, AH.taserPart, AH.taserHold = nil, nil, nil
    if h and h.Tool then pcall(function() h.Tool:Deactivate() end) end
end

-- Returns tool, isEquipped.
function AH.findTaserTool()
    local kws = AH.parseList(S.Taser.ToolKeywords)
    if #kws == 0 then return nil end
    local char = LocalPlayer.Character
    if char then
        for _, c in ipairs(char:GetChildren()) do
            if c:IsA("Tool") and AH.nameMatches(c.Name, kws) then return c, true end
        end
    end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then
        for _, c in ipairs(bp:GetChildren()) do
            if c:IsA("Tool") and AH.nameMatches(c.Name, kws) then return c, false end
        end
    end
    return nil
end

function AH.pickTaserTarget(origin, now)
    local T = S.Taser
    local teamKw = AH.parseList(T.TeamKeywords)
    local best, bestDist
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and not AH.isPolice(plr) then
            local skip = false
            if S.Combat.SkipFriends and AH.isFriend(plr) then skip = true end
            if not skip and S.Combat.Whitelist ~= "" and AH.whitelisted(plr) then skip = true end
            if not skip and #teamKw > 0 and not (plr.Team ~= nil and AH.nameMatches(plr.Team.Name, teamKw)) then
                skip = true
            end
            local last = AH.taserLast[plr]
            if not skip and last and now - last < T.TargetCooldown then skip = true end
            if not skip then
                local char = plr.Character
                local alive, hum = isAlive(char)
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if alive and root and not char:FindFirstChildOfClass("ForceField")
                    and not (T.SkipSeated and hum.SeatPart ~= nil) then
                    local dist = (root.Position - origin).Magnitude
                    if dist <= T.Range and (not bestDist or dist < bestDist)
                        and (not T.WallCheck or isVisible(root)) then
                        best, bestDist = plr, dist
                    end
                end
            end
        end
    end
    return best
end

-- Runs from the render step (after the camera) so the camera aim sticks for that frame.
function AH.stepTaser(dt)
    local T = S.Taser
    local now = os.clock()
    local h = AH.taserHold
    if h then
        if Unloaded or now >= h.Until or not h.Part.Parent then
            AH.taserCancel()
        else
            local cf = Camera.CFrame
            local target = h.Part.Position
            if (target - cf.Position).Magnitude > 0.5 then
                Camera.CFrame = CFrame.lookAt(cf.Position, target)
            end
            AH.taserPos = target
        end
        return
    end
    if not T.Enabled or S.Safe.Enabled or now < AH.taserNext then return end
    if T.OnlyWhenPolice and not AH.isPolice(LocalPlayer) then return end

    local char = LocalPlayer.Character
    local alive, hum = isAlive(char)
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not (alive and myRoot) then return end

    local target = AH.pickTaserTarget(myRoot.Position, now)
    if not target then return end
    local root = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local tool, equipped = AH.findTaserTool()
    if not tool then
        if now - AH.taserWarnAt > 10 then
            AH.taserWarnAt = now
            notify("Auto Taser: no tool matching \"" .. tostring(T.ToolKeywords) .. "\" (Police tab > List my tools).", 6)
        end
        return
    end
    if not equipped then
        if not T.AutoEquip then
            if now - AH.taserWarnAt > 10 then
                AH.taserWarnAt = now
                notify("Auto Taser: equip your taser (or turn Auto-equip on).", 5)
            end
            return
        end
        pcall(function() hum:EquipTool(tool) end)
        AH.taserNext = now + 0.4
        return
    end

    AH.taserLast[target] = now
    AH.taserNext = now + math.max(T.CooldownMs, 300) / 1000
    AH.taserHold = { Tool = tool, Part = root, Until = now + 0.3 }
    AH.taserPos, AH.taserPart = root.Position, root
    local cf = Camera.CFrame
    if (root.Position - cf.Position).Magnitude > 0.5 then
        Camera.CFrame = CFrame.lookAt(cf.Position, root.Position)
    end
    pcall(function() tool:Activate() end)
    AH.taserShots = (AH.taserShots or 0) + 1
end

function AH.taserReport()
    local lines = { "[AngelHub] Tools on you (taser keywords: \"" .. tostring(S.Taser.ToolKeywords) .. "\"):" }
    local kws = AH.parseList(S.Taser.ToolKeywords)
    local function scan(container, label)
        if not container then return end
        for _, c in ipairs(container:GetChildren()) do
            if c:IsA("Tool") then
                table.insert(lines, string.format("  %s: %s%s", label, c.Name,
                    AH.nameMatches(c.Name, kws) and "   <-- matches" or ""))
            end
        end
    end
    scan(LocalPlayer.Character, "equipped")
    scan(LocalPlayer:FindFirstChildOfClass("Backpack"), "backpack")
    if #lines == 1 then table.insert(lines, "  (no tools found - are you on the police team and spawned?)") end
    local text = table.concat(lines, "\n")
    print(text)
    notify(text, 10)
end

--------------------------------------------------------------------------------
-- Speed Fine
-- Speed is measured client-side from each seated player's seat position (horizontal studs/s -> km/h).
-- The fine itself is a server action, so its RemoteEvent is CAPTURED from one fine you do by hand, then replayed
-- with the speeder swapped in. Whether the server accepts or pays for a replayed call is the server's decision:
-- it may check team, distance, radar tool, cooldowns. Not verified in Emergency Hamburg.
--------------------------------------------------------------------------------
AH.KMH_PER_STUD = 0.28 * 3.6   -- nominal Roblox scale: 1 stud = 0.28 m
AH.speedState = setmetatable({}, { __mode = "k" })
AH.speedProbeUntil, AH.fineAccum, AH.fineWarnAt = 0, 0, -1e9
AH.fineLast = setmetatable({}, { __mode = "k" })
AH.fineTimes, AH.fineCount, AH.fineFails = {}, 0, 0

-- Finds a reference to another player inside one remote argument. Returns player, kind.
function AH.fineClassify(v)
    local t = typeof(v)
    if t == "Instance" then
        local ok, plr, kind = pcall(function()
            if v:IsA("Player") then return v, "Player" end
            if v:IsA("Humanoid") then return Players:GetPlayerFromCharacter(v.Parent), "Humanoid" end
            if v:IsA("Model") then return Players:GetPlayerFromCharacter(v), "Character" end
            return nil
        end)
        if ok and plr and plr ~= LocalPlayer then return plr, kind end
    elseif t == "string" then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                if p.Name == v then return p, "Name" end
                if p.DisplayName == v then return p, "DisplayName" end
            end
        end
    elseif t == "number" then
        if v >= 100 and v == math.floor(v) then
            local ok, p = pcall(Players.GetPlayerByUserId, Players, v)
            if ok and p and p ~= LocalPlayer then return p, "UserId" end
        end
    end
    return nil
end

function AH.fineSub(kind, plr)
    if kind == "Player" then return plr end
    if kind == "Character" then return plr.Character end
    if kind == "Humanoid" then return plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") end
    if kind == "Name" then return plr.Name end
    if kind == "DisplayName" then return plr.DisplayName end
    if kind == "UserId" then return plr.UserId end
    return nil
end

-- Called from the __namecall hook (only while capture is armed, never for our own calls).
function AH.fineCaptureCall(remote, method, args)
    if not AH.fineCapturing then return end
    if os.clock() > AH.fineCapUntil then
        AH.fineCapturing = false
        return
    end
    for i = 1, args.n do
        local plr, kind = AH.fineClassify(args[i])
        if plr then
            local copy = {}
            for j = 1, args.n do copy[j] = args[j] end
            local types = {}
            for j = 1, args.n do types[j] = typeof(args[j]) end
            AH.fineCap = {
                Remote = remote, Method = method, Args = copy, N = args.n, Index = i, Kind = kind,
                Path = remotePath(remote), Types = table.concat(types, ", "), Sample = plr.Name,
            }
            AH.fineCapturing = false
            task.defer(function()
                notify(string.format("Fine call captured: %s (%s), %d arg(s), target in arg #%d as %s. Check it with \"Show captured call\".",
                    AH.fineCap.Path, method, args.n, i, kind), 10)
            end)
            return
        end
    end
end

function AH.fineArm()
    if S.Safe.Enabled then
        notify("Fine capture is blocked while Safe Mode is ON (Settings tab).", 5)
        return
    end
    if not installHooks() then
        notify("hookmetamethod/getnamecallmethod missing: the fine call cannot be captured in this executor.", 7)
        return
    end
    AH.fineCapturing = true
    AH.fineCapUntil = os.clock() + 60
    notify("Capture armed for 60 s: now issue ONE fine to ONE player with the game's own UI.", 8)
end

function AH.fineShowCapture()
    local c = AH.fineCap
    if not c then
        notify("Nothing captured yet. Press \"Arm capture\", then fine someone by hand.", 5)
        return
    end
    local text = string.format("[AngelHub] Captured: %s via %s\n  args (%d): %s\n  player reference: arg #%d as %s (was %s)\n  remote alive: %s",
        c.Path, c.Method, c.N, c.Types, c.Index, c.Kind, tostring(c.Sample), tostring(c.Remote.Parent ~= nil))
    print(text)
    notify(text, 12)
end

function AH.fineClear()
    AH.fineCap, AH.fineCapturing = nil, false
    notify("Captured fine call cleared.", 3)
end

-- Replays the captured call for one player. Returns ok, err.
function AH.fineFire(plr, kmh)
    local cap = AH.fineCap
    if not cap then return false, "no captured fine call" end
    if not cap.Remote or cap.Remote.Parent == nil then return false, "captured remote no longer exists" end
    local args = {}
    for j = 1, cap.N do args[j] = cap.Args[j] end
    local sub = AH.fineSub(cap.Kind, plr)
    if sub == nil then return false, "target has no " .. cap.Kind end
    args[cap.Index] = sub
    local si = S.Fine.SpeedArgIndex
    if si > 0 and si <= cap.N and si ~= cap.Index and type(args[si]) == "number" then
        args[si] = math.floor(kmh + 0.5)
    end
    local remote, method, n = cap.Remote, cap.Method, cap.N
    inInternal = true -- our call: the hook must not log or capture it
    local ok, err = pcall(function()
        if method == "InvokeServer" then
            task.spawn(function() pcall(remote.InvokeServer, remote, table.unpack(args, 1, n)) end)
        else
            remote:FireServer(table.unpack(args, 1, n))
        end
    end)
    inInternal = false
    return ok, err
end

function AH.stepFine(dt)
    local F = S.Fine
    local now = os.clock()
    local probing = now < AH.speedProbeUntil
    if not (F.Enabled or probing) then
        if next(AH.speedState) ~= nil then AH.speedState = setmetatable({}, { __mode = "k" }) end
        AH.fineAccum = 0
        return
    end
    AH.fineAccum = AH.fineAccum + dt
    if AH.fineAccum < 0.1 then return end
    local step = AH.fineAccum
    AH.fineAccum = 0

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local origin = myRoot and myRoot.Position
    local armed = F.Enabled and not S.Safe.Enabled and AH.fineCap ~= nil and origin ~= nil
        and (not F.OnlyWhenPolice or AH.isPolice(LocalPlayer))

    local times = AH.fineTimes
    while #times > 0 and now - times[1] > 60 do table.remove(times, 1) end
    local budget = F.MaxPerMinute - #times

    local bestPlr, bestKmh
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local seat = (hum and hum.Health > 0) and hum.SeatPart or nil
            if seat and seat:IsA("BasePart") then
                local pos = seat.Position
                local st = AH.speedState[plr]
                if st and st.Seat == seat then
                    local d = math.sqrt((pos.X - st.Pos.X) ^ 2 + (pos.Z - st.Pos.Z) ^ 2) / step
                    if d ~= d or d > 500 then   -- NaN or a teleport/respawn jump: restart the measurement
                        st.Speed, st.Samples = 0, 0
                    else
                        st.Speed = (st.Samples == 0) and d or (st.Speed * 0.5 + d * 0.5)
                        st.Samples = st.Samples + 1
                    end
                    st.Pos = pos
                else
                    st = { Seat = seat, Pos = pos, Speed = 0, Samples = 0 }
                    AH.speedState[plr] = st
                end
                st.Kmh = st.Speed * AH.KMH_PER_STUD * F.Calib / 100

                if armed and budget > 0 and st.Samples >= 3 and st.Kmh >= F.SpeedLimit
                    and (not F.SkipPolice or not AH.isPolice(plr))
                    and (pos - origin).Magnitude <= F.Range
                    and now - (AH.fineLast[plr] or -1e9) >= F.Cooldown
                    and (not bestKmh or st.Kmh > bestKmh) then
                    bestPlr, bestKmh = plr, st.Kmh
                end
            else
                AH.speedState[plr] = nil
            end
        end
    end

    if bestPlr then
        local ok, err = AH.fineFire(bestPlr, bestKmh)
        AH.fineLast[bestPlr] = now -- also after a failure, so a broken call is not retried every tick
        if ok then
            table.insert(times, now)
            AH.fineCount = AH.fineCount + 1
            if F.Notify then
                notify(string.format("Fine sent: %s at %d km/h (%d total).", bestPlr.DisplayName, math.floor(bestKmh + 0.5),
                    AH.fineCount), 3)
            end
        else
            AH.fineFails = AH.fineFails + 1
            if now - AH.fineWarnAt > 10 then
                AH.fineWarnAt = now
                notify("Fine call failed: " .. tostring(err), 6)
            end
        end
    end
end

-- Measures for ~1.3 s, then prints the seated players' speeds so you can compare them with the in-game speedometer.
function AH.speedReport(after)
    AH.speedProbeUntil = os.clock() + 2
    notify("Measuring vehicle speeds for a moment...", 2)
    task.delay(1.3, function()
        if Unloaded then return end
        local rows = {}
        for plr, st in pairs(AH.speedState) do
            if plr.Parent == Players and st.Samples >= 3 then table.insert(rows, { plr = plr, st = st }) end
        end
        table.sort(rows, function(a, b) return a.st.Kmh > b.st.Kmh end)
        local lines = { string.format("[AngelHub] Vehicle speeds (Calib %d%%, %.3f km/h per stud/s):", S.Fine.Calib,
            AH.KMH_PER_STUD * S.Fine.Calib / 100) }
        for i = 1, math.min(#rows, 8) do
            local r = rows[i]
            table.insert(lines, string.format("  %-20s %6.1f studs/s  %6.1f km/h", r.plr.DisplayName, r.st.Speed, r.st.Kmh))
        end
        if #rows == 0 then table.insert(lines, "  (nobody seated and moving in range)") end
        local text = table.concat(lines, "\n")
        print(text)
        notify(text, 12)
        if after then after(rows) end
    end)
end

-- Manual test of the captured call on the currently fastest car (ignores the speed limit and cooldowns).
function AH.fineTest()
    if S.Safe.Enabled then
        notify("Fine test is blocked while Safe Mode is ON (Settings tab).", 5)
        return
    end
    if not AH.fineCap then
        notify("Capture a fine call first.", 4)
        return
    end
    AH.speedReport(function(rows)
        local top = rows[1]
        if not top then return end
        local ok, err = AH.fineFire(top.plr, top.st.Kmh)
        notify(ok and string.format("Test fine sent to %s (%d km/h).", top.plr.DisplayName, math.floor(top.st.Kmh + 0.5))
            or ("Test fine failed: " .. tostring(err)), 6)
    end)
end

--------------------------------------------------------------------------------
-- Car tweaks (client-side physics on the vehicle you sit in; the server may rubber-band or reject it)
--------------------------------------------------------------------------------
AH.carKeyNames = { "Left Shift", "Left Ctrl", "Left Alt", "Q", "E", "F", "R", "X", "C", "V", "B", "G", "H" }
AH.carKeys = {
    ["Left Shift"] = Enum.KeyCode.LeftShift, ["Left Ctrl"] = Enum.KeyCode.LeftControl,
    ["Left Alt"] = Enum.KeyCode.LeftAlt, Q = Enum.KeyCode.Q, E = Enum.KeyCode.E, F = Enum.KeyCode.F,
    R = Enum.KeyCode.R, X = Enum.KeyCode.X, C = Enum.KeyCode.C, V = Enum.KeyCode.V, B = Enum.KeyCode.B,
    G = Enum.KeyCode.G, H = Enum.KeyCode.H,
}
AH.seatOrig = setmetatable({}, { __mode = "k" })

function AH.keyHeld(name)
    local kc = AH.carKeys[name]
    return kc ~= nil and not UserInputService:GetFocusedTextBox() and UserInputService:IsKeyDown(kc)
end

-- The seat you are sitting in, and your humanoid.
function AH.mySeat()
    local hum = getHumanoid()
    local seat = hum and hum.SeatPart
    if seat and seat:IsA("BasePart") and hum.Health > 0 then return seat, hum end
    return nil
end

-- Throttle and steer in -1..1. VehicleSeat reports them directly (keyboard, gamepad and touch all feed it);
-- for a plain Seat they are derived from the movement direction relative to the camera.
function AH.seatInput(seat, hum)
    if seat:IsA("VehicleSeat") then return seat.Throttle, seat.Steer end
    local look = Camera.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.05 then return 0, 0 end
    flat = flat.Unit
    local right = Vector3.new(-flat.Z, 0, flat.X)
    local d = hum.MoveDirection
    return math.clamp(d:Dot(flat), -1, 1), math.clamp(d:Dot(right), -1, 1)
end

function AH.stepCarBoost(dt)
    local C = S.Car
    if not C.Boost or C.Fly or S.Safe.Enabled then return end
    local seat, hum = AH.mySeat()
    if not seat then return end
    if C.BoostMode == "Hold key" and not AH.keyHeld(C.BoostKey) then return end
    local thr = AH.seatInput(seat, hum)
    if thr == 0 then return end
    local root = seat.AssemblyRootPart or seat
    local v = root.AssemblyLinearVelocity
    local flat = Vector3.new(v.X, 0, v.Z)
    local spd = flat.Magnitude
    local maxSpeed = math.clamp(C.BoostMax, 20, 400)
    if spd < 3 or spd >= maxSpeed then return end
    local dir = flat.Unit
    if seat:IsA("VehicleSeat") and dir:Dot(seat.CFrame.LookVector) * thr < 0 then return end -- braking, not accelerating
    root.AssemblyLinearVelocity = v + dir * math.min(C.BoostAccel * dt, maxSpeed - spd)
end

-- Fly: the car moves along its own heading (steer turns it), camera pitch gives climb/dive,
-- Space / Left Ctrl add up/down on PC. With no input the car hovers.
function AH.stepCarFly(dt)
    local C = S.Car
    if not C.Fly or S.Safe.Enabled then return end
    local seat, hum = AH.mySeat()
    if not seat then return end
    local root = seat.AssemblyRootPart or seat
    local speed = math.clamp(C.FlySpeed, 10, 300)
    local thr, steer = AH.seatInput(seat, hum)
    local look = Camera.CFrame.LookVector
    local heading = seat:IsA("VehicleSeat") and seat.CFrame.LookVector or look
    local flat = Vector3.new(heading.X, 0, heading.Z)
    if flat.Magnitude < 0.1 then flat = Vector3.new(look.X, 0, look.Z) end
    if flat.Magnitude < 0.05 then return end
    flat = flat.Unit
    local vert = 0
    if not UserInputService:GetFocusedTextBox() then
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vert = vert + 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vert = vert - 1 end
    end
    root.AssemblyLinearVelocity = Vector3.new(
        flat.X * thr * speed,
        (look.Y * thr + vert) * speed,
        flat.Z * thr * speed)
    root.AssemblyAngularVelocity = Vector3.new(0, -steer * 2.5, 0)
end

-- Puts every seat we modified back (except the one in `keep`).
function AH.carSeatRestore(keep)
    for seat, orig in pairs(AH.seatOrig) do
        if seat ~= keep then
            pcall(function() seat.MaxSpeed = orig end)
            AH.seatOrig[seat] = nil
        end
    end
end

function AH.stepCarSeat(dt)
    local C = S.Car
    local seat
    if C.SeatMax and not S.Safe.Enabled then seat = AH.mySeat() end
    if seat and seat:IsA("VehicleSeat") then
        if AH.seatOrig[seat] == nil then AH.seatOrig[seat] = seat.MaxSpeed end
        local want = math.clamp(C.SeatMaxValue, 20, 500)
        if seat.MaxSpeed ~= want then seat.MaxSpeed = want end
        AH.carSeatRestore(seat)
    else
        AH.carSeatRestore(nil)
    end
end

function AH.carFlip()
    if S.Safe.Enabled then
        notify("Car actions are blocked while Safe Mode is ON (Settings tab).", 5)
        return
    end
    local seat = AH.mySeat()
    if not seat then
        notify("Sit in a car first.", 4)
        return
    end
    local look = seat.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.1 then
        notify("The car is nose-up/down: flip it by other means first.", 5)
        return
    end
    local lifted = seat.Position + Vector3.new(0, 4, 0)
    local desired = CFrame.lookAt(lifted, lifted + flat.Unit)
    local root = seat.AssemblyRootPart or seat
    root.CFrame = (desired * seat.CFrame:Inverse()) * root.CFrame
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    notify("Car set upright.", 3)
end

function AH.carStop()
    if S.Safe.Enabled then
        notify("Car actions are blocked while Safe Mode is ON (Settings tab).", 5)
        return
    end
    local seat = AH.mySeat()
    if not seat then
        notify("Sit in a car first.", 4)
        return
    end
    local root = seat.AssemblyRootPart or seat
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end

function AH.carLaunch()
    if S.Safe.Enabled then
        notify("Car actions are blocked while Safe Mode is ON (Settings tab).", 5)
        return
    end
    local seat = AH.mySeat()
    if not seat then
        notify("Sit in a car first.", 4)
        return
    end
    local root = seat.AssemblyRootPart or seat
    root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(0, math.clamp(S.Car.LaunchPower, 10, 300), 0)
end

--------------------------------------------------------------------------------
-- Unload (single cleanup path)
--------------------------------------------------------------------------------
local function Unload()
    if Unloaded then return end
    Unloaded = true
    if AH.saveUser and Window and not AH.panicSnap then pcall(AH.saveUser, "_last") end

    S.Aimbot.Enabled = false
    S.Combat.Trigger = false
    S.Silent.Enabled = false -- hooks stay installed (if they were) but become pass-through
    S.Silent.LogRemotes = false
    S.Silent.RemoteRedirect = false
    S.Hit.Enabled = false
    S.Police.ESP, S.Police.Hud, S.Police.Alert, S.Police.Spectate = false, false, false, false
    SilentTarget, SilentPos, RedirectRemote = nil, nil, nil
    releaseAim()

    S.Misc.RainbowCar = false
    S.Misc.Fly, S.Radar.Enabled, S.Target.Enabled = false, false, false
    S.Taser.Enabled, S.Fine.Enabled = false, false
    S.Car.Boost, S.Car.Fly, S.Car.SeatMax = false, false, false
    AH.fineCapturing = false
    pcall(AH.taserCancel)
    pcall(AH.carSeatRestore)
    pcall(carRestore)
    pcall(restoreGun)
    GunEntries = {}

    pcall(RunService.UnbindFromRenderStep, RunService, RENDER_NAME)
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(AH.toolConns) do pcall(function() c:Disconnect() end) end
    for plr in pairs(HitConns) do unhookPlayerHealth(plr) end

    pcall(AH.stopSpectate)
    for _, f in pairs(Fallback) do removeFallback(f) end
    for _, f in pairs(PFallback) do removeFallback(f) end
    for _, h in pairs(Chams) do pcall(function() h:Destroy() end) end
    for _, h in pairs(PChams) do pcall(function() h:Destroy() end) end
    pcall(AH.envRevert, "fullbright")
    pcall(AH.envRevert, "nofog")
    if AH.zoomOrig ~= nil then
        pcall(function() LocalPlayer.CameraMaxZoomDistance = AH.zoomOrig end)
        AH.zoomOrig = nil
    end
    AimCircle.Remove()
    SilentCircle.Remove()
    pcall(function() Overlay:Destroy() end)

    local hum = getHumanoid()
    if hum then
        if S.Misc.WalkSpeed then hum.WalkSpeed = Orig.WalkSpeed end
        if S.Misc.JumpPower then
            hum.UseJumpPower = Orig.UseJumpPower
            hum.JumpPower = Orig.JumpPower
        end
    end
    if S.Misc.FOV and Camera then Camera.FieldOfView = AH.origFOV or 70 end

    if Window then pcall(function() Window:Destroy() end) end
    env.AngelHub = nil
end

env.AngelHub = { Unload = Unload }

--------------------------------------------------------------------------------
-- Self test (diagnostics)
--------------------------------------------------------------------------------
local function selfTestLines()
    local guiPath = "?"
    pcall(function() guiPath = GuiParent:GetFullName() end)
    local policeTeams = 0
    pcall(function()
        for _, t in ipairs(game:GetService("Teams"):GetTeams()) do
            if AH.teamIsPolice(t) then policeTeams = policeTeams + 1 end
        end
    end)
    return {
        "Platform: " .. (IS_MOBILE and "mobile" or "PC"),
        "Teams matched as police: " .. policeTeams,
        "hookmetamethod + getnamecallmethod: " .. tostring(HAS_HOOK),
        "checkcaller: " .. tostring(HAS_CHECKCALLER),
        "hooks installed: " .. tostring(HOOKS_OK),
        "gethui: " .. tostring(type(gethui) == "function"),
        "require: " .. tostring(type(require) == "function"),
        "setclipboard: " .. tostring(type(setclipboard) == "function"),
        "GUI parent: " .. guiPath,
        "Camera: " .. tostring(Camera ~= nil),
        "Players in server: " .. #Players:GetPlayers(),
        "Character: " .. tostring(LocalPlayer.Character ~= nil),
        "Scanned tool: " .. (scannedTool and scannedTool.Name or "none"),
        "Gun fields found: " .. #GunEntries,
        "Hit sound id: " .. tostring(resolveSoundId()),
        "Safe Mode: " .. tostring(S.Safe.Enabled),
    }
end

--------------------------------------------------------------------------------
-- WindUI
--------------------------------------------------------------------------------
-- Visible failure message: before WindUI exists there is no other way to tell the user something broke.
local function fatal(msg)
    warn("[AngelHub] " .. msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", { Title = "AngelHub", Text = msg, Duration = 10 })
    end)
end

local WindUI
do
    local urls = {
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
    }
    local lastErr
    for _, url in ipairs(urls) do
        local ok, lib = pcall(function() return loadstring(game:HttpGet(url))() end)
        if ok and type(lib) == "table" then
            WindUI = lib
            break
        end
        lastErr = lib
    end
    if not WindUI then
        fatal("Could not load WindUI (" .. tostring(lastErr) .. "). Check HttpGet/internet in your executor and run again.")
        Unload()
        return
    end
end

notify = function(content, duration)
    pcall(function()
        WindUI:Notify({ Title = "AngelHub Premium", Content = content, Duration = duration or 4 })
    end)
end

local okWin, winOrErr = pcall(function()
    return WindUI:CreateWindow({
        Title = "AngelHub | Premium",
        Icon = "crosshair",
        Author = "Emergency Hamburg",
        Folder = "AngelHubPremium",
        Size = IS_MOBILE and UDim2.fromOffset(480, 320) or UDim2.fromOffset(580, 460),
        Theme = "Dark",
    })
end)
if not okWin or not winOrErr then
    fatal("WindUI CreateWindow failed: " .. tostring(winOrErr))
    Unload()
    return
end
Window = winOrErr

-- Phones have no menu key: make sure the window can always be reopened. WindUI's EditOpenButton argument names are
-- UNVERIFIED for your WindUI build (pcall-guarded, a mismatch just leaves WindUI's default open button).
if IS_MOBILE then
    pcall(function()
        Window:EditOpenButton({
            Title = "AngelHub", Icon = "crosshair", CornerRadius = UDim.new(0, 16),
            StrokeThickness = 2, Enabled = true, Draggable = true,
        })
    end)
end

local Config
pcall(function() Config = Window.ConfigManager:CreateConfig("AngelHubPremium") end)

-- Best effort: WindUI AddTheme/SetTheme argument shapes are UNVERIFIED for your WindUI build (pcall-guarded).
function AH.windTheme(c)
    local name = "AngelHub Custom"
    WindUI:AddTheme({
        Name = name, Accent = c,
        Dialog = Color3.fromRGB(20, 20, 26), Outline = c,
        Text = Color3.fromRGB(255, 255, 255), Placeholder = Color3.fromRGB(150, 150, 160),
        Background = Color3.fromRGB(14, 14, 18), Button = Color3.fromRGB(38, 38, 46), Icon = c,
    })
    WindUI:SetTheme(name)
end

-- UI helpers: one place that touches WindUI element APIs
local function register(flag, element, setter)
    if element then AH.els[flag] = { el = element, bind = setter and AH.binds[setter] or nil } end
    if Config and element then
        pcall(function() Config:Register(flag, element) end)
    end
end

local function section(tab, title)
    pcall(function() tab:Section({ Title = title }) end)
end

local function bind(tbl, key)
    local fn = function(v) tbl[key] = v end
    AH.binds[fn] = { tbl = tbl, key = key }
    return fn
end

-- Every element is created inside a guard: one bad WindUI call must not abort the rest of the menu.
local uiErrors = {}
local function uiGuard(what, fn)
    local ok, res = pcall(fn)
    if not ok then
        table.insert(uiErrors, what .. ": " .. tostring(res))
        warn("[AngelHub] UI element failed (" .. what .. "): " .. tostring(res))
        return nil
    end
    return res
end

-- If a tab cannot be created, hand back a stand-in whose methods do nothing.
local function makeTab(title, icon)
    local tab = uiGuard("tab " .. title, function() return Window:Tab({ Title = title, Icon = icon }) end)
    if tab then return tab end
    return setmetatable({}, { __index = function() return function() return nil end end })
end

local function toggle(tab, flag, title, default, setter)
    local el = uiGuard("toggle " .. title, function()
        return tab:Toggle({
            Title = title, Value = default, Default = default,
            Callback = function(v) setter(v) end,
        })
    end)
    register(flag, el, setter)
    return el
end

-- Toggle for a feature that Safe Mode blocks; tells the user instead of silently doing nothing.
local function riskyToggle(tab, flag, title, tbl, key, onSet)
    return toggle(tab, flag, title, false, function(v)
        tbl[key] = v
        if onSet then onSet(v) end
        if v and S.Safe.Enabled and not AH.syncing then
            notify(title .. " is blocked while Safe Mode is ON (Settings tab).", 5)
        end
    end)
end

local function slider(tab, flag, title, min, max, default, setter)
    local b = AH.binds[setter]
    if b then   -- remembered so loaded / imported configs are clamped to what the slider allows
        AH.ranges[b.tbl] = AH.ranges[b.tbl] or {}
        AH.ranges[b.tbl][b.key] = { min, max }
    end
    local el = uiGuard("slider " .. title, function()
        return tab:Slider({
            Title = title, Step = 1,
            Value = { Min = min, Max = max, Default = default },
            Callback = function(v)
                v = tonumber(v)
                if v then setter(v) end
            end,
        })
    end)
    register(flag, el, setter)
    return el
end

local function dropdown(tab, flag, title, values, default, setter)
    local el = uiGuard("dropdown " .. title, function()
        return tab:Dropdown({
            Title = title, Values = values, Value = default,
            Callback = function(v)
                if type(v) == "table" then v = v[1] end
                if v ~= nil then setter(v) end
            end,
        })
    end)
    register(flag, el, setter)
    return el
end

local function colorpicker(tab, flag, title, default, setter)
    local el = uiGuard("colorpicker " .. title, function()
        return tab:Colorpicker({
            Title = title, Default = default,
            Callback = function(c) setter(c) end,
        })
    end)
    register(flag, el, setter)
    return el
end

local function input(tab, flag, title, placeholder, default, setter)
    local el = uiGuard("input " .. title, function()
        return tab:Input({
            Title = title, Value = default, Placeholder = placeholder,
            Callback = function(v) setter(tostring(v or "")) end,
        })
    end)
    register(flag, el, setter)
    return el
end

local function button(tab, title, callback)
    uiGuard("button " .. title, function()
        return tab:Button({ Title = title, Callback = callback })
    end)
end

local PartList = { "Head", "Torso", "HumanoidRootPart", "Smart" }

-- Phone-sized window: long titles wrap badly, so the Police tab uses the short text there.
local function T(long, short)
    if IS_MOBILE then return short end
    return long
end

-- Aimbot tab ------------------------------------------------------------------
AH.InfoTab = makeTab("AngelHub", "info")
section(AH.InfoTab, "AngelHub | Premium - Discord: discord.gg/Zsnq3DtYR3")
section(AH.InfoTab, "Premium: Skeleton + Tracers, Radar, Target HUD, Fly, Teleport, Police quick panel, config sharing")
button(AH.InfoTab, "Join our Discord: discord.gg/Zsnq3DtYR3 (tap to copy)", AH.copyDiscord)
section(AH.InfoTab, "Quick actions")
button(AH.InfoTab, "Panic: turn everything off (press again to restore)", function() AH.panicToggle() end)
button(AH.InfoTab, "Quick start: load the Legit preset", function() AH.loadBuiltin("Legit") end)
toggle(AH.InfoTab, "ui_watermark", "Show watermark (name, FPS, ping, clock)", S.Theme.Watermark, bind(S.Theme, "Watermark"))

local AimTab = makeTab("Aimbot", "crosshair")

section(AimTab, "Aimbot")
toggle(AimTab, "aim_enabled", "Enable Aimbot", false, function(v)
    S.Aimbot.Enabled = v
    if not v then aimState.Player = nil end
end)
dropdown(AimTab, "aim_mode", "Aim Mode (Fire/Scope modes lock only while you shoot or aim down sights)",
    AH.AIM_MODES, S.Aimbot.Mode, function(v)
        S.Aimbot.Mode = v
        releaseAim()
    end)
dropdown(AimTab, "aim_key", "Aim Key (PC, Key mode)",
    { "Right Mouse", "Left Mouse", "Q", "E", "Left Shift", "Left Alt" },
    S.Aimbot.Key, function(v) S.Aimbot.Key = v aimHeld = false end)
dropdown(AimTab, "aim_part", "Target Part", PartList, S.Aimbot.Part, bind(S.Aimbot, "Part"))
slider(AimTab, "aim_strength", "Strength (higher = snappier)", 1, 100, S.Aimbot.Strength, bind(S.Aimbot, "Strength"))
slider(AimTab, "aim_humanize", "Humanize (reaction delay + wobble)", 0, 100, S.Aimbot.Humanize, bind(S.Aimbot, "Humanize"))
slider(AimTab, "aim_pred", "Prediction (ms)", 0, 300, S.Aimbot.Prediction, bind(S.Aimbot, "Prediction"))
toggle(AimTab, "aim_sticky", "Sticky Target", S.Aimbot.Sticky, bind(S.Aimbot, "Sticky"))
slider(AimTab, "aim_fov", "FOV (pixels; capped at 160 while Safe Mode is ON)", 10, 600, S.Aimbot.FOV, bind(S.Aimbot, "FOV"))
toggle(AimTab, "aim_showfov", "Show FOV Circle", S.Aimbot.ShowFOV, bind(S.Aimbot, "ShowFOV"))
AH.pickers.aimfov = colorpicker(AimTab, "aim_fovcolor", "FOV Circle Color", S.Aimbot.FOVColor, bind(S.Aimbot, "FOVColor"))
toggle(AimTab, "aim_team", "Team Check (skip teammates)", S.Aimbot.TeamCheck, bind(S.Aimbot, "TeamCheck"))
toggle(AimTab, "aim_wall", "Wall Check", S.Aimbot.WallCheck, bind(S.Aimbot, "WallCheck"))
slider(AimTab, "aim_dist", "Max Distance (studs)", 50, 2000, S.Aimbot.MaxDistance, bind(S.Aimbot, "MaxDistance"))

section(AimTab, "Combat (applies to Aimbot, Silent Aim and Triggerbot)")
toggle(AimTab, "combat_teamall", "Team Check: never target my own team (Aimbot, Silent Aim, Triggerbot)",
    S.Combat.TeamCheckAll, bind(S.Combat, "TeamCheckAll"))
toggle(AimTab, "combat_friends", "Skip my Roblox friends", S.Combat.SkipFriends, bind(S.Combat, "SkipFriends"))
input(AimTab, "combat_whitelist", "Whitelist: never target these players (names, comma separated)", "name1, name2",
    S.Combat.Whitelist, bind(S.Combat, "Whitelist"))
dropdown(AimTab, "combat_priority", "Target Priority", { "Crosshair", "Distance", "Lowest Health" },
    S.Combat.Priority, bind(S.Combat, "Priority"))
AH.teamDropdown = dropdown(AimTab, "combat_team", "Only target team", AH.teamNames(), S.Combat.OnlyTeam,
    bind(S.Combat, "OnlyTeam"))
button(AimTab, "Refresh team list", function()
    local ok = AH.teamDropdown and pcall(function() AH.teamDropdown:Refresh(AH.teamNames()) end)
    notify(ok and "Team list refreshed." or "Dropdown refresh unsupported in this WindUI build.", 4)
end)
toggle(AimTab, "combat_ff", "Ignore targets with ForceField", S.Combat.IgnoreFF, bind(S.Combat, "IgnoreFF"))
slider(AimTab, "combat_minhp", "Ignore targets below X HP (0 = off)", 0, 100, S.Combat.MinHealth,
    bind(S.Combat, "MinHealth"))
slider(AimTab, "aim_deadzone", "Aimbot Deadzone (px, stops jitter on target)", 0, 40, S.Aimbot.Deadzone,
    bind(S.Aimbot, "Deadzone"))
riskyToggle(AimTab, "combat_trigger", "Triggerbot (needs mouse1click; blocked in Safe Mode)", S.Combat, "Trigger",
    function() AH.triggerAt = nil end)
slider(AimTab, "combat_trigdelay", "Triggerbot delay (ms)", 0, 300, S.Combat.TriggerDelay,
    bind(S.Combat, "TriggerDelay"))
slider(AimTab, "combat_trigrange", "Triggerbot range (studs)", 20, 1000, S.Combat.TriggerRange,
    bind(S.Combat, "TriggerRange"))
toggle(AimTab, "aim_fillfov", "Fill Aimbot FOV circle (needs Show FOV Circle)", S.Aimbot.FillFOV, bind(S.Aimbot, "FillFOV"))
slider(AimTab, "aim_fillalpha", "Aimbot FOV fill transparency (%)", 0, 100, S.Aimbot.FillAlpha, bind(S.Aimbot, "FillAlpha"))
toggle(AimTab, "silent_fillfov", "Fill Silent Aim FOV circle (needs Show FOV Circle)", S.Silent.FillFOV, bind(S.Silent, "FillFOV"))
slider(AimTab, "silent_fillalpha", "Silent Aim FOV fill transparency (%)", 0, 100, S.Silent.FillAlpha, bind(S.Silent, "FillAlpha"))

section(AimTab, "Silent Aim")
local silentToggle
silentToggle = toggle(AimTab, "silent_enabled", "Enable Silent Aim", false, function(v)
    if v and not installHooks() then
        S.Silent.Enabled = false
        if silentToggle then pcall(function() silentToggle:Set(false) end) end
        notify("Silent Aim unavailable: hookmetamethod/getnamecallmethod missing or hook install failed.", 7)
        return
    end
    S.Silent.Enabled = v
    if not v then silentState.Player = nil end
end)
dropdown(AimTab, "silent_part", "Target Part", PartList, S.Silent.Part, bind(S.Silent, "Part"))
slider(AimTab, "silent_hit", "Hit Chance (%)", 1, 100, S.Silent.HitChance, bind(S.Silent, "HitChance"))
slider(AimTab, "silent_pred", "Prediction (ms)", 0, 300, S.Silent.Prediction, bind(S.Silent, "Prediction"))
slider(AimTab, "silent_fov", "FOV (pixels)", 10, 600, S.Silent.FOV, bind(S.Silent, "FOV"))
toggle(AimTab, "silent_showfov", "Show FOV Circle", S.Silent.ShowFOV, bind(S.Silent, "ShowFOV"))
colorpicker(AimTab, "silent_fovcolor", "FOV Circle Color", S.Silent.FOVColor, bind(S.Silent, "FOVColor"))
toggle(AimTab, "silent_team", "Team Check (skip teammates)", S.Silent.TeamCheck, bind(S.Silent, "TeamCheck"))
toggle(AimTab, "silent_wall", "Wall Check", S.Silent.WallCheck, bind(S.Silent, "WallCheck"))
slider(AimTab, "silent_dist", "Max Distance (studs)", 50, 2000, S.Silent.MaxDistance, bind(S.Silent, "MaxDistance"))
slider(AimTab, "silent_minray", "Min Ray Length redirected (studs)", 0, 300, S.Silent.MinRayLength, bind(S.Silent, "MinRayLength"))

section(AimTab, "Silent Aim - Remote Finder (use when normal Silent Aim does nothing)")
toggle(AimTab, "silent_log", "1) Log remotes (then shoot a player)", false, function(v)
    if v and not installHooks() then
        S.Silent.LogRemotes = false
        notify("Remote logging needs hookmetamethod/getnamecallmethod.", 6)
        return
    end
    S.Silent.LogRemotes = v
end)

local labelMap = {}
local RemoteDropdown
local NONE_LABEL = "(none - press Refresh first)"

local function refreshRemoteList()
    local labels, map = buildRemoteLabels()
    labelMap = map
    if #labels == 0 then labels = { NONE_LABEL } end
    for _, l in ipairs(labels) do print("[AngelHub remote] " .. l) end
    local ok = RemoteDropdown and pcall(function() RemoteDropdown:Refresh(labels) end)
    notify(string.format("%d remote signature(s) logged%s.", #RemoteList,
        ok and "" or " (dropdown refresh unsupported - see console output)"), 5)
end

button(AimTab, "2) Refresh remote list", refreshRemoteList)
RemoteDropdown = dropdown(AimTab, "silent_remote", "3) Remote to redirect", { NONE_LABEL }, NONE_LABEL, function(label)
    local e = labelMap[label]
    RedirectRemote = e and e.Remote or nil
end)
slider(AimTab, "silent_argidx", "Arg index (0 = all Vector3/CFrame args)", 0, 8, S.Silent.RemoteArgIndex,
    bind(S.Silent, "RemoteArgIndex"))
toggle(AimTab, "silent_redirect", "4) Redirect chosen remote to target", false, function(v)
    if v and not installHooks() then
        S.Silent.RemoteRedirect = false
        notify("Remote redirect needs hookmetamethod/getnamecallmethod.", 6)
        return
    end
    S.Silent.RemoteRedirect = v
end)
button(AimTab, "Copy / print remote log", function()
    local labels = buildRemoteLabels()
    local text = table.concat(labels, "\n")
    print(text)
    if type(setclipboard) == "function" then
        pcall(setclipboard, text)
        notify("Remote log copied and printed.")
    else
        notify("Remote log printed to console.")
    end
end)
button(AimTab, "Clear remote log", function()
    RemoteLog, RemoteList, labelMap, RedirectRemote = {}, {}, {}, nil
    notify("Remote log cleared.")
end)

-- Gun tab ---------------------------------------------------------------------
local GunTab = makeTab("Gun", "target")

section(GunTab, "Gun Mods (heuristic: scans the equipped tool for matching field names)")
toggle(GunTab, "gun_norecoil", "No Recoil", false, bind(S.Gun, "NoRecoil"))
toggle(GunTab, "gun_nospread", "No Spread", false, bind(S.Gun, "NoSpread"))
toggle(GunTab, "gun_reload", "Fast Reload (x0.1 reload time)", false, bind(S.Gun, "FastReload"))
toggle(GunTab, "gun_fullauto", "Full Auto (sets auto/automatic flags)", false, bind(S.Gun, "FullAuto"))
riskyToggle(GunTab, "gun_rapid", "Rapid Fire", S.Gun, "RapidFire")
slider(GunTab, "gun_rapidmult", "Rapid Fire Multiplier", 2, 10, S.Gun.RapidMult, bind(S.Gun, "RapidMult"))
riskyToggle(GunTab, "gun_ammo", "Infinite Ammo (client-side, heuristic)", S.Gun, "InfAmmo")
button(GunTab, "Rescan equipped gun", function()
    rescanGun()
    notify("Rescan queued: equip a gun with a mod enabled.")
end)
button(GunTab, "Print / copy scanned gun fields", function()
    local lines = gunFieldLines()
    if #lines == 0 then
        notify("No fields scanned yet: enable a gun mod and equip a gun first.", 5)
        return
    end
    local text = table.concat(lines, "\n")
    print(text)
    if type(setclipboard) == "function" then pcall(setclipboard, text) end
    notify(string.format("%d gun fields printed to console%s.", #lines,
        type(setclipboard) == "function" and " and copied" or ""), 5)
end)

section(GunTab, "Hit Sounds (heuristic: plays when another player's health drops while you shoot)")
toggle(GunTab, "hit_enabled", "Enable Hit Sound", false, bind(S.Hit, "Enabled"))
dropdown(GunTab, "hit_preset", "Sound", { "Ping (built-in)", "Click (built-in)", "Custom ID" },
    S.Hit.Preset, bind(S.Hit, "Preset"))
input(GunTab, "hit_custom", "Custom Sound ID (number or rbxasset/rbxassetid link)", "e.g. 123456789", S.Hit.CustomId,
    bind(S.Hit, "CustomId"))
slider(GunTab, "hit_volume", "Volume", 1, 10, S.Hit.Volume, bind(S.Hit, "Volume"))
slider(GunTab, "hit_pitch", "Pitch (%)", 50, 200, S.Hit.Pitch, bind(S.Hit, "Pitch"))
slider(GunTab, "hit_killpitch", "Kill Pitch (%)", 50, 250, S.Hit.KillPitch, bind(S.Hit, "KillPitch"))
toggle(GunTab, "hit_shootonly", "Only when I'm shooting (last 0.6s)", S.Hit.OnlyWhenShooting,
    bind(S.Hit, "OnlyWhenShooting"))
slider(GunTab, "hit_dist", "Max Distance (studs)", 50, 1000, S.Hit.MaxDistance, bind(S.Hit, "MaxDistance"))
slider(GunTab, "hit_mindmg", "Min Damage", 1, 50, S.Hit.MinDamage, bind(S.Hit, "MinDamage"))

section(GunTab, "Headshot Sound (CS2 style - you supply the audio)")
dropdown(GunTab, "hs_preset", "Headshot Sound", { "Ping (built-in)", "Click (built-in)", "Custom ID" },
    S.Hit.HeadshotPreset, bind(S.Hit, "HeadshotPreset"))
input(GunTab, "hs_custom", "Headshot Sound: asset ID, rbxassetid link, or audio file name in executor workspace",
    "e.g. 123456789 or headshot.mp3", S.Hit.HeadshotCustom, bind(S.Hit, "HeadshotCustom"))
slider(GunTab, "hs_volume", "Headshot Volume", 1, 10, S.Hit.HeadshotVolume, bind(S.Hit, "HeadshotVolume"))
slider(GunTab, "hs_pitch", "Headshot Pitch (%)", 50, 250, S.Hit.HeadshotPitch, bind(S.Hit, "HeadshotPitch"))
toggle(GunTab, "hs_crosshair", "Headshot = head nearest the crosshair", S.Hit.CrosshairHead,
    bind(S.Hit, "CrosshairHead"))
slider(GunTab, "hs_radius", "Head radius around crosshair (px)", 10, 150, S.Hit.HeadRadius,
    bind(S.Hit, "HeadRadius"))
slider(GunTab, "hs_dmgpct", "Also headshot if one hit >= X% of max health (0 = off)", 0, 100,
    S.Hit.HeadshotDamagePct, bind(S.Hit, "HeadshotDamagePct"))
button(GunTab, "Test headshot sound (reports if it loaded)", function()
    local id = resolveHeadshotId() or resolveSoundId()
    if not id then
        notify("No headshot sound set. Paste an asset ID or a workspace file name.", 6)
        return
    end
    playHit(false, true)
    local snd = Instance.new("Sound")
    snd.Name = randName()
    snd.SoundId = id
    snd.Parent = SoundService
    task.spawn(function()
        local t0 = os.clock()
        while not snd.IsLoaded and os.clock() - t0 < 4 do task.wait(0.1) end
        notify(snd.IsLoaded and "Headshot sound loaded OK." or ("Headshot sound failed to load: " .. id), 6)
        snd:Destroy()
    end)
end)
button(GunTab, "Test hit sound (reports if it loaded)", function()
    local id = resolveSoundId()
    if not id then
        notify("No sound ID set.")
        return
    end
    playHit(false)
    local snd = Instance.new("Sound")
    snd.Name = randName()
    snd.SoundId = id
    snd.Parent = SoundService
    task.spawn(function()
        local t0 = os.clock()
        while not snd.IsLoaded and os.clock() - t0 < 4 do task.wait(0.1) end
        notify(snd.IsLoaded and "Sound loaded OK." or ("Sound failed to load: " .. id), 6)
        snd:Destroy()
    end)
end)

-- Visual tab ------------------------------------------------------------------
local VisTab = makeTab("Visual", "eye")

section(VisTab, "ESP (Instance based: boxes, name/info labels, health bar, chams)")
toggle(VisTab, "esp_enabled", "Enable ESP (master switch)", false, bind(S.Visual, "Enabled"))
toggle(VisTab, "esp_boxes", "Boxes", S.Visual.Boxes, bind(S.Visual, "Boxes"))
toggle(VisTab, "esp_names", "Names", S.Visual.Names, bind(S.Visual, "Names"))
toggle(VisTab, "esp_health", "Health bar + HP", S.Visual.Health, bind(S.Visual, "Health"))
toggle(VisTab, "esp_distance", "Distance", S.Visual.Distance, bind(S.Visual, "Distance"))
toggle(VisTab, "esp_helditem", "Held Item Name", S.Visual.HeldItem, bind(S.Visual, "HeldItem"))
toggle(VisTab, "esp_chams", "Chams (Highlight)", S.Visual.Chams, bind(S.Visual, "Chams"))
toggle(VisTab, "esp_team", "Team Check (hide teammates)", S.Visual.TeamCheck, bind(S.Visual, "TeamCheck"))
toggle(VisTab, "esp_teamcolor", "Use Team Color", S.Visual.UseTeamColor, bind(S.Visual, "UseTeamColor"))
AH.pickers.esp = colorpicker(VisTab, "esp_color", "ESP Color", S.Visual.Color, bind(S.Visual, "Color"))
slider(VisTab, "esp_dist", "Max Distance (studs)", 100, 5000, S.Visual.MaxDistance, bind(S.Visual, "MaxDistance"))

section(VisTab, "Extras")
toggle(VisTab, "esp_vischeck", "Color by visibility (visible vs behind wall)", S.Visual.VisCheck,
    bind(S.Visual, "VisCheck"))
colorpicker(VisTab, "esp_viscolor", "Visible Color", S.Visual.VisColor, bind(S.Visual, "VisColor"))
toggle(VisTab, "cross_enabled", "Custom crosshair", S.Cross.Enabled, bind(S.Cross, "Enabled"))
slider(VisTab, "cross_size", "Crosshair length", 3, 40, S.Cross.Size, bind(S.Cross, "Size"))
slider(VisTab, "cross_gap", "Crosshair gap", 0, 20, S.Cross.Gap, bind(S.Cross, "Gap"))
slider(VisTab, "cross_thick", "Crosshair thickness", 1, 6, S.Cross.Thick, bind(S.Cross, "Thick"))
AH.pickers.cross = colorpicker(VisTab, "cross_color", "Crosshair Color", S.Cross.Color, bind(S.Cross, "Color"))

section(VisTab, "PREMIUM: Skeleton + Tracers (GUI lines, no Drawing API)")
toggle(VisTab, "esp_skeleton", "Skeleton", S.Visual.Skeleton, bind(S.Visual, "Skeleton"))
slider(VisTab, "esp_skeldist", "Skeleton max distance (studs, lower = faster on phones)", 50, 1000,
    S.Visual.SkeletonDistance, bind(S.Visual, "SkeletonDistance"))
toggle(VisTab, "esp_tracers", "Tracers", S.Visual.Tracers, bind(S.Visual, "Tracers"))
dropdown(VisTab, "esp_tracerorigin", "Tracer origin", AH.TRACER_ORIGINS, S.Visual.TracerOrigin,
    bind(S.Visual, "TracerOrigin"))

section(VisTab, "PREMIUM: Radar + Target HUD")
toggle(VisTab, "radar_enabled", "Radar (forward = up)", S.Radar.Enabled, bind(S.Radar, "Enabled"))
slider(VisTab, "radar_size", "Radar size (px)", 60, 300, S.Radar.Size, bind(S.Radar, "Size"))
slider(VisTab, "radar_range", "Radar range (studs)", 50, 600, S.Radar.Range, bind(S.Radar, "Range"))
dropdown(VisTab, "radar_pos", "Radar position", AH.RADAR_POS, S.Radar.Position, bind(S.Radar, "Position"))
toggle(VisTab, "radar_police", "Radar: only police", S.Radar.OnlyPolice, bind(S.Radar, "OnlyPolice"))
toggle(VisTab, "target_hud", "Target HUD (name / HP / distance of the locked target)", S.Target.Enabled,
    bind(S.Target, "Enabled"))

-- Police tab ------------------------------------------------------------------
local PolTab = makeTab("Police", "shield")

section(PolTab, T("Team detection (team names are read from this server)", "Team detection"))
AH.polDropdown = dropdown(PolTab, "pol_team",
    T("Police team (Auto = match the keywords below)", "Police team (Auto = keywords)"),
    AH.policeTeamNames(), S.Police.TeamMode, bind(S.Police, "TeamMode"))
input(PolTab, "pol_kw", T("Auto keywords (comma separated, matched inside the team name)", "Auto keywords (comma list)"),
    "polizei, police", S.Police.Keywords, bind(S.Police, "Keywords"))
button(PolTab, "Refresh team list", function()
    local ok = AH.polDropdown and pcall(function() AH.polDropdown:Refresh(AH.policeTeamNames()) end)
    notify(ok and "Team list refreshed." or "Dropdown refresh unsupported in this WindUI build.", 4)
end)
button(PolTab, T("Check: which teams count as police right now?", "Check: which teams are police?"),
    AH.policeDetectReport)

section(PolTab, T("Quick panel (always on screen, drag the top bar to move it)", "Quick panel"))
toggle(PolTab, "pol_quick", T("Floating quick panel: ESP / Alert / HUD / Spectate / Next / Panic", "Floating quick panel"),
    S.Police.QuickPanel, bind(S.Police, "QuickPanel"))
button(PolTab, "Reset quick panel position", function()
    if AH.resetQuickPanel then AH.resetQuickPanel() end
end)

section(PolTab, T("Police ESP (replaces the Visual tab ESP for police players)", "Police ESP"))
toggle(PolTab, "pol_esp", "Police ESP", false, bind(S.Police, "ESP"))
toggle(PolTab, "pol_boxes", "Boxes", S.Police.Boxes, bind(S.Police, "Boxes"))
toggle(PolTab, "pol_names", "Names", S.Police.Names, bind(S.Police, "Names"))
toggle(PolTab, "pol_health", T("Health bar + HP", "Health + HP"), S.Police.Health, bind(S.Police, "Health"))
toggle(PolTab, "pol_distance", "Distance", S.Police.Distance, bind(S.Police, "Distance"))
toggle(PolTab, "pol_helditem", T("Held Item Name", "Held item"), S.Police.HeldItem, bind(S.Police, "HeldItem"))
toggle(PolTab, "pol_chams", T("Chams (Highlight)", "Chams"), S.Police.Chams, bind(S.Police, "Chams"))
toggle(PolTab, "pol_skeleton", "Skeleton (Premium)", S.Police.Skeleton, bind(S.Police, "Skeleton"))
slider(PolTab, "pol_skeldist", T("Skeleton max distance (studs)", "Skeleton max dist"), 50, 1000,
    S.Police.SkeletonDistance, bind(S.Police, "SkeletonDistance"))
toggle(PolTab, "pol_tracers", "Tracers (Premium)", S.Police.Tracers, bind(S.Police, "Tracers"))
dropdown(PolTab, "pol_tracerorigin", "Tracer origin", AH.TRACER_ORIGINS, S.Police.TracerOrigin,
    bind(S.Police, "TracerOrigin"))
colorpicker(PolTab, "pol_color", T("Police ESP Color", "ESP color"), S.Police.Color, bind(S.Police, "Color"))
slider(PolTab, "pol_dist", T("Police ESP Max Distance (studs)", "ESP max distance"), 100, 5000, S.Police.MaxDistance,
    bind(S.Police, "MaxDistance"))

section(PolTab, "Awareness")
toggle(PolTab, "pol_hud", T("Police HUD (online count + nearest police under the watermark)", "Police HUD"), false,
    bind(S.Police, "Hud"))
toggle(PolTab, "pol_alert", T("Proximity alert (notification when police come close)", "Proximity alert"), false,
    bind(S.Police, "Alert"))
slider(PolTab, "pol_alertrange", T("Alert range (studs)", "Alert range"), 20, 600, S.Police.AlertRange,
    bind(S.Police, "AlertRange"))
toggle(PolTab, "pol_alertsound", "Alert sound", S.Police.AlertSound, bind(S.Police, "AlertSound"))
toggle(PolTab, "pol_spectate", T("Spectate police (camera only, switch off to return)", "Spectate police"), false,
    bind(S.Police, "Spectate"))
button(PolTab, T("Spectate next police player", "Next police"), function() AH.specCycle() end)

section(PolTab, T("Combat filter (Aimbot, Silent Aim, Triggerbot)", "Combat filter"))
dropdown(PolTab, "pol_filter", T("Target filter", "Target filter"), { "Default", "Only police", "Never police" },
    S.Police.CombatFilter, bind(S.Police, "CombatFilter"))

section(PolTab, T("Auto Taser (blocked in Safe Mode)", "Auto Taser"))
toggle(PolTab, "taser_on", T("Auto Taser (tases the nearest valid non-police player in range)", "Auto Taser"), false,
    function(v)
        S.Taser.Enabled = v
        if v and not AH.syncing then
            if S.Safe.Enabled then
                notify("Auto Taser is blocked while Safe Mode is ON (Settings tab).", 5)
            elseif not installHooks() then
                notify("No hook API: Auto Taser can only turn the camera and call Tool:Activate().", 7)
            end
        end
        if not v then AH.taserCancel() end
    end)
slider(PolTab, "taser_range", T("Taser range (studs)", "Taser range"), 5, 150, S.Taser.Range, bind(S.Taser, "Range"))
slider(PolTab, "taser_cd", T("Time between shots (ms)", "Shot delay (ms)"), 300, 5000, S.Taser.CooldownMs,
    bind(S.Taser, "CooldownMs"))
slider(PolTab, "taser_tcd", T("Seconds before the same player is tased again", "Same-player delay (s)"), 1, 30,
    S.Taser.TargetCooldown, bind(S.Taser, "TargetCooldown"))
toggle(PolTab, "taser_police", T("Only while I am on the police team", "Only while police"), S.Taser.OnlyWhenPolice,
    bind(S.Taser, "OnlyWhenPolice"))
toggle(PolTab, "taser_equip", T("Auto-equip the taser from the backpack", "Auto-equip taser"), S.Taser.AutoEquip,
    bind(S.Taser, "AutoEquip"))
toggle(PolTab, "taser_seated", T("Skip players sitting in a vehicle", "Skip seated players"), S.Taser.SkipSeated,
    bind(S.Taser, "SkipSeated"))
toggle(PolTab, "taser_wall", T("Wall check (line of sight from the camera)", "Wall check"), S.Taser.WallCheck,
    bind(S.Taser, "WallCheck"))
input(PolTab, "taser_toolkw", T("Taser tool name keywords (comma separated)", "Taser tool keywords"), "taser",
    S.Taser.ToolKeywords, bind(S.Taser, "ToolKeywords"))
input(PolTab, "taser_teamkw",
    T("Only target teams containing these words (empty = all non-police)", "Target team words (empty = all)"),
    "e.g. criminal", S.Taser.TeamKeywords, bind(S.Taser, "TeamKeywords"))
button(PolTab, T("List my tools (shows which one matches the taser keywords)", "List my tools"), AH.taserReport)

section(PolTab, T("Speed Fine (blocked in Safe Mode)", "Speed Fine"))
toggle(PolTab, "fine_on", T("Auto fine speeders (replays the fine call you captured below)", "Auto fine speeders"), false,
    function(v)
        S.Fine.Enabled = v
        if v and not AH.syncing then
            if S.Safe.Enabled then
                notify("Speed Fine is blocked while Safe Mode is ON (Settings tab).", 5)
            elseif not AH.fineCap then
                notify("Capture a fine call first (Arm capture, then fine someone by hand).", 7)
            end
        end
    end)
slider(PolTab, "fine_limit", T("Speed limit (km/h)", "Speed limit (km/h)"), 30, 300, S.Fine.SpeedLimit,
    bind(S.Fine, "SpeedLimit"))
slider(PolTab, "fine_calib", T("Speed calibration (%), see 'Print vehicle speeds'", "Calibration (%)"), 50, 200,
    S.Fine.Calib, bind(S.Fine, "Calib"))
slider(PolTab, "fine_range", T("Max distance to the speeder (studs)", "Max distance"), 50, 1000, S.Fine.Range,
    bind(S.Fine, "Range"))
slider(PolTab, "fine_cd", T("Seconds before the same player is fined again", "Same-player delay (s)"), 5, 300,
    S.Fine.Cooldown, bind(S.Fine, "Cooldown"))
slider(PolTab, "fine_max", T("Max fines per minute", "Max fines / min"), 1, 30, S.Fine.MaxPerMinute,
    bind(S.Fine, "MaxPerMinute"))
toggle(PolTab, "fine_police", T("Only while I am on the police team", "Only while police"), S.Fine.OnlyWhenPolice,
    bind(S.Fine, "OnlyWhenPolice"))
toggle(PolTab, "fine_skippolice", T("Never fine other police players", "Skip police"), S.Fine.SkipPolice,
    bind(S.Fine, "SkipPolice"))
toggle(PolTab, "fine_notify", "Notify on every fine", S.Fine.Notify, bind(S.Fine, "Notify"))
slider(PolTab, "fine_speedarg", T("Numeric argument to overwrite with the speed (0 = none)", "Speed argument # (0 = none)"),
    0, 8, S.Fine.SpeedArgIndex, bind(S.Fine, "SpeedArgIndex"))
button(PolTab, T("1) Arm capture, then fine ONE player by hand", "1) Arm capture"), AH.fineArm)
button(PolTab, "2) Show captured call", AH.fineShowCapture)
button(PolTab, "Clear captured call", AH.fineClear)
button(PolTab, T("Print vehicle speeds (compare with the in-game speedometer)", "Print vehicle speeds"),
    function() AH.speedReport() end)
button(PolTab, T("Test: replay the captured call on the fastest car now", "Test fine on fastest car"), AH.fineTest)

-- Misc tab --------------------------------------------------------------------
local MiscTab = makeTab("Misc", "wrench")

section(MiscTab, "Movement (capped while Safe Mode is ON)")
toggle(MiscTab, "misc_ws", "Speed Hack", false, setWalkSpeed)
dropdown(MiscTab, "misc_wsmethod", "Speed Method (try CFrame if WalkSpeed gets reset by the game)",
    { "WalkSpeed", "CFrame" }, S.Misc.SpeedMethod, setSpeedMethod)
slider(MiscTab, "misc_wsval", "Speed Value (Safe Mode caps at 24)", 16, 200, S.Misc.WalkSpeedValue,
    bind(S.Misc, "WalkSpeedValue"))
toggle(MiscTab, "misc_jp", "JumpPower", false, setJumpPower)
slider(MiscTab, "misc_jpval", "JumpPower Value", 50, 300, S.Misc.JumpPowerValue, bind(S.Misc, "JumpPowerValue"))
riskyToggle(MiscTab, "misc_infjump", "Infinite Jump", S.Misc, "InfiniteJump")
riskyToggle(MiscTab, "misc_noclip", "Noclip", S.Misc, "Noclip")
riskyToggle(MiscTab, "misc_fly", "Fly (Premium, client-side, untested in-game; blocked in Safe Mode)", S.Misc, "Fly")
slider(MiscTab, "misc_flyspeed", "Fly Speed", 10, 200, S.Misc.FlySpeed, bind(S.Misc, "FlySpeed"))

section(MiscTab, "Camera / Utility")
toggle(MiscTab, "misc_fov", "Camera FOV", false, setCameraFOV)
slider(MiscTab, "misc_fovval", "Camera FOV Value", 40, 120, S.Misc.FOVValue, bind(S.Misc, "FOVValue"))
toggle(MiscTab, "misc_afk", "Anti-AFK", S.Misc.AntiAFK, bind(S.Misc, "AntiAFK"))
toggle(MiscTab, "misc_fullbright", "Fullbright (client-side, restored when off)", false, bind(S.Misc, "Fullbright"))
toggle(MiscTab, "misc_nofog", "No Fog (client-side, restored when off)", false, bind(S.Misc, "NoFog"))
toggle(MiscTab, "misc_zoom", "Unlock camera zoom distance", false, bind(S.Misc, "UnlockZoom"))
button(MiscTab, "Rejoin this server", function()
    local TS = game:GetService("TeleportService")
    local ok, err = pcall(function()
        if #Players:GetPlayers() <= 1 then
            TS:Teleport(game.PlaceId, LocalPlayer)
        else
            TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end
    end)
    notify(ok and "Rejoining..." or ("Rejoin failed: " .. tostring(err)), 6)
end)

section(MiscTab, "Teleport (Premium, blocked in Safe Mode)")
AH.tpList, AH.tpMap = AH.playerLabels()
AH.tpSelected = AH.tpList[1]
AH.tpDropdown = dropdown(MiscTab, "misc_tpplayer", "Player", AH.tpList, AH.tpSelected, function(label)
    AH.tpSelected = label
end)
button(MiscTab, "Refresh player list", function()
    AH.tpList, AH.tpMap = AH.playerLabels()
    if not AH.tpMap[AH.tpSelected] then AH.tpSelected = AH.tpList[1] end
    local ok = AH.tpDropdown and pcall(function() AH.tpDropdown:Refresh(AH.tpList) end)
    notify(ok and "Player list refreshed." or "Dropdown refresh unsupported in this WindUI build.", 4)
end)
button(MiscTab, "Teleport to selected player", function() AH.teleportToSelected() end)

section(MiscTab, "Vehicle")
toggle(MiscTab, "misc_rainbow", "Rainbow Car Color (client-side, sit in a car)", false, function(v)
    S.Misc.RainbowCar = v
    if not v then carRestore() end
end)
slider(MiscTab, "misc_rainbowspeed", "Rainbow Speed", 1, 50, S.Misc.RainbowSpeed, bind(S.Misc, "RainbowSpeed"))
toggle(MiscTab, "misc_rainbowall", "Also paint glass / wheels / lights", S.Misc.RainbowAll, function(v)
    S.Misc.RainbowAll = v
    carRestore() -- rebuild the part list on the next tick
end)

-- Car tab ---------------------------------------------------------------------
local CarTab = makeTab("Car", "car")

section(CarTab, "Boost (client-side, blocked in Safe Mode)")
riskyToggle(CarTab, "car_boost", "Car Boost (extra acceleration while you hold the throttle)", S.Car, "Boost")
dropdown(CarTab, "car_boostmode", "Boost mode", { "Always", "Hold key" }, S.Car.BoostMode, bind(S.Car, "BoostMode"))
dropdown(CarTab, "car_boostkey", "Boost key (PC, used in 'Hold key' mode)", AH.carKeyNames, S.Car.BoostKey,
    bind(S.Car, "BoostKey"))
slider(CarTab, "car_boostaccel", "Boost acceleration (studs/s per second)", 10, 300, S.Car.BoostAccel,
    bind(S.Car, "BoostAccel"))
slider(CarTab, "car_boostmax", "Boost top speed (studs/s)", 40, 400, S.Car.BoostMax, bind(S.Car, "BoostMax"))

section(CarTab, "Fly")
riskyToggle(CarTab, "car_fly", "Car Fly (throttle moves, steer turns, camera pitch = climb; Space / Ctrl on PC)", S.Car, "Fly")
slider(CarTab, "car_flyspeed", "Car fly speed (studs/s)", 10, 300, S.Car.FlySpeed, bind(S.Car, "FlySpeed"))

section(CarTab, "Handling (only cars built on a VehicleSeat)")
riskyToggle(CarTab, "car_seatmax", "Override VehicleSeat max speed (restored when off)", S.Car, "SeatMax")
slider(CarTab, "car_seatmaxval", "VehicleSeat max speed", 20, 500, S.Car.SeatMaxValue, bind(S.Car, "SeatMaxValue"))

section(CarTab, "Actions")
button(CarTab, "Set car upright (same heading)", AH.carFlip)
button(CarTab, "Stop car now", AH.carStop)
slider(CarTab, "car_launchpower", "Launch power (studs/s upward)", 10, 300, S.Car.LaunchPower, bind(S.Car, "LaunchPower"))
button(CarTab, "Launch car upward", AH.carLaunch)

-- Settings tab ----------------------------------------------------------------
local SetTab = makeTab("Settings", "settings")

section(SetTab, "Safe Mode (reduces obvious signals, no ban guarantee)")
toggle(SetTab, "safe_mode",
    "Safe Mode (caps aim/speed values; blocks Noclip, Inf Jump, Fly, Teleport, Rapid Fire, Inf Ammo, Triggerbot)",
    S.Safe.Enabled, bind(S.Safe, "Enabled"))

section(SetTab, "Interface")
local MenuKeys = { "RightShift", "RightControl", "Insert", "Delete", "End", "H", "K" }
local function applyToggleKey(name)
    local code = Enum.KeyCode[name]
    if code then pcall(function() Window:SetToggleKey(code) end) end
end
applyToggleKey("RightShift")
dropdown(SetTab, "menu_key", "Menu Toggle Key (PC only)", MenuKeys, "RightShift", applyToggleKey)

local themeNames = {}
pcall(function()
    for name in pairs(WindUI:GetThemes()) do table.insert(themeNames, name) end
end)
table.sort(themeNames)
if #themeNames == 0 then themeNames = { "Dark", "Light" } end
dropdown(SetTab, "menu_theme", "Theme", themeNames, "Dark", function(name)
    pcall(function() WindUI:SetTheme(name) end)
end)

section(SetTab, "Colors / Themes (accent for ESP, FOV circle, crosshair, watermark, menu)")
dropdown(SetTab, "theme_preset", "Color Theme", AH.presetNames, "Angel Blue", function(name)
    local c = AH.presets[name]
    if c then AH.applyAccent(c) end
end)
AH.pickers.accent = colorpicker(SetTab, "theme_accent", "Custom Accent Color", S.Theme.Accent, function(c)
    AH.applyAccent(c)
end)

-- Config manager --------------------------------------------------------------
-- Own JSON configs (WindUI's ConfigManager is not used for these). Saved under the executor workspace
-- as AngelHubPremium/configs/<name>.json when writefile/readfile/listfiles exist; otherwise kept in memory
-- for this session only. Safe Mode and the Misc tab are never stored in a config.
AH.cfgSections = { "Aimbot", "Silent", "Gun", "Hit", "Visual", "Police", "Combat", "Cross", "Theme", "Keys", "Radar",
    "Target", "Taser", "Fine", "Car" }
-- keys that existed in older versions (Drawing ESP): dropped silently when an old config is loaded
AH.cfgRemoved = {}
for _, k in ipairs({ "BoxStyle", "BoxFill", "HeadDot", "Arrows", "HealthText", "ForceGui", "YOffset" }) do
    AH.cfgRemoved["Visual." .. k] = true
end
AH.cfgSkip = { ["Silent.LogRemotes"] = true, ["Silent.RemoteRedirect"] = true, ["Silent.RemoteArgIndex"] = true,
    -- master switches of the risky features are never restored from a config
    ["Taser.Enabled"] = true, ["Fine.Enabled"] = true, ["Car.Boost"] = true, ["Car.Fly"] = true, ["Car.SeatMax"] = true }
AH.CFG_DIR = "AngelHubPremium/configs"
AH.hasFS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
    and type(listfiles) == "function" and type(isfolder) == "function" and type(makefolder) == "function"

function AH.setOf(list)
    local s = {}
    for _, v in ipairs(list) do s[v] = true end
    return s
end

AH.allowed = {
    ["Aimbot.Mode"] = AH.setOf(AH.AIM_MODES),
    ["Aimbot.Part"] = AH.setOf(PartList),
    ["Silent.Part"] = AH.setOf(PartList),
    ["Combat.Priority"] = AH.setOf({ "Crosshair", "Distance", "Lowest Health" }),
    ["Police.CombatFilter"] = AH.setOf({ "Default", "Only police", "Never police" }),
    ["Hit.Preset"] = AH.setOf({ "Ping (built-in)", "Click (built-in)", "Custom ID" }),
    ["Hit.HeadshotPreset"] = AH.setOf({ "Ping (built-in)", "Click (built-in)", "Custom ID" }),
    ["Visual.TracerOrigin"] = AH.setOf(AH.TRACER_ORIGINS),
    ["Police.TracerOrigin"] = AH.setOf(AH.TRACER_ORIGINS),
    ["Radar.Position"] = AH.setOf(AH.RADAR_POS),
    ["Car.BoostMode"] = AH.setOf({ "Always", "Hold key" }),
    ["Car.BoostKey"] = AH.setOf(AH.carKeyNames),
}
do
    local keys = {}
    for k in pairs(AimKeys) do table.insert(keys, k) end
    AH.allowed["Aimbot.Key"] = AH.setOf(keys)
    for _, k in ipairs({ "Aimbot", "ESP", "Panic" }) do AH.allowed["Keys." .. k] = AH.setOf(AH.keyNames) end
end

function AH.copy(t)
    if type(t) ~= "table" then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = AH.copy(v) end
    return o
end

function AH.validValue(sec, key, v)
    local set = AH.allowed[sec .. "." .. key]
    if set then return set[v] == true end
    if type(v) == "number" then return v == v and math.abs(v) < 1e7 end
    if type(v) == "string" then return #v <= 200 end
    return true
end

function AH.capture()
    local out = { __version = 1 }
    for _, sec in ipairs(AH.cfgSections) do
        local srcTbl = S[sec]
        if srcTbl then
            local t = {}
            for k, v in pairs(srcTbl) do
                if not AH.cfgSkip[sec .. "." .. k] then
                    local ty = typeof(v)
                    if ty == "Color3" then
                        t[k] = { __c3 = { v.R, v.G, v.B } }
                    elseif ty == "number" or ty == "boolean" or ty == "string" then
                        t[k] = v
                    end
                end
            end
            out[sec] = t
        end
    end
    return out
end

-- Writes validated values into S, then tries to move the menu controls to match.
-- Returns applied count, skipped count, controls whose display could not be updated.
function AH.applyConfig(data)
    AH.syncing = true
    AH.noAccentUntil = os.clock() + 1
    local applied, skipped = 0, 0
    for _, sec in ipairs(AH.cfgSections) do
        local from, dst = data[sec], S[sec]
        if type(from) == "table" and dst then
            for k, raw in pairs(from) do
                local old = dst[k]
                local v = raw
                if type(raw) == "table" and type(raw.__c3) == "table" then
                    local c = raw.__c3
                    if type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" then
                        v = Color3.new(math.clamp(c[1], 0, 1), math.clamp(c[2], 0, 1), math.clamp(c[3], 0, 1))
                    end
                end
                if type(v) == "number" and v == v then
                    local r = AH.ranges[dst] and AH.ranges[dst][k]
                    if r then v = math.clamp(v, r[1], r[2]) end
                end
                if AH.cfgRemoved[sec .. "." .. k] then
                    -- old Drawing ESP setting: ignored on purpose
                elseif old ~= nil and not AH.cfgSkip[sec .. "." .. k] and typeof(v) == typeof(old)
                    and AH.validValue(sec, k, v) then
                    dst[k] = v
                    applied = applied + 1
                else
                    skipped = skipped + 1
                end
            end
        end
    end

    if S.Silent.Enabled and not installHooks() then
        S.Silent.Enabled = false
        notify("Silent Aim unavailable in this executor; it stays off.", 6)
    end
    aimState.Player, silentState.Player = nil, nil
    releaseAim()

    local failed = 0
    for _, rec in pairs(AH.els) do
        if rec.bind then
            local v = rec.bind.tbl[rec.bind.key]
            if v ~= nil then
                local ok = pcall(function() rec.el:Set(v) end)
                if not ok then ok = pcall(function() rec.el:Select(v) end) end
                if not ok then failed = failed + 1 end
            end
        end
    end
    AH.syncing = false
    if AH.windTheme then pcall(AH.windTheme, S.Theme.Accent) end
    return applied, skipped, failed
end

-- Built-in presets: applied on top of the default settings. Values are UNCALIBRATED starting points.
AH.builtinOrder = { "Legit", "Semi-Legit", "Rage", "Silent Legit", "Mobile Friendly", "Visuals Only", "Minimal ESP",
    "Police Watch", "Everything Off" }
AH.builtins = {
    ["Legit"] = {
        Aimbot = { Enabled = true, Mode = "On Fire or Scope", Part = "Smart", Strength = 14, Humanize = 65,
            Prediction = 0, Sticky = false, FOV = 70, ShowFOV = true, WallCheck = true, MaxDistance = 250, Deadzone = 4 },
        Silent = { Enabled = false },
        Combat = { Priority = "Crosshair", IgnoreFF = true, Trigger = false },
        Visual = { Enabled = true, Boxes = true, Names = true, Health = true, Distance = true,
            Chams = false, MaxDistance = 600, VisCheck = true },
    },
    ["Semi-Legit"] = {
        Aimbot = { Enabled = true, Mode = "On Fire or Scope", Part = "Smart", Strength = 28, Humanize = 40,
            Prediction = 40, Sticky = true, FOV = 110, ShowFOV = true, WallCheck = true, MaxDistance = 400, Deadzone = 3 },
        Silent = { Enabled = false },
        Combat = { Priority = "Crosshair", IgnoreFF = true, Trigger = false },
        Visual = { Enabled = true, Boxes = true, Names = true, Health = true, Distance = true,
            HeldItem = true, Chams = false, MaxDistance = 1000, VisCheck = true },
        Hit = { Enabled = true },
    },
    ["Rage"] = {
        Aimbot = { Enabled = true, Mode = "Auto", Part = "Smart", Strength = 100, Humanize = 0, Prediction = 80,
            Sticky = true, FOV = 400, ShowFOV = true, WallCheck = false, MaxDistance = 1000, Deadzone = 0 },
        Silent = { Enabled = true, Part = "Head", HitChance = 100, Prediction = 80, FOV = 300, WallCheck = false,
            MaxDistance = 1000 },
        Combat = { Priority = "Distance", IgnoreFF = false, Trigger = true, TriggerDelay = 0, TriggerRange = 500 },
        Gun = { NoRecoil = true, NoSpread = true },
        Visual = { Enabled = true, Boxes = true, Names = true, Health = true, Distance = true,
            HeldItem = true, Chams = true, MaxDistance = 2000, VisCheck = true },
    },
    ["Silent Legit"] = {
        Aimbot = { Enabled = false },
        Silent = { Enabled = true, Part = "Smart", HitChance = 60, Prediction = 0, FOV = 80, ShowFOV = true,
            WallCheck = true, MaxDistance = 300 },
        Visual = { Enabled = true, Boxes = true, Names = true, Health = true, Distance = true,
            Chams = false, MaxDistance = 600 },
    },
    ["Mobile Friendly"] = {
        Aimbot = { Enabled = true, Mode = "Only On Fire", Part = "Smart", Strength = 22, Humanize = 45, Sticky = true,
            FOV = 140, ShowFOV = true, WallCheck = true, MaxDistance = 300, Deadzone = 6 },
        Silent = { Enabled = false },
        Visual = { Enabled = true, Boxes = true, Names = true, Health = true, Distance = true,
            Chams = true, MaxDistance = 800 },
        Cross = { Enabled = true },
    },
    ["Visuals Only"] = {
        Aimbot = { Enabled = false },
        Silent = { Enabled = false },
        Combat = { Trigger = false },
        Visual = { Enabled = true, Boxes = true, Names = true, Health = true,
            Distance = true, HeldItem = true, Chams = true,
            VisCheck = true, MaxDistance = 2500 },
        Cross = { Enabled = true },
    },
    ["Minimal ESP"] = {
        Aimbot = { Enabled = false },
        Silent = { Enabled = false },
        Combat = { Trigger = false },
        Visual = { Enabled = true, Boxes = false, Names = true, Health = false, Distance = true, Chams = false, HeldItem = false, VisCheck = false, MaxDistance = 800 },
    },
    ["Police Watch"] = {
        Aimbot = { Enabled = false },
        Silent = { Enabled = false },
        Combat = { Trigger = false },
        Visual = { Enabled = false },
        Police = { ESP = true, Boxes = true, Names = true, Health = true, Distance = true, Chams = true,
            Hud = true, Alert = true, AlertRange = 150, AlertSound = true, MaxDistance = 2000 },
        Radar = { Enabled = true, OnlyPolice = true, Range = 250 },
    },
    ["Everything Off"] = {
        Aimbot = { Enabled = false },
        Silent = { Enabled = false },
        Combat = { Trigger = false },
        Gun = { NoRecoil = false, NoSpread = false, FastReload = false, FullAuto = false, RapidFire = false,
            InfAmmo = false },
        Hit = { Enabled = false },
        Visual = { Enabled = false },
        Police = { ESP = false, Hud = false, Alert = false, Spectate = false },
        Radar = { Enabled = false }, Target = { Enabled = false },
        Cross = { Enabled = false },
    },
}

AH.defaults = AH.capture()

function AH.builtinData(name)
    local data = AH.copy(AH.defaults)
    -- presets only change gameplay settings: keep the user's theme, hotkeys, colors, team/friend/whitelist choices
    data.Theme, data.Keys = nil, nil
    if data.Combat then
        data.Combat.TeamCheckAll, data.Combat.SkipFriends, data.Combat.Whitelist = nil, nil, nil
    end
    if data.Police then
        data.Police.TeamMode, data.Police.Keywords = nil, nil -- keep the user's police team choice
    end
    for _, tbl in pairs(data) do
        if type(tbl) == "table" then
            for k, v in pairs(tbl) do
                if type(v) == "table" and v.__c3 then tbl[k] = nil end
            end
        end
    end
    for sec, keys in pairs(AH.builtins[name] or {}) do
        data[sec] = data[sec] or {}
        for k, v in pairs(keys) do data[sec][k] = v end
    end
    return data
end

function AH.cleanName(s)
    s = tostring(s or ""):gsub("[^%w _%-]", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return string.sub(s, 1, 32)
end

function AH.isBuiltinName(name)
    if string.sub(name, 1, 1) == "_" then return true end
    for _, b in ipairs(AH.builtinOrder) do
        if string.lower(b) == string.lower(name) then return true end
    end
    return false
end

function AH.userPath(name)
    return AH.CFG_DIR .. "/" .. name .. ".json"
end

function AH.ensureDir()
    if not AH.hasFS then return false end
    pcall(function()
        if not isfolder("AngelHubPremium") then makefolder("AngelHubPremium") end
        if not isfolder(AH.CFG_DIR) then makefolder(AH.CFG_DIR) end
    end)
    local ok, exists = pcall(isfolder, AH.CFG_DIR)
    return ok and exists == true
end

function AH.userConfigNames()
    local seen, out = {}, {}
    if AH.hasFS and AH.ensureDir() then
        local ok, files = pcall(listfiles, AH.CFG_DIR)
        if ok and type(files) == "table" then
            for _, p in ipairs(files) do
                local n = tostring(p):match("([^/\\]+)%.json$")
                if n and string.sub(n, 1, 1) ~= "_" and not seen[n] then seen[n] = true table.insert(out, n) end
            end
        end
    end
    for n in pairs(AH.mem) do
        if string.sub(n, 1, 1) ~= "_" and not seen[n] then seen[n] = true table.insert(out, n) end
    end
    table.sort(out, function(a, b) return string.lower(a) < string.lower(b) end)
    return out
end

function AH.saveUser(name)
    local okE, json = pcall(function() return AH.Http:JSONEncode(AH.capture()) end)
    if not okE then return false, "could not encode settings" end
    if AH.hasFS and AH.ensureDir() then
        if pcall(writefile, AH.userPath(name), json) then
            AH.mem[name] = nil
            return true, "file"
        end
    end
    AH.mem[name] = json
    return true, "memory"
end

function AH.readUser(name)
    local json
    if AH.hasFS then
        local okF, exists = pcall(isfile, AH.userPath(name))
        if okF and exists then
            local okR, content = pcall(readfile, AH.userPath(name))
            if okR then json = content end
        end
    end
    json = json or AH.mem[name]
    if not json then return nil, "config not found" end
    local ok, data = pcall(function() return AH.Http:JSONDecode(json) end)
    if not ok or type(data) ~= "table" then return nil, "config file is corrupt" end
    return data
end

function AH.deleteUser(name)
    local removed = false
    if AH.hasFS and type(delfile) == "function" then
        local okF, exists = pcall(isfile, AH.userPath(name))
        if okF and exists then removed = pcall(delfile, AH.userPath(name)) end
    end
    if AH.mem[name] then
        AH.mem[name] = nil
        removed = true
    end
    return removed
end

function AH.buildLabels()
    local list, map = {}, {}
    for _, b in ipairs(AH.builtinOrder) do
        local label = "[Built-in] " .. b
        table.insert(list, label)
        map[label] = { builtin = true, name = b }
    end
    for _, n in ipairs(AH.userConfigNames()) do
        table.insert(list, n)
        map[n] = { builtin = false, name = n }
    end
    return list, map
end

AH.cfgList, AH.cfgMap = AH.buildLabels()
AH.cfgSelected = AH.cfgList[1]

function AH.cfgRefresh(select)
    AH.cfgList, AH.cfgMap = AH.buildLabels()
    if select and AH.cfgMap[select] then AH.cfgSelected = select end
    if not AH.cfgMap[AH.cfgSelected] then AH.cfgSelected = AH.cfgList[1] end
    if AH.cfgDropdown then
        pcall(function() AH.cfgDropdown:Refresh(AH.cfgList) end)
        pcall(function() AH.cfgDropdown:Select(AH.cfgSelected) end)
    end
end

function AH.mapFlag(flag, tbl, key)
    local rec = AH.els[flag]
    if rec then rec.bind = { tbl = tbl, key = key } end
end
AH.mapFlag("aim_enabled", S.Aimbot, "Enabled")
AH.mapFlag("aim_mode", S.Aimbot, "Mode")
AH.mapFlag("aim_key", S.Aimbot, "Key")
AH.mapFlag("silent_enabled", S.Silent, "Enabled")
AH.mapFlag("gun_rapid", S.Gun, "RapidFire")
AH.mapFlag("gun_ammo", S.Gun, "InfAmmo")
AH.mapFlag("combat_trigger", S.Combat, "Trigger")
AH.mapFlag("theme_accent", S.Theme, "Accent")

local function reportLoad(label, applied, skipped, failed)
    local msg = string.format("Loaded %s: %d settings applied", label, applied)
    if skipped > 0 then msg = msg .. string.format(", %d skipped (unknown or invalid)", skipped) end
    if failed > 0 then msg = msg .. string.format(". %d menu control(s) could not refresh their display, but the settings are active", failed) end
    if S.Safe.Enabled then msg = msg .. ". Safe Mode is ON: its caps and blocks still apply" end
    notify(msg .. ".", 9)
end

function AH.loadBuiltin(name)
    local applied, skipped, failed = AH.applyConfig(AH.builtinData(name))
    reportLoad(name, applied, skipped, failed)
end

-- Flips one master switch from a hotkey and keeps the menu toggle in sync.
function AH.flip(flag, tbl, key, label)
    local v = not tbl[key]
    tbl[key] = v
    local rec = AH.els[flag]
    if rec then
        AH.syncing = true
        pcall(function() rec.el:Set(v) end)
        AH.syncing = false
    end
    if tbl == S.Aimbot and not v then aimState.Player = nil end
    notify(label .. (v and " ON" or " OFF"), 1.5)
end

-- Panic: everything off in one press; the same key (or button) restores the previous combat/visual settings.
-- Misc tab features are switched off but are not restored.
function AH.panicToggle()
    if AH.panicSnap then
        local snap = AH.panicSnap
        AH.panicSnap = nil
        AH.applyConfig(snap)
        notify("Settings restored.", 3)
        return
    end
    AH.panicSnap = AH.capture()
    local data = AH.capture()
    local off = {
        Aimbot = { Enabled = false, ShowFOV = false }, Silent = { Enabled = false, ShowFOV = false },
        Combat = { Trigger = false },
        Gun = { NoRecoil = false, NoSpread = false, FastReload = false, FullAuto = false, RapidFire = false,
            InfAmmo = false },
        Hit = { Enabled = false }, Visual = { Enabled = false }, Cross = { Enabled = false },
        Police = { ESP = false, Hud = false, Alert = false, Spectate = false },
        Radar = { Enabled = false }, Target = { Enabled = false },
        Theme = { Watermark = false },
    }
    for sec, keys in pairs(off) do
        for k, v in pairs(keys) do data[sec][k] = v end
    end
    local miscUi = {}
    local function note(flag, wasOn) if wasOn then table.insert(miscUi, flag) end end
    note("misc_ws", S.Misc.WalkSpeed)
    note("misc_jp", S.Misc.JumpPower)
    note("misc_fov", S.Misc.FOV)
    note("misc_noclip", S.Misc.Noclip)
    note("misc_fly", S.Misc.Fly)
    note("misc_infjump", S.Misc.InfiniteJump)
    note("misc_rainbow", S.Misc.RainbowCar)
    note("misc_fullbright", S.Misc.Fullbright)
    note("misc_nofog", S.Misc.NoFog)
    note("misc_zoom", S.Misc.UnlockZoom)
    note("taser_on", S.Taser.Enabled)
    note("fine_on", S.Fine.Enabled)
    note("car_boost", S.Car.Boost)
    note("car_fly", S.Car.Fly)
    note("car_seatmax", S.Car.SeatMax)
    note("silent_log", S.Silent.LogRemotes)
    note("silent_redirect", S.Silent.RemoteRedirect)

    AH.applyConfig(data)
    S.Silent.LogRemotes, S.Silent.RemoteRedirect = false, false
    if S.Misc.WalkSpeed then setWalkSpeed(false) end
    if S.Misc.JumpPower then setJumpPower(false) end
    if S.Misc.FOV then setCameraFOV(false) end
    S.Misc.Noclip, S.Misc.InfiniteJump, S.Misc.RainbowCar = false, false, false
    S.Misc.Fly = false
    S.Misc.Fullbright, S.Misc.NoFog, S.Misc.UnlockZoom = false, false, false
    S.Taser.Enabled, S.Fine.Enabled = false, false
    S.Car.Boost, S.Car.Fly, S.Car.SeatMax = false, false, false
    AH.fineCapturing = false
    pcall(AH.taserCancel)
    pcall(AH.carSeatRestore)
    pcall(carRestore)
    AH.syncing = true
    for _, flag in ipairs(miscUi) do
        local rec = AH.els[flag]
        if rec then pcall(function() rec.el:Set(false) end) end
    end
    AH.syncing = false
    notify("PANIC: everything is off. Use the Panic key or button again to restore.", 5)
end

-- Remembers your settings between sessions (file API required).
function AH.autosave()
    if Unloaded or AH.panicSnap then return end
    pcall(AH.saveUser, "_last")
end

section(SetTab, "Hotkeys (PC only, ignored while typing)")
dropdown(SetTab, "key_aim", "Toggle Aimbot key", AH.keyNames, S.Keys.Aimbot, bind(S.Keys, "Aimbot"))
dropdown(SetTab, "key_esp", "Toggle ESP key", AH.keyNames, S.Keys.ESP, bind(S.Keys, "ESP"))
dropdown(SetTab, "key_panic", "Panic key (everything off, press again to restore)", AH.keyNames, S.Keys.Panic,
    bind(S.Keys, "Panic"))
toggle(SetTab, "cfg_autoload", "Remember my settings between sessions (autosave + autoload)", S.Theme.AutoLoad,
    bind(S.Theme, "AutoLoad"))
button(SetTab, "Panic now (everything off / restore)", function() AH.panicToggle() end)

section(SetTab, "Configs")
AH.cfgDropdown = dropdown(SetTab, "cfg_list", "Config List", AH.cfgList, AH.cfgSelected, function(label)
    AH.cfgSelected = label
end)
button(SetTab, "Load selected config", function()
    local rec = AH.cfgMap[AH.cfgSelected]
    if not rec then
        notify("Select a config first (try Refresh list).", 5)
        return
    end
    local data, err
    if rec.builtin then
        AH.loadBuiltin(rec.name)
        return
    else
        data, err = AH.readUser(rec.name)
    end
    if not data then
        notify("Could not load " .. rec.name .. ": " .. tostring(err), 6)
        return
    end
    local applied, skipped, failed = AH.applyConfig(data)
    reportLoad(rec.name, applied, skipped, failed)
end)
button(SetTab, "Refresh list", function()
    AH.cfgRefresh()
    notify(string.format("%d config(s) listed (%d built-in).", #AH.cfgList, #AH.builtinOrder), 4)
end)
input(SetTab, "cfg_name", "New config name (letters, numbers, space, - and _)", "my config", "", function(v)
    AH.cfgName = v
end)
button(SetTab, "Create config from current settings", function()
    local name = AH.cleanName(AH.cfgName)
    if name == "" then
        notify("Type a config name first.", 5)
        return
    end
    if AH.isBuiltinName(name) then
        notify("That name is reserved by a built-in config. Pick another name.", 6)
        return
    end
    local ok, where = AH.saveUser(name)
    if not ok then
        notify("Save failed: " .. tostring(where), 6)
        return
    end
    AH.cfgRefresh(name)
    if where == "file" then
        notify("Config saved: " .. AH.userPath(name) .. " (executor workspace).", 6)
    else
        notify("No file API here: config kept in memory for this session only.", 8)
    end
end)
button(SetTab, "Save current settings over selected config", function()
    local rec = AH.cfgMap[AH.cfgSelected]
    if not rec or rec.builtin then
        notify("Select one of your own configs (built-in ones cannot be overwritten).", 6)
        return
    end
    local ok, where = AH.saveUser(rec.name)
    notify(ok and ("Saved " .. rec.name .. (where == "memory" and " (memory only)." or ".")) or "Save failed.", 5)
end)
button(SetTab, "Delete selected config (press twice)", function()
    local rec = AH.cfgMap[AH.cfgSelected]
    if not rec then
        notify("Select a config first.", 4)
        return
    end
    if rec.builtin then
        notify("Built-in configs cannot be deleted.", 5)
        return
    end
    if AH.delArm ~= rec.name or os.clock() > AH.delUntil then
        AH.delArm, AH.delUntil = rec.name, os.clock() + 6
        notify("Press Delete again within 6 seconds to delete: " .. rec.name, 6)
        return
    end
    AH.delArm = nil
    notify(AH.deleteUser(rec.name) and ("Deleted " .. rec.name .. ".") or "Delete failed.", 5)
    AH.cfgRefresh()
end)
button(SetTab, "Reset all settings to default", function()
    local applied, skipped, failed = AH.applyConfig(AH.copy(AH.defaults))
    reportLoad("defaults", applied, skipped, failed)
end)

section(SetTab, "Share configs (Premium)")
button(SetTab, "Export current settings to clipboard (JSON)", function()
    local ok, json = pcall(function() return AH.Http:JSONEncode(AH.capture()) end)
    if not ok then
        notify("Export failed: could not encode the settings.", 6)
        return
    end
    print(json)
    if type(setclipboard) == "function" and pcall(setclipboard, json) then
        notify("Config JSON copied to the clipboard and printed.", 5)
    else
        notify("No clipboard API here: config JSON printed to the console.", 7)
    end
end)
input(SetTab, "cfg_import", "Paste config JSON here", "{...}", "", function(v) AH.importText = v end)
button(SetTab, "Import pasted config", function()
    local text = AH.importText
    if type(text) ~= "string" or #text < 2 then
        notify("Paste a config JSON into the box first.", 5)
        return
    end
    if #text > 100000 then
        notify("That config is too large.", 5)
        return
    end
    local ok, data = pcall(function() return AH.Http:JSONDecode(text) end)
    if not ok or type(data) ~= "table" then
        notify("That is not valid config JSON.", 6)
        return
    end
    local applied, skipped, failed = AH.applyConfig(data)
    reportLoad("pasted config", applied, skipped, failed)
end)

section(SetTab, "Diagnostics")
button(SetTab, "Run self test (prints + copies)", function()
    local text = table.concat(selfTestLines(), "\n")
    print(text)
    if type(setclipboard) == "function" then pcall(setclipboard, text) end
    notify("Self test printed to console" .. (type(setclipboard) == "function" and " and copied." or "."), 5)
end)

section(SetTab, "Script")
button(SetTab, "Unload AngelHub", Unload)

pcall(function() Window:SelectTab(1) end)

if #uiErrors > 0 then
    local report = table.concat(uiErrors, "\n")
    print("[AngelHub] " .. #uiErrors .. " UI element(s) failed to build:\n" .. report)
    if type(setclipboard) == "function" then pcall(setclipboard, report) end
    notify(string.format("%d menu element(s) failed to build (WindUI API mismatch). Details printed%s.", #uiErrors,
        type(setclipboard) == "function" and " and copied" or ""), 10)
end

if AH.hasFS and S.Theme.AutoLoad then
    local last = AH.readUser("_last")
    if last and not (type(last.Theme) == "table" and last.Theme.AutoLoad == false) then
        if type(last.Police) == "table" then last.Police.Spectate = false end -- never start spectating on load
        local applied = AH.applyConfig(last)
        notify(string.format("Restored your last session settings (%d values).", applied), 5)
    end
end
task.spawn(function()
    while not Unloaded do
        task.wait(60)
        AH.autosave()
    end
end)

notify("AngelHub | Premium loaded" .. (IS_MOBILE and " (mobile mode)." or "."))
notify("Join our Discord: " .. AH.DISCORD .. " (copy button in the AngelHub tab)", 10)
notify("Safe Mode is ON: it caps values and blocks Noclip, Inf Jump, Fly, Teleport, Rapid Fire, Inf Ammo, Triggerbot, Auto Taser, Speed Fine and the Car tab. Toggle in Settings.", 8)
if IS_MOBILE then
    notify("Mobile: aim point is the screen center. Aim Mode 'Auto' needs no button.", 7)
    notify("Mobile: the Police quick panel sits on the right edge. Drag its top bar to move it.", 7)
end
if not HAS_HOOK then
    notify("hookmetamethod/getnamecallmethod missing: Silent Aim and Remote Finder are unavailable.", 7)
end
