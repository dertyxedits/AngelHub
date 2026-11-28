--[[
    AngelHub v3.7  |  San Diego RP Border  |  WindUI edition
    Mobile + PC.  UI: WindUI (Footagesus).  ESP/FOV are plain GUI objects, so no Drawing library is needed.

    NOT TESTED IN A REAL EXECUTOR. Written without access to Roblox or an executor.
    WindUI calls are wrapped in pcall, so one API difference won't kill the rest of the script.
    Silent aim, gun mods, wanted detection and role detection are generic heuristics. Check the status labels.
]]

local VERSION     = "v3.7"
local DISCORD_URL = "https://discord.gg/d8gpXNGknP"
local WIND_URL    = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"

-- ============================================================ single instance / unload
local GENV = (type(getgenv) == "function" and getgenv()) or nil
if GENV and type(GENV.__AngelHubUnload) == "function" then pcall(GENV.__AngelHubUnload) end

-- ============================================================ key system
-- Quest-based free keys + permanent keys via Discord. Wrapped in do...end on purpose:
-- the script is at ~178 of Lua's 200 top-level locals, so the gate must not add any.
do
    local KEY_SERVER  = "https://YOUR-KEY-SERVER.example"  -- SET THIS: base URL of app.py, no trailing slash
    local UNSET       = "https://YOUR-KEY-SERVER.example"  -- leave as is (placeholder detector)
    local KEY_FILE    = "AngelHub_key.txt"
    local RECHECK_SEC = 600
    local QUEST_MAX   = 960

    local HS   = game:GetService("HttpService")
    local UIS  = game:GetService("UserInputService")
    local TS   = game:GetService("TweenService")
    local genv = (type(getgenv) == "function" and getgenv()) or nil
    if genv and genv.__AngelHubGate then return end   -- another key prompt is already open

    KEY_SERVER = KEY_SERVER:gsub("/+$", "")
    local configured = KEY_SERVER ~= UNSET and KEY_SERVER:find("^https?://") ~= nil
    -- OFFLINE MODE (used only while KEY_SERVER is unset): sha256 of every accepted key. No device lock, expiry read from the key.
    local OFFLINE_HASHES = {
        ["d45b9cb59c35931db65ce228c0cedc09513a5556970596da6b027160c90f589c"] = true,
        ["1a104817b0cc1c8980c3cabe54bbb3b4009c92673b2a0c1f8c59cd8e44355091"] = true,
        ["da61145642394a5b22d4b9350307f7b30d11bbece57bc31da3bc8397968c85fe"] = true,
        ["b61640167604a1f69b97d708632a6356146c45f15ff420929d5e51d21fe495ee"] = true,
        ["3c0d382396c1e89dd78633e30d570bd2c58ce9ab69457b6a59683715227b722d"] = true,
        ["7e678cdde353129efe747c8dc9c70b96732bddf9a73e9c03eedf47817f188e1b"] = true,
        ["ae21027443567c85eaf18eea68640ba439a95b6610785f3e09529f8e73102815"] = true,
        ["52cb8492c7baf55d5d9cce9b58007d84775b16f3a44ba4d4a3604f501aa25388"] = true,
        ["7d19f6a93202f431c225fe5039de4293350b24f2731ba3f3b72e0a21644e3c22"] = true,
        ["e42a2e5b3ee147bc5028522203614ebd23be37878d1736ff940719bb1c27a766"] = true,
    }
    local offline = not configured and next(OFFLINE_HASHES) ~= nil

    local function getHwid()
        local ok, id = pcall(function() return game:GetService("RbxAnalyticsService"):GetClientId() end)
        if not ok or type(id) ~= "string" then return nil end
        id = id:gsub("[^%w]", "")
        if #id < 8 or #id > 64 then return nil end
        return id
    end
    local hwid = getHwid()

    local function reqFn()
        return (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
            or (type(syn) == "table" and type(syn.request) == "function" and syn.request) or nil
    end
    local function httpGet(url)
        local req = reqFn()
        if req then
            local ok, res = pcall(req, { Url = url, Method = "GET" })
            if ok and type(res) == "table" and type(res.Body) == "string" then return res.Body end
            return nil, "request failed"
        end
        local ok, body = pcall(function() return game:HttpGet(url) end)
        if ok and type(body) == "string" then return body end
        return nil, "HttpGet failed"
    end
    local function getJson(url)
        local body, err = httpGet(url)
        if not body then return nil, err end
        local ok, data = pcall(function() return HS:JSONDecode(body) end)
        if not ok or type(data) ~= "table" then return nil, "bad server response" end
        return data
    end
    local function sha256hex(msg)
        local band, bxor, bnot, rr, rs = bit32.band, bit32.bxor, bit32.bnot, bit32.rrotate, bit32.rshift
        local P = 4294967296
        local primes, n = {}, 2
        while #primes < 64 do
            local isp = true
            for i = 1, #primes do
                local q = primes[i]
                if q * q > n then break end
                if n % q == 0 then isp = false break end
            end
            if isp then primes[#primes + 1] = n end
            n = n + 1
        end
        local K, H = {}, {}
        for i = 1, 64 do K[i] = math.floor((primes[i] ^ (1 / 3) % 1) * P) end
        for i = 1, 8 do H[i] = math.floor((primes[i] ^ (1 / 2) % 1) * P) end
        local len = #msg
        local bl = len * 8
        msg = msg .. "\128" .. string.rep("\0", (55 - len) % 64) .. "\0\0\0\0" ..
            string.char(rs(bl, 24) % 256, rs(bl, 16) % 256, rs(bl, 8) % 256, bl % 256)
        for chunk = 1, #msg, 64 do
            local w = {}
            for i = 1, 16 do
                local a, b, c, d = string.byte(msg, chunk + (i - 1) * 4, chunk + (i - 1) * 4 + 3)
                w[i] = ((a * 256 + b) * 256 + c) * 256 + d
            end
            for i = 17, 64 do
                local s0 = bxor(rr(w[i - 15], 7), rr(w[i - 15], 18), rs(w[i - 15], 3))
                local s1 = bxor(rr(w[i - 2], 17), rr(w[i - 2], 19), rs(w[i - 2], 10))
                w[i] = (w[i - 16] + s0 + w[i - 7] + s1) % P
            end
            local a, b, c, d, e, f, g, h = H[1], H[2], H[3], H[4], H[5], H[6], H[7], H[8]
            for i = 1, 64 do
                local S1 = bxor(rr(e, 6), rr(e, 11), rr(e, 25))
                local ch = bxor(band(e, f), band(bnot(e), g))
                local t1 = (h + S1 + ch + K[i] + w[i]) % P
                local S0 = bxor(rr(a, 2), rr(a, 13), rr(a, 22))
                local maj = bxor(band(a, b), band(a, c), band(b, c))
                local t2 = (S0 + maj) % P
                h = g g = f f = e e = (d + t1) % P d = c c = b b = a a = (t1 + t2) % P
            end
            H[1] = (H[1] + a) % P H[2] = (H[2] + b) % P H[3] = (H[3] + c) % P H[4] = (H[4] + d) % P
            H[5] = (H[5] + e) % P H[6] = (H[6] + f) % P H[7] = (H[7] + g) % P H[8] = (H[8] + h) % P
        end
        local out = {}
        for i = 1, 8 do out[i] = string.format("%08x", H[i]) end
        return table.concat(out)
    end

    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local function b64url(s)
        s = s:gsub("%-", "+"):gsub("_", "/")
        local map = {}
        for i = 1, 64 do map[B64:sub(i, i)] = i - 1 end
        local out, bits, nb = {}, 0, 0
        for ch in s:gmatch(".") do
            local v = map[ch]
            if v then
                bits = bits * 64 + v
                nb = nb + 6
                if nb >= 8 then
                    nb = nb - 8
                    out[#out + 1] = string.char(math.floor(bits / 2 ^ nb) % 256)
                    bits = bits % 2 ^ nb
                end
            end
        end
        return table.concat(out)
    end

    local function offlineCheck(key)
        if #key < 10 or #key > 600 then return "bad", "malformed key" end
        if not OFFLINE_HASHES[sha256hex(key)] then return "bad", "invalid key" end
        local p = key:match("^([^.]+)%.")
        local ok, data = pcall(function() return HS:JSONDecode(b64url(p or "")) end)
        if not ok or type(data) ~= "table" or type(data.e) ~= "number" then return "bad", "invalid key" end
        if data.e < os.time() then return "bad", "expired" end
        return "ok", data
    end

    -- returns "ok", data  |  "bad", reason (server rejected the key)  |  "error", reason (could not ask the server)
    local function check(key)
        if offline then return offlineCheck(key) end
        if not configured then return "error", "KEY_SERVER is not set in the script" end
        if not hwid then return "error", "cannot read hardware id on this executor" end
        if #key < 10 or #key > 600 then return "bad", "malformed key" end
        local data, err = getJson(KEY_SERVER .. "/verify?key=" .. HS:UrlEncode(key) .. "&hwid=" .. hwid)
        if not data then return "error", err end
        if data.ok == true then return "ok", data end
        return "bad", tostring(data.reason or "rejected")
    end

    local function clean(s) return (tostring(s or ""):gsub("%s+", "")) end
    local function readKey()
        if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
        local ok, v = pcall(function() return isfile(KEY_FILE) and readfile(KEY_FILE) or nil end)
        if ok and type(v) == "string" and v ~= "" then return clean(v) end
        return nil
    end
    local function saveKey(k) if type(writefile) == "function" then pcall(writefile, KEY_FILE, k) end end
    local function forgetKey()
        if type(isfile) == "function" and type(delfile) == "function" then
            pcall(function() if isfile(KEY_FILE) then delfile(KEY_FILE) end end)
        end
    end
    local function clip(s)
        local f = (type(setclipboard) == "function" and setclipboard) or (type(toclipboard) == "function" and toclipboard)
        if not f then return false end
        return (pcall(f, s))
    end
    local function fmtDur(s)
        s = math.max(0, math.floor(s))
        local d, h, m = math.floor(s / 86400), math.floor(s % 86400 / 3600), math.floor(s % 3600 / 60)
        if d > 0 then return d .. "d " .. h .. "h" end
        if h > 0 then return h .. "h " .. m .. "m" end
        return m .. "m " .. (s % 60) .. "s"
    end
    local function describe(d)
        local who = tostring(d.user or d.u or "user")
        local e = tonumber(d.exp or d.e)
        local kind = (who == "free") and "Free key" or ("Key: " .. who)
        if not e then return kind end
        local left = e - os.time()
        if left > 5 * 365 * 86400 then return kind .. "  |  permanent" end
        return kind .. "  |  expires in " .. fmtDur(left)
    end
    -- best effort: asks a running Discord desktop app to open the invite (executor-dependent, unverified)
    local function discordInvite()
        local code = DISCORD_URL:match("discord%.gg/([%w%-_]+)")
        local req = reqFn()
        if not code or not req then return false end
        local ok, res = pcall(req, { Url = "http://127.0.0.1:6463/rpc?v=1", Method = "POST",
            Headers = { ["Content-Type"] = "application/json", ["Origin"] = "https://discord.com" },
            Body = HS:JSONEncode({ cmd = "INVITE_BROWSER", args = { code = code }, nonce = HS:GenerateGUID(false) }) })
        return ok and type(res) == "table" and res.StatusCode == 200
    end

    local gui, activeKey, keyInfo
    local conns = {}
    local function runGate()
        if configured or offline then
            local saved = readKey()
            if saved then
                local res, info = check(saved)
                if res == "ok" then activeKey, keyInfo = saved, info return true end
            end
        end

        local state            -- nil = waiting, true = key accepted, false = closed
        local busy, questToken = false, nil
        local remember = true
        local WHITE  = Color3.new(1, 1, 1)
        local BG, PANEL, FIELD = Color3.fromRGB(16, 13, 26), Color3.fromRGB(26, 21, 42), Color3.fromRGB(34, 28, 54)
        local ACC, ACC2 = Color3.fromRGB(140, 60, 255), Color3.fromRGB(80, 130, 255)
        local GOOD, BAD, WARN = Color3.fromRGB(90, 225, 145), Color3.fromRGB(255, 100, 115), Color3.fromRGB(255, 205, 90)
        local MUTED = Color3.fromRGB(160, 155, 185)

        local function new(class, props, parent)
            local o = Instance.new(class)
            for k, v in pairs(props) do o[k] = v end
            o.Parent = parent
            return o
        end

        local parent
        if type(gethui) == "function" then local ok, h = pcall(gethui) if ok and h then parent = h end end
        if not parent then
            local ok, cg = pcall(function() return game:GetService("CoreGui") end)
            if ok and cg then
                local ok2 = pcall(function() local t = Instance.new("Folder") t.Parent = cg t:Destroy() end)
                if ok2 then parent = cg end
            end
        end
        parent = parent or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

        local nm = {}
        for i = 1, 10 do nm[i] = string.char(math.random(97, 122)) end
        gui = new("ScreenGui", { Name = table.concat(nm), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
        if type(syn) == "table" and syn.protect_gui then pcall(syn.protect_gui, gui) end
        gui.Parent = parent

        new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1), Active = true, ZIndex = 1 }, gui)

        local cam = game:GetService("Workspace").CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local W = math.clamp(vp.X - 24, 300, 420)
        local H = math.clamp(vp.Y - 24, 300, 462)

        local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 30),
            Size = UDim2.fromOffset(W, H), BackgroundColor3 = BG, BorderSizePixel = 0, ZIndex = 2 }, gui)
        new("UICorner", { CornerRadius = UDim.new(0, 14) }, box)
        new("UIStroke", { Color = ACC, Thickness = 1.5, Transparency = 0.15 }, box)
        pcall(function()
            TS:Create(box, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
        end)

        -- header (drag handle)
        local header = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), Active = true }, box)
        local title = new("TextLabel", { Text = "AngelHub", Font = Enum.Font.GothamBold, TextSize = 22, TextColor3 = WHITE,
            BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 6), Size = UDim2.fromOffset(160, 28),
            TextXAlignment = Enum.TextXAlignment.Left }, header)
        new("UIGradient", { Color = ColorSequence.new(ACC, ACC2) }, title)
        new("TextLabel", { Text = "Key System  |  " .. VERSION .. "  |  San Diego RP Border", Font = Enum.Font.Gotham, TextSize = 12,
            TextColor3 = MUTED, BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 34), Size = UDim2.new(1, -70, 0, 16),
            TextXAlignment = Enum.TextXAlignment.Left }, header)
        local line = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 57), Size = UDim2.new(1, 0, 0, 2) }, box)
        new("UIGradient", { Color = ColorSequence.new(ACC, ACC2) }, line)
        local closeBtn = new("TextButton", { Text = "X", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = WHITE,
            BackgroundColor3 = Color3.fromRGB(70, 32, 52), BorderSizePixel = 0, Position = UDim2.new(1, -44, 0, 14), Size = UDim2.fromOffset(30, 30) }, header)
        new("UICorner", { CornerRadius = UDim.new(0, 8) }, closeBtn)
        closeBtn.Activated:Connect(function() state = false end)

        local dragging, dragStart, startPos = false, nil, nil
        header.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging, dragStart, startPos = true, i.Position, box.Position
                i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
            end
        end)
        conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - dragStart
                box.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)

        local content = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
            ScrollBarImageColor3 = ACC, CanvasSize = UDim2.fromOffset(0, 404), ScrollingDirection = Enum.ScrollingDirection.Y,
            Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 1, -60) }, box)

        local function section(text, y)
            new("TextLabel", { Text = text, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = MUTED, BackgroundTransparency = 1,
                Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, 16), TextXAlignment = Enum.TextXAlignment.Left }, content)
        end
        local function btn(text, col, y, h, color, cb)
            local pos, size
            if col == 0 then pos, size = UDim2.new(0, 16, 0, y), UDim2.new(1, -32, 0, h)
            elseif col == 1 then pos, size = UDim2.new(0, 16, 0, y), UDim2.new(0.5, -20, 0, h)
            else pos, size = UDim2.new(0.5, 4, 0, y), UDim2.new(0.5, -20, 0, h) end
            local b = new("TextButton", { Text = text, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = WHITE,
                BackgroundColor3 = color, BorderSizePixel = 0, AutoButtonColor = true, Position = pos, Size = size }, content)
            new("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
            b.Activated:Connect(cb)
            return b
        end

        section("LICENSE KEY", 8)
        local input = new("TextBox", { Text = "", PlaceholderText = "Paste your key here", PlaceholderColor3 = Color3.fromRGB(110, 105, 135),
            Font = Enum.Font.Code, TextSize = 14, TextColor3 = WHITE, ClearTextOnFocus = false, TextWrapped = false,
            TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true, BackgroundColor3 = FIELD, BorderSizePixel = 0,
            Position = UDim2.new(0, 16, 0, 26), Size = UDim2.new(1, -32, 0, 42) }, content)
        new("UICorner", { CornerRadius = UDim.new(0, 10) }, input)
        new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, input)
        new("UIStroke", { Color = Color3.fromRGB(70, 58, 110), Thickness = 1 }, input)

        local panel = new("Frame", { BackgroundColor3 = PANEL, BorderSizePixel = 0, ClipsDescendants = true,
            Position = UDim2.new(0, 16, 0, 246), Size = UDim2.new(1, -32, 0, 104) }, content)
        new("UICorner", { CornerRadius = UDim.new(0, 10) }, panel)
        new("UIStroke", { Color = Color3.fromRGB(60, 50, 96), Thickness = 1 }, panel)
        local sTitle = new("TextLabel", { Text = "", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = WHITE, BackgroundTransparency = 1,
            Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left }, panel)
        local sBody = new("TextLabel", { Text = "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = MUTED, BackgroundTransparency = 1,
            TextWrapped = true, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 1, -36),
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, panel)
        local function setStatus(t, body, c)
            sTitle.Text = t
            sTitle.TextColor3 = c or WHITE
            sBody.Text = body or ""
        end

        local function submit()
            if busy then return end
            local key = clean(input.Text)
            if key == "" then setStatus("Enter a key first", "Paste your key above, or press Get Free Key.", BAD) return end
            busy = true
            setStatus("Checking key...", nil, WARN)
            task.spawn(function()
                local res, info = check(key)
                if res == "ok" then
                    activeKey, keyInfo = key, info
                    if remember then saveKey(key) end
                    setStatus("Access granted", describe(info), GOOD)
                    task.wait(1.2)
                    state = true
                elseif res == "bad" then
                    setStatus("Key rejected", tostring(info), BAD)
                else
                    setStatus("Could not check key", tostring(info), BAD)
                end
                busy = false
            end)
        end

        local getBtn
        local function stopQuest()
            questToken = nil
            if getBtn then getBtn.Text = "Get Free Key" end
        end
        local function startQuest()
            if questToken then stopQuest() setStatus("Quest cancelled", "Press Get Free Key to start again.", MUTED) return end
            if offline then setStatus("Free keys are not available", "Server mode is not set up in this build. Buy a key or ask the owner on Discord.", WARN) return end
            if not configured then setStatus("Server not set", "KEY_SERVER is not set in the script.", BAD) return end
            if not hwid then setStatus("Hardware id unavailable", "This executor cannot read the hardware id, so keys cannot be issued.", BAD) return end
            local token = {}
            questToken = token
            getBtn.Text = "Cancel Quest"
            setStatus("Creating your quest...", "Contacting the key server.", WARN)
            task.spawn(function()
                local data, err = getJson(KEY_SERVER .. "/api/new?hwid=" .. hwid)
                if questToken ~= token then return end
                if not data or data.ok ~= true or type(data.url) ~= "string" or type(data.sid) ~= "string" then
                    setStatus("Could not start the quest", tostring((data and data.reason) or err or "bad response"), BAD)
                    stopQuest()
                    return
                end
                local copied = clip(data.url)
                pcall(function() game:GetService("GuiService"):OpenBrowserWindow(data.url) end)   -- best effort, executor-dependent
                if not copied then input.Text = data.url end
                local t0 = os.clock()
                while questToken == token do
                    local el = os.clock() - t0
                    if el > QUEST_MAX then setStatus("Quest timed out", "Press Get Free Key to start again.", BAD) stopQuest() return end
                    setStatus("Complete the quest", (copied and "Link copied: open it in your browser and finish the steps.\n"
                        or "No clipboard here: the link is in the key box above, copy it and open it.\n")
                        .. "Waiting for your key...  " .. fmtDur(el), WARN)
                    local pd = getJson(KEY_SERVER .. "/api/poll?sid=" .. HS:UrlEncode(data.sid) .. "&hwid=" .. hwid)
                    if pd and questToken == token then
                        if pd.status == "ready" and type(pd.key) == "string" then
                            stopQuest()
                            input.Text = pd.key
                            submit()
                            return
                        elseif pd.status == "expired" or pd.ok == false then
                            setStatus("Quest expired", tostring(pd.reason or "Press Get Free Key to start again."), BAD)
                            stopQuest()
                            return
                        end
                    end
                    task.wait(3)
                end
            end)
        end

        btn("Redeem Key", 0, 76, 42, ACC, submit)
        section("GET ACCESS", 130)
        getBtn = btn("Get Free Key", 1, 148, 46, Color3.fromRGB(40, 150, 100), startQuest)
        btn("Buy Permanent Key", 2, 148, 46, Color3.fromRGB(200, 120, 30), function()
            local sent = discordInvite()
            local copied = clip(DISCORD_URL)
            setStatus("Buy a permanent key",
                "Join the Discord, open a ticket or DM the owner, and ask for a permanent key. Send your HWID (Copy HWID button).\n"
                .. (sent and "Invite sent to your Discord app." or copied and "Invite link copied." or DISCORD_URL), WARN)
        end)
        btn("Join Discord", 1, 202, 36, Color3.fromRGB(70, 80, 200), function()
            local sent = discordInvite()
            local copied = clip(DISCORD_URL)
            setStatus("Discord", sent and "Invite sent to your Discord app." or copied and "Invite link copied." or DISCORD_URL, MUTED)
        end)
        btn("Copy HWID", 2, 202, 36, Color3.fromRGB(60, 56, 100), function()
            if not hwid then setStatus("Hardware id unavailable", "This executor cannot read it.", BAD) return end
            setStatus("Hardware id", clip(hwid) and ("Copied: " .. hwid) or hwid, MUTED)
        end)

        new("TextLabel", { Text = "Remember key on this device", Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = MUTED,
            BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 360), Size = UDim2.new(1, -110, 0, 28),
            TextXAlignment = Enum.TextXAlignment.Left }, content)
        local pill = new("TextButton", { Text = "ON", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
            BackgroundColor3 = Color3.fromRGB(40, 150, 100), BorderSizePixel = 0, Position = UDim2.new(1, -76, 0, 360), Size = UDim2.fromOffset(60, 28) }, content)
        new("UICorner", { CornerRadius = UDim.new(0, 14) }, pill)
        pill.Activated:Connect(function()
            remember = not remember
            pill.Text = remember and "ON" or "OFF"
            pill.BackgroundColor3 = remember and Color3.fromRGB(40, 150, 100) or Color3.fromRGB(80, 60, 80)
            if not remember then forgetKey() end
        end)

        input.FocusLost:Connect(function(enter) if enter then submit() end end)

        if offline then setStatus("Offline mode", "Enter a key from the owner, or buy a permanent key on Discord.", MUTED)
        elseif not configured then setStatus("Server not set", "KEY_SERVER is not set in the script.", BAD)
        else setStatus("Welcome", "Get a free 24h key by completing a quest, or buy a permanent key.", MUTED) end

        while state == nil do task.wait(0.1) end
        questToken = nil
        return state == true
    end

    if genv then genv.__AngelHubGate = true end
    local okRun, passed = pcall(runGate)
    if genv then genv.__AngelHubGate = nil end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    if gui then pcall(function() gui:Destroy() end) end
    if not okRun then warn("[AngelHub] key gate error: " .. tostring(passed)) return end
    if not passed then return end

    -- hand the license details to the main UI (Settings tab)
    if genv and keyInfo and activeKey then
        genv.__AngelHubKeyInfo = { user = tostring(keyInfo.user or keyInfo.u or "user"), exp = tonumber(keyInfo.exp or keyInfo.e),
            key = activeKey:sub(1, 6) .. "..." .. activeKey:sub(-4) }
    end

    -- periodic re-check: if the server says the key is no longer valid, unload the script
    if genv and activeKey then
        local token = {}
        genv.__AngelHubGateToken = token
        task.spawn(function()
            while true do
                task.wait(RECHECK_SEC)
                if genv.__AngelHubGateToken ~= token or type(genv.__AngelHubUnload) ~= "function" then return end
                local res, info = check(activeKey)
                if res == "bad" then
                    pcall(function()
                        game:GetService("StarterGui"):SetCore("SendNotification",
                            { Title = "AngelHub", Text = "Key no longer valid: " .. tostring(info), Duration = 8 })
                    end)
                    pcall(genv.__AngelHubUnload)
                    return
                end
            end
        end)
    end
