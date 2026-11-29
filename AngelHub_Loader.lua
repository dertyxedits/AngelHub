--[[
    AngelHub Loader  |  Game Selection Hub
    Shows a card-based game picker. Click a card → loads that game's script.
    Author: AngelHub Team
    Version: 1.0

    HOW TO ADD A NEW GAME:
      Add an entry to the GAMES table below.
      "url" is the raw loadstring URL for that game's script.
      "thumb" is a Roblox decal/image asset id (rbxassetid://...) used as the card thumbnail.
      Leave "thumb" as "" to show a placeholder.
]]

-- ============================================================ single-instance guard
local GENV = type(getgenv) == "function" and getgenv() or nil
if GENV and type(GENV.__AngelHubLoaderUnload) == "function" then
    pcall(GENV.__AngelHubLoaderUnload)
end

local cloneref = cloneref or function(o) return o end
local Players   = cloneref(game:GetService("Players"))
local CoreGui   = cloneref(game:GetService("CoreGui"))
local TweenSvc  = cloneref(game:GetService("TweenService"))
local UIS       = cloneref(game:GetService("UserInputService"))
local LP        = Players.LocalPlayer

-- ============================================================ game registry
-- To add more games fill in url and thumb. Leave url = "" for "coming soon".
local GAMES = {
    {
        name   = "San Diego RP",
        status = "Working",           -- "Working" | "Updating" | "Patched"
        thumb  = "rbxassetid://94651337834869",  -- replace with real decal id if you have one
        url    = "https://raw.githubusercontent.com/YOUR_REPO/main/AngelHub_v3_8_Free.lua",
        -- ↑ Replace with your actual raw URL that hosts the San Diego script.
        -- Example if self-hosted on GitHub:
        -- url = "https://raw.githubusercontent.com/YourUser/YourRepo/main/AngelHub_SanDiego.lua"
    },
    {
        name   = "More Coming Soon",
        status = "Soon",
        thumb  = "",
        url    = "",
    },
    {
        name   = "More Coming Soon",
        status = "Soon",
        thumb  = "",
        url    = "",
    },
    -- ===== TEMPLATE — copy this block to add a new game =====
    -- {
    --     name   = "My New Game",
    --     status = "Working",
    --     thumb  = "rbxassetid://XXXXXXXXXX",
    --     url    = "https://raw.githubusercontent.com/.../script.lua",
    -- },
}

-- ============================================================ colour palette
local COL = {
    BG         = Color3.fromRGB(18,  26,  36),
    PANEL      = Color3.fromRGB(24,  34,  48),
    CARD       = Color3.fromRGB(30,  42,  58),
    CARD_HOVER = Color3.fromRGB(36,  52,  72),
    ACCENT1    = Color3.fromRGB(0,  200, 220),
    ACCENT2    = Color3.fromRGB(0,  120, 200),
    TEXT       = Color3.fromRGB(230, 240, 255),
    SUBTEXT    = Color3.fromRGB(140, 160, 190),
    WORKING    = Color3.fromRGB(50,  210, 100),
    SOON       = Color3.fromRGB(90,  110, 140),
    UPDATING   = Color3.fromRGB(255, 180,  50),
    PATCHED    = Color3.fromRGB(255,  70,  70),
    BTN        = Color3.fromRGB(0,  180, 210),
    BTN_HOVER  = Color3.fromRGB(0,  150, 185),
    BORDER     = Color3.fromRGB(0,  180, 220),
    CLOSE_X    = Color3.fromRGB(220, 80,  80),
}

local function statusColor(s)
    if s == "Working"  then return COL.WORKING  end
    if s == "Soon"     then return COL.SOON      end
    if s == "Updating" then return COL.UPDATING  end
    if s == "Patched"  then return COL.PATCHED   end
    return COL.SUBTEXT
end

-- ============================================================ UI helpers
local function new(cls, props, children)
    local inst = Instance.new(cls)
    for k, v in pairs(props or {}) do
        inst[k] = v
    end
    for _, child in ipairs(children or {}) do
        child.Parent = inst
    end
    return inst
end

local function tween(inst, goal, t, style, dir)
    local info = TweenInfo.new(t or 0.18, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
    TweenSvc:Create(inst, info, goal):Play()
end

local function gradient(parent, c0, c1, rot)
    return new("UIGradient", { Color = ColorSequence.new(c0, c1), Rotation = rot or 90, Parent = parent })
end

local function corner(parent, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r or 8), Parent = parent })
end

