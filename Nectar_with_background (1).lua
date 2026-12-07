local env = (getgenv and getgenv()) or _G
if env.NectarUnload then pcall(env.NectarUnload) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local LogService = game:GetService("LogService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")
local Stats = game:GetService("Stats")
local VirtualUser
pcall(function() VirtualUser = game:GetService("VirtualUser") end)

if not game:IsLoaded() then game.Loaded:Wait() end
local LP = Players.LocalPlayer
while not LP do task.wait() LP = Players.LocalPlayer end
while not workspace.CurrentCamera do task.wait() end

local alive = true
local conns, objs = {}, {}
local function on(sig, fn)
	local c = sig:Connect(fn)
	conns[#conns + 1] = c
	return c
end
local function mount(g)
	local ok = pcall(function() g.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not ok or not g.Parent then g.Parent = LP:WaitForChild("PlayerGui") end
	objs[#objs + 1] = g
end
local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(i, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, i) end
local function stroke(i, t, c, th) return new("UIStroke", { Color = c or Color3.new(1, 1, 1), Transparency = t or 0.88, Thickness = th or 1 }, i) end

local WHITE = Color3.new(1, 1, 1)
local TXT = Color3.fromRGB(242, 244, 248)
local DIM = Color3.fromRGB(160, 166, 180)
local ord = 0
local function nextOrder() ord = ord + 1 return ord end

local THEMES = {
	{ name = "Leafy Green", acc = Color3.fromRGB(88, 214, 120), acc2 = Color3.fromRGB(44, 156, 88), on = Color3.fromRGB(6, 26, 14) },
	{ name = "Crimson Red", acc = Color3.fromRGB(236, 64, 78), acc2 = Color3.fromRGB(162, 28, 50), on = Color3.fromRGB(255, 255, 255) },
	{ name = "Orange Ember", acc = Color3.fromRGB(255, 140, 48), acc2 = Color3.fromRGB(230, 82, 30), on = Color3.fromRGB(34, 12, 2) },
	{ name = "White & Black", acc = Color3.fromRGB(246, 246, 248), acc2 = Color3.fromRGB(190, 192, 198), on = Color3.fromRGB(8, 8, 10) },
	{ name = "Ocean Blue", acc = Color3.fromRGB(66, 158, 255), acc2 = Color3.fromRGB(34, 98, 222), on = Color3.fromRGB(255, 255, 255) },
	{ name = "Royal Purple", acc = Color3.fromRGB(158, 110, 255), acc2 = Color3.fromRGB(108, 66, 224), on = Color3.fromRGB(255, 255, 255) },
	{ name = "Rose Pink", acc = Color3.fromRGB(255, 108, 172), acc2 = Color3.fromRGB(224, 68, 140), on = Color3.fromRGB(255, 255, 255) },
	{ name = "Aqua Mint", acc = Color3.fromRGB(74, 228, 206), acc2 = Color3.fromRGB(38, 168, 192), on = Color3.fromRGB(4, 28, 28) },
	{ name = "Golden Honey", acc = Color3.fromRGB(255, 206, 66), acc2 = Color3.fromRGB(230, 156, 28), on = Color3.fromRGB(40, 26, 0) },
	{ name = "Midnight Indigo", acc = Color3.fromRGB(116, 128, 255), acc2 = Color3.fromRGB(72, 82, 206), on = Color3.fromRGB(255, 255, 255) },
}
local function findTheme(name)
	for _, t in ipairs(THEMES) do
		if t.name == name then return t end
	end
	return nil
end

local S = {
	theme = "Leafy Green", uiSize = 100, editorFont = 12, blur = true, anim = true, notif = true, streamer = false,
	topbar = true, drag = true, console = true, antiafk = true, raknet = false, fps = "Max", pos = "Center", follow = true,
	clickSounds = false, clickVolume = 0.45, movementSpeed = 16, jumpPower = 50,
	bgImage = "", bgOpacity = 70, bgDim = 30, bgScale = "Crop",
}
local FILE_S, FILE_SC = "Nectar/settings.json", "Nectar/scripts.json"
local function readJson(path)
	if not (isfile and readfile) then return nil end
	local ok, data = pcall(function()
		if isfile(path) then return HttpService:JSONDecode(readfile(path)) end
		return nil
	end)
	if ok then return data end
	return nil
end
local function writeJson(path, tbl)
	if not writefile then return end
	pcall(function()
		if makefolder and not (isfolder and isfolder("Nectar")) then makefolder("Nectar") end
		writefile(path, HttpService:JSONEncode(tbl))
	end)
end
local function saveSettings() writeJson(FILE_S, S) end
do
	local saved = readJson(FILE_S)
	if type(saved) == "table" then
		for k, v in pairs(saved) do
			if S[k] ~= nil and type(S[k]) == type(v) then S[k] = v end
		end
	end
	if not findTheme(S.theme) then S.theme = "Leafy Green" end
	S.uiSize = math.clamp(S.uiSize, 60, 140)
	S.editorFont = math.clamp(S.editorFont, 8, 24)
	S.clickVolume = math.clamp(tonumber(S.clickVolume) or 0.45, 0, 1)
	S.movementSpeed = math.clamp(tonumber(S.movementSpeed) or 16, 0, 100)
	S.jumpPower = math.clamp(tonumber(S.jumpPower) or 50, 0, 150)
	S.bgOpacity = math.clamp(tonumber(S.bgOpacity) or 70, 10, 100)
	S.bgDim = math.clamp(tonumber(S.bgDim) or 30, 0, 80)
	if S.bgScale ~= "Crop" and S.bgScale ~= "Fit" and S.bgScale ~= "Stretch" then S.bgScale = "Crop" end
	if S.pos ~= "Center" and S.pos ~= "Top" and S.pos ~= "Bottom" then S.pos = "Center" end
	if S.tabPlacement ~= "Top" and S.tabPlacement ~= "Bottom" and S.tabPlacement ~= "Left" and S.tabPlacement ~= "Right" then S.tabPlacement = "Left" end
end

local cur = findTheme(S.theme)
local themed, gradients, onTheme = {}, {}, {}
local function paint(inst, prop, role)
	themed[#themed + 1] = { inst = inst, prop = prop, role = role }
	inst[prop] = cur[role]
	return inst
end
local function accGrad(parent, rot)
	local g = new("UIGradient", { Color = ColorSequence.new(cur.acc, cur.acc2), Rotation = rot or 0 }, parent)
	gradients[#gradients + 1] = g
	return g
end
local function tw(inst, t, props, style, dir)
	if not inst or not inst.Parent then return end
	if S.anim then
		TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props):Play()
	else
		for k, v in pairs(props) do inst[k] = v end
	end
end
local SoundService = game:GetService("SoundService")
local clickSound = new("Sound", { Name = "NectarClick", SoundId = "rbxassetid://6895079853", Volume = S.clickVolume, PlaybackSpeed = 1.04 }, SoundService)
local function playClick(force)
	if (not S.clickSounds and not force) or not alive then return end
	clickSound.Volume = S.clickVolume
	clickSound.TimePosition = 0
	pcall(function() clickSound:Play() end)
end
local function press(b)
	local sc = new("UIScale", { Scale = 1 }, b)
	on(b.MouseButton1Click, playClick)
	on(b.MouseButton1Down, function() tw(sc, 0.08, { Scale = 0.96 }) end)
	on(b.MouseButton1Up, function() tw(sc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back) end)
	on(b.MouseLeave, function() tw(sc, 0.12, { Scale = 1 }) end)
end
local function hover(b, base, hi)
	on(b.MouseEnter, function() tw(b, 0.15, { BackgroundTransparency = hi }) end)
	on(b.MouseLeave, function() tw(b, 0.2, { BackgroundTransparency = base }) end)
end

local function logo(parent, size, color)
	local holder = new("Frame", { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 }, parent)
	local bw = size * 0.16
	local function bar(cx, h, rot)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx * size, size * 0.5),
			Size = UDim2.fromOffset(bw, h * size), Rotation = rot, BackgroundColor3 = color, BorderSizePixel = 0,
		}, holder)
		corner(f, bw / 2)
	end
	bar(0.27, 0.72, 0)
	bar(0.73, 0.72, 0)
	bar(0.5, 0.86, -32.6)
	return holder
end

local gui = new("ScreenGui", { Name = "NectarUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
mount(gui)
local topGui = new("ScreenGui", { Name = "NectarOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 101, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
mount(topGui)

local function toast(text)
	if not S.notif then return end
	local t = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -50), Size = UDim2.fromOffset(0, 38),
		AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(22, 24, 30), BackgroundTransparency = 0.08,
		Text = text, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = TXT, BorderSizePixel = 0, ZIndex = 20,
	}, topGui)
	new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, t)
	corner(t, 19)
	stroke(t, 0.8)
	tw(t, 0.4, { Position = UDim2.new(0.5, 0, 0, 62) }, Enum.EasingStyle.Back)
	task.delay(2.4, function()
		tw(t, 0.3, { Position = UDim2.new(0.5, 0, 0, -50) })
		task.delay(0.4, function() t:Destroy() end)
	end)
end

local API = {}
local identity = {}
local win = new("Frame", {
	Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(660, 340),
	BackgroundColor3 = Color3.fromRGB(14, 16, 22), BackgroundTransparency = 0.10, BorderSizePixel = 0, ClipsDescendants = true, Visible = false,
}, gui)
corner(win, 24)
stroke(win, 0.84)
local winScale = new("UIScale", { Scale = 1 }, win)

local sheen = new("Frame", { Size = UDim2.new(1, 0, 0.4, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, win)
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.93), NumberSequenceKeypoint.new(1, 1) }) }, sheen)

local SIDE_W = 132
local sidebar = new("Frame", {
	Position = UDim2.fromOffset(10, 10), Size = UDim2.new(0, SIDE_W, 1, -20), BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, BorderSizePixel = 0,
}, win)
corner(sidebar, 22)
stroke(sidebar, 0.9)
local brand = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1 }, sidebar)
local brandLogo = logo(brand, 30, WHITE)
brandLogo.Position = UDim2.fromOffset(16, 11)
new("TextLabel", {
	Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -60, 1, 0), BackgroundTransparency = 1, Text = "Nectar",
	Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left,
}, brand)
local tabList = new("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -58), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, sidebar)
local tabLayout = new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, tabList)
new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, tabList)

local header = new("Frame", { Position = UDim2.fromOffset(SIDE_W + 20, 10), Size = UDim2.new(1, -(SIDE_W + 30), 0, 34), BackgroundTransparency = 1 }, win)
local pageTitle = new("TextLabel", {
	Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1, Text = "Home",
	Font = Enum.Font.GothamBold, TextSize = 19, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left,
}, header)
local content = new("Frame", { Position = UDim2.fromOffset(SIDE_W + 20, 52), Size = UDim2.new(1, -(SIDE_W + 30), 1, -62), BackgroundTransparency = 1 }, win)