end


local cloneref = cloneref or function(o) return o end
local function svc(n) local ok, s = pcall(function() return cloneref(game:GetService(n)) end) return ok and s or nil end

local Players, RunService, UIS = svc("Players"), svc("RunService"), svc("UserInputService")
local Lighting, CoreGui, StarterGui = svc("Lighting"), svc("CoreGui"), svc("StarterGui")
local PPS, Teams, Workspace = svc("ProximityPromptService"), svc("Teams"), svc("Workspace")
local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local IS_MOBILE = UIS.TouchEnabled and not UIS.KeyboardEnabled and not UIS.MouseEnabled

local connections, cleanups = {}, {}
local function conn(c) connections[#connections + 1] = c return c end
local function onUnload(f) cleanups[#cleanups + 1] = f end

local function rnd(n) local t = {} for i = 1, n do t[i] = string.char(math.random(97, 122)) end return table.concat(t) end

-- ============================================================ config
local cfg = {
    Aimbot = false, AimMode = "Hold", AimFOV = 150, AimSmooth = 35, AimPart = "Head",
    DrawFOV = true, FillFOV = false, WallCheck = true, TeamCheck = true, Prediction = false, PredictMs = 100,
    TargetFilter = "All",
    Silent = false, SilentFOV = 120, SilentPart = "Head", SilentHit = 100, SilentDrawFOV = false, SilentMethod = "All", HookCompat = true, SilentNeedTool = true, SnapMs = 120,
    NoRecoil = false, NoSpread = false, InfAmmo = false,

    ESP = false, ESPBox = true, ESPName = true, ESPHealth = true, ESPDist = true, ESPTracer = false,
    ESPSkeleton = false, ESPChams = false, ESPFailsafe = true, ESPMaxDist = 1500,
    ShowCops = true, ShowCriminals = true, ShowOthers = true, WantedTag = true, ShowStars = true, Radar = false, RadarRange = 200,

    Noclip = false, Speed = false, SpeedMode = "WalkSpeed", SpeedVal = 40,
    Jump = false, JumpVal = 80, InfJump = false,
    Fly = false, FlySpeed = 60, AntiRagdoll = false, AntiAFK = true, Spin = false, SpinSpeed = 20,

    Fullbright = false, NoFog = false, TimeOfDay = "Default",

    VehicleBoost = false, VehicleSpeed = 120, AntiFlip = false,
    CopAlert = false, CopAlertDist = 80, InstantPrompts = false, AutoArrest = false,
    AutoTaser = false, TaserFilter = "Criminals", TaserFOV = 250, TaserRange = 60, TaserDelayDs = 7,
    FarmOn = false, FarmCatDia = true, FarmCatCash = true, FarmCatCrate = false, FarmCatCustom = false,
    FarmKwDia = "diamond, gem, crystal, ruby, emerald", FarmKwCash = "cash, money, coin, dollar, loot, atm, register",
    FarmKwCrate = "crate, package, parcel, supply", FarmKwCustom = "",
    FarmMode = "Tween", FarmSpeed = 60, FarmRange = 800, FarmRevisit = 30, FarmDelayDs = 3, FarmScanSec = 6, FarmPromptMode = "Fire",
    FarmPauseCop = false, FarmCopDist = 60, AutoCollect = false, CollectRange = 15, FarmHUD = true,
    Route = {}, RouteOn = false, RouteInteract = true, RouteWaitDs = 5, RouteLoop = true,
    Notifs = true, Theme = "AH Purple", NotifDur = 3, MenuKey = "RightShift", PanicKey = false,
    AimPriority = "Closest to crosshair", AimMaxDist = 0, Trigger = false, TriggerFOV = 12, TriggerDelayMs = 120,
    ColCop = { 70, 140, 255 }, ColCrim = { 255, 70, 70 }, ColOther = { 235, 235, 235 }, ColWanted = { 255, 200, 0 },
    ESPTool = false, ChamsFill = 55,
    Waypoints = {}, WpSlot = "1",
    AntiVoid = false, BHop = false, FreezeSelf = false, FirstPerson = false,
    ClockOn = false, ClockVal = 14, FpsCapOn = false, FpsCap = 120, AutoRejoin = false,
    StatsFPS = true, StatsPing = true, StatsPlayers = true, StatsMark = true, StatsPos = "Top right", StatsScale = 100, CrossDot = false,
    Crosshair = false, CrossSize = 10, CrossGap = 4, CrossThick = 2, CrossColor = { 255, 255, 255 },
    StatsHUD = false, FOVOn = false, FOVVal = 90, ZoomUnlock = false, GravityOn = false, GravityVal = 196, ClickTP = false,

    MobileHUD = IS_MOBILE, HudPos = {}, HudEditUI = false,
    AimFOVColor = { 140, 60, 255 }, AimFillColor = { 140, 60, 255 }, AimFillTrans = 85,
    SilentFOVColor = { 255, 90, 90 }, SilentFillColor = { 255, 90, 90 }, SilentFillTrans = 90, SilentFill = false,
    TeamRoles = {},
}
local CFG_FILE = "AngelHub_v33.json"

-- ============================================================ helpers
local G_WIND, G_ERR_SHOWN
local function notify(title, content, dur, force)
    if cfg.Notifs == false and not force then return end
    if G_WIND and G_WIND.Notify then
        pcall(function() G_WIND:Notify({ Title = title, Content = content, Duration = (dur and dur > 5) and dur or cfg.NotifDur }) end)
    else
        pcall(function() StarterGui:SetCore("SendNotification", { Title = title, Text = content, Duration = (dur and dur > 5) and dur or cfg.NotifDur }) end)
    end
end

local function copyText(s)
    local fns = { setclipboard, toclipboard, set_clipboard, (type(Clipboard) == "table" and Clipboard.set) or nil }
    for _, f in pairs(fns) do
        if type(f) == "function" then
            local ok = pcall(f, s)
            if ok then return true end
        end
    end
    return false
end

local function char() return LP.Character end
local function hum() local c = LP.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function root() local c = LP.Character return c and c:FindFirstChild("HumanoidRootPart") end

local function alive(p)
    local c = p.Character
    if not c then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return c, h, r end
    return nil
end

-- ============================================================ roles / wanted
local teamRole
do
local COP_LONG  = { "police", "sheriff", "patrol", "trooper", "deputy", "officer", "border", "military", "marine", "army", "guard", "security", "enforcement", "swat", "customs" }
local COP_WORD  = { cop = true, cbp = true, ice = true, fbi = true, dea = true, atf = true, lapd = true, sdpd = true, usbp = true }
local CRIM_LONG = { "criminal", "cartel", "gang", "mafia", "smuggler", "thief", "robber", "outlaw", "inmate", "prisoner", "convict", "felon", "bandit", "terror", "suspect", "wanted" }
local CRIM_WORD = { mob = true }

local function words(s) local t = {} for w in string.gmatch(string.lower(s), "%a+") do t[w] = true end return t end

function teamRole(name)
    local m = cfg.TeamRoles[name]
    if m and m ~= "Auto" then return m end
    local low, w = string.lower(name), words(name)
    for _, k in ipairs(CRIM_LONG) do if string.find(low, k, 1, true) then return "Criminal" end end
    for k in pairs(CRIM_WORD) do if w[k] then return "Criminal" end end
    for _, k in ipairs(COP_LONG) do if string.find(low, k, 1, true) then return "Cop" end end
    for k in pairs(COP_WORD) do if w[k] then return "Cop" end end
    return "Other"
end

end

local function roleOf(p)
    local t = p.Team
    if not t then return "Other" end
    return teamRole(t.Name)
end

local WANT_KEYS = { "wanted", "bounty", "crime", "heat", "star" }
local wantedCache = {}
local function matchesWanted(name) local l = string.lower(name) for _, k in ipairs(WANT_KEYS) do if string.find(l, k, 1, true) then return true end end return false end

-- returns wanted (bool), stars (number or nil). Stat names in this game are unknown: this scans
-- leaderstats, direct value objects and attributes of the player and the character for names that contain
-- wanted / bounty / crime / heat / star. A stat whose name contains "star" is used as the star count.
local function wantedInfo(p)
    local now = os.clock()
    local c = wantedCache[p]
    if c and now - c.t < 0.5 then return c.v, c.n end
    local v, n = false, nil
    local function numOf(val)
        if type(val) == "number" then return val end
        if type(val) == "string" then return tonumber(string.match(val, "%d+")) end
        return nil
    end
    local function check(name, val)
        if not matchesWanted(name) then return end
        if val == nil or val == false or val == 0 or val == "" then return end
        if type(val) == "string" then
            local l = string.lower(val)
            if l == "none" or l == "no" or l == "false" or l == "0" then return end
        end
        local num = numOf(val)
        if num == 0 then return end
        v = true
        local low = string.lower(name)
        local isStar = string.find(low, "star", 1, true) ~= nil
        if num and num > 0 and num <= 10 and (isStar or string.find(low, "wanted", 1, true) or string.find(low, "level", 1, true)) then
            if isStar or n == nil then n = num end
        end
    end
    local function scanValues(container)
        if not container then return end
        for _, x in ipairs(container:GetChildren()) do
            pcall(function() if x:IsA("ValueBase") then check(x.Name, x.Value) end end)
        end
    end
    pcall(function() scanValues(p:FindFirstChild("leaderstats")) end)
    pcall(function() scanValues(p) end)
    pcall(function() scanValues(p.Character) end)
    pcall(function() for k, val in pairs(p:GetAttributes()) do check(k, val) end end)
    pcall(function() if p.Character then for k, val in pairs(p.Character:GetAttributes()) do check(k, val) end end end)
    wantedCache[p] = { t = now, v = v, n = n }
    return v, n
end

local function isWanted(p) local v = wantedInfo(p) return v end

local function dumpPlayer(p)
    local parts = {}
    pcall(function()
        parts[#parts + 1] = p.Name .. " team=" .. tostring(p.Team and p.Team.Name)
        local ls = p:FindFirstChild("leaderstats")
        if ls then for _, x in ipairs(ls:GetChildren()) do if x:IsA("ValueBase") then parts[#parts + 1] = "ls." .. x.Name .. "=" .. tostring(x.Value) end end end
        for _, x in ipairs(p:GetChildren()) do if x:IsA("ValueBase") then parts[#parts + 1] = "val." .. x.Name .. "=" .. tostring(x.Value) end end
        for k, val in pairs(p:GetAttributes()) do parts[#parts + 1] = "attr." .. k .. "=" .. tostring(val) end
        if p.Character then for k, val in pairs(p.Character:GetAttributes()) do parts[#parts + 1] = "char." .. k .. "=" .. tostring(val) end end
    end)
    local wv, wn = wantedInfo(p)
    parts[#parts + 1] = "=> wantedInfo: wanted=" .. tostring(wv) .. " stars=" .. tostring(wn)
    return table.concat(parts, " | ")
end

local function passesFilter(p, f)
    if f == "All" then return true end
    if f == "Wanted" then return isWanted(p) end
    if f == "Cops" then return roleOf(p) == "Cop" end
    if f == "Criminals" then return roleOf(p) == "Criminal" end
    return true
end

-- ============================================================ targeting
local function fovCenter()
    if IS_MOBILE then return Camera.ViewportSize / 2 end
    return UIS:GetMouseLocation()
end

local function resolvePart(c, mode)
    if mode == "Head" then return c:FindFirstChild("Head") end
    if mode == "Torso" then return c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") end
    if mode == "Root" then return c:FindFirstChild("HumanoidRootPart") end
    return c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function visible(part, tchar)
    local origin = Camera.CFrame.Position
    local ignore = { LP.Character, Camera }
    for _ = 1, 4 do
        rayParams.FilterDescendantsInstances = ignore
        local res = Workspace:Raycast(origin, part.Position - origin, rayParams)
        if not res then return true end
        local h = res.Instance
        if h:IsDescendantOf(tchar) then return true end
        if h.Transparency >= 0.9 or not h.CanCollide then ignore[#ignore + 1] = h else return false end
    end
    return false
end

local function aimPos(part)
    local p = part.Position
    if cfg.Prediction then p = p + part.AssemblyLinearVelocity * (cfg.PredictMs / 1000) end
    return p
end

local function pickTarget(fov, partMode, wall, filter, maxDist)
    local center = fovCenter()
    maxDist = maxDist or ((cfg.AimMaxDist or 0) > 0 and cfg.AimMaxDist or nil)
    local myRoot = maxDist and root() or nil
    local cands = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and not (cfg.TeamCheck and LP.Team ~= nil and p.Team == LP.Team) and passesFilter(p, filter or cfg.TargetFilter) then
            local c, hh = alive(p)
            if c then
                local part = resolvePart(c, partMode)
                if part and maxDist and (not myRoot or (part.Position - myRoot.Position).Magnitude > maxDist) then part = nil end
                if part then
                    local v, on = Camera:WorldToViewportPoint(part.Position)
                    if on then
                        local d = (Vector2.new(v.X, v.Y) - Vector2.new(center.X, center.Y)).Magnitude
                        if d <= fov then cands[#cands + 1] = { d = d, part = part, char = c, plr = p, dist = (part.Position - Camera.CFrame.Position).Magnitude, hp = hh and hh.Health or 100 } end
                    end
                end
            end
        end
    end
    local pr = cfg.AimPriority
    if pr == "Closest to you" then table.sort(cands, function(a, b) return a.dist < b.dist end)
    elseif pr == "Lowest health" then table.sort(cands, function(a, b) return a.hp < b.hp end)
    else table.sort(cands, function(a, b) return a.d < b.d end) end
    for _, t in ipairs(cands) do
        if not wall or visible(t.part, t.char) then return t end
    end
    return nil
end

-- ============================================================ overlay (GUI only, no Drawing)
local function guiParent()
    if type(gethui) == "function" then local ok, h = pcall(gethui) if ok and h then return h end end
    if CoreGui then
        local ok = pcall(function() local t = Instance.new("Folder") t.Parent = CoreGui t:Destroy() end)
        if ok then return CoreGui end
    end
    return LP:WaitForChild("PlayerGui")
end
local GUI_PARENT = guiParent()

local overlay = Instance.new("ScreenGui")
overlay.Name = rnd(10); overlay.ResetOnSpawn = false; overlay.IgnoreGuiInset = true
overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; overlay.DisplayOrder = 20
if type(syn) == "table" and syn.protect_gui then pcall(syn.protect_gui, overlay) end
overlay.Parent = GUI_PARENT
onUnload(function() overlay:Destroy() end)

local ACCENT = Color3.fromRGB(140, 60, 255)
local accentStrokes = {}
local function applyAccent(c) for _, st in ipairs(accentStrokes) do st.Color = c end end
local function C3(t) return Color3.fromRGB(t[1], t[2], t[3]) end
local COLORS = { Cop = Color3.fromRGB(70, 140, 255), Criminal = Color3.fromRGB(255, 70, 70), Other = Color3.fromRGB(235, 235, 235), Wanted = Color3.fromRGB(255, 200, 0) }

local function mkFrame(parent, name)
    local f = Instance.new("Frame")
    f.Name = name or "f"; f.BackgroundTransparency = 1; f.BorderSizePixel = 0; f.Visible = false
    f.Parent = parent
    return f
end
local function mkText(parent, size)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1; t.Font = Enum.Font.GothamBold; t.TextSize = size or 13
    t.TextStrokeTransparency = 0.3; t.Visible = false; t.Size = UDim2.fromOffset(160, 14)
    t.AnchorPoint = Vector2.new(0.5, 0); t.Text = ""
    t.Parent = parent
    return t
end
local function mkLine(parent)
    local f = Instance.new("Frame")
    f.BorderSizePixel = 0; f.AnchorPoint = Vector2.new(0.5, 0.5); f.Visible = false
    f.Parent = parent
    return f
end
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local function setLine(f, x1, y1, x2, y2, th, col)
    local dx, dy = x2 - x1, y2 - y1
    f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), th)
    f.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
    f.Rotation = math.deg(atan2(dy, dx))
    f.BackgroundColor3 = col
    f.Visible = true
end

-- FOV circles
local function mkCircle(color)
    local f = Instance.new("Frame")
    f.AnchorPoint = Vector2.new(0.5, 0.5); f.BackgroundColor3 = color; f.BackgroundTransparency = 1
    f.BorderSizePixel = 0; f.Visible = false; f.Parent = overlay
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = f
    local s = Instance.new("UIStroke") s.Color = color s.Thickness = 1.5 s.Parent = f
    return f, s
end
local aimCircle, aimStroke = mkCircle(ACCENT)
local silentCircle, silentStroke = mkCircle(Color3.fromRGB(255, 90, 90))

-- Cop alert label
local alertLabel = mkText(overlay, 18)
alertLabel.AnchorPoint = Vector2.new(0.5, 0); alertLabel.Position = UDim2.new(0.5, 0, 0, 40)
alertLabel.Size = UDim2.fromOffset(300, 24); alertLabel.TextColor3 = COLORS.Cop

-- radar
local radar = Instance.new("Frame")
radar.Size = UDim2.fromOffset(130, 130); radar.Position = UDim2.fromOffset(12, 90)
radar.BackgroundColor3 = Color3.fromRGB(10, 8, 20); radar.BackgroundTransparency = 0.25; radar.Visible = false
radar.Parent = overlay
do
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = radar
    local s = Instance.new("UIStroke") s.Color = ACCENT s.Thickness = 1.5 s.Parent = radar accentStrokes[#accentStrokes + 1] = s
    local me = Instance.new("Frame") me.Size = UDim2.fromOffset(6, 6) me.AnchorPoint = Vector2.new(0.5, 0.5)
    me.Position = UDim2.fromScale(0.5, 0.5) me.BackgroundColor3 = Color3.new(1, 1, 1) me.BorderSizePixel = 0 me.Parent = radar
end
local radarDots = {}

-- mobile HUD buttons (hold AIM, fly up/down). Small, on the left, draggable via Settings > Edit HUD.
local hud = { aimHeld = false, up = false, down = false }
local hudEdit = false
local hudBtns = {}
local hudDrag = nil
local function hudDefault(i) local vs = Camera.ViewportSize return Vector2.new(46, vs.Y * (0.34 + 0.12 * i)) end
local function placeHud()
    for _, hb in ipairs(hudBtns) do
        local pp = cfg.HudPos[hb.key]
        local v = pp and Vector2.new(pp[1], pp[2]) or hudDefault(hb.idx)
        hb.b.Position = UDim2.fromOffset(v.X, v.Y)
    end
end
local function isPress(i) return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 end
local function mkHudButton(text, key, idx)
    local b = Instance.new("TextButton")
    b.Text = text; b.Size = UDim2.fromOffset(50, 50); b.AnchorPoint = Vector2.new(0.5, 0.5)
    b.BackgroundColor3 = Color3.fromRGB(25, 18, 45); b.BackgroundTransparency = 0.3
    b.TextColor3 = Color3.new(1, 1, 1); b.Font = Enum.Font.GothamBold; b.TextSize = 14
    b.AutoButtonColor = false; b.Visible = false; b.Parent = overlay
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = b
    local st = Instance.new("UIStroke") st.Color = ACCENT st.Thickness = 2 st.Parent = b
    accentStrokes[#accentStrokes + 1] = st
    hudBtns[#hudBtns + 1] = { b = b, key = key, idx = idx }
    conn(b.InputBegan:Connect(function(i)
        if isPress(i) then
            if hudEdit then
                hudDrag = { b = b, key = key, start = Vector2.new(i.Position.X, i.Position.Y), pos = Vector2.new(b.Position.X.Offset, b.Position.Y.Offset), input = i }
            else hud[key] = true end
        end
    end))
    conn(b.InputEnded:Connect(function(i) if isPress(i) then hud[key] = false end end))
    return b
end
conn(UIS.InputChanged:Connect(function(i)
    if hudDrag and (i == hudDrag.input or i.UserInputType == Enum.UserInputType.MouseMovement) then
        local v = hudDrag.pos + (Vector2.new(i.Position.X, i.Position.Y) - hudDrag.start)
        local vs = Camera.ViewportSize
        v = Vector2.new(math.clamp(v.X, 25, vs.X - 25), math.clamp(v.Y, 25, vs.Y - 25))
        hudDrag.b.Position = UDim2.fromOffset(v.X, v.Y)
        cfg.HudPos[hudDrag.key] = { v.X, v.Y }
    end
end))
conn(UIS.InputEnded:Connect(function(i) if isPress(i) then hudDrag = nil end end))
local btnAim  = mkHudButton("AIM", "aimHeld", 0)
local btnUp   = mkHudButton("UP", "up", 1)
local btnDown = mkHudButton("DOWN", "down", 2)
placeHud()

-- ============================================================ ESP
local esp = {}
local SKEL_R15 = { { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" }, { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" }, { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" }, { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" } }
local SKEL_R6 = { { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" } }

local function newESP()
    local o = {}
    o.box = mkFrame(overlay, "b")
    local st = Instance.new("UIStroke") st.Thickness = 1.5 st.Parent = o.box o.stroke = st
    o.name = mkText(overlay, 13); o.dist = mkText(overlay, 11); o.tag = mkText(overlay, 12)
    o.hpBack = mkFrame(overlay, "hb"); o.hpBack.BackgroundColor3 = Color3.fromRGB(20, 20, 20); o.hpBack.BackgroundTransparency = 0.2
    o.hp = mkFrame(overlay, "h"); o.hp.BackgroundTransparency = 0
    o.tracer = mkLine(overlay)
    o.skel = {}
    return o
end
local function hideESP(o)
    o.box.Visible = false o.name.Visible = false o.dist.Visible = false o.tag.Visible = false
    o.hpBack.Visible = false o.hp.Visible = false o.tracer.Visible = false
    for _, l in ipairs(o.skel) do l.Visible = false end
    if o.hl then o.hl.Enabled = false end
end
local function destroyESP(p)
    local o = esp[p]
    if not o then return end
    pcall(function()
        o.box:Destroy() o.name:Destroy() o.dist:Destroy() o.tag:Destroy() o.hpBack:Destroy() o.hp:Destroy() o.tracer:Destroy()
        for _, l in ipairs(o.skel) do l:Destroy() end
        if o.hl then o.hl:Destroy() end
    end)
    esp[p] = nil
end
conn(Players.PlayerRemoving:Connect(function(p) destroyESP(p) wantedCache[p] = nil end))
onUnload(function() for p in pairs(esp) do destroyESP(p) end end)

local function roleAllowed(role)
    if role == "Cop" then return cfg.ShowCops end
    if role == "Criminal" then return cfg.ShowCriminals end
    return cfg.ShowOthers
end

local espStats = { players = 0, alive = 0, shown = 0, err = "none" }
local function updateESP()
    local myRoot = root()
    espStats.players, espStats.alive, espStats.shown = 0, 0, 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
        local okp, errp = pcall(function()
        espStats.players = espStats.players + 1
            local o = esp[p]
            if not o then o = newESP() esp[p] = o end
            local c, h, r = alive(p)
            if c then espStats.alive = espStats.alive + 1 end
            local role = roleOf(p)
            local wanted, stars = false, nil
            if cfg.WantedTag then wanted, stars = wantedInfo(p) end
            local show = cfg.ESP and c and (roleAllowed(role) or wanted)
            if show and myRoot and (r.Position - myRoot.Position).Magnitude > cfg.ESPMaxDist then show = false end
            if not show then
                hideESP(o)
            else
                local head = c:FindFirstChild("Head")
                local topW = (head and head.Position or r.Position + Vector3.new(0, 2.5, 0)) + Vector3.new(0, 0.7, 0)
                local botW = r.Position - Vector3.new(0, math.max(3, h.HipHeight + r.Size.Y / 2), 0)
                local tv, tOn = Camera:WorldToViewportPoint(topW)
                local bv, bOn = Camera:WorldToViewportPoint(botW)
                if not (tOn or bOn) or tv.Z <= 0 or bv.Z <= 0 then
                    hideESP(o)
                else
                    espStats.shown = espStats.shown + 1
                    local col = wanted and COLORS.Wanted or COLORS[role] or COLORS.Other
                    local ht = math.max(8, bv.Y - tv.Y)
                    local w = ht * 0.55
                    local x, y = tv.X, tv.Y
                    if cfg.ESPBox then
                        o.box.Position = UDim2.fromOffset(x - w / 2, y); o.box.Size = UDim2.fromOffset(w, ht)
                        o.stroke.Color = col; o.box.Visible = true
                    else o.box.Visible = false end
                    if cfg.ESPName then
                        local label = p.DisplayName
                        if role == "Cop" then label = "[COP] " .. label elseif role == "Criminal" then label = "[CRIM] " .. label end
                        if cfg.ESPTool then local tl = c:FindFirstChildOfClass("Tool") if tl then label = label .. " [" .. tl.Name .. "]" end end
                        o.name.Text = label; o.name.TextColor3 = col
                        o.name.Position = UDim2.fromOffset(x, y - 15); o.name.Visible = true
                    else o.name.Visible = false end
                    if wanted then
                        o.tag.Text = (cfg.ShowStars and stars) and ("WANTED  " .. stars .. (stars == 1 and " STAR" or " STARS")) or "WANTED"; o.tag.TextColor3 = COLORS.Wanted
                        o.tag.Position = UDim2.fromOffset(x, y - 28); o.tag.Visible = true
                    else o.tag.Visible = false end
                    if cfg.ESPDist and myRoot then
                        o.dist.Text = math.floor((r.Position - myRoot.Position).Magnitude) .. "m"
                        o.dist.TextColor3 = Color3.fromRGB(210, 210, 210)
                        o.dist.Position = UDim2.fromOffset(x, y + ht + 1); o.dist.Visible = true
                    else o.dist.Visible = false end
                    if cfg.ESPHealth then
                        local f = math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1)
                        o.hpBack.Position = UDim2.fromOffset(x - w / 2 - 6, y); o.hpBack.Size = UDim2.fromOffset(3, ht); o.hpBack.Visible = true
                        o.hp.Position = UDim2.fromOffset(x - w / 2 - 6, y + ht * (1 - f)); o.hp.Size = UDim2.fromOffset(3, ht * f)
                        o.hp.BackgroundColor3 = Color3.fromRGB(math.floor(255 * (1 - f)), math.floor(255 * f), 40); o.hp.Visible = true
                    else o.hpBack.Visible = false o.hp.Visible = false end
                    if cfg.ESPTracer then
                        local vs = Camera.ViewportSize
                        setLine(o.tracer, vs.X / 2, vs.Y, x, y + ht, 1.5, col)
                    else o.tracer.Visible = false end
                    if cfg.ESPSkeleton then
                        local list = c:FindFirstChild("UpperTorso") and SKEL_R15 or SKEL_R6
                        for i, pair in ipairs(list) do
                            local a, b = c:FindFirstChild(pair[1]), c:FindFirstChild(pair[2])
                            local ln = o.skel[i]
                            if not ln then ln = mkLine(overlay) o.skel[i] = ln end
                            if a and b then
                                local av, aon = Camera:WorldToViewportPoint(a.Position)
                                local bv2, bon = Camera:WorldToViewportPoint(b.Position)
                                if aon and bon then setLine(ln, av.X, av.Y, bv2.X, bv2.Y, 1.2, col) else ln.Visible = false end
                            else ln.Visible = false end
                        end
                    else for _, l in ipairs(o.skel) do l.Visible = false end end
                end
            end
        end) if not okp then espStats.err = tostring(errp) end
        end
    end
end

-- independent Highlight path (does not depend on the GUI overlay or the projection math)
local hls = {}
local function updateHighlights()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local c = alive(p)
            local role = roleOf(p)
            local wanted = cfg.WantedTag and isWanted(p)
            local want = cfg.ESP and (cfg.ESPChams or cfg.ESPFailsafe) and c and (roleAllowed(role) or wanted)
            local hl = hls[p]
            if want then
                if not hl then
                    hl = Instance.new("Highlight")
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.OutlineTransparency = 0
                    local ok = pcall(function() hl.Parent = CoreGui end)
                    if not ok then hl.Parent = GUI_PARENT end
                    hls[p] = hl
                end
                local col = wanted and COLORS.Wanted or COLORS[role] or COLORS.Other
                hl.Adornee = c; hl.FillColor = col; hl.OutlineColor = col
                hl.FillTransparency = cfg.ESPChams and (cfg.ChamsFill / 100) or 1
                hl.Enabled = true
            elseif hl then hl.Enabled = false end
        end
    end
end
conn(Players.PlayerRemoving:Connect(function(p) if hls[p] then hls[p]:Destroy() hls[p] = nil end end))
onUnload(function() for p, h in pairs(hls) do pcall(function() h:Destroy() end) end end)

local function updateRadar()
    radar.Visible = cfg.Radar
    if not cfg.Radar then return end
    local myRoot = root()
    if not myRoot then return end
    local look = Camera.CFrame.LookVector
    local fwd = Vector3.new(look.X, 0, look.Z)
    if fwd.Magnitude < 0.01 then return end
    fwd = fwd.Unit
    local right = Vector3.new(-fwd.Z, 0, fwd.X)
    local half = 65
    local used = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local c, _, r = alive(p)
            if c then
                local d = radarDots[p]
                if not d then
                    d = Instance.new("Frame") d.Size = UDim2.fromOffset(6, 6) d.AnchorPoint = Vector2.new(0.5, 0.5) d.BorderSizePixel = 0
                    local cc = Instance.new("UICorner") cc.CornerRadius = UDim.new(1, 0) cc.Parent = d
                    d.Parent = radar radarDots[p] = d
                end
                local rel = r.Position - myRoot.Position
                local rx, ry = rel:Dot(right) / cfg.RadarRange * half, -rel:Dot(fwd) / cfg.RadarRange * half
                local len = math.sqrt(rx * rx + ry * ry)
                if len > half - 4 then rx, ry = rx / len * (half - 4), ry / len * (half - 4) end
                d.Position = UDim2.new(0.5, rx, 0.5, ry)
                d.BackgroundColor3 = isWanted(p) and COLORS.Wanted or COLORS[roleOf(p)] or COLORS.Other
                d.Visible = true
                used[p] = true
            end
        end
    end
    for p, d in pairs(radarDots) do if not used[p] then d.Visible = false end end
end

-- ============================================================ combat
local aimLook = nil
local silentTarget = nil       -- Vector3 world position or nil
local silentPart = nil         -- BasePart of that target
local silentStats = { Raycast = 0, Mouse = 0, Remote = 0, Snap = 0 }
local silentInstalled, silentErr = false, nil
local taserEngaged, taserPart = false, nil

-- tool / fire / scope tracking
local heldTool = nil
local FS = { down = false, untilT = 0, snap = 0, synth = 0, conns = setmetatable({}, { __mode = "k" }), base = (Camera and Camera.FieldOfView) or 70 }

local function hookTool(tool)
    if FS.conns[tool] then return end
    FS.conns[tool] = {
        tool.Activated:Connect(function()
            if os.clock() < FS.synth then return end
            FS.down = true
            FS.untilT = os.clock() + 0.3
            FS.snap = os.clock() + cfg.SnapMs / 1000
            if silentTarget then silentStats.Snap = silentStats.Snap + 1 end
        end),
        tool.Deactivated:Connect(function() FS.down = false end),
        tool.Unequipped:Connect(function() FS.down = false end),
    }
end
onUnload(function()
    for _, cs in pairs(FS.conns) do for _, c in ipairs(cs) do pcall(function() c:Disconnect() end) end end
end)

local function refreshTool()
    local ch = LP.Character
    local t = ch and ch:FindFirstChildOfClass("Tool") or nil
    if t ~= heldTool then
        heldTool = t
        FS.down = false
        if t then pcall(hookTool, t) end
    end
    return t
end
local function holdingTool() return refreshTool() ~= nil end

-- firing: Tool.Activated (mobile + PC), or left mouse held on PC, only while a tool is in hand
local function firing()
    if not heldTool then return false end
    if FS.down or os.clock() < FS.untilT then return true end
    if not IS_MOBILE and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return true end
    return false
end

-- scoped: right mouse held (PC), or the camera FOV dropped clearly below its highest seen value (zoom / ADS)
local function scoped()
    if not IS_MOBILE and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return true end
    local f = Camera.FieldOfView
    if f > FS.base then FS.base = f end
    return f < FS.base - 6
end

local function aimHeld()
    local m = cfg.AimMode
    if m == "Always" then return true end
    if hud.aimHeld then return true end          -- on-screen AIM button works as a manual override in every mode
    if m == "Fire" then return firing() end
    if m == "Scope" then return scoped() end
    if m == "Fire or Scope" then return firing() or scoped() end
    if not IS_MOBILE and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return true end
    return false
end

local function combatStep(dt)
    Camera = Workspace.CurrentCamera
    refreshTool()
    local c = fovCenter()
    -- FOV circles
    aimCircle.Visible = cfg.Aimbot and cfg.DrawFOV
    aimCircle.Position = UDim2.fromOffset(c.X, c.Y); aimCircle.Size = UDim2.fromOffset(cfg.AimFOV * 2, cfg.AimFOV * 2)
    aimStroke.Color = C3(cfg.AimFOVColor); aimCircle.BackgroundColor3 = C3(cfg.AimFillColor)
    aimCircle.BackgroundTransparency = cfg.FillFOV and (cfg.AimFillTrans / 100) or 1
    silentCircle.Visible = cfg.Silent and cfg.SilentDrawFOV
    silentCircle.Position = UDim2.fromOffset(c.X, c.Y); silentCircle.Size = UDim2.fromOffset(cfg.SilentFOV * 2, cfg.SilentFOV * 2)
    silentStroke.Color = C3(cfg.SilentFOVColor); silentCircle.BackgroundColor3 = C3(cfg.SilentFillColor)
    silentCircle.BackgroundTransparency = cfg.SilentFill and (cfg.SilentFillTrans / 100) or 1

    -- aimbot
    if cfg.Aimbot and aimHeld() then
        local t = pickTarget(cfg.AimFOV, cfg.AimPart, cfg.WallCheck)
        if t then
            local camPos = Camera.CFrame.Position
            local want = aimPos(t.part) - camPos
            if want.Magnitude > 0.01 then
                want = want.Unit
                if not aimLook then aimLook = Camera.CFrame.LookVector end
                local rem = math.clamp(cfg.AimSmooth / 100, 0, 0.98) ^ (math.max(dt, 0.001) * 60)
                aimLook = aimLook:Lerp(want, 1 - rem)
                if aimLook.Magnitude < 0.001 then aimLook = want end
                aimLook = aimLook.Unit
                Camera.CFrame = CFrame.lookAt(camPos, camPos + aimLook)
            end
        else aimLook = nil end
    else aimLook = nil end

    -- silent target cache (hooks only read this, they never raycast)
    silentTarget, silentPart = nil, nil
    if cfg.Silent and (heldTool ~= nil or cfg.SilentNeedTool == false) then
        local t = pickTarget(cfg.SilentFOV, cfg.SilentPart, cfg.WallCheck)
        if t and math.random(1, 100) <= cfg.SilentHit then silentTarget, silentPart = aimPos(t.part), t.part end
    end
    if taserEngaged and taserPart and taserPart.Parent then
        silentTarget, silentPart = aimPos(taserPart), taserPart
    end

    -- Snap method: while firing (or just after a shot), look at the silent target; the game's own camera script
    -- takes the view back afterwards. Covers guns that read the camera/mouse at shot time.
    local snapOn = cfg.Silent and (cfg.SilentMethod == "Snap" or cfg.SilentMethod == "All")
    if snapOn and silentTarget and (firing() or os.clock() < FS.snap) then
        local cp = Camera.CFrame.Position
        if (silentTarget - cp).Magnitude > 0.5 then Camera.CFrame = CFrame.lookAt(cp, silentTarget) end
    end

    -- auto taser keeps the camera on its target
    if taserEngaged and taserPart and taserPart.Parent then
        local cp = Camera.CFrame.Position
        local pos = aimPos(taserPart)
        if (pos - cp).Magnitude > 0.5 then Camera.CFrame = CFrame.lookAt(cp, pos) end
    end
end

local promptHeld = false
local hookState = { on = false, nc = nil, idx = nil }
local remoteLog = {}           -- remotes fired while hooks were on (diagnostic: tells me which remote the gun uses)
local function silentCapable()
    if not (hookmetamethod and getnamecallmethod and checkcaller) then
        silentErr = "executor lacks hookmetamethod/getnamecallmethod/checkcaller"
        return false
    end
    return true
end

local function silentHooksOff()
    if not hookState.on then return end
    hookState.on = false
    pcall(function() if hookState.nc then hookmetamethod(game, "__namecall", hookState.nc) end end)
    pcall(function() if hookState.idx then hookmetamethod(game, "__index", hookState.idx) end end)
    hookState.nc, hookState.idx = nil, nil
end

local silentHooksOn, silentSync
do
local REMOTE_KW = { "shoot", "fire", "hit", "damage", "bullet", "gun", "weapon", "attack", "shot" }
local REMOTE_SKIP = { "spawn", "vehicle", "car", "seat", "garage", "shop", "buy", "teleport", "equip", "inventory" }

local function logRemote(name, n, args)
    local t, interesting = {}, false
    for i = 1, math.min(n, 6) do
        local ty = typeof(args[i])
        t[i] = ty
        if ty == "Vector3" or ty == "CFrame" or ty == "Instance" then interesting = true end
    end
    if not interesting then return end
    local line = name .. "(" .. table.concat(t, ",") .. ")"
    for i = 1, #remoteLog do if remoteLog[i] == line then return end end
    remoteLog[#remoteLog + 1] = line
    if #remoteLog > 8 then table.remove(remoteLog, 1) end
end

-- NOTE: inside the namecall hook only property reads and Vector3/CFrame methods are used. Instance methods
-- (IsA, FindFirstChild...) would be nested namecalls and can corrupt the namecall method state.
local function underTool(inst)
    local tool = heldTool
    if not tool then return false end
    local p = inst
    for _ = 1, 10 do
        if p == nil then return false end
        if p == tool then return true end
        p = p.Parent
    end
    return false
end
local function underMyChar(inst)
    local ch = LP.Character
    if not ch then return false end
    local p = inst
    for _ = 1, 10 do
        if p == nil then return false end
        if p == ch then return true end
        p = p.Parent
    end
    return false
end

-- replace the aim data in a remote's arguments: the Vector3 farthest from the camera (the aim point, not the
-- muzzle), a far CFrame, and (tool-scoped remotes only) a BasePart that is not mine / not the tool's.
local function redirectArgs(args, n, tgt, part, scopedToTool)
    local cam = Camera.CFrame.Position
    local changed = false
    local vi, vd, ci, cd
    for i = 1, n do
        local a = args[i]
        local ty = typeof(a)
        if ty == "Vector3" then
            local d = (a - cam).Magnitude
            if not vd or d > vd then vi, vd = i, d end
        elseif ty == "CFrame" and scopedToTool then
            local d = (a.Position - cam).Magnitude
            if not cd or d > cd then ci, cd = i, d end
        end
    end
    if vi then
        local m = args[vi].Magnitude
        if m > 0.5 and m < 1.5 then args[vi] = (tgt - cam).Unit * m else args[vi] = tgt end   -- unit-length = direction
        changed = true
    end
    if ci and cd > 15 then args[ci] = CFrame.new(tgt) changed = true end
    if part and scopedToTool then
        for i = 1, n do
            local a = args[i]
            if typeof(a) == "Instance" and a ~= part then
                local okp, isPart = pcall(function() return a.Size ~= nil end)
                if okp and isPart and not underTool(a) and not underMyChar(a) then args[i] = part changed = true end
            end
        end
    end
    return changed
end

local function silentActive() return cfg.Silent or taserEngaged end
local function methodOn(kind)
    if taserEngaged then return true end
    local m = cfg.SilentMethod
    return m == "All" or m == "Auto" or m == kind
end

function silentHooksOn()
    if hookState.on or not silentCapable() then return end
    local nc = (not cfg.HookCompat and newcclosure) or function(f) return f end
    local setnm = setnamecallmethod or function() end
    local mouse = LP:GetMouse()
    local oldNC
    local ok1, err1 = pcall(function()
        oldNC = hookmetamethod(game, "__namecall", nc(function(self, ...)
            local method = getnamecallmethod()
            if (method == "Raycast" or method == "FireServer" or method == "InvokeServer" or method == "FindPartOnRay"
                or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist")
                and silentActive() and not checkcaller() then
                local tgt = silentTarget
                if method == "Raycast" then
                    if tgt and self == Workspace and methodOn("Raycast") then
                        local origin, dir, params = ...
                        if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and dir.Magnitude >= 20
                            and dir.Unit:Dot(Camera.CFrame.LookVector) > 0.3 then
                            silentStats.Raycast = silentStats.Raycast + 1
                            setnm(method)
                            if params ~= nil then return oldNC(self, origin, (tgt - origin).Unit * dir.Magnitude, params) end
                            return oldNC(self, origin, (tgt - origin).Unit * dir.Magnitude)
                        end
                    end
                elseif method == "FireServer" or method == "InvokeServer" then
                    local n = select("#", ...)
                    local args = { ... }
                    local okn, nm = pcall(function() return string.lower(self.Name) end)
                    if okn then
                        pcall(logRemote, nm, n, args)
                        if tgt and methodOn("Remote") then
                            local scopedTool = underTool(self)
                            local match = scopedTool
                            if not match then for _, k in ipairs(REMOTE_KW) do if string.find(nm, k, 1, true) then match = true break end end end
                            for _, k in ipairs(REMOTE_SKIP) do if string.find(nm, k, 1, true) then match = false end end
                            if match and redirectArgs(args, n, tgt, silentPart, scopedTool) then
                                silentStats.Remote = silentStats.Remote + 1
                                setnm(method)
                                return oldNC(self, table.unpack(args, 1, n))
                            end
                        end
                    end
                else   -- FindPartOnRay family
                    if tgt and self == Workspace and methodOn("Raycast") then
                        local ray, a, b, c2 = ...
                        if typeof(ray) == "Ray" and ray.Direction.Magnitude >= 20 and ray.Direction.Unit:Dot(Camera.CFrame.LookVector) > 0.3 then
                            silentStats.Raycast = silentStats.Raycast + 1
                            setnm(method)
                            return oldNC(self, Ray.new(ray.Origin, (tgt - ray.Origin).Unit * ray.Direction.Magnitude), a, b, c2)
                        end
                    end
                end
            end
            return oldNC(self, ...)
        end))
    end)
    if not ok1 then silentErr = "namecall hook failed: " .. tostring(err1) return end
    hookState.nc = oldNC
    hookState.on = true
    local m = cfg.SilentMethod
    if m == "All" or m == "Auto" or m == "Mouse" or cfg.AutoTaser then
        local oldIdx
        local ok2 = pcall(function()
            oldIdx = hookmetamethod(game, "__index", nc(function(self, key)
                if self == mouse and silentTarget and silentActive() and not checkcaller() and methodOn("Mouse") then
                    if key == "Hit" then
                        silentStats.Mouse = silentStats.Mouse + 1
                        return CFrame.new(silentTarget)
                    elseif key == "Target" and silentPart then
                        silentStats.Mouse = silentStats.Mouse + 1
                        return silentPart
                    elseif key == "UnitRay" then
                        local cp = Camera.CFrame.Position
                        silentStats.Mouse = silentStats.Mouse + 1
                        return Ray.new(cp, (silentTarget - cp).Unit)
                    end
                end
                return oldIdx(self, key)
            end))
        end)
        if ok2 then hookState.idx = oldIdx else silentErr = "mouse hook unavailable" end
    end
end

-- hooks exist only while (Silent Aim or Auto Taser) is active, a tool is held, and no prompt is being held
function silentSync()
    local toolOk = holdingTool() or (cfg.SilentNeedTool == false and not taserEngaged)
    local want = silentActive() and toolOk and not promptHeld
    if want and not hookState.on then silentHooksOn()
    elseif not want and hookState.on then silentHooksOff() end
end
end
onUnload(silentHooksOff)

-- ============================================================ gun mods (generic heuristic)
local modOrig = {}     -- [tbl_or_instance][key] = original
local modApplied = 0
local function remember(container, key, old)
    modOrig[container] = modOrig[container] or {}
    if modOrig[container][key] == nil then modOrig[container][key] = old end
end
local function lowerHas(name, list) local l = string.lower(name) for _, k in ipairs(list) do if string.find(l, k, 1, true) then return true end end return false end
local K_RECOIL, K_SPREAD, K_AMMO = { "recoil" }, { "spread", "bloom" }, { "ammo", "magazine", "clip" }

local function wantedValue(key)
    if cfg.NoRecoil and lowerHas(key, K_RECOIL) then return 0 end
    if cfg.NoSpread and lowerHas(key, K_SPREAD) then return 0 end
    if cfg.InfAmmo and lowerHas(key, K_AMMO) and not lowerHas(key, { "max", "reserve" }) then return 9999 end
    return nil
end

local function applyGunMods()
    modApplied = 0
    local c = char()
    if not c then return end
    local tool = c:FindFirstChildOfClass("Tool")
    if not tool then return end
    for _, d in ipairs(tool:GetDescendants()) do
        if (d:IsA("NumberValue") or d:IsA("IntValue")) then
            local w = wantedValue(d.Name)
            if w ~= nil then remember(d, "Value", d.Value) d.Value = w modApplied = modApplied + 1 end
        elseif d:IsA("ModuleScript") then
            local ok, t = pcall(require, d)
            if ok and type(t) == "table" then
                for k, v in pairs(t) do
                    if type(k) == "string" and type(v) == "number" then
                        local w = wantedValue(k)
                        if w ~= nil then remember(t, k, v) t[k] = w modApplied = modApplied + 1 end
                    end
                end
            end
        end
    end
    pcall(function()
        for k, v in pairs(tool:GetAttributes()) do
            if type(v) == "number" then
                local w = wantedValue(k)
                if w ~= nil then remember(tool, k, v) tool:SetAttribute(k, w) modApplied = modApplied + 1 end
            end
        end
    end)
end
local function restoreGunMods()
    for container, keys in pairs(modOrig) do
        for k, v in pairs(keys) do
            pcall(function()
                if typeof(container) == "Instance" then
                    if k == "Value" then container.Value = v else container:SetAttribute(k, v) end
                else container[k] = v end
            end)
        end
    end
    modOrig = {}
end
onUnload(restoreGunMods)

-- ============================================================ auto taser
local TZ = { next = 0, last = "idle", shots = 0 }
local function findTaser()
    local bp = LP:FindFirstChildOfClass("Backpack")
    for _, holder in ipairs({ LP.Character, bp }) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") and lowerHas(t.Name, { "taser", "tazer", "stun" }) then return t end
            end
        end
    end
    return nil
end

local function taserStep()
    local was = taserEngaged
    taserEngaged, taserPart = false, nil
    if not cfg.AutoTaser then TZ.last = "off" if was then silentSync() end return end
    local h, myRoot = hum(), root()
    if not (h and myRoot) or h.Health <= 0 then TZ.last = "no character" return end
    local tool = findTaser()
    if not tool then TZ.last = "no taser tool (name must contain taser/tazer/stun)" return end
    local t = pickTarget(cfg.TaserFOV, "Torso", true, cfg.TaserFilter, cfg.TaserRange)
    if not t then TZ.last = "no target in range/FOV" if was then silentSync() end return end
    taserEngaged, taserPart = true, t.part
    if tool.Parent ~= LP.Character then
        pcall(function() h:EquipTool(tool) end)
        TZ.next = math.max(TZ.next, os.clock() + 0.3)
        TZ.last = "equipping"
        return
    end
    if not hookState.on then silentSync() end
    local to = t.part.Position - Camera.CFrame.Position
    if to.Magnitude < 0.01 then return end
    if Camera.CFrame.LookVector:Dot(to.Unit) < 0.97 then TZ.last = "aligning" return end
    if os.clock() >= TZ.next then
        TZ.next = os.clock() + cfg.TaserDelayDs / 10
        FS.synth = os.clock() + 0.15
        local ok = pcall(function() tool:Activate() end)
        TZ.shots = TZ.shots + 1
        TZ.last = "activated on " .. t.plr.DisplayName .. (ok and "" or " (Activate failed)")
    end
end
onUnload(function() taserEngaged, taserPart = false, nil end)

-- ============================================================ misc features
local noclipOrig = setmetatable({}, { __mode = "k" })
local function noclipStep()
    local c = char()
    if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then noclipOrig[p] = true p.CanCollide = false end
    end
end
local function noclipRestore() for p in pairs(noclipOrig) do pcall(function() p.CanCollide = true end) end noclipOrig = setmetatable({}, { __mode = "k" }) end
onUnload(noclipRestore)

local speedOrig, jumpOrig = nil, nil
local function speedStep(dt)
    local h, r = hum(), root()
    if not h then return end
    if cfg.Speed then
        if cfg.SpeedMode == "WalkSpeed" then
            if not speedOrig then speedOrig = h.WalkSpeed end
            h.WalkSpeed = cfg.SpeedVal
        elseif r and h.MoveDirection.Magnitude > 0 then
            r.CFrame = r.CFrame + h.MoveDirection * cfg.SpeedVal * dt
        end
    elseif speedOrig then h.WalkSpeed = speedOrig speedOrig = nil end
    if cfg.Jump then
        if h.UseJumpPower then
            if not jumpOrig then jumpOrig = { true, h.JumpPower } end
            h.JumpPower = cfg.JumpVal
        else
            if not jumpOrig then jumpOrig = { false, h.JumpHeight } end
            h.JumpHeight = (cfg.JumpVal * cfg.JumpVal) / (2 * Workspace.Gravity)
        end
    elseif jumpOrig then
        if jumpOrig[1] then h.JumpPower = jumpOrig[2] else h.JumpHeight = jumpOrig[2] end
        jumpOrig = nil
    end
end
onUnload(function()
    local h = hum()
    if h then
        if speedOrig then h.WalkSpeed = speedOrig end
        if jumpOrig then if jumpOrig[1] then h.JumpPower = jumpOrig[2] else h.JumpHeight = jumpOrig[2] end end
    end
end)

conn(UIS.JumpRequest:Connect(function()
    if cfg.InfJump then local h = hum() if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end))

-- fly (uses MoveDirection so the mobile thumbstick works; HUD UP/DOWN for height)
local flyBV = nil
local function flyStop()
    if flyBV then flyBV:Destroy() flyBV = nil end
    local h = hum()
    if h then h.PlatformStand = false end
end
local function flyStep()
    local h, r = hum(), root()
    if not (h and r) then return end
    if not flyBV or flyBV.Parent ~= r then
        if flyBV then flyBV:Destroy() end
        flyBV = Instance.new("BodyVelocity")
        flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9); flyBV.Velocity = Vector3.zero; flyBV.Parent = r
    end
    local cf = Camera.CFrame
    local md = h.MoveDirection
    local dir = Vector3.zero
    if md.Magnitude > 0.05 then
        local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
        flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
        dir = cf.LookVector * md:Dot(flat) + cf.RightVector * md:Dot(cf.RightVector)
    end
    if hud.up or UIS:IsKeyDown(Enum.KeyCode.Space) or h.Jump then dir = dir + Vector3.new(0, 1, 0) end
    if hud.down or UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
    flyBV.Velocity = dir.Magnitude > 0.05 and dir.Unit * cfg.FlySpeed or Vector3.zero
    h.PlatformStand = false
end
onUnload(flyStop)

local ragStates = { Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.PlatformStanding }
local function setAntiRagdoll(on)
    local h = hum()
    if not h then return end
    for _, s in ipairs(ragStates) do pcall(function() h:SetStateEnabled(s, not on) end) end
end

local afkConn
local function setAntiAFK(on)
    if afkConn then afkConn:Disconnect() afkConn = nil end
    if on then
        local VU = svc("VirtualUser")
        if VU then afkConn = LP.Idled:Connect(function() pcall(function() VU:CaptureController() VU:ClickButton2(Vector2.new()) end) end) end
    end
end
onUnload(function() if afkConn then afkConn:Disconnect() end end)

local lightOrig = nil
local function setLighting()
    if cfg.Fullbright or cfg.NoFog or cfg.TimeOfDay ~= "Default" then
        if not lightOrig then
            lightOrig = { B = Lighting.Brightness, A = Lighting.Ambient, O = Lighting.OutdoorAmbient, S = Lighting.GlobalShadows, F = Lighting.FogEnd, C = Lighting.ClockTime }
        end
    end
    if cfg.Fullbright then
        Lighting.Brightness = 3; Lighting.Ambient = Color3.new(1, 1, 1); Lighting.OutdoorAmbient = Color3.new(1, 1, 1); Lighting.GlobalShadows = false
    elseif lightOrig then
        Lighting.Brightness = lightOrig.B; Lighting.Ambient = lightOrig.A; Lighting.OutdoorAmbient = lightOrig.O; Lighting.GlobalShadows = lightOrig.S
    end
    if lightOrig then
        Lighting.FogEnd = cfg.NoFog and 1e9 or lightOrig.F
        local tod = { Morning = 7, Noon = 12, Evening = 18, Night = 0 }
        Lighting.ClockTime = tod[cfg.TimeOfDay] or lightOrig.C
    end
end
onUnload(function() cfg.Fullbright = false cfg.NoFog = false cfg.TimeOfDay = "Default" setLighting() end)

-- vehicle
local lastFlip = 0
local function vehicleStep(dt)
    local h = hum()
    local seat = h and h.SeatPart
    if not seat then return end
    if cfg.VehicleBoost then
        local thr = 0
        if seat:IsA("VehicleSeat") then thr = seat.Throttle
        else thr = h.MoveDirection:Dot(seat.CFrame.LookVector) end
        if math.abs(thr) > 0.1 then
            local v = seat.AssemblyLinearVelocity
            local look = seat.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude > 0.01 then
                flat = flat.Unit * (thr > 0 and 1 or -1) * cfg.VehicleSpeed
                seat.AssemblyLinearVelocity = Vector3.new(flat.X, v.Y, flat.Z)
            end
        end
    end
    if cfg.AntiFlip and seat.CFrame.UpVector.Y < 0.25 and os.clock() - lastFlip > 1 then
        lastFlip = os.clock()
        local m = seat:FindFirstAncestorOfClass("Model")
        local pos = seat.Position + Vector3.new(0, 4, 0)
        local look = seat.CFrame.LookVector
        local yaw = CFrame.lookAt(pos, pos + Vector3.new(look.X, 0, look.Z))
        pcall(function() if m then m:PivotTo(yaw) else seat.CFrame = yaw end end)
    end
end

-- cop alert
local function copAlertStep()
    if not cfg.CopAlert then alertLabel.Visible = false return end
    local myRoot = root()
    if not myRoot then return end
    local best, bd = nil, cfg.CopAlertDist
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and roleOf(p) == "Cop" and roleOf(LP) ~= "Cop" then
            local _, _, r = alive(p)
            if r then
                local d = (r.Position - myRoot.Position).Magnitude
                if d < bd then bd = d best = p end
            end
        end
    end
    if best then alertLabel.Text = "COP NEARBY: " .. best.DisplayName .. " (" .. math.floor(bd) .. "m)" alertLabel.Visible = true
    else alertLabel.Visible = false end
end

-- prompts
local promptOrig = setmetatable({}, { __mode = "k" })
local ARREST_KW = { "arrest", "cuff", "detain", "search", "frisk", "restrain" }
if PPS then
    conn(PPS.PromptButtonHoldBegan:Connect(function() promptHeld = true silentSync() end))
    conn(PPS.PromptButtonHoldEnded:Connect(function() promptHeld = false silentSync() end))
    conn(PPS.PromptShown:Connect(function(prompt)
        if cfg.InstantPrompts then
            if promptOrig[prompt] == nil then promptOrig[prompt] = prompt.HoldDuration end
            prompt.HoldDuration = 0
        end
        if cfg.AutoArrest and type(fireproximityprompt) == "function" then
            local txt = string.lower((prompt.ActionText or "") .. " " .. (prompt.ObjectText or ""))
            for _, k in ipairs(ARREST_KW) do
                if string.find(txt, k, 1, true) then pcall(fireproximityprompt, prompt) break end
            end
        end
    end))
end
onUnload(function() for p, v in pairs(promptOrig) do pcall(function() p.HoldDuration = v end) end end)

-- teleports
local function tpTo(cf) local r = root() if r then r.CFrame = cf end end
local function nearestPlayer()
    local myRoot = root()
    if not myRoot then return nil end
    local best, bd
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local _, _, r = alive(p)
            if r then local d = (r.Position - myRoot.Position).Magnitude if not bd or d < bd then bd = d best = r end end
        end
    end
    return best
end

-- ============================================================ main loops
local stepName = "ah_" .. rnd(8)
local stageErr, stageShown = {}, {}
function stage(name, f, ...)
    local ok, e = pcall(f, ...)
    if not ok then
        stageErr[name] = tostring(e)
        if not stageShown[name] then stageShown[name] = true notify("AngelHub " .. name .. " error", tostring(e), 10, true) end
    end
end
RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 1, function(dt)
    stage("combat", combatStep, dt)
    stage("esp", updateESP)
    stage("highlight", updateHighlights)
    stage("radar", updateRadar)
    stage("hud", function()
        btnAim.Visible = cfg.MobileHUD and (hudEdit or (cfg.Aimbot and cfg.AimMode ~= "Always"))
        btnUp.Visible = cfg.MobileHUD and (hudEdit or cfg.Fly)
        btnDown.Visible = cfg.MobileHUD and (hudEdit or cfg.Fly)
    end)
end)
onUnload(function() pcall(function() RunService:UnbindFromRenderStep(stepName) end) end)

local acc, taserAcc = 0, 0
conn(RunService.Heartbeat:Connect(function(dt)
    pcall(function()
        if cfg.Noclip then noclipStep() end
        speedStep(dt)
        if cfg.Fly then flyStep() elseif flyBV then flyStop() end
        if cfg.Spin then local r = root() if r then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(cfg.SpinSpeed), 0) end end
        vehicleStep(dt)
        taserAcc = taserAcc + dt
        if taserAcc > 0.1 then taserAcc = 0 taserStep() end
        acc = acc + dt
        if acc > 0.25 then
            acc = 0
            copAlertStep()
            silentSync()
            if cfg.NoRecoil or cfg.NoSpread or cfg.InfAmmo then applyGunMods() end
        end
    end)
end))
conn(LP.CharacterAdded:Connect(function() task.wait(0.5) if cfg.AntiRagdoll then setAntiRagdoll(true) end speedOrig, jumpOrig = nil, nil end))

-- ============================================================ config save/load
local function saveCfg()
    if not (writefile and game:GetService("HttpService")) then notify("Config", "writefile not supported by this executor", 4) return end
    local ok = pcall(function() writefile(CFG_FILE, game:GetService("HttpService"):JSONEncode(cfg)) end)
    notify("Config", ok and "Saved" or "Save failed", 3)
end
local function loadCfg()
    if not (readfile and isfile and isfile(CFG_FILE)) then notify("Config", "No saved config", 3) return end
    local ok, data = pcall(function() return game:GetService("HttpService"):JSONDecode(readfile(CFG_FILE)) end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do if cfg[k] ~= nil then cfg[k] = v end end
        if cfg.SilentMethod == "Auto" then cfg.SilentMethod = "All" end
        notify("Config", "Loaded. Reopen the menu toggles to see values.", 4)
    else notify("Config", "Load failed", 3) end
end

-- ============================================================ UI (WindUI)
local okW, WindUI = pcall(function() return loadstring(game:HttpGet(WIND_URL))() end)
if not okW or type(WindUI) ~= "table" then
    notify("AngelHub", "Could not load WindUI (" .. tostring(WindUI) .. "). Features still run with current settings; no menu.", 8, true)
    return
end
G_WIND = WindUI

local Window
local okWin, errWin = pcall(function()
    Window = WindUI:CreateWindow({
        Title = "AngelHub  |  " .. VERSION, Icon = "shield", Author = "San Diego RP Border",
        Folder = "AngelHub", Size = UDim2.fromOffset(math.clamp(Workspace.CurrentCamera.ViewportSize.X - 40, 440, IS_MOBILE and 640 or 780), math.clamp(Workspace.CurrentCamera.ViewportSize.Y - 30, 300, IS_MOBILE and 430 or 560)),
        Theme = "Dark", Transparent = true, SideBarWidth = IS_MOBILE and 160 or 200,
    })
end)
if not okWin or not Window then notify("AngelHub", "WindUI CreateWindow failed: " .. tostring(errWin), 8, true) return end

pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
pcall(function()
    Window:EditOpenButton({ Title = "AngelHub", Icon = "shield", CornerRadius = UDim.new(0, 16), StrokeThickness = 2,
        Color = ColorSequence.new(Color3.fromHex("8C3CFF"), Color3.fromHex("C77DFF")), Draggable = true, Enabled = true, OnlyMobile = false })
end)
onUnload(function() pcall(function() Window:Destroy() end) end)

-- ============================================================ config manager (named configs, defaults)
local CFGM = { reg = {}, dir = "AngelHub_configs", name = "", sel = nil, names = {} }
do
    local HS = game:GetService("HttpService")
    local function deep(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = deep(v) end return o end
    CFGM.deep = deep
    CFGM.defaults = deep(cfg)
    function CFGM.add(key, el, kind) if el ~= nil then CFGM.reg[key] = { el = el, kind = kind } end end
    function CFGM.supported() return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" end
    local function ensure() pcall(function() if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CFGM.dir) then makefolder(CFGM.dir) end end) end
    local function clean(n)
        n = string.gsub(tostring(n or ""), "[^%w _%-]", "")
        n = string.gsub(n, "^%s+", "")
        return string.sub(n, 1, 32)
    end
    CFGM.clean = clean
    local function path(n) return CFGM.dir .. "/" .. n .. ".json" end

    function CFGM.list()
        local out = {}
        ensure()
        if type(listfiles) ~= "function" then return out end
        local ok, files = pcall(listfiles, CFGM.dir)
        if ok and type(files) == "table" then
            for _, f in ipairs(files) do
                local nm = string.match((string.gsub(f, "\\", "/")), "([^/]+)%.json$")
                if nm then out[#out + 1] = nm end
            end
        end
        table.sort(out)
        return out
    end

    function CFGM.save(name)
        name = clean(name)
        if name == "" then return false, "empty name" end
        if not CFGM.supported() then return false, "this executor has no writefile/readfile" end
        ensure()
        local ok, err = pcall(function() writefile(path(name), HS:JSONEncode(cfg)) end)
        if ok then pcall(function() writefile(CFGM.dir .. "/_last.txt", name) end) end
        return ok, ok and name or tostring(err)
    end

    function CFGM.lastName()
        local ok, v = pcall(function() return isfile(CFGM.dir .. "/_last.txt") and readfile(CFGM.dir .. "/_last.txt") or nil end)
        return ok and v and clean(v) or nil
    end
    function CFGM.getAuto() local ok, v = pcall(function() return isfile(CFGM.dir .. "/_autoload.txt") end) return ok and v == true end
    function CFGM.setAuto(on)
        ensure()
        pcall(function()
            if on then writefile(CFGM.dir .. "/_autoload.txt", "1")
            elseif type(delfile) == "function" and isfile(CFGM.dir .. "/_autoload.txt") then delfile(CFGM.dir .. "/_autoload.txt") end
        end)
    end

    function CFGM.apply()
        pcall(silentHooksOff)
        pcall(restoreGunMods)
        pcall(setLighting)
        pcall(setAntiAFK, cfg.AntiAFK)
        pcall(setAntiRagdoll, cfg.AntiRagdoll)
        if not cfg.Noclip then pcall(noclipRestore) end
        if not cfg.Fly then pcall(flyStop) end
        pcall(placeHud)
        taserEngaged, taserPart = false, nil
        -- try to move the menu widgets too (WindUI element Set/Select; unverified on your WindUI version)
        for key, r in pairs(CFGM.reg) do
            pcall(function()
                local v = cfg[key]
                if r.kind == "color" then v = C3(v) end
                if r.kind == "dropdown" and r.el.Select then r.el:Select(v) else r.el:Set(v) end
            end)
        end
        if CFGM.afterLoad then pcall(CFGM.afterLoad) end
    end

    function CFGM.load(name)
        name = clean(name)
        if name == "" or name == "none" then return false, "no config selected" end
        if not CFGM.supported() then return false, "this executor has no file functions" end
        local ok, data = pcall(function() return HS:JSONDecode(readfile(path(name))) end)
        if not ok or type(data) ~= "table" then return false, "could not read '" .. name .. "'" end
        local n = 0
        for k, v in pairs(data) do
            if CFGM.defaults[k] ~= nil and type(v) == type(CFGM.defaults[k]) then cfg[k] = v n = n + 1 end
        end
        pcall(function() writefile(CFGM.dir .. "/_last.txt", name) end)
        CFGM.apply()
        return true, n .. " values"
    end

    function CFGM.exportText() return HS:JSONEncode(cfg) end
    function CFGM.importText(txt)
        local ok, data = pcall(function() return HS:JSONDecode(tostring(txt or "")) end)
        if not ok or type(data) ~= "table" then return false, "not valid config text" end
        local n = 0
        for k, v in pairs(data) do
            if CFGM.defaults[k] ~= nil and type(v) == type(CFGM.defaults[k]) then cfg[k] = v n = n + 1 end
        end
        CFGM.apply()
        return true, n .. " values"
    end

    function CFGM.delete(name)
        name = clean(name)
        if name == "" or name == "none" then return false, "no config selected" end
        if type(delfile) ~= "function" then return false, "this executor has no delfile" end
        local ok, err = pcall(function() delfile(path(name)) end)
        return ok, ok and name or tostring(err)
    end

    function CFGM.reset()
        for k, v in pairs(CFGM.defaults) do cfg[k] = deep(v) end
        CFGM.apply()
    end

    function CFGM.refresh()
        local names = CFGM.list()
        CFGM.names = names
        if not CFGM.sel or not table.find(names, CFGM.sel) then CFGM.sel = names[1] end
        if CFGM.dd then
            local vals = #names > 0 and names or { "(none)" }
            if not pcall(function() CFGM.dd:Refresh(vals) end) then pcall(function() CFGM.dd:SetValues(vals) end) end
        end
        return names
    end
end

local function tab(title, icon) local t local ok = pcall(function() t = Window:Tab({ Title = title, Icon = icon }) end) return ok and t or nil end
local function section(t, title) pcall(function() t:Section({ Title = title }) end) end
local function toggle(t, title, key, cb)
    pcall(function()
        local el = t:Toggle({ Title = title, Value = cfg[key], Default = cfg[key], Callback = function(v) if type(v) == "boolean" then cfg[key] = v if cb then cb(v) end end end })
        CFGM.add(key, el, "toggle")
    end)
end
local function slider(t, title, key, mn, mx, cb)
    pcall(function()
        local el = t:Slider({ Title = title, Step = 1, Value = { Min = mn, Max = mx, Default = cfg[key] }, Callback = function(v) cfg[key] = v if cb then cb(v) end end })
        CFGM.add(key, el, "slider")
    end)
end
local function dropdown(t, title, key, values, cb)
    pcall(function()
        local el = t:Dropdown({ Title = title, Values = values, Value = cfg[key], Callback = function(v) cfg[key] = v if cb then cb(v) end end })
        CFGM.add(key, el, "dropdown")
    end)
end
local function colorpick(t, title, key)
    pcall(function()
        local el = t:Colorpicker({ Title = title, Default = C3(cfg[key]), Callback = function(c)
            if typeof(c) == "Color3" then cfg[key] = { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) } end
        end })
        CFGM.add(key, el, "color")
    end)
end
local function button(t, title, cb) pcall(function() t:Button({ Title = title, Callback = cb }) end) end
local function para(t, title, desc) pcall(function() t:Paragraph({ Title = title, Desc = desc }) end) end

-- Combat
local tCombat = tab("Combat", "crosshair")
section(tCombat, "Aimbot")
toggle(tCombat, "Aimbot", "Aimbot")
dropdown(tCombat, "Aim Mode (Fire = while shooting, Scope = while aiming down sights)", "AimMode", { "Hold", "Always", "Fire", "Scope", "Fire or Scope" })
slider(tCombat, "Aimbot FOV", "AimFOV", 20, 500)
slider(tCombat, "Smoothness (0 = snap)", "AimSmooth", 0, 95)
dropdown(tCombat, "Aim Part", "AimPart", { "Head", "Torso", "Root" })
toggle(tCombat, "Draw FOV", "DrawFOV")
toggle(tCombat, "Fill FOV", "FillFOV")
colorpick(tCombat, "Aimbot FOV color", "AimFOVColor")
colorpick(tCombat, "Aimbot fill color", "AimFillColor")
slider(tCombat, "Aimbot fill transparency %", "AimFillTrans", 0, 100)
section(tCombat, "Targeting")
toggle(tCombat, "Team Check", "TeamCheck")
toggle(tCombat, "Wall Check", "WallCheck")
dropdown(tCombat, "Target Filter", "TargetFilter", { "All", "Criminals", "Cops", "Wanted" })
toggle(tCombat, "Prediction", "Prediction")
slider(tCombat, "Prediction (ms)", "PredictMs", 0, 250)
section(tCombat, "Silent Aim")
toggle(tCombat, "Silent Aim", "Silent", function(v)
    if v then
        if not silentCapable() then cfg.Silent = false notify("Silent Aim", "Unavailable: " .. tostring(silentErr), 6, true) end
    else silentHooksOff()
    end
end)
slider(tCombat, "Silent FOV", "SilentFOV", 20, 500)
slider(tCombat, "Hit Chance %", "SilentHit", 1, 100)
dropdown(tCombat, "Silent Part", "SilentPart", { "Head", "Torso", "Root" })
dropdown(tCombat, "Silent Method (All = every method at once)", "SilentMethod", { "All", "Raycast", "Mouse", "Remote", "Snap" }, function() silentHooksOff() end)
slider(tCombat, "Snap duration after a shot (ms)", "SnapMs", 40, 300)
toggle(tCombat, "Silent needs a tool in hand (keeps hooks off while spawning cars)", "SilentNeedTool", function() silentHooksOff() end)
toggle(tCombat, "Hook compat mode (no newcclosure, avoids yield problems)", "HookCompat", function() silentHooksOff() end)
toggle(tCombat, "Draw Silent FOV", "SilentDrawFOV")
toggle(tCombat, "Fill Silent FOV", "SilentFill")
colorpick(tCombat, "Silent FOV color", "SilentFOVColor")
colorpick(tCombat, "Silent fill color", "SilentFillColor")
slider(tCombat, "Silent fill transparency %", "SilentFillTrans", 0, 100)
button(tCombat, "Silent status (copies to clipboard)", function()
    local txt = "hooks " .. (hookState.on and "ON" or "off") .. " | method " .. tostring(cfg.SilentMethod) ..
        " | tool " .. tostring(heldTool and heldTool.Name) .. " | target " .. (silentTarget and "IN FOV" or "none") ..
        "\ncounters: Raycast " .. silentStats.Raycast .. " Mouse " .. silentStats.Mouse .. " Remote " .. silentStats.Remote .. " Snap " .. silentStats.Snap ..
        "\nremotes seen with Vector3/CFrame/Instance args: " .. (#remoteLog > 0 and table.concat(remoteLog, "; ") or "none yet") ..
        (silentErr and ("\nerr: " .. tostring(silentErr)) or "") ..
        "\nAll counters 0 while shooting at an in-FOV target = send me the remotes line above."
    copyText(txt)
    notify("Silent Aim", txt, 18, true)
end)
section(tCombat, "Gun mods (generic, equipped tool only)")
toggle(tCombat, "No Recoil", "NoRecoil", function(v) if not v then restoreGunMods() applyGunMods() end end)
toggle(tCombat, "No Spread", "NoSpread", function(v) if not v then restoreGunMods() applyGunMods() end end)
toggle(tCombat, "Infinite Ammo (client value)", "InfAmmo", function(v) if not v then restoreGunMods() applyGunMods() end end)
button(tCombat, "Gun mod status", function() notify("Gun mods", modApplied > 0 and (modApplied .. " values edited on equipped tool") or "Nothing editable found: this game's gun system isn't generic", 5, true) end)

-- Visuals
local tVis = tab("Visuals", "eye")
section(tVis, "ESP")
toggle(tVis, "ESP Master", "ESP", function(v)
    notify("ESP", v and ("ON. Other players in server: " .. (#Players:GetPlayers() - 1)) or "OFF", 3)
end)
toggle(tVis, "Outline failsafe (Highlight, always works)", "ESPFailsafe")
button(tVis, "ESP debug", function()
    notify("ESP debug", "master " .. tostring(cfg.ESP) .. " | players " .. espStats.players .. " | alive " .. espStats.alive .. " | drawn " .. espStats.shown ..
        "\nesp err: " .. tostring(espStats.err) .. "\nstage err: " .. tostring(stageErr.esp or stageErr.combat or stageErr.highlight or "none") ..
        "\noverlay in: " .. tostring(overlay.Parent and overlay.Parent.Name), 14, true)
end)
toggle(tVis, "Box", "ESPBox")
toggle(tVis, "Name", "ESPName")
toggle(tVis, "Health Bar", "ESPHealth")
toggle(tVis, "Distance", "ESPDist")
toggle(tVis, "Tracers", "ESPTracer")
toggle(tVis, "Skeleton", "ESPSkeleton")
toggle(tVis, "Chams (Highlight)", "ESPChams")
slider(tVis, "Max Distance", "ESPMaxDist", 100, 5000)
section(tVis, "Radar")
toggle(tVis, "Radar", "Radar")
slider(tVis, "Radar Range", "RadarRange", 50, 600)

-- San Diego
local tSD = tab("San Diego", "badge-alert")
section(tSD, "Role ESP")
toggle(tSD, "Show Cops", "ShowCops")
toggle(tSD, "Show Criminals", "ShowCriminals")
toggle(tSD, "Show Others", "ShowOthers")
toggle(tSD, "Wanted tag + always show wanted", "WantedTag")
toggle(tSD, "Show wanted stars on the tag", "ShowStars")
button(tSD, "Dump my + nearest player stats (copies; send me this)", function()
    local r = nearestPlayer()
    local other = r and Players:GetPlayerFromCharacter(r.Parent)
    local txt = "ME: " .. dumpPlayer(LP) .. "\nNEAR: " .. (other and dumpPlayer(other) or "none")
    copyText(txt)
    notify("Player stats", txt, 20, true)
end)
para(tSD, "Turn ESP Master on in Visuals", "Role colors: Cop blue, Criminal red, Wanted gold. Assign unknown teams below.")
section(tSD, "Team roles (tap to assign)")
do
    local list = {}
    pcall(function() list = Teams:GetTeams() end)
    if #list == 0 then para(tSD, "No teams found", "This game has no Teams, so roles fall back to Other. Wanted detection still works.") end
    for _, team in ipairs(list) do
        local nm = team.Name
        pcall(function()
            tSD:Dropdown({ Title = nm, Values = { "Auto", "Cop", "Criminal", "Other" }, Value = cfg.TeamRoles[nm] or "Auto",
                Callback = function(v) cfg.TeamRoles[nm] = v end })
        end)
    end
end
section(tSD, "Law enforcement")
toggle(tSD, "Cop proximity alert", "CopAlert")
slider(tSD, "Alert distance", "CopAlertDist", 20, 300)
toggle(tSD, "Instant prompts (no hold)", "InstantPrompts")
toggle(tSD, "Auto arrest prompts (arrest/cuff/detain/search)", "AutoArrest")
section(tSD, "Auto taser")
toggle(tSD, "Auto taser (equips, aims and fires the taser)", "AutoTaser", function(v) if not v then taserEngaged, taserPart = false, nil end end)
dropdown(tSD, "Taser targets", "TaserFilter", { "Criminals", "Wanted", "All", "Cops" })
slider(tSD, "Taser FOV", "TaserFOV", 50, 800)
slider(tSD, "Taser range (studs)", "TaserRange", 10, 200)
slider(tSD, "Taser delay (x0.1 s)", "TaserDelayDs", 2, 30)
button(tSD, "Taser status", function()
    local t = findTaser()
    notify("Auto taser", "tool: " .. tostring(t and t.Name) .. " | state: " .. TZ.last .. " | activations: " .. TZ.shots, 8, true)
end)
section(tSD, "Vehicle")
toggle(tSD, "Vehicle boost", "VehicleBoost")
slider(tSD, "Vehicle speed (studs/s)", "VehicleSpeed", 40, 400)
toggle(tSD, "Anti flip", "AntiFlip")
section(tSD, "Teleport")
button(tSD, "Teleport to nearest player", function() local r = nearestPlayer() if r then tpTo(r.CFrame * CFrame.new(0, 0, 5)) else notify("Teleport", "No player found", 3) end end)
button(tSD, "Teleport to spawn", function()
    local sp = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
    if sp then tpTo(sp.CFrame + Vector3.new(0, 5, 0)) else notify("Teleport", "No SpawnLocation found", 3) end
end)

-- Auto Farm
do
    local F = { alive = true, list = {}, seen = {}, lastScan = -100, scanning = false, scanCount = 0, status = "idle",
                got = 0, pulls = 0, ri = 1, lastPull = 0, noclipOn = false, curSpeed = nil }

    -- on-screen status label
    F.hud = Instance.new("TextLabel")
    F.hud.BackgroundColor3 = Color3.fromRGB(12, 10, 22); F.hud.BackgroundTransparency = 0.2; F.hud.BorderSizePixel = 0
    F.hud.Font = Enum.Font.GothamBold; F.hud.TextSize = 13; F.hud.TextColor3 = Color3.fromRGB(235, 230, 255); F.hud.Text = ""
    F.hud.AutomaticSize = Enum.AutomaticSize.XY; F.hud.AnchorPoint = Vector2.new(0.5, 1); F.hud.Position = UDim2.new(0.5, 0, 1, -14)
    F.hud.Visible = false; F.hud.Parent = overlay
    do
        local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0, 8) cr.Parent = F.hud
        local sk = Instance.new("UIStroke") sk.Color = ACCENT sk.Thickness = 1.5 sk.Parent = F.hud
        accentStrokes[#accentStrokes + 1] = sk
        local pd = Instance.new("UIPadding")
        pd.PaddingLeft = UDim.new(0, 10) pd.PaddingRight = UDim.new(0, 10) pd.PaddingTop = UDim.new(0, 5) pd.PaddingBottom = UDim.new(0, 5)
        pd.Parent = F.hud
    end

    local function active() return F.alive and (cfg.FarmOn or cfg.RouteOn or cfg.AutoCollect) end
    local function setStatus(t)
        F.status = t
        F.hud.Visible = cfg.FarmHUD and active()
        if F.hud.Visible then
            F.hud.Text = "FARM  |  " .. t .. "  |  collected " .. F.got .. "  |  pull-backs " .. F.pulls .. "  |  speed " .. math.floor(F.curSpeed or cfg.FarmSpeed)
        end
    end

    -- ---------- keyword matching
    local function parseKw(str)
        local out = {}
        for piece in string.gmatch(string.lower(tostring(str or "")), "[^,]+") do
            piece = string.gsub(piece, "^%s+", "")
            piece = string.gsub(piece, "%s+$", "")
            if piece ~= "" then out[#out + 1] = piece end
        end
        return out
    end
    local function curCats()
        local c = {}
        if cfg.FarmCatDia then c[#c + 1] = { id = "Diamonds", kw = parseKw(cfg.FarmKwDia) } end
        if cfg.FarmCatCash then c[#c + 1] = { id = "Cash", kw = parseKw(cfg.FarmKwCash) } end
        if cfg.FarmCatCrate then c[#c + 1] = { id = "Crates", kw = parseKw(cfg.FarmKwCrate) } end
        if cfg.FarmCatCustom then c[#c + 1] = { id = "Custom", kw = parseKw(cfg.FarmKwCustom) } end
        return c
    end
    local function catEnabled(id)
        if id == "Diamonds" then return cfg.FarmCatDia elseif id == "Cash" then return cfg.FarmCatCash
        elseif id == "Crates" then return cfg.FarmCatCrate else return cfg.FarmCatCustom end
    end
    local function chainText(o)
        local t, p = {}, o
        for _ = 1, 4 do
            if not p or p == Workspace then break end
            t[#t + 1] = p.Name
            p = p.Parent
        end
        return table.concat(t, " ")
    end
    local function wordsOf(text)
        local spaced = string.gsub(text, "(%l)(%u)", "%1 %2")
        local w = {}
        for x in string.gmatch(string.lower(spaced), "%a+") do w[x] = true end
        return w, string.lower(text)
    end
    local function posOf(o)
        local p = o.Parent
        if not p then return nil end
        if p:IsA("BasePart") then return p.Position, p end
        if p:IsA("Attachment") then return p.WorldPosition, p.Parent end
        if p:IsA("Model") then return p:GetPivot().Position, p.PrimaryPart end
        return nil
    end

    function F.startScan()
        if F.scanning then return end
        F.scanning = true
        F.lastScan = os.clock()
        task.spawn(function()
            pcall(function()
                local cats, out, n = curCats(), {}, 0
                if #cats > 0 then
                    for _, d in ipairs(Workspace:GetDescendants()) do
                        n = n + 1
                        if n % 5000 == 0 then task.wait() end
                        local cls = d.ClassName
                        if cls == "ProximityPrompt" or cls == "ClickDetector" or cls == "TouchTransmitter" then
                            local txt = chainText(d)
                            if cls == "ProximityPrompt" then txt = txt .. " " .. d.ActionText .. " " .. d.ObjectText end
                            local w, low = wordsOf(txt)
                            local found
                            for _, c in ipairs(cats) do
                                for _, kw in ipairs(c.kw) do
                                    if (#kw <= 3 and w[kw]) or (#kw > 3 and string.find(low, kw, 1, true)) then found = c.id break end
                                end
                                if found then break end
                            end
                            if found then out[#out + 1] = { inst = d, cls = cls, cat = found, short = d.Parent and d.Parent.Name or d.Name } end
                        end
                    end
                end
                F.list = out
                F.scanCount = n
            end)
            F.scanning = false
        end)
    end

    -- ---------- interaction
    function F.fire(prompt)
        if cfg.FarmPromptMode == "Fire" and type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, prompt)
        else
            pcall(function()
                prompt:InputHoldBegin()
                task.wait(math.max(prompt.HoldDuration, 0) + 0.05)
                prompt:InputHoldEnd()
            end)
        end
    end
    function F.interact(e, part)
        local o = e.inst
        if e.cls == "ProximityPrompt" then F.fire(o)
        elseif e.cls == "ClickDetector" then if type(fireclickdetector) == "function" then pcall(fireclickdetector, o) end
        else
            local r = root()
            if r and part and type(firetouchinterest) == "function" then
                pcall(function() firetouchinterest(r, part, 0) task.wait() firetouchinterest(r, part, 1) end)
            end
        end
        F.got = F.got + 1
    end
    function F.interactNear()
        local r = root()
        if not r then return false end
        for _, p in ipairs(Workspace:GetPartBoundsInRadius(r.Position, 14)) do
            local pr = p:FindFirstChildWhichIsA("ProximityPrompt") or (p.Parent and p.Parent:FindFirstChildWhichIsA("ProximityPrompt"))
            if pr and pr.Enabled then F.fire(pr) F.got = F.got + 1 return true end
            local cd = p:FindFirstChildWhichIsA("ClickDetector")
            if cd and type(fireclickdetector) == "function" then pcall(fireclickdetector, cd) F.got = F.got + 1 return true end
        end
        return false
    end

    -- ---------- movement (the part that must not get you pulled back)
    function F.settle()
        if F.noclipOn then
            if not cfg.Noclip then noclipRestore() end
            F.noclipOn = false
        end
    end
    function F.copNear(dist)
        local r = root()
        if not r then return false end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and roleOf(p) == "Cop" then
                local _, _, cr = alive(p)
                if cr and (cr.Position - r.Position).Magnitude < dist then return true end
            end
        end
        return false
    end

    -- Tween: constant-speed steps (never a single big jump), velocity zeroed every step. If the server drags us
    -- back (position far from where we put it), the speed drops 25% and we pause; it recovers slowly.
    function F.moveTo(dest)
        local mode = cfg.FarmMode
        local t0, localPulls = os.clock(), 0
        if mode == "Instant" then
            local r = root()
            if not r then return false end
            r.CFrame = CFrame.new(dest)
            task.wait(0.3)
            r = root()
            if r and (r.Position - dest).Magnitude > 20 then F.pulls = F.pulls + 1 F.lastPull = os.clock() return false end
            return true
        elseif mode == "Walk" then
            local h = hum()
            while active() and os.clock() - t0 < 15 do
                local r = root()
                h = hum()
                if not (r and h) then return false end
                if (r.Position - dest).Magnitude < 5 then return true end
                h:MoveTo(dest)
                task.wait(0.1)
            end
            return false
        end
        F.curSpeed = math.min(F.curSpeed or cfg.FarmSpeed, cfg.FarmSpeed)
        F.noclipOn = true
        local expect
        while active() and os.clock() - t0 < 90 do
            local r = root()
            if not r then return false end
            local pos = r.Position
            if expect and (pos - expect).Magnitude > math.max(12, F.curSpeed * 0.4) then
                F.pulls = F.pulls + 1 localPulls = localPulls + 1 F.lastPull = os.clock()
                F.curSpeed = math.max(20, F.curSpeed * 0.75)
                expect = nil
                setStatus("pulled back, slowing to " .. math.floor(F.curSpeed))
                if localPulls >= 3 then return false end
                task.wait(1)
            else
                if os.clock() - F.lastPull > 20 and F.curSpeed < cfg.FarmSpeed then F.curSpeed = math.min(cfg.FarmSpeed, F.curSpeed * 1.05) end
                local to = dest - pos
                local dist = to.Magnitude
                if dist < 2.5 then return true end
                noclipStep()
                local dt = task.wait()
                local np = pos + to.Unit * math.min(dist, F.curSpeed * dt)
                r.CFrame = CFrame.new(np) * (r.CFrame - r.CFrame.Position)
                r.AssemblyLinearVelocity = Vector3.zero
                expect = np
            end
        end
        return false
    end

    -- ---------- farming steps
    function F.doTarget()
        local r = root()
        local now = os.clock()
        local best, bd, bp, bpart
        for _, e in ipairs(F.list) do
            if e.inst.Parent and catEnabled(e.cat) and not (F.seen[e.inst] and now - F.seen[e.inst] < cfg.FarmRevisit)
                and not (e.cls == "ProximityPrompt" and not e.inst.Enabled) then
                local p, part = posOf(e.inst)
                if p then
                    local d = (p - r.Position).Magnitude
                    if d <= cfg.FarmRange and (not bd or d < bd) then best, bd, bp, bpart = e, d, p, part end
                end
            end
        end
        if not best then setStatus(#F.list == 0 and "no targets found (use Scan, check keywords)" or "no unvisited target in range") return false end
        setStatus(best.cat .. ": " .. best.short .. " (" .. math.floor(bd) .. "m)")
        local dest = best.cls == "TouchTransmitter" and bp or (bp + Vector3.new(0, 3, 0))
        local ok = F.moveTo(dest)
        F.settle()
        F.seen[best.inst] = os.clock()
        if ok and active() then
            F.interact(best, bpart)
            task.wait(cfg.FarmDelayDs / 10)
        end
        return true
    end

    function F.collectNear()
        local r = root()
        if not r then return end
        local now = os.clock()
        for _, e in ipairs(F.list) do
            if e.inst.Parent and catEnabled(e.cat) and not (F.seen[e.inst] and now - F.seen[e.inst] < cfg.FarmRevisit)
                and not (e.cls == "ProximityPrompt" and not e.inst.Enabled) then
                local p, part = posOf(e.inst)
                if p and (p - r.Position).Magnitude <= cfg.CollectRange then
                    F.seen[e.inst] = now
                    F.interact(e, part)
                    setStatus("collected " .. e.cat .. ": " .. e.short)
                end
            end
        end
    end

    function F.doRoute()
        local rt = cfg.Route
        if #rt == 0 then setStatus("route is empty: add points") return end
        if F.ri > #rt then F.ri = 1 end
        local pt = rt[F.ri]
        setStatus("route point " .. F.ri .. "/" .. #rt)
        local ok = F.moveTo(Vector3.new(pt[1], pt[2], pt[3]))
        F.settle()
        if ok and active() then
            task.wait(0.15)
            if cfg.RouteInteract then F.interactNear() end
            task.wait(cfg.RouteWaitDs / 10)
        end
        F.ri = F.ri + 1
        if F.ri > #rt and not cfg.RouteLoop then cfg.RouteOn = false F.ri = 1 notify("Route", "Route finished", 3) end
    end

    function F.tick()
        if not active() then
            F.settle()
            F.hud.Visible = false
            return
        end
        local h, r = hum(), root()
        if not (h and r) or h.Health <= 0 then setStatus("waiting for character") return end
        if cfg.FarmPauseCop and F.copNear(cfg.FarmCopDist) then setStatus("paused: cop within " .. cfg.FarmCopDist .. " studs") return end
        if (cfg.FarmOn or cfg.AutoCollect) and os.clock() - F.lastScan > cfg.FarmScanSec then F.startScan() end
        if cfg.AutoCollect then F.collectNear() end
        if cfg.FarmOn and F.doTarget() then return end
        if cfg.RouteOn then F.doRoute() elseif not cfg.FarmOn then setStatus("auto collect running") end
    end

    task.spawn(function()
        while F.alive do
            local ok, err = pcall(F.tick)
            if not ok then F.status = "error: " .. tostring(err) task.wait(1) end
            task.wait(0.05)
        end
    end)
    onUnload(function() F.alive = false pcall(F.settle) end)

    -- ---------- UI
    local tFarm = tab("Auto Farm", "coins")
    section(tFarm, "Targets")
    para(tFarm, "How targets are found", "I don't know this game's exact object names, so the scanner matches proximity prompts, click detectors and touch parts by the keywords below. Press Scan to see what it finds, then edit the words.")
    toggle(tFarm, "Auto farm targets", "FarmOn", function(v) if v then F.lastScan = -100 end end)
    toggle(tFarm, "Diamonds / gems", "FarmCatDia", function() F.lastScan = -100 end)
    local function kwInput(title, key)
        pcall(function()
            tFarm:Input({ Title = title, Value = cfg[key], Default = cfg[key], Placeholder = "word1, word2", Callback = function(v) cfg[key] = tostring(v or "") F.lastScan = -100 end })
        end)
    end
    kwInput("Diamond keywords", "FarmKwDia")
    toggle(tFarm, "Cash / money", "FarmCatCash", function() F.lastScan = -100 end)
    kwInput("Cash keywords", "FarmKwCash")
    toggle(tFarm, "Crates / packages", "FarmCatCrate", function() F.lastScan = -100 end)
    kwInput("Crate keywords", "FarmKwCrate")
    toggle(tFarm, "Custom keywords", "FarmCatCustom", function() F.lastScan = -100 end)
    kwInput("Custom keywords", "FarmKwCustom")
    section(tFarm, "Movement (anti pull-back)")
    dropdown(tFarm, "Move mode (Walk = safest, Tween = fast + adaptive, Instant = riskiest)", "FarmMode", { "Tween", "Walk", "Instant" })
    slider(tFarm, "Tween speed (studs/s, drops automatically if you get pulled back)", "FarmSpeed", 20, 200)
    slider(tFarm, "Max target distance", "FarmRange", 50, 3000)
    slider(tFarm, "Revisit a target after (s)", "FarmRevisit", 5, 300)
    slider(tFarm, "Delay after each pickup (x0.1 s)", "FarmDelayDs", 0, 20)
    dropdown(tFarm, "Prompt method (Fire = instant, Hold = holds the prompt for real)", "FarmPromptMode", { "Fire", "Hold" })
    toggle(tFarm, "Pause while a cop is near", "FarmPauseCop")
    slider(tFarm, "Cop distance", "FarmCopDist", 20, 300)
    section(tFarm, "Auto collect (no movement)")
    toggle(tFarm, "Auto collect targets within range", "AutoCollect", function(v) if v then F.lastScan = -100 end end)
    slider(tFarm, "Collect range (studs)", "CollectRange", 5, 60)
    section(tFarm, "Route farm (record a route once, then loop it)")
    toggle(tFarm, "Run route", "RouteOn")
    toggle(tFarm, "Loop route", "RouteLoop")
    toggle(tFarm, "Use nearby prompt / click detector at each point", "RouteInteract")
    slider(tFarm, "Wait at each point (x0.1 s)", "RouteWaitDs", 0, 50)
    button(tFarm, "Add my position as a route point", function()
        local r = root()
        if r then cfg.Route[#cfg.Route + 1] = { r.Position.X, r.Position.Y, r.Position.Z } notify("Route", "Points: " .. #cfg.Route, 2) end
    end)
    button(tFarm, "Remove last route point", function() cfg.Route[#cfg.Route] = nil notify("Route", "Points: " .. #cfg.Route, 2) end)
    button(tFarm, "Clear route", function() cfg.Route = {} F.ri = 1 notify("Route", "Route cleared", 2) end)
    section(tFarm, "Presets")
    button(tFarm, "Speed farm preset (fast, fewer delays)", function()
        cfg.FarmMode, cfg.FarmSpeed, cfg.FarmDelayDs, cfg.FarmRevisit, cfg.CollectRange, cfg.FarmPromptMode = "Tween", 110, 1, 15, 20, "Fire"
        F.curSpeed = nil
        CFGM.apply()
        notify("Auto Farm", "Speed farm preset applied. If you get pulled back, lower the speed or use Walk.", 5)
    end)
    button(tFarm, "Safe preset (slow, closer to normal movement)", function()
        cfg.FarmMode, cfg.FarmSpeed, cfg.FarmDelayDs, cfg.FarmRevisit, cfg.FarmPromptMode = "Tween", 40, 6, 45, "Hold"
        F.curSpeed = nil
        CFGM.apply()
        notify("Auto Farm", "Safe preset applied.", 4)
    end)
    section(tFarm, "Diagnostics")
    toggle(tFarm, "Show farm status on screen", "FarmHUD")
    button(tFarm, "Scan now and list what was found (copies)", function()
        F.startScan()
        task.delay(2, function()
            local counts, names = {}, {}
            for _, e in ipairs(F.list) do
                counts[e.cat] = (counts[e.cat] or 0) + 1
                if #names < 25 then names[#names + 1] = e.cat .. " | " .. e.cls .. " | " .. e.short end
            end
            local head = {}
            for k, v in pairs(counts) do head[#head + 1] = k .. " " .. v end
            local txt = "found " .. #F.list .. " (" .. (#head > 0 and table.concat(head, ", ") or "none") .. "), scanned " .. F.scanCount .. " objects\n" .. table.concat(names, "\n")
            copyText(txt)
            notify("Scan", txt, 15, true)
        end)
    end)
    button(tFarm, "Dump ALL prompts / click detectors in the map (copies; send me this)", function()
        task.spawn(function()
            local seen, order, n = {}, {}, 0
            for _, d in ipairs(Workspace:GetDescendants()) do
                n = n + 1
                if n % 5000 == 0 then task.wait() end
                local cls = d.ClassName
                if cls == "ProximityPrompt" or cls == "ClickDetector" then
                    local key = cls .. " | " .. (d.Parent and d.Parent.Name or "?") .. (cls == "ProximityPrompt" and (" | " .. d.ActionText .. " | " .. d.ObjectText) or "")
                    if not seen[key] then seen[key] = 0 order[#order + 1] = key end
                    seen[key] = seen[key] + 1
                end
            end
            local lines = {}
            for i = 1, math.min(#order, 70) do lines[i] = order[i] .. " x" .. seen[order[i]] end
            local txt = #lines > 0 and table.concat(lines, "\n") or "no prompts or click detectors found (streaming may hide far ones)"
            copyText(txt)
            notify("Prompts in map", txt, 20, true)
        end)
    end)
    button(tFarm, "Farm status", function()
        notify("Auto Farm", F.status .. "\ncollected " .. F.got .. " | pull-backs " .. F.pulls .. " | targets " .. #F.list .. " | route points " .. #cfg.Route, 8, true)
    end)
    button(tFarm, "Reset counters and visited list", function() F.got, F.pulls, F.seen, F.curSpeed = 0, 0, {}, nil end)
end

-- Misc
local tMisc = tab("Misc", "wrench")
section(tMisc, "Movement")
toggle(tMisc, "Noclip", "Noclip", function(v) if not v then noclipRestore() end end)
toggle(tMisc, "Speed", "Speed")
dropdown(tMisc, "Speed mode", "SpeedMode", { "WalkSpeed", "CFrame" })
slider(tMisc, "Speed value", "SpeedVal", 16, 250)
toggle(tMisc, "Jump boost", "Jump")
slider(tMisc, "Jump power", "JumpVal", 50, 300)
toggle(tMisc, "Infinite jump", "InfJump")
toggle(tMisc, "Fly (thumbstick + UP/DOWN buttons)", "Fly", function(v) if not v then flyStop() end end)
slider(tMisc, "Fly speed", "FlySpeed", 10, 250)
toggle(tMisc, "Spin", "Spin")
slider(tMisc, "Spin speed", "SpinSpeed", 1, 60)
section(tMisc, "Player")
toggle(tMisc, "Anti ragdoll", "AntiRagdoll", setAntiRagdoll)
toggle(tMisc, "Anti AFK", "AntiAFK", setAntiAFK)
section(tMisc, "World")
toggle(tMisc, "Fullbright", "Fullbright", setLighting)
toggle(tMisc, "No fog", "NoFog", setLighting)
dropdown(tMisc, "Time of day", "TimeOfDay", { "Default", "Morning", "Noon", "Evening", "Night" }, setLighting)

-- Extras / Players tabs + extra controls appended to the other tabs
do
    local X = { fps = 60, name = "", spec = false, follow = false, stick = false, mark = false, capApplied = 0 }

    -- crosshair: 4 arms + optional center dot
    X.cross = {}
    for i = 1, 5 do
        local f = Instance.new("Frame")
        f.BorderSizePixel = 0; f.AnchorPoint = Vector2.new(0.5, 0.5); f.Visible = false; f.Parent = overlay
        X.cross[i] = f
    end

    -- stats panel: rounded, accent outline, colored values, rich text
    X.pnl = Instance.new("TextLabel")
    X.pnl.BackgroundColor3 = Color3.fromRGB(12, 10, 22); X.pnl.BackgroundTransparency = 0.2; X.pnl.BorderSizePixel = 0
    X.pnl.RichText = true; X.pnl.Font = Enum.Font.GothamBold; X.pnl.TextSize = 13; X.pnl.Text = ""
    X.pnl.TextColor3 = Color3.fromRGB(235, 230, 255); X.pnl.TextXAlignment = Enum.TextXAlignment.Left
    X.pnl.AutomaticSize = Enum.AutomaticSize.XY; X.pnl.Size = UDim2.fromOffset(0, 0); X.pnl.Visible = false; X.pnl.Parent = overlay
    do
        local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0, 8) cr.Parent = X.pnl
        X.sk = Instance.new("UIStroke") X.sk.Color = ACCENT X.sk.Thickness = 1.5 X.sk.Transparency = 0.15 X.sk.Parent = X.pnl
        accentStrokes[#accentStrokes + 1] = X.sk
        local pd = Instance.new("UIPadding")
        pd.PaddingLeft = UDim.new(0, 9) pd.PaddingRight = UDim.new(0, 9) pd.PaddingTop = UDim.new(0, 6) pd.PaddingBottom = UDim.new(0, 6)
        pd.Parent = X.pnl
        X.sc = Instance.new("UIScale") X.sc.Parent = X.pnl
    end
    X.POS = {
        ["Top right"] = { Vector2.new(1, 0), UDim2.new(1, -8, 0, 36) }, ["Top left"] = { Vector2.new(0, 0), UDim2.new(0, 8, 0, 36) },
        ["Bottom right"] = { Vector2.new(1, 1), UDim2.new(1, -8, 1, -8) }, ["Bottom left"] = { Vector2.new(0, 1), UDim2.new(0, 8, 1, -8) },
    }

    local function findPlayer(q)
        q = string.lower(q or "")
        if q == "" then return nil end
        local best
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local n, d = string.lower(p.Name), string.lower(p.DisplayName)
                if n == q or d == q then return p end
                if not best and (string.find(n, q, 1, true) or string.find(d, q, 1, true)) then best = p end
            end
        end
        return best
    end

    conn(RunService.RenderStepped:Connect(function(dt)
        pcall(function()
            X.fps = X.fps + (1 / math.max(dt, 0.0001) - X.fps) * 0.1
            local cam = Workspace.CurrentCamera
            COLORS.Cop, COLORS.Criminal, COLORS.Other, COLORS.Wanted = C3(cfg.ColCop), C3(cfg.ColCrim), C3(cfg.ColOther), C3(cfg.ColWanted)

            -- crosshair
            local vs = cam.ViewportSize
            local g, sz, th = cfg.CrossGap, cfg.CrossSize, cfg.CrossThick
            local cx, cy = vs.X / 2, vs.Y / 2
            local specs = {
                { cx, cy - g - sz / 2, th, sz }, { cx, cy + g + sz / 2, th, sz },
                { cx - g - sz / 2, cy, sz, th }, { cx + g + sz / 2, cy, sz, th }, { cx, cy, th + 1, th + 1 },
            }
            local col = C3(cfg.CrossColor)
            for i, f in ipairs(X.cross) do
                local sp = specs[i]
                f.Visible = cfg.Crosshair and (i < 5 or cfg.CrossDot); f.BackgroundTransparency = 0; f.BackgroundColor3 = col
                f.Position = UDim2.fromOffset(sp[1], sp[2]); f.Size = UDim2.fromOffset(sp[3], sp[4])
            end

            -- stats panel
            local lines, parts = {}, {}
            if cfg.StatsMark then lines[#lines + 1] = '<font color="#' .. X.sk.Color:ToHex() .. '">ANGELHUB</font> <font color="#8a85a8">' .. VERSION .. '</font>' end
            if cfg.StatsFPS then
                local f = math.floor(X.fps + 0.5)
                parts[#parts + 1] = '<font color="#' .. (f >= 50 and "55ff88" or (f >= 30 and "ffd24a" or "ff5566")) .. '">' .. f .. '</font> FPS'
            end
            if cfg.StatsPing then
                local ping = 0
                pcall(function() ping = LP:GetNetworkPing() * 1000 end)
                ping = math.floor(ping + 0.5)
                parts[#parts + 1] = '<font color="#' .. (ping < 80 and "55ff88" or (ping < 150 and "ffd24a" or "ff5566")) .. '">' .. ping .. '</font> ms'
            end
            if cfg.StatsPlayers then parts[#parts + 1] = #Players:GetPlayers() .. "/" .. Players.MaxPlayers .. ' <font color="#8a85a8">players</font>' end
            if #parts > 0 then lines[#lines + 1] = table.concat(parts, '  <font color="#6a6585">|</font>  ') end
            X.pnl.Visible = cfg.StatsHUD and #lines > 0
            if X.pnl.Visible then
                local pos = X.POS[cfg.StatsPos] or X.POS["Top right"]
                X.pnl.AnchorPoint = pos[1]; X.pnl.Position = pos[2]
                X.sc.Scale = cfg.StatsScale / 100
                X.pnl.Text = table.concat(lines, "\n")
            end

            -- camera / world
            if cfg.FOVOn then
                if not X.fovOrig then X.fovOrig = cam.FieldOfView end
                cam.FieldOfView = cfg.FOVVal
                FS.base = cfg.FOVVal
            elseif X.fovOrig then cam.FieldOfView = X.fovOrig FS.base = X.fovOrig X.fovOrig = nil end
            if cfg.GravityOn then
                if not X.gravOrig then X.gravOrig = Workspace.Gravity end
                Workspace.Gravity = cfg.GravityVal
            elseif X.gravOrig then Workspace.Gravity = X.gravOrig X.gravOrig = nil end
            if cfg.ZoomUnlock then
                if not X.zoomOrig then X.zoomOrig = LP.CameraMaxZoomDistance end
                LP.CameraMaxZoomDistance = 10000
            elseif X.zoomOrig then LP.CameraMaxZoomDistance = X.zoomOrig X.zoomOrig = nil end
            if cfg.ClockOn then
                if not X.clockOrig then X.clockOrig = Lighting.ClockTime end
                Lighting.ClockTime = cfg.ClockVal
            elseif X.clockOrig then Lighting.ClockTime = X.clockOrig X.clockOrig = nil end
            if cfg.FirstPerson then LP.CameraMode = Enum.CameraMode.LockFirstPerson X.fp = true
            elseif X.fp then LP.CameraMode = Enum.CameraMode.Classic X.fp = false end
            local want = cfg.FpsCapOn and cfg.FpsCap or 0
            if want ~= X.capApplied and type(setfpscap) == "function" then
                X.capApplied = want
                pcall(setfpscap, want > 0 and want or 60)
            end

            -- character helpers
            local h, r = hum(), root()
            if cfg.FreezeSelf then if r then r.Anchored = true X.frozen = true end
            elseif X.frozen then if r then r.Anchored = false end X.frozen = false end
            if cfg.AntiVoid and h and r then
                if h.FloorMaterial ~= Enum.Material.Air and r.Position.Y > Workspace.FallenPartsDestroyHeight + 150 then X.safe = r.CFrame
                elseif r.Position.Y < Workspace.FallenPartsDestroyHeight + 60 and X.safe then
                    r.CFrame = X.safe + Vector3.new(0, 5, 0); r.AssemblyLinearVelocity = Vector3.zero
                end
            end
            if cfg.BHop and h and UIS:IsKeyDown(Enum.KeyCode.Space) and h.FloorMaterial ~= Enum.Material.Air then h:ChangeState(Enum.HumanoidStateType.Jumping) end

            -- target player helpers
            local tp = (X.follow or X.stick or X.mark) and findPlayer(X.name) or nil
            local _, _, tr = nil, nil, nil
            if tp then _, _, tr = alive(tp) end
            if tr then
                if X.follow and h then h:MoveTo(tr.Position) end
                if X.stick and r then r.CFrame = tr.CFrame * CFrame.new(0, 0, 4) end
            end
            if X.mark and tp and tp.Character then
                if not X.hl then
                    X.hl = Instance.new("Highlight")
                    X.hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; X.hl.FillTransparency = 0.6
                    X.hl.FillColor = Color3.fromRGB(255, 255, 0); X.hl.OutlineColor = Color3.fromRGB(255, 255, 0)
                    if not pcall(function() X.hl.Parent = CoreGui end) then X.hl.Parent = GUI_PARENT end
                end
                X.hl.Adornee = tp.Character; X.hl.Enabled = true
            elseif X.hl then X.hl.Enabled = false end
        end)
    end))
    onUnload(function()
        pcall(function() if X.fovOrig then Workspace.CurrentCamera.FieldOfView = X.fovOrig end end)
        pcall(function() if X.gravOrig then Workspace.Gravity = X.gravOrig end end)
        pcall(function() if X.zoomOrig then LP.CameraMaxZoomDistance = X.zoomOrig end end)
        pcall(function() if X.clockOrig then Lighting.ClockTime = X.clockOrig end end)
        pcall(function() if X.fp then LP.CameraMode = Enum.CameraMode.Classic end end)
        pcall(function() if X.frozen then local r = root() if r then r.Anchored = false end end end)
        pcall(function() if X.capApplied > 0 and type(setfpscap) == "function" then setfpscap(60) end end)
        pcall(function() local h = hum() if h and X.spec then Workspace.CurrentCamera.CameraSubject = h end end)
        pcall(function() if X.hl then X.hl:Destroy() end end)
    end)

    -- Ctrl+Click teleport, panic key
    conn(UIS.InputBegan:Connect(function(input, gp)
        if cfg.PanicKey and input.KeyCode == Enum.KeyCode.End and GENV and GENV.__AngelHubUnload then GENV.__AngelHubUnload() return end
        if gp or not cfg.ClickTP or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if not (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then return end
        pcall(function()
            local r, m = root(), LP:GetMouse()
            if r and m.Hit then r.CFrame = CFrame.new(m.Hit.Position + Vector3.new(0, 3, 0)) end
        end)
    end))

    -- auto rejoin when the client gets an error / kick message
    pcall(function()
        conn(game:GetService("GuiService").ErrorMessageChanged:Connect(function()
            if cfg.AutoRejoin then
                task.wait(3)
                pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end)
            end
        end))
    end)

    -- triggerbot: fires the held tool when a target is under the crosshair
    X.trigNext = 0
    conn(RunService.Heartbeat:Connect(function()
        if not cfg.Trigger or not heldTool then return end
        pcall(function()
            local now = os.clock()
            if now < X.trigNext then return end
            local t = pickTarget(cfg.TriggerFOV, cfg.AimPart, true)
            if t then
                X.trigNext = now + cfg.TriggerDelayMs / 1000
                FS.synth = now + 0.15
                heldTool:Activate()
            end
        end)
    end))

    local function needPlayer()
        local p = findPlayer(X.name)
        if not p then notify("Players", "No player matches '" .. X.name .. "'. Type part of a name first.", 4, true) end
        return p
    end
    local function nearestBy(pred)
        local myRoot = root()
        if not myRoot then return nil end
        local best, bd
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and pred(p) then
                local _, _, r = alive(p)
                if r then local d = (r.Position - myRoot.Position).Magnitude if not bd or d < bd then bd, best = d, r end end
            end
        end
        return best
    end

    -- ======== extra controls in existing tabs
    section(tCombat, "More targeting")
    dropdown(tCombat, "Target priority", "AimPriority", { "Closest to crosshair", "Closest to you", "Lowest health" })
    slider(tCombat, "Max target distance (0 = unlimited)", "AimMaxDist", 0, 2000)
    section(tCombat, "Triggerbot")
    toggle(tCombat, "Triggerbot (fires the held tool when a target is under the crosshair)", "Trigger")
    slider(tCombat, "Trigger FOV (px)", "TriggerFOV", 4, 80)
    slider(tCombat, "Trigger delay (ms)", "TriggerDelayMs", 30, 500)

    section(tVis, "ESP extras")
    toggle(tVis, "Show held tool next to the name", "ESPTool")
    slider(tVis, "Chams fill transparency %", "ChamsFill", 0, 100)
    section(tVis, "ESP colors")
    colorpick(tVis, "Cop color", "ColCop")
    colorpick(tVis, "Criminal color", "ColCrim")
    colorpick(tVis, "Other color", "ColOther")
    colorpick(tVis, "Wanted color", "ColWanted")

    section(tSD, "Find players")
    button(tSD, "Teleport to nearest criminal", function()
        local r = nearestBy(function(p) return roleOf(p) == "Criminal" end)
        if r then tpTo(r.CFrame * CFrame.new(0, 0, 5)) else notify("Teleport", "No criminal found", 3) end
    end)
    button(tSD, "Teleport to nearest cop", function()
        local r = nearestBy(function(p) return roleOf(p) == "Cop" end)
        if r then tpTo(r.CFrame * CFrame.new(0, 0, 5)) else notify("Teleport", "No cop found", 3) end
    end)
    button(tSD, "Teleport to nearest wanted player", function()
        local r = nearestBy(function(p) return isWanted(p) end)
        if r then tpTo(r.CFrame * CFrame.new(0, 0, 5)) else notify("Teleport", "No wanted player found", 3) end
    end)
    button(tSD, "List wanted players with stars (copies)", function()
        local lines = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local w, n = wantedInfo(p)
                if w then lines[#lines + 1] = p.DisplayName .. " (" .. p.Name .. ")" .. (n and (" " .. n .. " stars") or "") end
            end
        end
        local txt = #lines > 0 and table.concat(lines, "\n") or "Nobody wanted (or the star stat name is not recognized: use the stats dump)"
        copyText(txt)
        notify("Wanted", txt, 12, true)
    end)
    section(tSD, "Waypoints")
    dropdown(tSD, "Waypoint slot", "WpSlot", { "1", "2", "3", "4", "5" })
    button(tSD, "Save my position in this slot", function()
        local r = root()
        if r then
            cfg.Waypoints[cfg.WpSlot] = { r.Position.X, r.Position.Y, r.Position.Z }
            notify("Waypoint", "Saved slot " .. cfg.WpSlot, 3)
        end
    end)
    button(tSD, "Teleport to this slot", function()
        local w = cfg.Waypoints[cfg.WpSlot]
        if w and w[1] then tpTo(CFrame.new(w[1], w[2] + 3, w[3])) else notify("Waypoint", "Slot " .. cfg.WpSlot .. " is empty", 3) end
    end)
    button(tSD, "Clear this slot", function() cfg.Waypoints[cfg.WpSlot] = nil notify("Waypoint", "Cleared slot " .. cfg.WpSlot, 3) end)

    section(tMisc, "More")
    toggle(tMisc, "Anti void (returns you to the last safe spot)", "AntiVoid")
    toggle(tMisc, "Bunny hop (hold Space, PC)", "BHop")
    toggle(tMisc, "Freeze character (anchor)", "FreezeSelf")
    toggle(tMisc, "Force first person", "FirstPerson")

    local tEx = tab("Extras", "sparkles")
    section(tEx, "Stats panel (FPS / ping)")
    toggle(tEx, "Show stats panel", "StatsHUD")
    toggle(tEx, "Show AngelHub header", "StatsMark")
    toggle(tEx, "Show FPS", "StatsFPS")
    toggle(tEx, "Show ping", "StatsPing")
    toggle(tEx, "Show player count", "StatsPlayers")
    dropdown(tEx, "Panel position", "StatsPos", { "Top right", "Top left", "Bottom right", "Bottom left" })
    slider(tEx, "Panel size %", "StatsScale", 70, 160)
    section(tEx, "Crosshair")
    toggle(tEx, "Custom crosshair", "Crosshair")
    toggle(tEx, "Center dot", "CrossDot")
    slider(tEx, "Crosshair size", "CrossSize", 2, 40)
    slider(tEx, "Crosshair gap", "CrossGap", 0, 30)
    slider(tEx, "Crosshair thickness", "CrossThick", 1, 6)
    colorpick(tEx, "Crosshair color", "CrossColor")
    section(tEx, "Camera")
    toggle(tEx, "Custom field of view", "FOVOn")
    slider(tEx, "Field of view", "FOVVal", 40, 120)
    toggle(tEx, "Unlock max zoom-out", "ZoomUnlock")
    section(tEx, "World")
    toggle(tEx, "Custom gravity", "GravityOn")
    slider(tEx, "Gravity (default about 196)", "GravityVal", 20, 400)
    toggle(tEx, "Custom time of day", "ClockOn")
    slider(tEx, "Clock time (hour)", "ClockVal", 0, 24)
    toggle(tEx, "Ctrl + Click teleport (PC)", "ClickTP")
    section(tEx, "Performance / session")
    toggle(tEx, "FPS cap (needs setfpscap)", "FpsCapOn")
    slider(tEx, "FPS cap value", "FpsCap", 30, 360)
    toggle(tEx, "Auto rejoin on error / kick", "AutoRejoin")
    button(tEx, "Reset character", function() local h = hum() if h then h.Health = 0 end end)
    button(tEx, "Rejoin this server", function()
        local ok, err = pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end)
        if not ok then notify("Rejoin", tostring(err), 5, true) end
    end)
    button(tEx, "Server hop (needs HttpGet to roblox.com)", function()
        local ok, err = pcall(function()
            local HS = game:GetService("HttpService")
            local data = HS:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
            local pick
            for _, sv in ipairs(data.data or {}) do
                if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers - 1 then pick = sv break end
            end
            if not pick then error("no suitable server found") end
            game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, pick.id, LP)
        end)
        if not ok then notify("Server hop", tostring(err), 6, true) end
    end)

    local tPl = tab("Players", "users")
    section(tPl, "Target player")
    pcall(function() tPl:Input({ Title = "Player name (part of name or display name)", Placeholder = "name", Callback = function(v) X.name = tostring(v or "") end }) end)
    button(tPl, "Use nearest player", function()
        local r = nearestPlayer()
        local p = r and Players:GetPlayerFromCharacter(r.Parent)
        if p then X.name = p.Name notify("Players", "Target: " .. p.Name, 3, true) else notify("Players", "No player nearby", 3, true) end
    end)
    button(tPl, "Teleport to target", function()
        local p = needPlayer()
        local _, _, r = nil, nil, nil
        if p then _, _, r = alive(p) end
        if r then tpTo(r.CFrame * CFrame.new(0, 0, 4)) elseif p then notify("Players", p.Name .. " has no live character", 3, true) end
    end)
    section(tPl, "Watch / follow")
    button(tPl, "Spectate target", function()
        local p = needPlayer()
        local c = p and p.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then Workspace.CurrentCamera.CameraSubject = h X.spec = true elseif p then notify("Players", "Nothing to spectate", 3, true) end
    end)
    button(tPl, "Stop spectating", function()
        local h = hum()
        if h then Workspace.CurrentCamera.CameraSubject = h end
        X.spec = false
    end)
    pcall(function() tPl:Toggle({ Title = "Follow target (walk to them)", Value = false, Default = false, Callback = function(v) X.follow = v == true end }) end)
    pcall(function() tPl:Toggle({ Title = "Stick to target (loop teleport)", Value = false, Default = false, Callback = function(v) X.stick = v == true end }) end)
    pcall(function() tPl:Toggle({ Title = "Mark target (yellow outline)", Value = false, Default = false, Callback = function(v) X.mark = v == true end }) end)
    section(tPl, "Info")
    button(tPl, "Show target info (team, stars, stats; copies)", function()
        local p = needPlayer()
        if p then
            local txt = dumpPlayer(p)
            copyText(txt)
            notify("Player info", txt, 15, true)
        end
    end)
    button(tPl, "Copy target profile link", function()
        local p = needPlayer()
        if p then notify("Players", copyText("https://www.roblox.com/users/" .. p.UserId .. "/profile") and "Profile link copied" or "Clipboard unsupported", 3, true) end
    end)
    button(tPl, "List all players with role / stars", function()
        local lines = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local w, n = wantedInfo(p)
                lines[#lines + 1] = p.Name .. " [" .. roleOf(p) .. "]" .. (w and (" WANTED" .. (n and (" " .. n .. "*") or "")) or "")
            end
        end
        local txt = #lines > 0 and table.concat(lines, "\n") or "Nobody else in the server"
        copyText(txt)
        notify("Players", txt, 15, true)
    end)
end

-- Settings
local tSet = tab("Settings", "settings")
section(tSet, "AngelHub")
para(tSet, "AngelHub " .. VERSION, "Discord: " .. DISCORD_URL)
button(tSet, "Copy Discord link", function()
    if copyText(DISCORD_URL) then notify("Discord", "Link copied", 3, true) else notify("Discord", "Clipboard unsupported here. Link: " .. DISCORD_URL, 10, true) end
end)
section(tSet, "License")
do
    local KI = GENV and GENV.__AngelHubKeyInfo
    local function licText()
        if not KI then return "No license information (the key system was skipped)." end
        local who = (KI.user == "free") and "Free key" or ("Key: " .. KI.user)
        local left
        if not KI.exp then
            left = "Time left: unknown"
        else
            local s = KI.exp - os.time()
            if s > 5 * 365 * 86400 then left = "Time left: permanent"
            elseif s <= 0 then left = "Time left: expired"
            else left = string.format("Time left: %dd %02dh %02dm %02ds", s // 86400, s % 86400 // 3600, s % 3600 // 60, s % 60) end
        end
        return who .. "  (" .. KI.key .. ")\n" .. left
    end
    local lic
    pcall(function() lic = tSet:Paragraph({ Title = "Key activated", Desc = licText() }) end)
    if lic then
        local stopLic = false
        onUnload(function() stopLic = true end)
        task.spawn(function()
            while not stopLic do
                task.wait(1)
                pcall(function() if lic.SetDesc then lic:SetDesc(licText()) end end)
            end
        end)
    end
    button(tSet, "Show license / time left", function() notify("License", licText(), 6, true) end)
end
toggle(tSet, "Mobile HUD buttons (AIM / UP / DOWN)", "MobileHUD")
dropdown(tSet, "Menu toggle key (PC)", "MenuKey", { "RightShift", "RightControl", "Insert", "Home", "Delete", "F4", "K" }, function(v)
    pcall(function() Window:SetToggleKey(Enum.KeyCode[v]) end)
end)
toggle(tSet, "Panic key: End unloads AngelHub", "PanicKey")
toggle(tSet, "Edit HUD: drag the buttons where you want", "HudEditUI", function(v) hudEdit = v end)
button(tSet, "Reset HUD button positions", function() cfg.HudPos = {} placeHud() end)
section(tSet, "Menu color")
local THEMES = {
    ["AH Purple"] = Color3.fromRGB(140, 60, 255), ["AH Cyan"] = Color3.fromRGB(0, 200, 230), ["AH Red"] = Color3.fromRGB(235, 60, 60),
    ["AH Green"] = Color3.fromRGB(60, 220, 110), ["AH Orange"] = Color3.fromRGB(255, 150, 30), ["AH Pink"] = Color3.fromRGB(255, 90, 180),
    ["AH Gold"] = Color3.fromRGB(255, 200, 40), ["AH Ocean"] = Color3.fromRGB(30, 120, 255), ["AH Mint"] = Color3.fromRGB(80, 255, 200),
    ["AH Crimson"] = Color3.fromRGB(190, 20, 60), ["AH Lavender"] = Color3.fromRGB(190, 150, 255), ["AH Mono"] = Color3.fromRGB(210, 210, 210),
    ["AH Lime"] = Color3.fromRGB(150, 255, 40), ["AH Sunset"] = Color3.fromRGB(255, 100, 70),
}
local themeNames = {}
local themeFail = false
local function addTheme(name, accent)
    local ok = pcall(function()
        WindUI:AddTheme({ Name = name, Accent = accent, Dialog = accent:Lerp(Color3.new(0, 0, 0), 0.93), Outline = accent, Text = Color3.fromRGB(240, 235, 255),
            Placeholder = Color3.fromRGB(140, 130, 170), Background = accent:Lerp(Color3.new(0, 0, 0), 0.93), Button = accent:Lerp(Color3.new(0, 0, 0), 0.8), Icon = accent })
    end)
    if not ok then themeFail = true end
end
local function setTheme(name)
    local ok = pcall(function() WindUI:SetTheme(name) end)
    if not ok and not themeFail then themeFail = true notify("Menu color", "This WindUI version rejected the theme call.", 5) end
end
for name, col in pairs(THEMES) do addTheme(name, col) themeNames[#themeNames + 1] = name end
table.sort(themeNames)
pcall(function()
    tSet:Dropdown({ Title = "Menu theme", Values = themeNames, Value = cfg.Theme, Callback = function(v)
        cfg.Theme = v setTheme(v) if THEMES[v] then applyAccent(THEMES[v]) end
    end })
end)
local pickTok, customN = 0, 0
pcall(function()
    tSet:Colorpicker({ Title = "Custom menu color", Default = Color3.fromRGB(140, 60, 255), Callback = function(c)
        if typeof(c) ~= "Color3" then return end
        pickTok = pickTok + 1
        local my = pickTok
        task.delay(0.3, function()
            if my == pickTok then customN = customN + 1 local nm = "AH Custom " .. customN addTheme(nm, c) setTheme(nm) applyAccent(c) end
        end)
    end })
end)
section(tSet, "Notifications")
toggle(tSet, "Notifications (on-screen messages)", "Notifs", function(v) notify("Notifications", v and "ON" or "OFF (errors and diagnostics still show)", 3, true) end)
slider(tSet, "Notification duration (s)", "NotifDur", 1, 10)
section(tSet, "Config manager")
para(tSet, "Named configs", CFGM.supported() and ("Saved in the executor workspace folder '" .. CFGM.dir .. "'.") or "This executor has no file functions, so configs cannot be saved.")
pcall(function() tSet:Input({ Title = "New config name", Placeholder = "e.g. legit, rage", Callback = function(v) CFGM.name = tostring(v or "") end }) end)
CFGM.refresh()
pcall(function()
    CFGM.dd = tSet:Dropdown({ Title = "Saved configs", Values = (#CFGM.names > 0 and CFGM.names or { "(none)" }), Value = CFGM.sel or "(none)",
        Callback = function(v) CFGM.sel = v end })
end)
button(tSet, "Save config (name field; empty = timestamp name)", function()
    local nm = CFGM.clean(CFGM.name)
    if nm == "" then nm = "cfg" .. os.date("%m%d_%H%M%S") end
    local ok, res = CFGM.save(nm)
    if ok then CFGM.sel = res end
    CFGM.refresh()
    notify("Config", ok and ("Saved: " .. res) or ("Save failed: " .. tostring(res)), 4, true)
end)
button(tSet, "Load selected config", function()
    local ok, res = CFGM.load(CFGM.sel or "")
    notify("Config", ok and ("Loaded " .. tostring(CFGM.sel) .. " (" .. res .. ")") or ("Load failed: " .. tostring(res)), 5, true)
end)
button(tSet, "Delete selected config", function()
    local nm = CFGM.sel
    local ok, res = CFGM.delete(nm or "")
    CFGM.sel = nil
    CFGM.refresh()
    notify("Config", ok and ("Deleted: " .. tostring(nm)) or ("Delete failed: " .. tostring(res)), 4, true)
end)
button(tSet, "Refresh / show config list", function()
    local names = CFGM.refresh()
    notify("Configs", #names > 0 and table.concat(names, ", ") or "No saved configs yet", 8, true)
end)
button(tSet, "Reset everything to default settings", function()
    CFGM.reset()
    notify("Config", "All settings reset to defaults", 4, true)
end)
button(tSet, "Copy current config as text", function()
    notify("Config", copyText(CFGM.exportText()) and "Config text copied" or "Clipboard unsupported here", 3, true)
end)
pcall(function() tSet:Input({ Title = "Paste config text here", Placeholder = "{...}", Callback = function(v) CFGM.paste = tostring(v or "") end }) end)
button(tSet, "Import pasted config text", function()
    local ok, res = CFGM.importText(CFGM.paste)
    notify("Config", ok and ("Imported (" .. res .. ")") or ("Import failed: " .. tostring(res)), 4, true)
end)
pcall(function()
    tSet:Toggle({ Title = "Auto-load the last used config on start", Value = CFGM.getAuto(), Default = CFGM.getAuto(), Callback = function(v) CFGM.setAuto(v == true) end })
end)
CFGM.afterLoad = function()
    pcall(function() Window:SetToggleKey(Enum.KeyCode[cfg.MenuKey]) end)
    setTheme(cfg.Theme)
    if THEMES[cfg.Theme] then applyAccent(THEMES[cfg.Theme]) end
end
section(tSet, "Diagnostics")
button(tSet, "Executor capabilities", function()
    local function y(f) return f and "yes" or "no" end
    notify("Capabilities", "clipboard " .. y(setclipboard or toclipboard) .. " | hooks " .. y(hookmetamethod) .. " | files " .. y(writefile) ..
        " | fireprompt " .. y(fireproximityprompt) .. " | mobile " .. tostring(IS_MOBILE), 8, true)
end)
button(tSet, "Unload AngelHub", function() if GENV and GENV.__AngelHubUnload then GENV.__AngelHubUnload() end end)

-- apply persisted toggles that need side effects
setAntiAFK(cfg.AntiAFK)
if CFGM.getAuto() then
    local ln = CFGM.lastName()
    if ln then local ok, res = CFGM.load(ln) notify("Config", ok and ("Auto-loaded " .. ln) or ("Auto-load failed: " .. tostring(res)), 4, true) end
end

local unloaded = false
local function unload()
    if unloaded then return end
    unloaded = true
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    for i = #cleanups, 1, -1 do pcall(cleanups[i]) end
    if GENV then GENV.__AngelHubUnload = nil end
end
if GENV then GENV.__AngelHubUnload = unload end

notify("AngelHub " .. VERSION, IS_MOBILE and "Loaded. Tap the AngelHub button to open the menu." or "Loaded. RightShift toggles the menu.", 5)
