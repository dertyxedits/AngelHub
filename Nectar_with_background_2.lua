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

	-- The picker shows only these bundled photos; they are written to BG_DIR on first use.
	local BUNDLED = {
		{ name = "Flower field", file = "nectar_flowers.jpg", size = 59427, data = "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" },
		{ name = "Butterfly cliff", file = "nectar_butterflies.jpg", size = 45344, data = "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" },
	}

	-- Photos downloaded on first use of the picker and cached in BG_DIR.
	-- Source: Unsplash "Landscapes" collection (unsplash.com/collections/lQPMh3Crib8/landscapes).
	-- fm=jpg forces JPEG (Roblox cannot decode WebP); w=1600 keeps each download small.
	-- UNVERIFIED in a live executor: the URLs were copied from the collection page, not downloaded here.
	local REMOTE_QUERY = "?fm=jpg&q=70&w=1600"
	local REMOTE = {
		{ name = "Landscape A",     file = "nectar_remote_01.jpg", url = "https://images.unsplash.com/photo-1731540860744-77ae2542d90a" },
		{ name = "Landscape B",     file = "nectar_remote_02.jpg", url = "https://images.unsplash.com/photo-1704357429223-72ecefe043d1" },
		{ name = "Kayaks on lake",  file = "nectar_remote_03.jpg", url = "https://images.unsplash.com/photo-1686013097793-397fb2d6c612" },
		{ name = "Ocean path",      file = "nectar_remote_04.jpg", url = "https://images.unsplash.com/photo-1686012216030-aa93a1283560" },
		{ name = "Forest lake",     file = "nectar_remote_05.jpg", url = "https://images.unsplash.com/photo-1686012391110-66768cd0a0ac" },
		{ name = "Landscape C",     file = "nectar_remote_06.jpg", url = "https://images.unsplash.com/photo-1641606505979-b94c63916e9c" },
		{ name = "Mountain sunset", file = "nectar_remote_07.jpg", url = "https://images.unsplash.com/photo-1641821078853-ababf7abd44e" },
		{ name = "Landscape D",     file = "nectar_remote_08.jpg", url = "https://images.unsplash.com/photo-1641915686933-b6b5c71f7766" },
		{ name = "Mountain water",  file = "nectar_remote_09.jpg", url = "https://images.unsplash.com/photo-1692199336368-9f4ed1971c43" },
		{ name = "Landscape E",     file = "nectar_remote_10.jpg", url = "https://images.unsplash.com/photo-1692199336483-e7defe28f2c8" },
		-- Anime girls (SFW). Source: wallpapers.com pages "anime-art-pictures" and "cute-kawaii-anime-background".
		-- raw = true: the URL is used exactly as listed on the page (no query string added).
		-- UNVERIFIED in a live executor, and the "thumbnail" files may be small (not tested here).
		{ name = "Anime: Purple eyes",  file = "nectar_anime_01.jpg", raw = true, url = "https://wallpapers.com/images/featured/anime-art-pictures-45w7wwsroqkf2ktu.jpg" },
		{ name = "Anime: Starry night", file = "nectar_anime_02.jpg", raw = true, url = "https://wallpapers.com/images/thumbnail/anime-girl-instagram-profile-348y1cv0869v21qe.jpg" },
		{ name = "Anime: Blue orbs",    file = "nectar_anime_03.jpg", raw = true, url = "https://wallpapers.com/images/thumbnail/vocaloid-miku-aesthetic-anime-art-desktop-xswowc35fxh34dux.jpg" },
		{ name = "Anime: Peace sign",   file = "nectar_anime_04.jpg", raw = true, url = "https://wallpapers.com/images/thumbnail/bad-girl-anime-hate-cap-lmg1nn3db6ywu9nw.jpg" },
		{ name = "Anime: Railroad",     file = "nectar_anime_05.jpg", raw = true, url = "https://wallpapers.com/images/thumbnail/anime-art-girl-near-railroad-tgsotrvdkl2b2282.jpg" },
		{ name = "Anime: City hill",    file = "nectar_anime_06.jpg", raw = true, url = "https://wallpapers.com/images/thumbnail/girl-on-cliff-anime-night-sky-rs7o5vypxae2u250.jpg" },
		{ name = "Anime: Fire hair",    file = "nectar_anime_07.jpg", raw = true, url = "https://wallpapers.com/images/thumbnail/anime-art-pictures-fgm6l71spb6317sa.jpg" },
		{ name = "Anime: Dark angel",   file = "nectar_anime_08.jpg", raw = true, url = "https://wallpapers.com/images/thumbnail/overlord-pictures-wyif6yevsa3oe8dh.jpg" },
		{ name = "Anime: Snowy city",   file = "nectar_anime_09.jpg", raw = true, url = "https://wallpapers.com/images/featured/cute-kawaii-anime-background-hqfvj8qaas8u342r.jpg" },
		{ name = "Anime: Soft smile",   file = "nectar_anime_10.jpg", raw = true, url = "https://wallpapers.com/images/thumbnail/cute-kawaii-anime-girl-teasing-smile-skfamisrwr4ylljz.jpg" },
	}

	local fetchingRemote, remoteAttempted = false, false -- one download pass per run, so failures cannot loop
	function API.photosLoading() return fetchingRemote end

	local function remoteCached(photo)
		local okF, exists = pcall(isfile, BG_DIR .. "/" .. photo.file)
		return okF and exists == true
	end

	-- Downloads the REMOTE photos that are not cached yet, then calls API.onPhotosChanged once.
	function API.fetchRemotePhotos()
		if fetchingRemote or remoteAttempted or not (writefile and getAsset and isfile) then return end
		local missing = false
		for _, photo in ipairs(REMOTE) do
			if not remoteCached(photo) then missing = true break end
		end
		if not missing then return end
		fetchingRemote, remoteAttempted = true, true
		task.spawn(function()
			pcall(function()
				for _, photo in ipairs(REMOTE) do
					if not alive then return end
					if not remoteCached(photo) then
						local data = download(photo.raw and photo.url or (photo.url .. REMOTE_QUERY))
						local kind, why = nil, "download failed"
						if data then kind, why = sniff(data) end
						if kind == "jpg" and pcall(writefile, BG_DIR .. "/" .. photo.file, data) then
							-- cached; shown after the refresh below
						else
							consoleAdd("warn", "Nectar photos: could not use \"" .. photo.name .. "\" (" .. tostring(why or "not a JPEG") .. ")")
						end
					end
				end
			end)
			fetchingRemote = false
			if alive and API.onPhotosChanged then API.onPhotosChanged() end
		end)
	end

	local function decodeBase64(text)
		local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local value = {}
		for i = 1, 64 do value[alphabet:byte(i)] = i - 1 end
		local out, acc, bits = {}, 0, 0
		for i = 1, #text do
			local v = value[text:byte(i)]
			if v then
				acc = acc * 64 + v
				bits = bits + 6
				if bits >= 8 then
					bits = bits - 8
					local scale = 2 ^ bits
					out[#out + 1] = string.char(math.floor(acc / scale))
					acc = acc % scale
				end
			end
		end
		return table.concat(out)
	end

	-- nil = this executor lacks writefile or getcustomasset.
	function API.listPhotos()
		if not (writefile and getAsset) then return nil end
		ensureDir()
		local out = {}
		for _, photo in ipairs(BUNDLED) do
			local path = BG_DIR .. "/" .. photo.file
			local okRead, current = false, nil
			if readfile then okRead, current = pcall(readfile, path) end
			local ready = okRead and type(current) == "string" and #current == photo.size
			if not ready then ready = pcall(writefile, path, decodeBase64(photo.data)) end
			if ready then out[#out + 1] = { name = photo.name, path = path } end
		end
		if isfile then
			for _, photo in ipairs(REMOTE) do
				if remoteCached(photo) then out[#out + 1] = { name = photo.name, path = BG_DIR .. "/" .. photo.file } end
			end
			API.fetchRemotePhotos()
		end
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
	label(bgCard, "Tap Choose background, then tap a photo.", 11, Enum.Font.Gotham, DIM, {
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
			pickerTitle.Text = photos and "Could not save the photos" or "Executor lacks writefile/getcustomasset"
			prevBtn.Visible, nextBtn.Visible = false, false
			return
		end
		local pages = math.ceil(#photos / PER_PAGE)
		page = math.clamp(page, 1, pages)
		pickerTitle.Text = "Tap a photo (" .. page .. "/" .. pages .. ")" .. (API.photosLoading() and " - downloading more..." or "")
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
	API.onPhotosChanged = function()
		if picker.Visible then showPhotos() end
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