local function headBtn(x, text)
	local b = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.9, Text = text, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = TXT, AutoButtonColor = false, BorderSizePixel = 0,
	}, header)
	corner(b, 16)
	press(b)
	hover(b, 0.9, 0.82)
	return b
end
local closeBtn = headBtn(0, "\u{00D7}")

local function updateLayout()
	local vs = workspace.CurrentCamera.ViewportSize
	local sc = S.uiSize / 100
	local w = math.clamp(math.floor(vs.X * 0.86 / sc), 400, 780)
	local h = math.clamp(math.floor(vs.Y * 0.86 / sc), 270, 490)
	win.Size = UDim2.fromOffset(w, h)
end
local function applyPos()
	if S.pos == "Top" then
		win.AnchorPoint = Vector2.new(0.5, 0)
		win.Position = UDim2.new(0.5, 0, 0, 58)
	elseif S.pos == "Bottom" then
		win.AnchorPoint = Vector2.new(0.5, 1)
		win.Position = UDim2.new(0.5, 0, 1, -14)
	else
		win.AnchorPoint = Vector2.new(0.5, 0.5)
		win.Position = UDim2.fromScale(0.5, 0.5)
	end
end

local TABS, tabBtns
local function applyTabPlacement()
	local p = S.tabPlacement
	local horizontal = p == "Top" or p == "Bottom"
	if horizontal then
		sidebar.AnchorPoint = Vector2.new(0, p == "Top" and 0 or 1)
		sidebar.Position = UDim2.new(0, 10, p == "Top" and 0 or 1, p == "Top" and 10 or -10)
		sidebar.Size = UDim2.new(1, -20, 0, 46)
		brand.Visible = false
		tabList.Position = UDim2.fromOffset(6, 4)
		tabList.Size = UDim2.new(1, -12, 1, -8)
		tabLayout.FillDirection = Enum.FillDirection.Horizontal
		tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		for _, n in ipairs(TABS) do tabBtns[n].btn.Size = UDim2.fromOffset(100, 36) end
		local y = p == "Top" and 66 or 10
		header.Position = UDim2.fromOffset(10, y)
		header.Size = UDim2.new(1, -20, 0, 34)
		content.Position = UDim2.fromOffset(10, y + 42)
		content.Size = UDim2.new(1, -20, 1, -(p == "Bottom" and 108 or (y + 52)))
	else
		sidebar.AnchorPoint = Vector2.new(0, 0)
		sidebar.Position = UDim2.fromOffset(p == "Left" and 10 or 0, 10)
		if p == "Right" then sidebar.Position = UDim2.new(1, -SIDE_W - 10, 0, 10) end
		sidebar.Size = UDim2.new(0, SIDE_W, 1, -20)
		brand.Visible = true
		tabList.Position = UDim2.fromOffset(0, 54)
		tabList.Size = UDim2.new(1, 0, 1, -58)
		tabLayout.FillDirection = Enum.FillDirection.Vertical
		tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		tabLayout.VerticalAlignment = Enum.VerticalAlignment.Top
		for _, n in ipairs(TABS) do tabBtns[n].btn.Size = UDim2.new(1, -16, 0, 38) end
		local x = p == "Left" and (SIDE_W + 20) or 10
		local w = p == "Left" and (SIDE_W + 30) or (SIDE_W + 20)
		header.Position = UDim2.fromOffset(x, 10)
		header.Size = UDim2.new(1, -w, 0, 34)
		content.Position = UDim2.fromOffset(x, 52)
		content.Size = UDim2.new(1, -w, 1, -62)
	end
end
updateLayout()
applyPos()
on(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateLayout)

local function button(parent, text, size, primary)
	local b = new("TextButton", {
		Size = size, BackgroundColor3 = primary and cur.acc or WHITE, BackgroundTransparency = primary and 0 or 0.92, Text = text,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = primary and cur.on or TXT, AutoButtonColor = false, BorderSizePixel = 0,
		LayoutOrder = nextOrder(),
	}, parent)
	corner(b, 14)
	press(b)
	if primary then
		paint(b, "BackgroundColor3", "acc")
		paint(b, "TextColor3", "on")
		hover(b, 0, 0.1)
	else
		hover(b, 0.92, 0.84)
	end
	return b
end

local function chips(parent, names, initial, onPick, opts)
	opts = opts or {}
	local group = { btns = {}, value = initial }
	local function style()
		for name, b in pairs(group.btns) do
			local active = name == group.value
			tw(b, 0.2, { BackgroundTransparency = active and 0 or 0.92, BackgroundColor3 = active and cur.acc or WHITE })
			b.TextColor3 = active and cur.on or TXT
		end
	end
	for _, name in ipairs(names) do
		local b = new("TextButton", {
			Size = opts.size or UDim2.fromOffset(opts.w or 90, opts.h or 32), Text = name, Font = Enum.Font.GothamMedium, TextSize = opts.ts or 13,
			TextColor3 = TXT, BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = nextOrder(),
		}, parent)
		corner(b, opts.radius or 14)
		press(b)
		on(b.MouseButton1Click, function()
			group.value = name
			style()
			onPick(name)
		end)
		group.btns[name] = b
	end
	function group.set(name)
		group.value = name
		style()
	end
	onTheme[#onTheme + 1] = style
	style()
	return group
end

TABS = { "Home", "Editor", "Scripts", "Console", "Settings", "Account" }
local pages, curTab = {}, nil
tabBtns = {}
local selectTab
for _, name in ipairs(TABS) do
	local b = new("TextButton", {
		Size = UDim2.new(1, -16, 0, 38), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = nextOrder(),
	}, tabList)
	corner(b, 19)
	paint(b, "BackgroundColor3", "acc")
	press(b)
	local lbl = new("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1, Text = name,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Center,
	}, b)
	tabBtns[name] = { btn = b, lbl = lbl }
	pages[name] = new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, content)
	on(b.MouseButton1Click, function() selectTab(name) end)
end
applyTabPlacement()

local unread = 0
local unreadLbl
selectTab = function(name)
	for _, n in ipairs(TABS) do
		local t = tabBtns[n]
		local act = n == name
		tw(t.btn, 0.25, { BackgroundTransparency = act and 0 or 1 })
		t.lbl.TextColor3 = act and cur.on or TXT
		if act then
			if curTab ~= name then
				pages[n].Position = UDim2.fromOffset(0, 14)
				pages[n].Visible = true
				tw(pages[n], 0.3, { Position = UDim2.fromOffset(0, 0) })
			end
		else
			pages[n].Visible = false
		end
	end
	curTab = name
	pageTitle.Text = string.upper(name)
	if name == "Console" then
		unread = 0
		if unreadLbl then unreadLbl.Text = "Nothing new" end
	end