local function stroke(parent, col, thick)
    return new("UIStroke", { Color = col or COL.BORDER, Thickness = thick or 1.5, Parent = parent })
end

local function shadow(parent)
    -- simple drop-shadow illusion via a slightly larger dark frame behind the element
    local sh = new("Frame", {
        Size            = UDim2.new(1, 10, 1, 10),
        Position        = UDim2.new(0, -5, 0, -5),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.65,
        ZIndex          = parent.ZIndex - 1,
        Parent          = parent.Parent,
    })
    corner(sh, 12)
    sh:SetAttribute("__shadow", true)
    return sh
end

-- ============================================================ destroy old GUI
pcall(function()
    local old = CoreGui:FindFirstChild("AngelHubLoader")
    if old then old:Destroy() end
end)

-- ============================================================ root ScreenGui
local gui = new("ScreenGui", {
    Name               = "AngelHubLoader",
    ResetOnSpawn       = false,
    ZIndexBehavior     = Enum.ZIndexBehavior.Sibling,
    DisplayOrder       = 999,
    IgnoreGuiInset     = true,
})
pcall(function() gui.Parent = CoreGui end)
pcall(function() if not gui.Parent then gui.Parent = LP.PlayerGui end end)

-- ============================================================ backdrop
local backdrop = new("Frame", {
    Size             = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(0, 10, 20),
    BackgroundTransparency = 0.3,
    ZIndex           = 1,
    Parent           = gui,
})

-- animated gradient bg
gradient(backdrop, Color3.fromRGB(0, 20, 40), Color3.fromRGB(0, 10, 25), 135)

-- ============================================================ window frame
local WIN_W, WIN_H = 860, 480
local window = new("Frame", {
    Name             = "Window",
    Size             = UDim2.fromOffset(WIN_W, WIN_H),
    Position         = UDim2.fromScale(0.5, 0.5),
    AnchorPoint      = Vector2.new(0.5, 0.5),
    BackgroundColor3 = COL.BG,
    ZIndex           = 2,
    Parent           = gui,
})
corner(window, 14)
stroke(window, COL.BORDER, 1.5)