end
onTheme[#onTheme + 1] = function() if curTab then selectTab(curTab) end end

local function card(parent, size)
	local f = new("Frame", { Size = size, BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, parent)
	corner(f, 18)
	stroke(f, 0.9)
	return f
end
local function label(parent, text, size, font, color, props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextSize = size, Font = font or Enum.Font.Gotham, TextColor3 = color or TXT,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, LayoutOrder = nextOrder(),
	}, parent)
	if props then for k, v in pairs(props) do l[k] = v end end
	return l
end

local TESTER = [==[
local names = { "loadstring", "getgenv", "request", "setclipboard", "writefile", "readfile", "isfile", "gethui", "hookfunction", "newcclosure", "checkcaller", "getconnections", "firesignal", "fireclickdetector", "fireproximityprompt", "setfpscap", "Drawing", "queue_on_teleport" }
local found = 0
for _, n in ipairs(names) do
	local f = loadstring("return " .. n)
	local v = f and f()
	if v ~= nil then found = found + 1 end
	print(string.format("%-20s %s", n, v ~= nil and "supported" or "missing"))
end
print(string.format("Executor check: %d / %d functions available", found, #names))
]==]
local DEFAULT_SCRIPTS = {
	{ name = "Hello world", desc = "Send your first message to the console.", code = 'print("Hello from Nectar!")' },
	{ name = "Executor Tester", desc = "Check which executor functions are available.", code = TESTER },
	{ name = "Infinite yield", desc = "Load the Infinite Yield admin commands.", code = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()' },
}
local store, recent = {}, {}
do
	local saved = readJson(FILE_SC)
	if type(saved) == "table" and #saved > 0 then
		for _, e in ipairs(saved) do
			if type(e) == "table" and type(e.name) == "string" and type(e.code) == "string" then
				store[#store + 1] = { name = e.name, desc = type(e.desc) == "string" and e.desc or "", code = e.code, fav = e.fav == true }
			end
		end
	end
	if #store == 0 then
		for _, e in ipairs(DEFAULT_SCRIPTS) do store[#store + 1] = { name = e.name, desc = e.desc, code = e.code, fav = false } end
	end
end
local function saveStore() writeJson(FILE_SC, store) end

local displayName = (LP.DisplayName ~= "" and LP.DisplayName) or LP.Name

do
	local home = pages.Home
	local left = new("Frame", { Size = UDim2.new(0.56, -8, 1, 0), BackgroundTransparency = 1 }, home)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, left)
	label(left, "Nectar", 32, Enum.Font.GothamBold, TXT, { Size = UDim2.new(1, 0, 0, 40) })
	local welcome = label(left, "", 13, Enum.Font.Gotham, DIM, { Size = UDim2.new(1, 0, 0, 20) })
	label(left, "Quick scripts", 12, Enum.Font.GothamMedium, DIM, { Size = UDim2.new(1, 0, 0, 26), TextYAlignment = Enum.TextYAlignment.Bottom })
	for _, e in ipairs(DEFAULT_SCRIPTS) do
		local row = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, Text = "", AutoButtonColor = false,
			BorderSizePixel = 0, LayoutOrder = nextOrder(),
		}, left)
		corner(row, 16)
		stroke(row, 0.92)
		press(row)
		hover(row, 0.93, 0.87)
		label(row, e.name, 14, Enum.Font.GothamMedium, TXT, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -50, 1, 0) })
		label(row, "\u{2192}", 18, Enum.Font.GothamMedium, DIM, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(24, 40), TextXAlignment = Enum.TextXAlignment.Right })
		on(row.MouseButton1Click, function() API.openInEditor(e.name, e.code) end)
	end

	local right = new("Frame", { Position = UDim2.new(0.56, 8, 0, 0), Size = UDim2.new(0.44, -8, 1, 0), BackgroundTransparency = 1 }, home)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, right)
	local function stat(title, big)
		label(right, title, 11, Enum.Font.GothamMedium, DIM, { Size = UDim2.new(1, 0, 0, 16) })
		return label(right, "", big and 18 or 15, Enum.Font.GothamMedium, TXT, { Size = UDim2.new(1, 0, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd })
	end
	local playerLbl = stat("Player", true)
	local gameLbl = stat("Game", true)
	gameLbl.Text = "Loading..."
	local statRow = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, LayoutOrder = nextOrder() }, right)
	local function mini(x, title)
		label(statRow, title, 11, Enum.Font.GothamMedium, DIM, { Position = UDim2.new(x, 0, 0, 6), Size = UDim2.new(0.33, 0, 0, 16) })
		return label(statRow, "-", 17, Enum.Font.GothamMedium, TXT, { Position = UDim2.new(x, 0, 0, 24), Size = UDim2.new(0.33, 0, 0, 24) })
	end
	local fpsLbl, pingLbl, plLbl = mini(0, "FPS"), mini(0.33, "Ping"), mini(0.66, "Players")

	identity[#identity + 1] = function()
		welcome.Text = "Welcome back, " .. (S.streamer and "Streamer" or displayName)
		playerLbl.Text = S.streamer and "@hidden" or ("@" .. LP.Name)
	end
	task.spawn(function()
		local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
		if alive then gameLbl.Text = (ok and info and info.Name) or "Unknown game" end
	end)
	local acc, frames, timer = 0, 0, 0
	on(RunService.Heartbeat, function(dt)
		acc = acc + dt
		frames = frames + 1
		timer = timer + dt
		if timer >= 0.5 then
			fpsLbl.Text = tostring(math.floor(frames / acc + 0.5))
			acc, frames, timer = 0, 0, 0
			local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
			pingLbl.Text = ok and (math.floor(ping) .. " ms") or "-"
			plLbl.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
		end
	end)
end

local KEYWORDS, BUILTINS = {}, {}
for _, k in ipairs({ "and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while", "continue" }) do KEYWORDS[k] = true end
for _, k in ipairs({ "print", "warn", "error", "pcall", "xpcall", "pairs", "ipairs", "next", "type", "typeof", "tostring", "tonumber", "select", "require", "loadstring", "game", "workspace", "script", "task", "math", "string", "table", "os", "Instance", "Enum", "Vector3", "Vector2", "CFrame", "Color3", "UDim2", "setmetatable", "getmetatable", "assert", "unpack" }) do BUILTINS[k] = true end
local C_CM, C_STR, C_NUM, C_KW, C_FN, C_BI = "#6A9955", "#CE9178", "#B5CEA8", "#569CD6", "#DCDCAA", "#4EC9B0"
local function esc(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
local function highlight(src)
	if #src > 3500 then return esc(src) end
	local out, buf, lastC = {}, {}, nil
	local function flush()
		if #buf > 0 then
			local text = esc(table.concat(buf))
			if lastC then out[#out + 1] = '<font color="' .. lastC .. '">' .. text .. "</font>" else out[#out + 1] = text end
		end
		buf = {}
	end
	local function put(color, s)
		if color ~= lastC then
			flush()
			lastC = color
		end
		buf[#buf + 1] = s
	end
	local i, n = 1, #src
	while i <= n do
		local c = src:sub(i, i)
		if src:sub(i, i + 1) == "--" then
			local lvl = src:match("^%-%-%[(=*)%[", i)
			local j
			if lvl then
				local _, e = src:find("]" .. lvl .. "]", i, true)
				j = e or n
			else
				j = (src:find("\n", i, true) or (n + 1)) - 1
			end
			put(C_CM, src:sub(i, j))
			i = j + 1
		elseif c == '"' or c == "'" then
			local j = i + 1
			while j <= n do
				local d = src:sub(j, j)
				if d == "\\" then
					j = j + 2
				elseif d == c or d == "\n" then
					break
				else
					j = j + 1
				end
			end
			j = math.min(j, n)
			put(C_STR, src:sub(i, j))
			i = j + 1
		elseif c == "[" and src:match("^%[=*%[", i) then
			local lvl = src:match("^%[(=*)%[", i)
			local _, e = src:find("]" .. lvl .. "]", i, true)
			local j = e or n
			put(C_STR, src:sub(i, j))
			i = j + 1
		elseif c:match("%d") then
			local s = src:match("^0[xX]%x+", i) or src:match("^%d+%.?%d*", i)
			put(C_NUM, s)
			i = i + #s
		elseif c:match("[%a_]") then
			local w = src:match("^[%w_]+", i)
			local after = src:match("^%s*(.)", i + #w)
			if KEYWORDS[w] then put(C_KW, w)
			elseif BUILTINS[w] then put(C_BI, w)
			elseif after == "(" then put(C_FN, w)
			else put(nil, w) end
			i = i + #w
		else
			local run = src:match("^[^%w_%-\"'%[]+", i)
			if run then
				put(nil, run)
				i = i + #run
			else
				put(nil, c)
				i = i + 1
			end
		end
	end
	flush()
	local res = table.concat(out)
	if #res > 15000 then return esc(src) end
	return res
end

local consoleAdd

do
	local ed = pages.Editor
	local docs = { { name = "Script 1", text = 'print("Nectar")' } }
	local curDoc, docCounter = 1, 1

	local strip = new("ScrollingFrame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -84, 0, 0), Size = UDim2.new(1, -176, 0, 36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
	}, ed)
	new("UIListLayout", { Padding = UDim.new(0, 8), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center }, strip)
	local tools = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(168, 36), BackgroundTransparency = 1 }, ed)
	new("UIListLayout", { Padding = UDim.new(0, 6), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center }, tools)
	local prevBtn = button(tools, "\u{2190}", UDim2.fromOffset(36, 34))
	local nextBtn = button(tools, "\u{2192}", UDim2.fromOffset(36, 34))
	local copyBtn = button(tools, "", UDim2.fromOffset(36, 34))
	local copyBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2, 0.5, -2), Size = UDim2.fromOffset(11, 14), BackgroundTransparency = 1, BorderSizePixel = 0 }, copyBtn)
	new("UIStroke", { Color = TXT, Transparency = 0.08, Thickness = 1.4 }, copyBack)
	local copyFront = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -2, 0.5, 2), Size = UDim2.fromOffset(11, 14), BackgroundColor3 = Color3.fromRGB(34, 37, 44), BorderSizePixel = 0 }, copyBtn)
	new("UIStroke", { Color = TXT, Transparency = 0.08, Thickness = 1.4 }, copyFront)
	local addBtn = button(tools, "+", UDim2.fromOffset(36, 34))

	local codeCard = new("Frame", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -92), BackgroundColor3 = Color3.fromRGB(6, 7, 10), BackgroundTransparency = 0.4, BorderSizePixel = 0, ClipsDescendants = true }, ed)
	corner(codeCard, 18)
	stroke(codeCard, 0.9)
	local scroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.XY,
	}, codeCard)
	local gutter = new("TextLabel", {
		Size = UDim2.fromOffset(34, 100), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = S.editorFont, TextColor3 = Color3.fromRGB(110, 116, 130),
		TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, Text = "1",
	}, scroll)
	local hl = new("TextLabel", {
		Position = UDim2.fromOffset(44, 0), Size = UDim2.fromOffset(300, 100), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = S.editorFont,
		TextColor3 = Color3.fromRGB(212, 212, 212), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, RichText = true, Text = "",
	}, scroll)
	local box = new("TextBox", {
		Position = UDim2.fromOffset(44, 0), Size = UDim2.fromOffset(300, 100), BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = S.editorFont,
		TextColor3 = Color3.fromRGB(235, 237, 242), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, MultiLine = true,
		ClearTextOnFocus = false, TextWrapped = false, Text = "", TextTransparency = 1, BorderSizePixel = 0,
	}, scroll)

	local function relayout()
		local tb = box.TextBounds
		local w = math.max(tb.X + 30, scroll.AbsoluteSize.X - 50)
		local h = math.max(tb.Y + 24, scroll.AbsoluteSize.Y - 4)
		box.Size = UDim2.fromOffset(w, h)
		hl.Size = UDim2.fromOffset(w, h)
		gutter.Size = UDim2.fromOffset(34, h)
		scroll.CanvasSize = UDim2.fromOffset(50 + w, h)
	end
	local function refresh()
		local text = box.Text
		local lines = 1
		for _ in text:gmatch("\n") do lines = lines + 1 end
		local nums = {}
		for k = 1, lines do nums[k] = tostring(k) end
		gutter.Text = table.concat(nums, "\n")
		hl.Text = highlight(text)
		relayout()
	end
	on(box:GetPropertyChangedSignal("TextBounds"), relayout)
	on(box:GetPropertyChangedSignal("Text"), function()
		docs[curDoc].text = box.Text
		if not box:IsFocused() then refresh() end
	end)
	on(box.Focused, function()
		box.TextTransparency = 0
		hl.Visible = false
	end)
	on(box.FocusLost, function()
		refresh()
		box.TextTransparency = 1
		hl.Visible = true
	end)
	on(scroll:GetPropertyChangedSignal("AbsoluteSize"), relayout)

	local rebuildTabs
	local function openDoc(i)
		curDoc = i
		box.Text = docs[i].text
		refresh()
		rebuildTabs()
	end
	rebuildTabs = function()
		for _, c in ipairs(strip:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		for i, d in ipairs(docs) do
			local act = i == curDoc
			local chip = new("Frame", {
				Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = act and cur.acc or WHITE,
				BackgroundTransparency = act and 0 or 0.92, BorderSizePixel = 0, LayoutOrder = i,
			}, strip)
			corner(chip, 16)
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, chip)
			local nameBtn = new("TextButton", {
				Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = d.name, Font = Enum.Font.GothamMedium,
				TextSize = 13, TextColor3 = act and cur.on or TXT, AutoButtonColor = false, LayoutOrder = 1,
			}, chip)
			new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, nameBtn)
			on(nameBtn.MouseButton1Click, function() if i ~= curDoc then openDoc(i) end end)
		end
	end
	onTheme[#onTheme + 1] = function() rebuildTabs() end

	local function addDoc(name, text)
		docCounter = docCounter + 1
		docs[#docs + 1] = { name = name or ("Script " .. docCounter), text = text or "" }
		openDoc(#docs)
	end
	on(addBtn.MouseButton1Click, function() addDoc() end)
	on(prevBtn.MouseButton1Click, function() if curDoc > 1 then openDoc(curDoc - 1) end end)
	on(nextBtn.MouseButton1Click, function() if curDoc < #docs then openDoc(curDoc + 1) end end)
	on(copyBtn.MouseButton1Click, function()
		if setclipboard then
			setclipboard(box.Text)
			toast("Script copied")
		else
			toast("Clipboard is not available in this executor")
		end
	end)

	local bottom = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, ed)
	new("UIListLayout", { Padding = UDim.new(0, 8), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center }, bottom)
	local saveBtn = button(bottom, "Save", UDim2.fromOffset(86, 36))
	local pasteBtn = button(bottom, "Paste", UDim2.fromOffset(90, 36))
	local clearBtn = button(bottom, "Clear", UDim2.fromOffset(88, 36))
	local runBtn = button(bottom, "Run", UDim2.fromOffset(88, 36), true)
	on(saveBtn.MouseButton1Click, function() API.saveCurrent() end)
	on(pasteBtn.MouseButton1Click, function()
		local ok, text = pcall(function() return getclipboard() end)
		if ok and type(text) == "string" then
			box.Text = text
			refresh()
			toast("Pasted from clipboard")
		else
			box:CaptureFocus()
			toast("Long-press the editor to paste")
		end
	end)
	on(clearBtn.MouseButton1Click, function()
		box.Text = ""
		refresh()
	end)
	on(runBtn.MouseButton1Click, function() API.run(docs[curDoc].name, box.Text) end)

	function API.openInEditor(name, code)
		addDoc(name, code)
		selectTab("Editor")
	end
	function API.saveCurrent()
		local d = docs[curDoc]
		if not d.text:find("%S") then toast("Nothing to save") return end
		local name, n = d.name, 1
		local function taken(nm)
			for _, e in ipairs(store) do
				if e.name == nm then return true end
			end
			return false
		end
		while taken(name) do
			n = n + 1
			name = d.name .. " (" .. n .. ")"
		end
		store[#store + 1] = { name = name, desc = "Saved from the editor.", code = d.text, fav = false }
		saveStore()
		if API.renderScripts then API.renderScripts() end
		toast("Saved " .. name)
	end

	openDoc(1)
end

function API.run(name, code)
	if type(code) ~= "string" or not code:find("%S") then toast("Nothing to run") return end
	local fn, err
	if loadstring then
		fn, err = loadstring(code, "=" .. name)
	else
		err = "loadstring is not available in this executor."
	end
	if not fn then
		consoleAdd("error", tostring(err))
		toast("Script has an error. Check the Console.")
		return
	end
	for i = #recent, 1, -1 do
		if recent[i].code == code then table.remove(recent, i) end
	end
	table.insert(recent, 1, { name = name, desc = "Ran recently.", code = code })
	if #recent > 15 then table.remove(recent) end
	task.spawn(function()
		local ok, e = pcall(fn)
		if not ok then
			consoleAdd("error", tostring(e))
			toast("Script errored. Check the Console.")
		end
	end)
	toast("Running " .. name)
end

do
	local sc = pages.Scripts
	local cats = new("Frame", { Size = UDim2.new(0, 112, 1, 0), BackgroundTransparency = 1 }, sc)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, cats)
	local main = new("Frame", { Position = UDim2.fromOffset(122, 0), Size = UDim2.new(1, -122, 1, 0), BackgroundTransparency = 1 }, sc)
	local searchBox = new("TextBox", {
		Size = UDim2.new(1, -100, 0, 36), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, PlaceholderText = "Search saved scripts", Text = "",
		ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = TXT, PlaceholderColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0,
	}, main)
	corner(searchBox, 18)
	stroke(searchBox, 0.9)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, searchBox)
	local saveBtn = button(main, "Save", UDim2.fromOffset(92, 36))
	saveBtn.AnchorPoint = Vector2.new(1, 0)
	saveBtn.Position = UDim2.new(1, 0, 0, 0)
	local seg = new("Frame", { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, main)
	new("UIListLayout", { Padding = UDim.new(0, 6), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, seg)
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 1, -84), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, main)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, list)

	local category, segment, query = "Local", "Saved", ""
	local render
	local sourceUrls = {
		ScriptBlox = "https://scriptblox.com",
		RobloxScripts = "https://robloxscripts.com",
		RScripts = "https://rscripts.net",
		HaxHell = "https://haxhell.com",
	}
	local function openSourceSite()
		local url = sourceUrls[category]
		if not url then return end
		local ok = pcall(function() GuiService:OpenBrowserWindow(url) end)
		if not ok then
			if setclipboard then
				pcall(setclipboard, url)
				toast("Website link copied")
			else
				toast("Could not open the website on this device")
			end
		end
	end
	chips(cats, { "Local", "ScriptBlox", "RobloxScripts", "RScripts", "HaxHell" }, "Local", function(n) category = n render() end, { size = UDim2.new(1, 0, 0, 38), ts = 12, radius = 16 })
	chips(seg, { "Saved", "Favorites", "Recent" }, "Saved", function(n) segment = n render() end, { w = 92, h = 30, ts = 12 })

	local function scriptCard(entry, kind)
		local f = new("Frame", { Size = UDim2.new(1, 0, 0, 88), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, list)
		corner(f, 18)
		stroke(f, 0.9)
		label(f, entry.name, 15, Enum.Font.GothamBold, TXT, { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -100, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd })
		label(f, entry.desc or "", 12, Enum.Font.Gotham, DIM, { Position = UDim2.fromOffset(16, 30), Size = UDim2.new(1, -32, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
		local function mini(text, xOff, yOff, w)
			local b = new("TextButton", {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xOff, 0, yOff), Size = UDim2.fromOffset(w, 28), BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.9, Text = text, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TXT, AutoButtonColor = false, BorderSizePixel = 0,
			}, f)
			corner(b, 14)
			press(b)
			hover(b, 0.9, 0.82)
			return b
		end
		local star = mini(entry.fav and "\u{2605}" or "\u{2606}", -12, 8, 30)
		local edit = mini("</>  Edit", -100, 52, 84)
		local run = mini("\u{25B7}  Run", -14, 52, 80)
		run.BackgroundTransparency = 0
		paint(run, "BackgroundColor3", "acc")
		paint(run, "TextColor3", "on")
		on(star.MouseButton1Click, function()
			entry.fav = not entry.fav
			if kind == "store" then saveStore() end
			render()
		end)
		on(edit.MouseButton1Click, function() API.openInEditor(entry.name, entry.code) end)
		on(run.MouseButton1Click, function() API.run(entry.name, entry.code) end)
	end

	render = function()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		if category ~= "Local" then
			local f = new("Frame", { Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, list)
			corner(f, 18)
			stroke(f, 0.9)
			label(f, category, 16, Enum.Font.GothamBold, TXT, { Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 22) })
			label(f, "Browse this source in your browser. External listings and their filters are managed by the site.", 12, Enum.Font.Gotham, DIM, { Position = UDim2.fromOffset(16, 40), Size = UDim2.new(1, -32, 0, 32), TextWrapped = true })
			local openBtn = button(f, "Open " .. category, UDim2.fromOffset(124, 30), true)
			openBtn.Position = UDim2.new(1, -140, 1, -38)
			on(openBtn.MouseButton1Click, openSourceSite)
			return
		end
		local src, kind = store, "store"
		if segment == "Recent" then src, kind = recent, "recent" end
		local q = string.lower(query)
		local shown = 0
		for _, e in ipairs(src) do
			local pass = (segment ~= "Favorites" or e.fav)
			if pass and (q == "" or string.find(string.lower(e.name), q, 1, true) or string.find(string.lower(e.desc or ""), q, 1, true)) then
				scriptCard(e, kind)
				shown = shown + 1
			end
		end
		if shown == 0 then
			label(list, segment == "Favorites" and "No favorites yet. Tap the star on a script." or (segment == "Recent" and "Nothing ran yet." or "No scripts found."), 13, Enum.Font.Gotham, DIM, { Size = UDim2.new(1, 0, 0, 36) })
		end
	end
	API.renderScripts = render
	on(searchBox:GetPropertyChangedSignal("Text"), function() query = searchBox.Text render() end)
	on(saveBtn.MouseButton1Click, function() API.saveCurrent() end)
	render()
end

do
	local cs = pages.Console
	local titleLbl = label(cs, "Console", 20, Enum.Font.GothamBold, TXT, { Position = UDim2.fromOffset(2, 0), Size = UDim2.fromOffset(86, 36) })
	unreadLbl = label(cs, "Nothing new", 12, Enum.Font.Gotham, DIM, { Position = UDim2.fromOffset(94, 0), Size = UDim2.fromOffset(110, 36) })
	local actions = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(230, 36), BackgroundTransparency = 1 }, cs)
	new("UIListLayout", { Padding = UDim.new(0, 8), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center }, actions)
	local followBtn = button(actions, S.follow and "Follow on" or "Follow off", UDim2.fromOffset(100, 34))
	local clearBtn = button(actions, "Clear", UDim2.fromOffset(88, 34))
	local filters = new("Frame", { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, -100, 0, 32), BackgroundTransparency = 1 }, cs)
	new("UIListLayout", { Padding = UDim.new(0, 6), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, filters)
	local saveAll = button(cs, "Save all", UDim2.fromOffset(88, 32))
	saveAll.AnchorPoint = Vector2.new(1, 0)
	saveAll.Position = UDim2.new(1, 0, 0, 44)
	local view = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 1, -84), BackgroundColor3 = Color3.fromRGB(6, 7, 10), BackgroundTransparency = 0.4, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, cs)
	corner(view, 18)
	stroke(view, 0.9)
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, view)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, view)
	local empty = label(view, "Waiting for Roblox output...", 13, Enum.Font.Gotham, DIM, { Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 0 })

	local lines, filter = {}, "All"
	local function visibleFor(kind)
		return filter == "All" or (filter == "Errors" and kind == "error") or (filter == "Warnings" and kind == "warn") or (filter == "Output" and kind == "output")
	end
	local function applyFilter()
		local any = false
		for _, l in ipairs(lines) do
			l.label.Visible = visibleFor(l.kind)
			any = any or l.label.Visible
		end
		empty.Visible = not any
	end
	chips(filters, { "All", "Errors", "Warnings", "Output" }, "All", function(n) filter = n applyFilter() end, { w = 76, h = 30, ts = 12 })

	consoleAdd = function(kind, text)
		local color = TXT
		if kind == "error" then color = Color3.fromRGB(255, 108, 108) elseif kind == "warn" then color = Color3.fromRGB(255, 202, 90) end
		local l = new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text, TextWrapped = true,
			Font = Enum.Font.Code, TextSize = 12, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = nextOrder(), Visible = visibleFor(kind),
		}, view)
		lines[#lines + 1] = { kind = kind, label = l }
		if #lines > 250 then
			lines[1].label:Destroy()
			table.remove(lines, 1)
		end
		empty.Visible = false
		applyFilter()
		if curTab ~= "Console" then
			unread = unread + 1
			unreadLbl.Text = unread .. " new"
		end
		if S.follow then
			task.defer(function()
				if alive then view.CanvasPosition = Vector2.new(0, math.max(view.AbsoluteCanvasSize.Y - view.AbsoluteWindowSize.Y, 0)) end
			end)
		end
	end
	on(LogService.MessageOut, function(msg, mtype)
		if not S.console then return end
		local kind = "output"
		if mtype == Enum.MessageType.MessageError then kind = "error" elseif mtype == Enum.MessageType.MessageWarning then kind = "warn" end
		consoleAdd(kind, msg)
	end)
	on(followBtn.MouseButton1Click, function()
		S.follow = not S.follow
		followBtn.Text = S.follow and "Follow on" or "Follow off"
		saveSettings()
	end)
	on(clearBtn.MouseButton1Click, function()
		for _, l in ipairs(lines) do l.label:Destroy() end
		lines = {}
		applyFilter()
		unreadLbl.Text = "Nothing new"
	end)
	on(saveAll.MouseButton1Click, function()
		local parts = {}
		for _, l in ipairs(lines) do parts[#parts + 1] = l.label.Text end
		local text = table.concat(parts, "\n")
		if writefile then
			pcall(function()
				if makefolder and not (isfolder and isfolder("Nectar")) then makefolder("Nectar") end
				writefile("Nectar/console.txt", text)
			end)
			toast("Saved to Nectar/console.txt")
		elseif setclipboard then
			setclipboard(text)
			toast("Console copied")
		else
			toast("Saving is not available in this executor")
		end
	end)
end

-- ============================================================================
-- Custom background image (new). Sources: image link, rbxassetid, or a
-- PNG/JPG/BMP file in the executor workspace (Nectar/backgrounds/ or any path).
-- Everything lives inside this do-block and is exposed through API.* only.
-- ============================================================================
do
	local BG_DIR = "Nectar/backgrounds"
	local MAX_BYTES = 15 * 1024 * 1024
	local getAsset = getcustomasset or getsynasset
	API.bgDir = BG_DIR

	local bgImg = new("ImageLabel", {
		Name = "Background", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
		Image = "", ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1, Visible = false,
	}, win)
	corner(bgImg, 24)

	local SCALE = { Crop = Enum.ScaleType.Crop, Fit = Enum.ScaleType.Fit, Stretch = Enum.ScaleType.Stretch }
	function API.styleBackground()
		bgImg.ScaleType = SCALE[S.bgScale] or Enum.ScaleType.Crop
		bgImg.ImageTransparency = 1 - math.clamp(S.bgOpacity, 10, 100) / 100
		local b = 1 - math.clamp(S.bgDim, 0, 80) / 100
		bgImg.ImageColor3 = Color3.new(b, b, b)
	end

	local function ensureDir()
		if not makefolder then return end
		pcall(function()
			if not (isfolder and isfolder("Nectar")) then makefolder("Nectar") end
			if not (isfolder and isfolder(BG_DIR)) then makefolder(BG_DIR) end
		end)
	end

	-- Roblox decodes PNG, JPEG and BMP here. WebP and HEIC (common phone formats) are not supported.
	local function sniff(data)
		if type(data) ~= "string" or #data < 12 then return nil, "File is empty or too small." end
		if #data > MAX_BYTES then return nil, "Image is over 15 MB." end
		if data:sub(1, 8) == "\137PNG\r\n\26\n" then return "png" end
		if data:sub(1, 3) == "\255\216\255" then return "jpg" end
		if data:sub(1, 2) == "BM" then return "bmp" end
		if data:sub(1, 4) == "RIFF" and data:sub(9, 12) == "WEBP" then return nil, "WebP is not supported. Use PNG or JPG." end
		if data:sub(5, 8) == "ftyp" then return nil, "HEIC is not supported. Convert it to JPG." end
		return nil, "Not a PNG, JPG or BMP image."
	end

	local function hash(s)
		local h = 5381
		for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
		return string.format("%08x", h)
	end

	local function download(url)
		local ok, body = pcall(function() return game:HttpGet(url) end)
		if ok and type(body) == "string" and #body > 0 then return body end
		local req = request or http_request or (syn and syn.request)
		if req then
			local ok2, res = pcall(req, { Url = url, Method = "GET" })
			if ok2 and type(res) == "table" and type(res.Body) == "string" and (res.StatusCode == nil or res.StatusCode == 200) then
				return res.Body
			end
		end
		return nil
	end

	-- Returns assetUrl, storedValue on success; nil, nil, message on failure.
	local function resolveBackground(src)
		src = tostring(src or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if src == "" then return nil, nil, "Enter a link, asset id or file name." end

		local id = src:match("^rbxassetid://(%d+)$") or src:match("^%d+$")
		if id then
			local asset = "rbxassetid://" .. id
			return asset, asset
		end

		if src:match("^https?://") then
			if not (writefile and getAsset) then return nil, nil, "Links need writefile and getcustomasset." end
			local data = download(src)
			if not data then return nil, nil, "Could not download that link." end
			local kind, why = sniff(data)
			if not kind then return nil, nil, why end
			ensureDir()
			local path = BG_DIR .. "/url_" .. hash(src) .. "." .. kind
			local okW = pcall(writefile, path, data)
			if not okW then return nil, nil, "Could not save the image file." end
			local okA, asset = pcall(getAsset, path)
			if not okA or type(asset) ~= "string" or asset == "" then return nil, nil, "getcustomasset failed." end
			return asset, path
		end

		if not (readfile and isfile and getAsset) then return nil, nil, "This executor has no getcustomasset." end
		local path
		for _, p in ipairs({ src, BG_DIR .. "/" .. src }) do
			local okF, exists = pcall(isfile, p)
			if okF and exists then
				path = p
				break
			end
		end
		if not path then return nil, nil, "File not found: " .. src end
		local okR, data = pcall(readfile, path)
		if not okR then return nil, nil, "Could not read that file." end
		local kind, why = sniff(data)
		if not kind then return nil, nil, why end
		local okA, asset = pcall(getAsset, path)
		if not okA or type(asset) ~= "string" or asset == "" then return nil, nil, "getcustomasset failed." end
		return asset, path
	end

	function API.setBackground(src, silent)
		if not alive then return false end
		local asset, stored, err = resolveBackground(src)
		if not asset then
			consoleAdd("warn", "Nectar background: " .. tostring(err))
			if not silent then toast(err) end
			return false, err
		end
		bgImg.Image = asset
		bgImg.Visible = true
		S.bgImage = stored
		API.styleBackground()
		saveSettings()
		if API.onBackgroundChanged then API.onBackgroundChanged() end
		if not silent then toast("Background applied") end
		task.spawn(function()
			pcall(function() ContentProvider:PreloadAsync({ bgImg }) end)
			if alive and bgImg.Parent and bgImg.Image == asset and not bgImg.IsLoaded then
				consoleAdd("warn", "Nectar background: the image did not finish loading (" .. tostring(stored) .. ")")
				if not silent then toast("Image may not have loaded") end
			end
		end)
		return true
	end

	function API.clearBackground()
		bgImg.Image = ""
		bgImg.Visible = false
		S.bgImage = ""
		saveSettings()
		if API.onBackgroundChanged then API.onBackgroundChanged() end
		toast("Background removed")
	end

	function API.bgName()
		if S.bgImage == "" then return "None" end
		if S.bgImage:match("^rbxassetid://") then return S.bgImage end
		return S.bgImage:match("[^/\\]+$") or S.bgImage
	end

	-- nil means this executor cannot list files; otherwise a sorted list of image file names.
	function API.listBackgrounds()
		if not listfiles then return nil end
		ensureDir()
		local ok, files = pcall(listfiles, BG_DIR)
		if not ok or type(files) ~= "table" then return {} end
		local out = {}
		for _, p in ipairs(files) do
			local name = tostring(p):match("[^/\\]+$")
			local ext = name and name:lower():match("%.(%w+)$")
			if ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "bmp" then out[#out + 1] = name end
		end
		table.sort(out)
		return out
	end

	-- Photos for the picker: Nectar/backgrounds plus the workspace root. nil = no listfiles/getcustomasset.
	function API.listPhotos()
		if not (listfiles and getAsset) then return nil end
		ensureDir()
		local out, seen = {}, {}
		local function scan(dir, prefix)
			local ok, files = pcall(listfiles, dir)
			if not ok or type(files) ~= "table" then return end
			for _, p in ipairs(files) do
				local name = tostring(p):match("[^/\\]+$")
				local ext = name and name:lower():match("%.(%w+)$")
				local path = name and (prefix .. name)
				if (ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "bmp") and not seen[path] then
					seen[path] = true
					out[#out + 1] = { name = name, path = path }
				end
			end
		end
		scan(BG_DIR, BG_DIR .. "/")
		scan("", "")
		table.sort(out, function(a, b) return a.path < b.path end)
		return out, getAsset
	end

	API.styleBackground()
	if S.bgImage ~= "" then task.spawn(API.setBackground, S.bgImage, true) end
end

local refreshThemeChips
local tourStart
do
	local st = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, pages.Settings)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, st)
	new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10) }, st)

	local tourBtn = button(st, "Quick tour", UDim2.fromOffset(110, 34))
	local function heading(text) return label(st, text, 12, Enum.Font.GothamMedium, DIM, { Size = UDim2.new(1, 0, 0, 22), TextYAlignment = Enum.TextYAlignment.Bottom }) end
	local function grid()
		local g = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, st)
		new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 52), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		return g
	end
	local function rowCard(parent, text)
		local f = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 52) }, parent)
		corner(f, 18)
		stroke(f, 0.9)
		label(f, text, 14, Enum.Font.GothamMedium, TXT, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.55, 0, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
		return f
	end
	local function switch(parent, text, key, onChange)
		local f = rowCard(parent, text)
		local trackF = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(48, 28), BackgroundColor3 = Color3.fromRGB(70, 74, 86),
			Text = "", AutoButtonColor = false, BorderSizePixel = 0,
		}, f)
		corner(trackF, 14)
		local knob = new("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, trackF)
		corner(knob, 11)
		local function style()
			local v = S[key]
			tw(trackF, 0.22, { BackgroundColor3 = v and cur.acc or Color3.fromRGB(70, 74, 86) })
			tw(knob, 0.25, { Position = v and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
		end
		on(trackF.MouseButton1Click, function()
			S[key] = not S[key]
			style()
			playClick()
			saveSettings()
			if onChange then onChange(S[key]) end
		end)
		onTheme[#onTheme + 1] = style
		style()
	end
	local function stepper(parent, text, key, min, max, step, suffix, onChange)
		local f = rowCard(parent, text)
		local box = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(130, 34), BackgroundTransparency = 1 }, f)
		local minus = button(box, "\u{2212}", UDim2.fromOffset(34, 34))
		minus.Position = UDim2.fromOffset(0, 0)
		local plus = button(box, "+", UDim2.fromOffset(34, 34))
		plus.Position = UDim2.new(1, -34, 0, 0)
		local val = label(box, S[key] .. suffix, 14, Enum.Font.GothamMedium, TXT, { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -72, 1, 0), TextXAlignment = Enum.TextXAlignment.Center })
		local function change(d)
			S[key] = math.clamp(S[key] + d, min, max)
			val.Text = S[key] .. suffix
			saveSettings()
			onChange(S[key])
		end
		on(minus.MouseButton1Click, function() change(-step) end)
		on(plus.MouseButton1Click, function() change(step) end)
	end
	local function pillRow(parent, text, btnText, cb)
		local f = rowCard(parent, text)
		local b = button(f, btnText, UDim2.fromOffset(110, 34))
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -10, 0.5, 0)
		on(b.MouseButton1Click, function() cb(b) end)
		return b
	end

	heading("Interface")
	local g1 = grid()
	stepper(g1, "UI Size", "uiSize", 60, 140, 10, "%", function()
		updateLayout()
		winScale.Scale = S.uiSize / 100
	end)
	pillRow(g1, "Language", "English", function() toast("More languages are coming soon") end)
	stepper(g1, "Editor font", "editorFont", 8, 24, 1, "", function(v) API.setFont(v) end)
	pillRow(g1, "Window position", S.pos, function(b)
		S.pos = (S.pos == "Center" and "Top") or (S.pos == "Top" and "Bottom") or "Center"
		b.Text = S.pos
		applyPos()
		saveSettings()
	end)
	local tabPlacementCard = new("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, st)
	corner(tabPlacementCard, 18)
	stroke(tabPlacementCard, 0.9)
	label(tabPlacementCard, "Tabs placement", 14, Enum.Font.GothamMedium, TXT, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.32, 0, 1, 0) })
	local placementChoices = new("Frame", { Position = UDim2.new(0.34, 0, 0, 12), Size = UDim2.new(0.64, -12, 0, 34), BackgroundTransparency = 1 }, tabPlacementCard)
	new("UIListLayout", { Padding = UDim.new(0, 5), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, placementChoices)
	chips(placementChoices, { "Top", "Bottom", "Left", "Right" }, S.tabPlacement, function(v)
		S.tabPlacement = v
		applyTabPlacement()
		saveSettings()
	end, { size = UDim2.new(0.25, -4, 1, 0), ts = 10, radius = 12 })
	local g2 = grid()
	switch(g2, "Background blur", "blur", function(v) API.setBlur(v) end)
	switch(g2, "Animations", "anim")
	switch(g2, "Notifications", "notif")
	switch(g2, "Streamer mode", "streamer", function() for _, f in ipairs(identity) do f() end end)
	switch(g2, "Top bar button", "topbar", function(v) API.setTopbar(v) end)
	switch(g2, "Draggable window", "drag")
	switch(g2, "Console redirection", "console")

	local soundCard = rowCard(st, "Creamy button sounds")
	local soundToggle = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(48, 28),
		BackgroundColor3 = Color3.fromRGB(70, 74, 86), Text = "", AutoButtonColor = false, BorderSizePixel = 0,
	}, soundCard)
	corner(soundToggle, 14)
	local soundKnob = new("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, soundToggle)
	corner(soundKnob, 11)
	local volumeCard = new("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder(), Visible = S.clickSounds }, st)
	corner(volumeCard, 18)
	stroke(volumeCard, 0.9)
	label(volumeCard, "Click volume", 13, Enum.Font.GothamMedium, TXT, { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(94, 58) })
	local volumeTrack = new("TextButton", { Position = UDim2.new(0, 112, 0.5, -3), Size = UDim2.new(1, -158, 0, 6), BackgroundColor3 = Color3.fromRGB(76, 80, 92), Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, volumeCard)
	corner(volumeTrack, 4)
	local volumeFill = new("Frame", { Size = UDim2.new(S.clickVolume, 0, 1, 0), BackgroundColor3 = cur.acc, BorderSizePixel = 0 }, volumeTrack)
	corner(volumeFill, 4)
	local volumeKnob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(S.clickVolume, 0, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, volumeTrack)
	corner(volumeKnob, 8)
	local volumeValue = label(volumeCard, tostring(math.floor(S.clickVolume * 100 + 0.5)) .. "%", 12, Enum.Font.GothamMedium, DIM, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(38, 24), TextXAlignment = Enum.TextXAlignment.Right })
	local function setVolume(v)
		S.clickVolume = math.clamp(v, 0, 1)
		volumeFill.Size = UDim2.new(S.clickVolume, 0, 1, 0)
		volumeKnob.Position = UDim2.new(S.clickVolume, 0, 0.5, 0)
		volumeValue.Text = tostring(math.floor(S.clickVolume * 100 + 0.5)) .. "%"
		clickSound.Volume = S.clickVolume
		saveSettings()
	end
	local draggingVolume = false
	local function updateVolume(input)
		local x = math.clamp((input.Position.X - volumeTrack.AbsolutePosition.X) / math.max(volumeTrack.AbsoluteSize.X, 1), 0, 1)
		setVolume(x)
	end
	on(volumeTrack.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingVolume = true
			updateVolume(input)
		end
	end)
	on(UIS.InputChanged, function(input)
		if draggingVolume and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then updateVolume(input) end
	end)
	on(UIS.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingVolume = false end
	end)
	local function styleSoundToggle()
		tw(soundToggle, 0.2, { BackgroundColor3 = S.clickSounds and cur.acc or Color3.fromRGB(70, 74, 86) })
		tw(soundKnob, 0.22, { Position = S.clickSounds and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
		volumeCard.Visible = S.clickSounds
	end
	on(soundToggle.MouseButton1Click, function()
		S.clickSounds = not S.clickSounds
		styleSoundToggle()
		playClick(true)
		saveSettings()
	end)
	onTheme[#onTheme + 1] = styleSoundToggle
	styleSoundToggle()

	heading("Background")
	local bgCard = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, st)
	corner(bgCard, 18)
	stroke(bgCard, 0.9)
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, bgCard)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, bgCard)
	label(bgCard, "Custom background", 14, Enum.Font.GothamMedium, TXT, { Size = UDim2.new(1, 0, 0, 20) })
	local bgStatus = label(bgCard, "", 12, Enum.Font.Gotham, DIM, { Size = UDim2.new(1, 0, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
	label(bgCard, "Tap Choose background, then tap a photo. Photos must be PNG, JPG or BMP in Nectar/backgrounds or the workspace folder.", 11, Enum.Font.Gotham, DIM, {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
	})
	local chooseBgBtn = button(bgCard, "Choose background", UDim2.new(1, 0, 0, 38), true)
	local srcBox = new("TextBox", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, PlaceholderText = "Link, rbxassetid or file name", Text = S.bgImage,
		ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = TXT, PlaceholderColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left,
		ClipsDescendants = true, BorderSizePixel = 0, LayoutOrder = nextOrder(),
	}, bgCard)
	corner(srcBox, 18)
	stroke(srcBox, 0.9)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, srcBox)
	local bgBtnRow = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = nextOrder() }, bgCard)
	new("UIListLayout", { Padding = UDim.new(0, 6), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, bgBtnRow)
	local applyBgBtn = button(bgBtnRow, "Apply link", UDim2.new(1 / 2, -3, 1, 0))
	local removeBgBtn = button(bgBtnRow, "Remove", UDim2.new(1 / 2, -3, 1, 0))

	local function refreshBgStatus() bgStatus.Text = "Current: " .. API.bgName() end
	API.onBackgroundChanged = refreshBgStatus
	do -- scoped to keep the Settings block under Luau's local register limit
	local picker = new("TextButton", {
		Name = "PhotoPicker", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 16, 22), BorderSizePixel = 0,
		Text = "", AutoButtonColor = false, Active = true, Visible = false, ZIndex = 50,
	}, win)
	corner(picker, 24)
	local pickerTitle = label(picker, "", 14, Enum.Font.GothamBold, TXT, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -250, 0, 32), TextTruncate = Enum.TextTruncate.AtEnd })
	local function topButton(text, x, w)
		local b = button(picker, text, UDim2.fromOffset(w, 32))
		b.Position = UDim2.new(1, x, 0, 10)
		return b
	end
	local prevBtn = topButton("<", -218, 40)
	local nextBtn = topButton(">", -172, 40)
	local cancelBtn = topButton("Close", -126, 112)
	local photoGrid = new("ScrollingFrame", {
		Position = UDim2.fromOffset(14, 52), Size = UDim2.new(1, -28, 1, -64), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4,
	}, picker)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(142, 108), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, photoGrid)

	local PER_PAGE, page = 12, 1
	local function showPhotos()
		for _, c in ipairs(photoGrid:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		photoGrid.CanvasPosition = Vector2.new()
		local photos, getAsset = API.listPhotos()
		if not photos or #photos == 0 then
			pickerTitle.Text = photos and "No photos found. Add one to " .. API.bgDir or "Executor cannot browse files"
			prevBtn.Visible, nextBtn.Visible = false, false
			return
		end
		local pages = math.ceil(#photos / PER_PAGE)
		page = math.clamp(page, 1, pages)
		pickerTitle.Text = "Tap a photo (" .. page .. "/" .. pages .. ")"
		prevBtn.Visible, nextBtn.Visible = pages > 1, pages > 1
		for i = (page - 1) * PER_PAGE + 1, math.min(page * PER_PAGE, #photos) do
			local photo = photos[i]
			local ok, asset = pcall(getAsset, photo.path)
			local cell = new("ImageButton", {
				BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, BorderSizePixel = 0, AutoButtonColor = false,
				Image = (ok and type(asset) == "string") and asset or "", ScaleType = Enum.ScaleType.Crop, LayoutOrder = i,
			}, photoGrid)
			corner(cell, 12)
			label(cell, photo.name, 10, Enum.Font.GothamMedium, TXT, {
				Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
			})
			-- connected directly so Destroy() releases it when the page is rebuilt
			cell.MouseButton1Click:Connect(function()
				playClick()
				if API.setBackground(photo.path) then
					srcBox.Text = photo.path
					picker.Visible = false
				end
			end)
		end
	end
	on(chooseBgBtn.MouseButton1Click, function()
		page = 1
		picker.Visible = true
		showPhotos()
	end)
	on(prevBtn.MouseButton1Click, function() page = page - 1 showPhotos() end)
	on(nextBtn.MouseButton1Click, function() page = page + 1 showPhotos() end)
	on(cancelBtn.MouseButton1Click, function() picker.Visible = false end)
	end
	on(applyBgBtn.MouseButton1Click, function()
		local text = srcBox.Text
		toast("Loading image...")
		task.spawn(API.setBackground, text)
	end)
	on(removeBgBtn.MouseButton1Click, function()
		API.clearBackground()
		srcBox.Text = ""
	end)
	refreshBgStatus()

	local g4 = grid()
	stepper(g4, "Image opacity", "bgOpacity", 10, 100, 10, "%", function() API.styleBackground() end)
	stepper(g4, "Image dim", "bgDim", 0, 80, 10, "%", function() API.styleBackground() end)
	pillRow(g4, "Image fit", S.bgScale, function(b)
		S.bgScale = (S.bgScale == "Crop" and "Fit") or (S.bgScale == "Fit" and "Stretch") or "Crop"
		b.Text = S.bgScale
		API.styleBackground()
		saveSettings()
	end)

	heading("Movement")
	local function getHumanoid()
		local character = LP.Character
		return character and character:FindFirstChildOfClass("Humanoid")
	end
	local function applyMovement()
		local humanoid = getHumanoid()
		if not humanoid then return end
		pcall(function()
			humanoid.WalkSpeed = S.movementSpeed
			humanoid.UseJumpPower = true
			humanoid.JumpPower = S.jumpPower
		end)
	end
	on(LP.CharacterAdded, function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			task.wait(0.15)
			applyMovement()
		end
	end)
	local function drawMovementIcon(parent, jumping)
		local icon = new("Frame", { Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1 }, parent)
		local head = new("Frame", { Position = UDim2.fromOffset(12, 1), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = TXT, BorderSizePixel = 0 }, icon)
		corner(head, 3)
		local function limb(x, y, w, h, rot)
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Rotation = rot, BackgroundColor3 = TXT, BorderSizePixel = 0 }, icon)
		end
		limb(13, 8, 3, 10, jumping and -12 or 0)
		limb(13, 10, 3, 9, jumping and -52 or 42)
		limb(14, 10, 3, 9, jumping and 52 or -42)
		limb(12, 16, 3, 10, jumping and -35 or 28)
		limb(15, 16, 3, 10, jumping and 35 or -28)
		return icon
	end
	local function movementSlider(titleText, key, minValue, maxValue, suffix, jumping)
		local f = new("Frame", { Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, st)
		corner(f, 18)
		stroke(f, 0.9)
		local iconHolder = new("Frame", { Position = UDim2.fromOffset(12, 19), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1 }, f)
		drawMovementIcon(iconHolder, jumping)
		label(f, titleText, 13, Enum.Font.GothamMedium, TXT, { Position = UDim2.fromOffset(48, 6), Size = UDim2.new(0.45, 0, 0, 22) })
		local valueLabel = label(f, tostring(S[key]) .. suffix, 12, Enum.Font.GothamMedium, DIM, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 7), Size = UDim2.fromOffset(52, 20), TextXAlignment = Enum.TextXAlignment.Right })
		local track = new("TextButton", { Position = UDim2.new(0, 48, 0, 39), Size = UDim2.new(1, -64, 0, 6), BackgroundColor3 = Color3.fromRGB(76, 80, 92), Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, f)
		corner(track, 4)
		local initial = math.clamp((S[key] - minValue) / (maxValue - minValue), 0, 1)
		local fill = new("Frame", { Size = UDim2.new(initial, 0, 1, 0), BackgroundColor3 = cur.acc, BorderSizePixel = 0 }, track)
		corner(fill, 4)
		local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(initial, 0, 0.5, 0), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, track)
		corner(knob, 7)
		local function setValue(v)
			S[key] = math.floor(math.clamp(v, minValue, maxValue) + 0.5)
			local alpha = (S[key] - minValue) / (maxValue - minValue)
			fill.Size = UDim2.new(alpha, 0, 1, 0)
			knob.Position = UDim2.new(alpha, 0, 0.5, 0)
			valueLabel.Text = tostring(S[key]) .. suffix
			applyMovement()
			saveSettings()
		end
		local dragging = false
		local function update(input)
			local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			setValue(minValue + alpha * (maxValue - minValue))
		end
		on(track.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				update(input)
			end
		end)
		on(UIS.InputChanged, function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then update(input) end
		end)
		on(UIS.InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end)
		onTheme[#onTheme + 1] = function() fill.BackgroundColor3 = cur.acc end
	end
	movementSlider("Movement speed", "movementSpeed", 0, 100, "", false)
	movementSlider("Jump power", "jumpPower", 0, 150, "", true)
	applyMovement()

	heading("Preferences")
	local prefCard = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, st)
	corner(prefCard, 18)
	stroke(prefCard, 0.9)
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, prefCard)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, prefCard)
	label(prefCard, "Accent color", 14, Enum.Font.GothamMedium, TXT, { Size = UDim2.new(1, 0, 0, 20) })
	local swatches = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, prefCard)
	new("UIGridLayout", { CellSize = UDim2.new(0.2, -8, 0, 62), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, swatches)
	local chipRefs = {}
	for _, t in ipairs(THEMES) do
		local b = new("TextButton", {
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = nextOrder(),
		}, swatches)
		corner(b, 16)
		press(b)
		local ring = stroke(b, 1, t.acc, 2)
		local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = t.acc, BorderSizePixel = 0 }, b)
		corner(dot, 12)
		new("UIGradient", { Color = ColorSequence.new(t.acc, t.acc2), Rotation = 45 }, dot)
		new("TextLabel", {
			Position = UDim2.fromOffset(2, 36), Size = UDim2.new(1, -4, 0, 22), BackgroundTransparency = 1, Text = t.name, Font = Enum.Font.GothamMedium, TextSize = 10,
			TextColor3 = TXT, TextWrapped = true,
		}, b)
		chipRefs[#chipRefs + 1] = { theme = t, ring = ring, btn = b }
		on(b.MouseButton1Click, function() API.setTheme(t.name) end)
	end
	refreshThemeChips = function()
		for _, r in ipairs(chipRefs) do
			local sel = r.theme.name == S.theme
			tw(r.ring, 0.2, { Transparency = sel and 0 or 1 })
			tw(r.btn, 0.2, { BackgroundTransparency = sel and 0.84 or 0.92 })
		end
	end
	refreshThemeChips()

	heading("Game")
	local g3 = grid()
	switch(g3, "Anti-AFK", "antiafk")
	switch(g3, "RakNet", "raknet", function(v) if v then toast("RakNet is not available in this build") end end)
	local fpsCard = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, st)
	corner(fpsCard, 18)
	stroke(fpsCard, 0.9)
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, fpsCard)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, fpsCard)
	label(fpsCard, "FPS cap", 14, Enum.Font.GothamMedium, TXT, { Size = UDim2.new(1, 0, 0, 22) })
	local fpsRow = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, fpsCard)
	new("UIGridLayout", { CellSize = UDim2.new(0.25, -6, 0, 32), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, fpsRow)
	chips(fpsRow, { "30", "60", "90", "120", "144", "240", "Max" }, S.fps, function(n)
		S.fps = n
		saveSettings()
		API.applyFps()
	end, { size = UDim2.new(1, 0, 0, 32), ts = 12 })
	local serverCard = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0, LayoutOrder = nextOrder() }, st)
	corner(serverCard, 18)
	stroke(serverCard, 0.9)
	label(serverCard, "Server", 14, Enum.Font.GothamMedium, TXT, { Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(60, 52) })
	local srvRow = new("Frame", { Position = UDim2.fromOffset(84, 9), Size = UDim2.new(1, -96, 0, 34), BackgroundTransparency = 1 }, serverCard)
	new("UIListLayout", { Padding = UDim.new(0, 8), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, srvRow)
	local rejoinBtn = button(srvRow, "Rejoin", UDim2.new(0.333, -6, 1, 0))
	local hopBtn = button(srvRow, "Server hop", UDim2.new(0.333, -6, 1, 0))
	local smallBtn = button(srvRow, "Small server", UDim2.new(0.333, -6, 1, 0))

	local function servers(smallest)
		toast(smallest and "Looking for a small server..." or "Looking for a server...")
		task.spawn(function()
			local ok, res = pcall(function()
				return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
			end)
			if not ok then toast("Server list is blocked in this executor") return end
			local ok2, data = pcall(function() return HttpService:JSONDecode(res) end)
			if not (ok2 and type(data) == "table" and data.data) then toast("Could not read the server list") return end
			local pool = {}
			for _, sv in ipairs(data.data) do
				if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers then pool[#pool + 1] = sv end
			end
			if #pool == 0 then toast("No other open servers found") return end
			local pickSv
			if smallest then
				table.sort(pool, function(a, b) return a.playing < b.playing end)
				pickSv = pool[1]
			else
				pickSv = pool[math.random(#pool)]
			end
			pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, pickSv.id, LP) end)
		end)
	end
	on(rejoinBtn.MouseButton1Click, function()
		toast("Rejoining...")
		pcall(function()
			if #Players:GetPlayers() <= 1 then TeleportService:Teleport(game.PlaceId, LP) else TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end
		end)
	end)
	on(hopBtn.MouseButton1Click, function() servers(false) end)
	on(smallBtn.MouseButton1Click, function() servers(true) end)

	local tourSteps = {
		{ "Home", "Your player, the game and live FPS, ping and player count." },
		{ "Editor", "Write or paste a script, then press Run." },
		{ "Scripts", "Save scripts, star favorites and rerun recent ones." },
		{ "Console", "Everything Roblox prints shows up here. Filter by errors or warnings." },
		{ "Settings", "Change size, blur, accent color and game options." },
		{ "Account", "Your profile and key status." },
	}
	local tour = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(340, 104), BackgroundColor3 = Color3.fromRGB(22, 24, 30),
		BackgroundTransparency = 0.04, BorderSizePixel = 0, Visible = false, ZIndex = 30,
	}, win)
	corner(tour, 22)
	stroke(tour, 0.75)
	local tourTitle = new("TextLabel", { Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -36, 0, 22), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31, Text = "" }, tour)
	local tourText = new("TextLabel", { Position = UDim2.fromOffset(18, 34), Size = UDim2.new(1, -36, 0, 34), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = DIM, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 31, Text = "" }, tour)
	local skipBtn = button(tour, "Skip", UDim2.fromOffset(70, 28))
	skipBtn.Position = UDim2.new(1, -168, 1, -36)
	skipBtn.ZIndex = 31
	local nextTour = button(tour, "Next", UDim2.fromOffset(70, 28), true)
	nextTour.Position = UDim2.new(1, -88, 1, -36)
	nextTour.ZIndex = 31
	local step = 0
	local function showStep()
		local s = tourSteps[step]
		if not s then
			tour.Visible = false
			selectTab("Settings")
			return
		end
		selectTab(s[1])
		tourTitle.Text = s[1]
		tourText.Text = s[2]
		nextTour.Text = step == #tourSteps and "Done" or "Next"
		tour.Visible = true
	end
	on(nextTour.MouseButton1Click, function() step = step + 1 showStep() end)
	on(skipBtn.MouseButton1Click, function() tour.Visible = false end)
	tourStart = function() step = 1 showStep() end
	on(tourBtn.MouseButton1Click, function() tourStart() end)
end

do
	local ac = pages.Account
	local left = new("Frame", { Size = UDim2.new(0.5, -8, 1, 0), BackgroundTransparency = 1 }, ac)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, left)
	local avatar = new("ImageLabel", { Size = UDim2.fromOffset(86, 86), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, LayoutOrder = nextOrder() }, left)
	corner(avatar, 43)
	stroke(avatar, 0.7, cur.acc, 2)
	local fallback = logo(avatar, 44, WHITE)
	fallback.Position = UDim2.fromOffset(21, 21)
	fallback.Visible = true
	local nameLbl = label(left, "", 22, Enum.Font.GothamBold, TXT, { Size = UDim2.new(1, 0, 0, 28) })
	local userLbl = label(left, "", 14, Enum.Font.Gotham, DIM, { Size = UDim2.new(1, 0, 0, 20) })
	local thumb
	task.spawn(function()
		local ok, img, ready = pcall(function() return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) end)
		if alive and ok and img and img ~= "" then
			thumb = img
			for _, f in ipairs(identity) do f() end
		end
	end)
	identity[#identity + 1] = function()
		nameLbl.Text = S.streamer and "Streamer" or displayName
		userLbl.Text = S.streamer and "@hidden" or ("@" .. LP.Name)
		if thumb and not S.streamer then
			avatar.Image = thumb
			fallback.Visible = false
		else
			avatar.Image = ""
			fallback.Visible = true
		end
	end
	local right = new("Frame", { Position = UDim2.new(0.5, 8, 0, 0), Size = UDim2.new(0.5, -8, 1, 0), BackgroundTransparency = 1 }, ac)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, right)
	local function field(title, value, big)
		label(right, title, 12, Enum.Font.GothamMedium, DIM, { Size = UDim2.new(1, 0, 0, 20) })
		label(right, value, big and 20 or 17, Enum.Font.GothamMedium, TXT, { Size = UDim2.new(1, 0, 0, 30) })
	end
	field("Key status", "No key required", true)
	field("Expires", "-", false)
	field("Time left", "-", false)