-- glow border tween
local function glowPulse()
    local s = window:FindFirstChildOfClass("UIStroke")
    if not s then return end
    task.spawn(function()
        while window and window.Parent do
            tween(s, { Transparency = 0.4 }, 1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(1.2)
            tween(s, { Transparency = 0.0 }, 1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(1.2)
        end
    end)
end
glowPulse()

-- ============================================================ title bar
local titleBar = new("Frame", {
    Name             = "TitleBar",
    Size             = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = COL.PANEL,
    ZIndex           = 3,
    Parent           = window,
})
corner(titleBar, 14)

-- fix bottom corners of title bar (keep top radius only)
new("Frame", {
    Size             = UDim2.new(1, 0, 0, 14),
    Position         = UDim2.new(0, 0, 1, -14),
    BackgroundColor3 = COL.PANEL,
    ZIndex           = 3,
    Parent           = titleBar,
})

-- logo icon (wing) — simple SVG-ish frame cluster
local logoFrame = new("Frame", {
    Size             = UDim2.fromOffset(28, 28),
    Position         = UDim2.new(0, 14, 0.5, 0),
    AnchorPoint      = Vector2.new(0, 0.5),
    BackgroundTransparency = 1,
    ZIndex           = 4,
    Parent           = titleBar,
})
-- Use an ImageLabel for the logo if you have an asset, otherwise text fallback:
new("TextLabel", {
    Size             = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text             = "✦",
    TextColor3       = COL.ACCENT1,
    TextScaled       = true,
    Font             = Enum.Font.GothamBold,
    ZIndex           = 4,
    Parent           = logoFrame,
})

-- title text
new("TextLabel", {
    Name             = "Title",
    Size             = UDim2.new(1, -120, 1, 0),
    Position         = UDim2.fromOffset(50, 0),
    BackgroundTransparency = 1,
    Text             = "AngelHub",
    TextColor3       = COL.TEXT,
    TextSize         = 20,
    Font             = Enum.Font.GothamBold,
    TextXAlignment   = Enum.TextXAlignment.Left,
    ZIndex           = 4,
    Parent           = titleBar,
})

-- version badge
new("TextLabel", {
    Name             = "Version",
    Size             = UDim2.fromOffset(60, 20),
    Position         = UDim2.new(0, 128, 0.5, 0),
    AnchorPoint      = Vector2.new(0, 0.5),
    BackgroundColor3 = Color3.fromRGB(0, 70, 100),
    BackgroundTransparency = 0.3,
    Text             = "v1.0",
    TextColor3       = COL.ACCENT1,
    TextSize         = 11,
    Font             = Enum.Font.GothamMedium,
    ZIndex           = 4,
    Parent           = titleBar,
})
corner(titleBar:FindFirstChild("Version"), 6)

-- close button
local closeBtn = new("TextButton", {
    Name             = "Close",
    Size             = UDim2.fromOffset(28, 28),
    Position         = UDim2.new(1, -38, 0.5, 0),
    AnchorPoint      = Vector2.new(0, 0.5),
    BackgroundColor3 = Color3.fromRGB(50, 25, 25),
    BackgroundTransparency = 0.5,
    Text             = "✕",
    TextColor3       = COL.CLOSE_X,
    TextSize         = 14,
    Font             = Enum.Font.GothamBold,
    ZIndex           = 5,
    Parent           = titleBar,
})
corner(closeBtn, 7)

-- minimize button
local minBtn = new("TextButton", {
    Name             = "Minimize",
    Size             = UDim2.fromOffset(28, 28),
    Position         = UDim2.new(1, -72, 0.5, 0),
    AnchorPoint      = Vector2.new(0, 0.5),
    BackgroundColor3 = Color3.fromRGB(40, 50, 25),
    BackgroundTransparency = 0.5,
    Text             = "—",
    TextColor3       = Color3.fromRGB(180, 210, 80),
    TextSize         = 14,
    Font             = Enum.Font.GothamBold,
    ZIndex           = 5,
    Parent           = titleBar,
})
corner(minBtn, 7)

-- ============================================================ subtitle / tagline
new("TextLabel", {
    Name             = "Sub",
    Size             = UDim2.new(1, -20, 0, 24),
    Position         = UDim2.new(0, 10, 0, 50),
    BackgroundTransparency = 1,
    Text             = "Select a game to load your script",
    TextColor3       = COL.SUBTEXT,
    TextSize         = 13,
    Font             = Enum.Font.Gotham,
    TextXAlignment   = Enum.TextXAlignment.Left,
    ZIndex           = 3,
    Parent           = window,
})

-- ============================================================ cards container
local cardsFrame = new("ScrollingFrame", {
    Name                   = "Cards",
    Size                   = UDim2.new(1, -20, 1, -100),
    Position               = UDim2.new(0, 10, 0, 82),
    BackgroundTransparency = 1,
    ScrollBarThickness     = 4,
    ScrollBarImageColor3   = COL.ACCENT1,
    CanvasSize             = UDim2.new(0, 0, 0, 0),  -- auto below
    AutomaticCanvasSize    = Enum.AutomaticSize.X,
    ScrollingDirection     = Enum.ScrollingDirection.X,
    ZIndex                 = 3,
    Parent                 = window,
})

new("UIListLayout", {
    FillDirection  = Enum.FillDirection.Horizontal,
    SortOrder      = Enum.SortOrder.LayoutOrder,
    Padding        = UDim.new(0, 14),
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Parent         = cardsFrame,
})

new("UIPadding", {
    PaddingLeft  = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6),
    Parent       = cardsFrame,
})

-- ============================================================ status overlay (loading / error)
local statusOverlay = new("Frame", {
    Name                   = "StatusOverlay",
    Size                   = UDim2.fromScale(1, 1),
    BackgroundColor3       = Color3.fromRGB(0, 0, 0),
    BackgroundTransparency = 0.3,
    Visible                = false,
    ZIndex                 = 10,
    Parent                 = window,
})
corner(statusOverlay, 14)

local statusLabel = new("TextLabel", {
    Size                   = UDim2.new(1, -40, 0, 60),
    Position               = UDim2.new(0, 20, 0.5, -30),
    BackgroundTransparency = 1,
    Text                   = "Loading…",
    TextColor3             = COL.TEXT,
    TextSize               = 20,
    Font                   = Enum.Font.GothamBold,
    TextWrapped            = true,
    ZIndex                 = 11,
    Parent                 = statusOverlay,
})

local statusSub = new("TextLabel", {
    Size                   = UDim2.new(1, -40, 0, 40),
    Position               = UDim2.new(0, 20, 0.5, 30),
    BackgroundTransparency = 1,
    Text                   = "",
    TextColor3             = COL.SUBTEXT,
    TextSize               = 13,
    Font                   = Enum.Font.Gotham,
    TextWrapped            = true,
    ZIndex                 = 11,
    Parent                 = statusOverlay,
})

local function showStatus(main, sub)
    statusLabel.Text = main
    statusSub.Text   = sub or ""
    statusOverlay.Visible = true
end
local function hideStatus()
    statusOverlay.Visible = false
end

-- ============================================================ card builder
local CARD_W, CARD_H = 220, 340

local function buildCard(game_data, idx)
    local isSoon = game_data.url == "" or game_data.status == "Soon"

    local card = new("Frame", {
        Name             = "Card_" .. idx,
        Size             = UDim2.fromOffset(CARD_W, CARD_H),
        BackgroundColor3 = COL.CARD,
        LayoutOrder      = idx,
        ZIndex           = 4,
        Parent           = cardsFrame,
    })
    corner(card, 12)
    stroke(card, isSoon and Color3.fromRGB(50, 60, 75) or COL.BORDER, isSoon and 1 or 1.5)

    -- thumbnail area
    local thumb = new("Frame", {
        Name             = "Thumb",
        Size             = UDim2.new(1, 0, 0, 200),
        BackgroundColor3 = Color3.fromRGB(15, 22, 32),
        ZIndex           = 5,
        Parent           = card,
    })
    corner(thumb, 12)
    -- remove bottom corners of thumb
    new("Frame", {
        Size             = UDim2.new(1, 0, 0, 12),
        Position         = UDim2.new(0, 0, 1, -12),
        BackgroundColor3 = Color3.fromRGB(15, 22, 32),
        ZIndex           = 5,
        Parent           = thumb,
    })

    if isSoon then
        -- lock icon (text fallback)
        new("TextLabel", {
            Size                   = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text                   = "🔒",
            TextScaled             = true,
            Font                   = Enum.Font.GothamBold,
            TextColor3             = Color3.fromRGB(100, 115, 135),
            ZIndex                 = 6,
            Parent                 = thumb,
        })
    elseif game_data.thumb ~= "" then
        new("ImageLabel", {
            Size                   = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image                  = game_data.thumb,
            ScaleType              = Enum.ScaleType.Crop,
            ZIndex                 = 6,
            Parent                 = thumb,
        })
        -- gradient overlay on image bottom
        local grad = new("Frame", {
            Size             = UDim2.new(1, 0, 0.45, 0),
            Position         = UDim2.new(0, 0, 0.55, 0),
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            BackgroundTransparency = 0.0,
            ZIndex           = 7,
            Parent           = thumb,
        })
        gradient(grad, Color3.fromRGB(0,0,0), Color3.fromRGB(0,0,0), 0)
        local ug = grad:FindFirstChildOfClass("UIGradient")
        if ug then
            ug.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(1, 0),
            })
        end
    else
        -- placeholder gradient
        local pg = new("Frame", {
            Size             = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.fromRGB(20, 35, 55),
            ZIndex           = 6,
            Parent           = thumb,
        })
        corner(pg, 12)
        gradient(pg, Color3.fromRGB(0, 60, 100), Color3.fromRGB(0, 20, 40), 135)
        new("TextLabel", {
            Size                   = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text                   = game_data.name,
            TextColor3             = Color3.fromRGB(50, 80, 110),
            TextSize               = 15,
            Font                   = Enum.Font.GothamMedium,
            TextWrapped            = true,
            ZIndex                 = 7,
            Parent                 = pg,
        })
    end

    -- info area
    local info = new("Frame", {
        Name             = "Info",
        Size             = UDim2.new(1, 0, 1, -210),
        Position         = UDim2.new(0, 0, 0, 205),
        BackgroundTransparency = 1,
        ZIndex           = 5,
        Parent           = card,
    })

    -- game name
    new("TextLabel", {
        Size             = UDim2.new(1, -16, 0, 28),
        Position         = UDim2.new(0, 10, 0, 6),
        BackgroundTransparency = 1,
        Text             = game_data.name,
        TextColor3       = isSoon and COL.SUBTEXT or COL.TEXT,
        TextSize         = isSoon and 14 or 16,
        Font             = Enum.Font.GothamBold,
        TextXAlignment   = Enum.TextXAlignment.Left,
        TextWrapped      = true,
        ZIndex           = 6,
        Parent           = info,
    })

    -- status badge
    local badgeBg = new("Frame", {
        Size             = UDim2.fromOffset(80, 20),
        Position         = UDim2.new(0, 10, 0, 38),
        BackgroundColor3 = statusColor(game_data.status),
        BackgroundTransparency = 0.65,
        ZIndex           = 6,
        Parent           = info,
    })
    corner(badgeBg, 10)
    new("TextLabel", {
        Size             = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text             = (isSoon and "" or "● ") .. game_data.status,
        TextColor3       = statusColor(game_data.status),
        TextSize         = 11,
        Font             = Enum.Font.GothamMedium,
        ZIndex           = 7,
        Parent           = badgeBg,
    })

    -- load button (only if not soon)
    if not isSoon then
        local btn = new("TextButton", {
            Name             = "LoadBtn",
            Size             = UDim2.new(1, -20, 0, 38),
            Position         = UDim2.new(0, 10, 1, -50),
            BackgroundColor3 = COL.BTN,
            Text             = "Load Script",
            TextColor3       = Color3.fromRGB(255, 255, 255),
            TextSize         = 15,
            Font             = Enum.Font.GothamBold,
            ZIndex           = 6,
            Parent           = card,
        })
        corner(btn, 10)
        gradient(btn, COL.ACCENT1, COL.ACCENT2, 90)

        -- hover glow
        btn.MouseEnter:Connect(function()
            tween(btn, { BackgroundColor3 = COL.BTN_HOVER }, 0.15)
        end)
        btn.MouseLeave:Connect(function()
            tween(btn, { BackgroundColor3 = COL.BTN }, 0.15)
        end)

        btn.MouseButton1Click:Connect(function()
            if game_data.url == "" then
                showStatus("No URL configured", "Set the URL for " .. game_data.name .. " in the GAMES table.")
                task.delay(3, hideStatus)
                return
            end

            showStatus("Loading " .. game_data.name .. "…", game_data.url)

            task.spawn(function()
                local ok, result = pcall(function()
                    return game:HttpGet(game_data.url)
                end)
                if not ok then
                    showStatus("❌ Download failed", tostring(result):sub(1, 120))
                    task.delay(5, hideStatus)
                    return
                end

                local fn, err = loadstring(result)
                if not fn then
                    showStatus("❌ Parse error", tostring(err):sub(1, 120))
                    task.delay(5, hideStatus)
                    return
                end

                -- close the hub then run the script
                task.delay(0.5, function()
                    if gui and gui.Parent then gui:Destroy() end
                end)

                local runOk, runErr = pcall(fn)
                if not runOk then
                    -- hub already destroyed; notify via StarterGui fallback
                    local SG = game:GetService("StarterGui")
                    pcall(function()
                        SG:SetCore("SendNotification", {
                            Title    = "AngelHub",
                            Text     = "Script error: " .. tostring(runErr):sub(1, 80),
                            Duration = 8,
                        })
                    end)
                end
            end)
        end)
    end

    -- hover dim for soon cards
    if isSoon then
        card.BackgroundTransparency = 0.35
    end

    return card