end

for _, f in ipairs(identity) do f() end

function API.setFont(v)
	local box = pages.Editor:FindFirstChildWhichIsA("Frame", true)
	for _, d in ipairs(pages.Editor:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextBox")) and d.Font == Enum.Font.Code then d.TextSize = v end
	end
end

local blurFx
function API.setBlur(on_)
	if on_ and win.Visible then
		if not blurFx then blurFx = new("BlurEffect", { Name = "NectarBlur", Size = 0 }, Lighting) end
		tw(blurFx, 0.4, { Size = 14 })
	elseif blurFx then
		tw(blurFx, 0.3, { Size = 0 })
	end
end

function API.setTheme(name)
	local t = findTheme(name)
	if not t then return end
	cur = t
	S.theme = t.name
	local keep = {}
	for _, e in ipairs(themed) do
		if e.inst.Parent then
			keep[#keep + 1] = e
			tw(e.inst, 0.3, { [e.prop] = cur[e.role] })
		end
	end
	themed = keep
	for _, g in ipairs(gradients) do
		if g.Parent then g.Color = ColorSequence.new(cur.acc, cur.acc2) end
	end
	for _, fn in ipairs(onTheme) do pcall(fn) end
	if refreshThemeChips then refreshThemeChips() end
	saveSettings()
end

function API.applyFps()
	if not setfpscap then return end
	local n = tonumber(S.fps)
	pcall(function() setfpscap(n or 999) end)
end
if S.fps ~= "Max" then API.applyFps() end

on(LP.Idled, function()
	if S.antiafk and VirtualUser then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end)

local pill = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(112, 40), BackgroundColor3 = Color3.fromRGB(20, 22, 28),
	BackgroundTransparency = 0.06, Text = "", AutoButtonColor = false, BorderSizePixel = 0, Visible = false,
}, topGui)
corner(pill, 20)
stroke(pill, 0.8)
press(pill)
local pillLogo = logo(pill, 22, WHITE)
pillLogo.Position = UDim2.fromOffset(14, 9)
new("TextLabel", {
	Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -52, 1, 0), BackgroundTransparency = 1, Text = "Nectar", Font = Enum.Font.GothamBold, TextSize = 14,
	TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left,
}, pill)
function API.setTopbar(v) pill.Visible = v and alive end

local bubble = new("TextButton", {
	Position = UDim2.new(0, 14, 0.45, 0), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Color3.fromRGB(20, 22, 28), BackgroundTransparency = 0.06,
	Text = "", AutoButtonColor = false, BorderSizePixel = 0, Visible = false,
}, topGui)
corner(bubble, 28)
local bubbleStroke = stroke(bubble, 0, cur.acc, 2)
paint(bubbleStroke, "Color", "acc")
local bubbleLogo = logo(bubble, 28, WHITE)
bubbleLogo.Position = UDim2.fromOffset(14, 14)
local bubbleScale = new("UIScale", { Scale = 1 }, bubble)

local isOpen = false
local function setOpen(v)
	if v == isOpen then return end
	isOpen = v
	local target = S.uiSize / 100
	if v then
		win.Visible = true
		bubble.Visible = false
		winScale.Scale = target * 0.9
		tw(winScale, 0.38, { Scale = target }, Enum.EasingStyle.Back)
		API.setBlur(S.blur)
	else
		tw(winScale, 0.2, { Scale = target * 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(S.anim and 0.2 or 0, function()
			if alive and not isOpen then
				win.Visible = false
				bubble.Visible = true
			end
		end)
		if blurFx then tw(blurFx, 0.3, { Size = 0 }) end
	end
end
on(pill.MouseButton1Click, function() setOpen(not isOpen) end)
on(closeBtn.MouseButton1Click, function()
	setOpen(false)
end)


do
	local dragging, startIn, startPos
	on(header.InputBegan, function(i)
		if S.drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging, startIn, startPos = i, i.Position, win.Position
		end
	end)
	on(UIS.InputChanged, function(i)
		if dragging and (i == dragging or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - startIn
			win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	on(UIS.InputEnded, function(i)
		if dragging and (i == dragging or i.UserInputType == Enum.UserInputType.MouseButton1) then dragging = nil end
	end)

	local cur2, start2, startPos2, moved = nil, nil, nil, false
	on(bubble.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			cur2, start2, startPos2, moved = i, i.Position, bubble.Position, false
			tw(bubbleScale, 0.1, { Scale = 0.88 })
		end
	end)
	on(UIS.InputChanged, function(i)
		if cur2 and (i == cur2 or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - start2
			if d.Magnitude > 8 then moved = true end
			if moved then bubble.Position = UDim2.new(startPos2.X.Scale, startPos2.X.Offset + d.X, startPos2.Y.Scale, startPos2.Y.Offset + d.Y) end
		end
	end)
	on(UIS.InputEnded, function(i)
		if cur2 and (i == cur2 or i.UserInputType == Enum.UserInputType.MouseButton1) then
			cur2 = nil
			tw(bubbleScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
			if not moved then setOpen(true) end
		end
	end)
end

on(UIS.InputBegan, function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setOpen(not isOpen) end
end)

env.NectarUnload = function()
	alive = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() clickSound:Destroy() end)
	for _, o in ipairs(objs) do pcall(function() o:Destroy() end) end
	if blurFx then pcall(function() blurFx:Destroy() end) end
	env.NectarUnload = nil
end

selectTab("Home")

local function loader(done)
	local lg = new("ScreenGui", { Name = "NectarLoader", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	mount(lg)
	local dim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(5, 6, 9), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true }, lg)
	local box = new("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(320, 220), BackgroundColor3 = Color3.fromRGB(16, 18, 24),
		BackgroundTransparency = 0.1, BorderSizePixel = 0, GroupTransparency = 1,
	}, lg)
	corner(box, 30)
	stroke(box, 0.8)
	local boxScale = new("UIScale", { Scale = 0.9 }, box)
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -70), Size = UDim2.fromOffset(240, 150), BackgroundColor3 = cur.acc, BackgroundTransparency = 0.82, BorderSizePixel = 0 }, box)
	corner(glow, 75)
	local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(86, 86), BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, BorderSizePixel = 0 }, box)
	corner(ring, 43)
	local ringStroke = new("UIStroke", { Color = WHITE, Thickness = 3 }, ring)
	local ringGrad = new("UIGradient", { Color = ColorSequence.new(cur.acc, cur.acc2) }, ringStroke)
	local lg1 = logo(ring, 46, WHITE)
	lg1.Position = UDim2.fromOffset(20, 20)
	local title = new("TextLabel", {
		Position = UDim2.fromOffset(0, 124), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = "Loading Nectar Executor", Font = Enum.Font.GothamBold,
		TextSize = 18, TextColor3 = TXT,
	}, box)
	local hasMVG = pcall(function() title.MaxVisibleGraphemes = 0 end)
	local status = new("TextLabel", { Position = UDim2.fromOffset(0, 152), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = DIM }, box)
	local barBg = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 182), Size = UDim2.fromOffset(220, 6), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0 }, box)
	corner(barBg, 3)
	local barFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, barBg)
	corner(barFill, 3)
	new("UIGradient", { Color = ColorSequence.new(cur.acc, cur.acc2) }, barFill)

	local spin = on(RunService.RenderStepped, function() ringGrad.Rotation = (os.clock() * 260) % 360 end)
	local skip = false
	local skipConn = on(UIS.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then skip = true end
	end)
	local function pause(t)
		local e = 0
		while e < t and not skip and alive do e = e + task.wait(0.03) end
	end
	task.spawn(function()
		local ok = pcall(function()
			TweenService:Create(dim, TweenInfo.new(0.4), { BackgroundTransparency = 0.25 }):Play()
			TweenService:Create(box, TweenInfo.new(0.45), { GroupTransparency = 0 }):Play()
			TweenService:Create(boxScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			pause(0.45)
			local text = "Loading Nectar Executor"
			if hasMVG then
				for k = 1, #text do
					if skip or not alive then break end
					title.MaxVisibleGraphemes = k
					task.wait(0.035)
				end
				title.MaxVisibleGraphemes = -1
			end
			local steps = { "Starting core", "Loading scripts", "Preparing interface", "Ready" }
			TweenService:Create(barFill, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Size = UDim2.fromScale(1, 1) }):Play()
			for _, s in ipairs(steps) do
				if skip or not alive then break end
				status.Text = s
				pause(0.35)
			end
			barFill.Size = UDim2.fromScale(1, 1)
			status.Text = "Ready"
			pause(0.2)
			TweenService:Create(boxScale, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 1.12 }):Play()
			TweenService:Create(box, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
			TweenService:Create(dim, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
			task.wait(0.45)
		end)
		pcall(function() spin:Disconnect() end)
		pcall(function() skipConn:Disconnect() end)
		pcall(function() lg:Destroy() end)
		if alive then done() end
	end)
end

loader(function()
	API.setTopbar(S.topbar)
	setOpen(true)
	toast("Welcome to Nectar")
end)