end

-- build all cards
for i, g in ipairs(GAMES) do
    buildCard(g, i)
end

-- ============================================================ drag (title bar)
do
    local dragging, dragStart, startPos = false, nil, nil

    titleBar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            dragging  = true
            dragStart = inp.Position
            startPos  = window.Position
        end
    end)

    UIS.InputChanged:Connect(function(inp)
        if not dragging then return end
        if inp.UserInputType == Enum.UserInputType.MouseMovement
        or inp.UserInputType == Enum.UserInputType.Touch then
            local delta = inp.Position - dragStart
            window.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)

    UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

-- ============================================================ close / minimize
closeBtn.MouseButton1Click:Connect(function()
    tween(window, { Size = UDim2.fromOffset(WIN_W, 0), Position = UDim2.new(0.5, 0, 0.5, 0) }, 0.2)
    task.delay(0.22, function()
        if gui and gui.Parent then gui:Destroy() end
    end)
end)

local minimized = false
local contentFrame  -- everything below titleBar
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    if minimized then
        tween(window, { Size = UDim2.fromOffset(WIN_W, 44) }, 0.2)
        cardsFrame.Visible = false
        window:FindFirstChild("Sub").Visible = false
    else
        cardsFrame.Visible = true
        window:FindFirstChild("Sub").Visible = true
        tween(window, { Size = UDim2.fromOffset(WIN_W, WIN_H) }, 0.2)
    end
end)

-- ============================================================ open animation
window.Size = UDim2.fromOffset(0, 0)
tween(window, { Size = UDim2.fromOffset(WIN_W, WIN_H) }, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- ============================================================ unload hook
if GENV then
    GENV.__AngelHubLoaderUnload = function()
        pcall(function() gui:Destroy() end)
        GENV.__AngelHubLoaderUnload = nil
    end
end
