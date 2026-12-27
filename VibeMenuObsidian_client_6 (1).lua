-- LocalScript in StarterPlayer > StarterPlayerScripts (your own game)
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local rgb, U = Color3.fromRGB, UDim2.new
local C = {bg=rgb(22,22,24), panel=rgb(30,30,34), item=rgb(38,38,43), text=rgb(222,220,216),
	accent=rgb(124,93,250), border=rgb(55,52,70), snow=rgb(240,246,255), red=rgb(196,48,58)}

local function new(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function box(parent, pos, size, color)
	local f = new("Frame", parent, {Position=pos, Size=size, BackgroundColor3=color, BorderSizePixel=0})
	new("UICorner", f, {CornerRadius=UDim.new(0,10)})
	return f
end
local function outline(o, color)
	new("UIStroke", o, {Color=color or C.border, ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function text(parent, str, pos, size)
	return new("TextLabel", parent, {Text=str, Position=pos, Size=size, BackgroundTransparency=1,
		TextColor3=C.text, Font=Enum.Font.GothamMedium, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left,
		TextTruncate=Enum.TextTruncate.AtEnd})
end
local function button(parent, str, pos, size)
	local b = new("TextButton", parent, {Text=str, Position=pos, Size=size, BackgroundColor3=C.item,
		AutoButtonColor=false, TextColor3=C.text, Font=Enum.Font.GothamMedium, TextSize=12, BorderSizePixel=0})
	new("UICorner", b, {CornerRadius=UDim.new(0,10)})
	outline(b)
	return b
end
local function stack(o, gap)
	new("UIListLayout", o, {Padding=UDim.new(0,gap), SortOrder=Enum.SortOrder.LayoutOrder})
end
local function tw(o, props, t)
	TS:Create(o, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad), props):Play()
end

local gui = new("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), {Name="VibeMenu", ResetOnSpawn=false})
local main = box(gui, U(0.5,-350,0.5,-220), UDim2.fromOffset(700,440), C.bg)
outline(main, C.accent)
main:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0,18)
local scale = new("UIScale", main, {})
local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(1, v.X/720, v.Y/480)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

local top = box(main, U(), U(1,0,0,40), C.bg)
top.Active = true
text(top, "ClaudeHub", UDim2.fromOffset(12,0), U(0,200,1,0))
local mini = button(top, "-", U(1,-34,0,7), UDim2.fromOffset(26,26))
box(main, UDim2.fromOffset(0,40), U(1,0,0,1), C.accent)

local body = new("Frame", main, {Position=UDim2.fromOffset(0,41), Size=U(1,0,1,-41), BackgroundTransparency=1})
local side = box(body, U(), U(0,150,1,0), C.panel)
stack(side, 4)
side:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0,18)
new("UIPadding", side, {PaddingTop=UDim.new(0,8), PaddingLeft=UDim.new(0,8), PaddingRight=UDim.new(0,8)})
local VERSION = "v4"
local ver = text(side, "ClaudeHub " .. VERSION, U(), U(1,0,0,16))
ver.LayoutOrder, ver.TextTransparency, ver.TextSize = 99, 0.5, 11

-- red/blue background and beveled edges
local red, blue, white = rgb(235,55,80), rgb(45,120,255), Color3.new(1,1,1)
main.BackgroundColor3 = white
new("UIGradient", main, {Rotation=25, Color=ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(92,18,34)), ColorSequenceKeypoint.new(0.5, C.bg),
	ColorSequenceKeypoint.new(1, rgb(16,40,96))})})
local edge = main:FindFirstChildOfClass("UIStroke")
edge.Color, edge.Thickness = white, 3
new("UIGradient", edge, {Rotation=25, Color=ColorSequence.new(red, blue)})
top.BackgroundTransparency = 1
side.BackgroundTransparency = 0.35

local function bevel(o)
	if (o:IsA("Frame") and o:FindFirstChildOfClass("UIStroke")) or o:IsA("TextButton") then
		if not o:FindFirstChildOfClass("UIGradient") then
			new("UIGradient", o, {Rotation=90, Color=ColorSequence.new({
				ColorSequenceKeypoint.new(0, white), ColorSequenceKeypoint.new(0.15, rgb(225,225,230)),
				ColorSequenceKeypoint.new(1, rgb(155,155,165))})})
		end
	end
end

-- toast notifications (bottom centre)
local notifyOn = true
local toasts = new("Frame", gui, {AnchorPoint=Vector2.new(0.5,1), Position=U(0.5,0,1,-24),
	Size=U(0,260,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, ZIndex=50})
new("UIListLayout", toasts, {Padding=UDim.new(0,6), VerticalAlignment=Enum.VerticalAlignment.Bottom,
	HorizontalAlignment=Enum.HorizontalAlignment.Center, SortOrder=Enum.SortOrder.LayoutOrder})
local function notify(msg)
	if not notifyOn then return end
	local t = box(toasts, U(), UDim2.fromOffset(240,30), C.panel)
	t.BackgroundTransparency, t.ZIndex = 1, 50
	outline(t, C.accent)
	local s = t:FindFirstChildOfClass("UIStroke")
	s.Transparency = 1
	local lbl = text(t, msg, U(), U(1,0,1,0))
	lbl.TextXAlignment, lbl.TextTransparency, lbl.ZIndex = Enum.TextXAlignment.Center, 1, 51
	tw(t, {BackgroundTransparency=0.1}, 0.2)
	tw(s, {Transparency=0}, 0.2)
	tw(lbl, {TextTransparency=0}, 0.2)
	task.delay(1.6, function()
		tw(t, {BackgroundTransparency=1}, 0.3)
		tw(s, {Transparency=1}, 0.3)
		tw(lbl, {TextTransparency=1}, 0.3)
		task.wait(0.35)
		t:Destroy()
	end)
end

-- discord invite + clipboard helpers (used by the loader, the top bar, the sidebar and the UI Settings tab)
local DISCORD = "https://discord.gg/EH4BYxRdyA"
local DISCORD_COL = rgb(114,137,218)
local function copy_text(str)
	local fn = setclipboard or toclipboard or set_clipboard
	if not fn then return false end
	return (pcall(fn, str))
end
local function copy_or_select(box, label, quiet)
	if copy_text(box.Text) then
		if not quiet then notify((label or "Link") .. " copied") end
		return true
	end
	box:CaptureFocus()
	box.SelectionStart, box.CursorPosition = 1, #box.Text + 1
	if not quiet then notify("Press Ctrl+C to copy") end
	return false
end
-- read-only TextBox: click it and the whole link is selected, so Ctrl+C / long-press copy works everywhere
local function link_box(parent, pos, size, value)
	local b = new("TextBox", parent, {Position=pos, Size=size, BackgroundColor3=C.item, BorderSizePixel=0,
		Text=value, TextEditable=false, ClearTextOnFocus=false, Font=Enum.Font.GothamMedium, TextSize=12,
		TextColor3=C.text, TextXAlignment=Enum.TextXAlignment.Left})
	new("UICorner", b, {CornerRadius=UDim.new(0,8)})
	new("UIPadding", b, {PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10)})
	outline(b)
	b.Focused:Connect(function()
		task.defer(function() b.SelectionStart, b.CursorPosition = 1, #b.Text + 1 end)
	end)
	b:GetPropertyChangedSignal("Text"):Connect(function()
		if b.Text ~= value then b.Text = value end
	end)
	return b
end
local function copy_button(parent, pos, size, box, label, quiet)
	local b = button(parent, "Copy", pos, size)
	b.BackgroundColor3, b.Font = C.accent, Enum.Font.GothamBold
	b.Activated:Connect(function()
		local ok = copy_or_select(box, label, quiet)
		b.Text = ok and "Copied!" or "Ctrl+C"
		task.delay(1.4, function() if b.Parent then b.Text = "Copy" end end)
	end)
	return b
end

-- top-bar chip and sidebar button: one click copies the invite (falls back to the UI Settings tab)
local open_community = function() end
local function quick_copy()
	if copy_text(DISCORD) then
		notify("Discord link copied")
	else
		open_community()
		notify("Select the link, then Ctrl+C")
	end
end
local discord_chip = new("TextButton", top, {Text="", AutoButtonColor=false, BackgroundTransparency=1,
	Position=UDim2.fromOffset(86,9), Size=UDim2.fromOffset(160,22), ZIndex=3})
local discord_chip_text = text(discord_chip, (DISCORD:gsub("^https?://", "")), U(), U(1,0,1,0))
discord_chip_text.TextSize, discord_chip_text.TextColor3, discord_chip_text.TextTransparency = 11, DISCORD_COL, 0.2
discord_chip.MouseEnter:Connect(function() tw(discord_chip_text, {TextTransparency=0}, 0.12) end)
discord_chip.MouseLeave:Connect(function() tw(discord_chip_text, {TextTransparency=0.2}, 0.12) end)
discord_chip.Activated:Connect(quick_copy)
local discord_side = button(side, "Discord  -  copy", U(), U(1,0,0,30))
discord_side.LayoutOrder, discord_side.TextSize, discord_side.TextColor3 = 98, 11, DISCORD_COL
discord_side.Activated:Connect(quick_copy)

-- settings registry: every widget registers here so the whole menu can be saved and loaded
local registry = {}
local HttpService = game:GetService("HttpService")

-- config manager. named configs: ClaudeMenu/configs/<name>.json, autoload choice: ClaudeMenu/autoload.txt
-- needs writefile/readfile/isfile; the list needs listfiles, delete needs delfile
local CONFIG_DIR = "ClaudeMenu"
local CONFIG_SUB = CONFIG_DIR .. "/configs"
local AUTOLOAD_FILE = CONFIG_DIR .. "/autoload.txt"
local LEGACY_FILE = "ClaudeMenuConfig.json"
local LEGACY_MARK = CONFIG_DIR .. "/legacy_imported.txt"
local FS = {write=writefile, read=readfile, exists=isfile, list=listfiles, delete=delfile,
	mkdir=makefolder, isdir=isfolder}

local function fs_ready()
	return FS.write ~= nil and FS.read ~= nil and FS.exists ~= nil
end
local function ensure_dirs()
	if not (FS.mkdir and FS.isdir) then return end
	for _, d in {CONFIG_DIR, CONFIG_SUB} do
		local ok, there = pcall(FS.isdir, d)
		if ok and not there then pcall(FS.mkdir, d) end
	end
end
local function clean_name(raw)
	local n = tostring(raw or "")
	n = n:gsub("[^%w _%-]", "")
	n = n:gsub("^%s+", "")
	n = n:gsub("%s+$", "")
	return n:sub(1, 40)
end
local function config_path(name)
	return CONFIG_SUB .. "/" .. name .. ".json"
end

-- returns names, can_list
local function list_configs()
	local names = {}
	if not FS.list then return names, false end
	ensure_dirs()
	local ok, files = pcall(FS.list, CONFIG_SUB)
	if not ok or type(files) ~= "table" then return names, true end
	for _, p in files do
		local n = tostring(p):match("([^/\\]+)%.json$")
		if n then names[#names + 1] = n end
	end
	table.sort(names, function(a, b) return a:lower() < b:lower() end)
	return names, true
end

local function snapshot_settings()
	local data = {}
	for _, w in registry do
		local ok, v = pcall(w.get)
		if ok and v ~= nil then data[w.key] = v end
	end
	return data
end

-- returns ok, clean_name
local function write_config(name)
	if not fs_ready() then notify("Saving not supported here") return false end
	name = clean_name(name)
	if name == "" then notify("Type a config name first") return false end
	ensure_dirs()
	local ok = pcall(function()
		FS.write(config_path(name), HttpService:JSONEncode(snapshot_settings()))
	end)
	notify(ok and ('Saved "' .. name .. '"') or "Save failed")
	return ok, name
end

local function read_config(name)
	if not fs_ready() then notify("Loading not supported here") return false end
	name = clean_name(name)
	local path = config_path(name)
	if name == "" or not FS.exists(path) then notify("Config not found") return false end
	local ok, data = pcall(function() return HttpService:JSONDecode(FS.read(path)) end)
	if not ok or type(data) ~= "table" then notify("Config unreadable") return false end
	for _, w in registry do
		local v = data[w.key]
		if v ~= nil then pcall(w.set, v) end
	end
	notify('Loaded "' .. name .. '"')
	return true
end

local function remove_config(name)
	if not FS.delete then notify("Delete not supported here") return false end
	name = clean_name(name)
	local path = config_path(name)
	if name == "" or not (FS.exists and FS.exists(path)) then notify("Config not found") return false end
	local ok = pcall(FS.delete, path)
	notify(ok and ('Deleted "' .. name .. '"') or "Delete failed")
	return ok
end

local function get_autoload()
	if not (FS.read and FS.exists and FS.exists(AUTOLOAD_FILE)) then return nil end
	local ok, v = pcall(FS.read, AUTOLOAD_FILE)
	if not ok then return nil end
	v = clean_name(v)
	return v ~= "" and v or nil
end
local function set_autoload(name)
	if not FS.write then notify("Saving not supported here") return false end
	ensure_dirs()
	return (pcall(FS.write, AUTOLOAD_FILE, name and clean_name(name) or ""))
end

-- one-time import of the old single-file config as the config "default"
local function migrate_legacy()
	if not (fs_ready() and FS.exists(LEGACY_FILE)) or FS.exists(LEGACY_MARK) then return end
	ensure_dirs()
	if not FS.exists(config_path("default")) then
		local ok, raw = pcall(FS.read, LEGACY_FILE)
		if ok and type(raw) == "string" then pcall(FS.write, config_path("default"), raw) end
	end
	pcall(FS.write, LEGACY_MARK, "1")
end

local function run_autoload()
	if not fs_ready() then return end
	migrate_legacy()
	local name = get_autoload()
	if name then read_config(name) end
end

-- tabs: each has a left and right column
local pages = {}
local function show(page)
	for _, p in pages do
		p.frame.Visible = p == page
		TS:Create(p.tab, TweenInfo.new(0.18, Enum.EasingStyle.Quad),
			{BackgroundColor3 = p == page and C.accent or C.item}):Play()
	end
	page.frame.Position = UDim2.fromOffset(200,8)
	TS:Create(page.frame, TweenInfo.new(0.3, Enum.EasingStyle.Quint), {Position=UDim2.fromOffset(158,8)}):Play()
	for i = 1, 2 do
		local x = (i - 1) * 0.5
		page[i].Position = U(x, 2 + 18 * i, 0, 2)
		TS:Create(page[i], TweenInfo.new(0.3 + 0.08 * i, Enum.EasingStyle.Quint), {Position=U(x, 2, 0, 2)}):Play()
	end
end
local function addTab(name)
	local p = {tab = button(side, name, U(), U(1,0,0,36))}
	p.tab.TextXAlignment = Enum.TextXAlignment.Left
	new("UIPadding", p.tab, {PaddingLeft=UDim.new(0,14)})
	p.frame = new("ScrollingFrame", body, {Position=UDim2.fromOffset(158,8), Size=U(1,-166,1,-16),
		BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=C.accent, CanvasSize=U(),
		AutomaticCanvasSize=Enum.AutomaticSize.Y})
	for i, x in {0, 0.5} do
		local col = new("Frame", p.frame, {Position=U(x,2,0,2), Size=U(0.5,-8,0,0),
			AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1})
		stack(col, 8)
		p[i] = col
	end
	table.insert(pages, p)
	p.tab.Activated:Connect(function() show(p) end)
	return p
end

local function group(column, title)
	local g = box(column, U(), U(1,0,0,0), C.panel)
	g.AutomaticSize = Enum.AutomaticSize.Y
	outline(g)
	stack(g, 6)
	new("UIPadding", g, {PaddingLeft=UDim.new(0,8), PaddingRight=UDim.new(0,8),
		PaddingTop=UDim.new(0,6), PaddingBottom=UDim.new(0,8)})
	g.BackgroundTransparency = 0.12
	local hd = new("Frame", g, {Size=U(1,0,0,20), BackgroundTransparency=1})
	local pill = box(hd, UDim2.fromOffset(0,4), UDim2.fromOffset(3,12), C.accent)
	pill:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1,0)
	local ht = text(hd, string.upper(title), UDim2.fromOffset(10,0), U(1,-10,1,0))
	ht.Font, ht.TextSize = Enum.Font.GothamBold, 11
	box(g, U(), U(1,0,0,1), C.border)
	local api = {}
	local function row(h)
		return new("Frame", g, {Size=U(1,0,0,h), BackgroundTransparency=1})
	end

	function api:Checkbox(name, default, cb)
		local r = row(20)
		local b = button(r, "", UDim2.fromOffset(1,2), UDim2.fromOffset(16,16))
		text(r, name, UDim2.fromOffset(26,0), U(1,-26,1,0))
		local on = default
		local function apply(animated)
			b.BackgroundColor3 = on and C.accent or C.item
			if animated then notify(name .. (on and ": on" or ": off")) end
			cb(on)
		end
		b.Activated:Connect(function() on = not on; apply(true) end)
		registry[#registry + 1] = {key = title .. "/" .. name, get = function() return on end,
			set = function(v) on = v == true; apply(false) end}
		apply(false)
	end

	function api:Slider(name, min, max, default, cb)
		local r = row(36)
		local l = text(r, "", U(), U(1,0,0,16))
		local bar = button(r, "", UDim2.fromOffset(0,20), U(1,0,0,14))
		local fill = box(bar, U(), U(), C.accent)
		local cur = default
		local function set(v)
			cur = v
			l.Text = name .. ": " .. v
			fill.Size = U((v-min)/(max-min), 0, 1, 0)
			cb(v)
		end
		local held
		local function from(x)
			local a = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			set(math.floor(min + (max-min)*a + 0.5))
		end
		bar.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				held = i; from(i.Position.X)
			end
		end)
		UIS.InputChanged:Connect(function(i)
			if held and (i == held or i.UserInputType == Enum.UserInputType.MouseMovement) then from(i.Position.X) end
		end)
		UIS.InputEnded:Connect(function(i)
			if held and (i == held or i.UserInputType == Enum.UserInputType.MouseButton1) then held = nil end
		end)
		registry[#registry + 1] = {key = title .. "/" .. name, get = function() return cur end,
			set = function(v)
				v = tonumber(v)
				if v then set(math.clamp(math.floor(v + 0.5), min, max)) end
			end}
		set(default)
	end

	function api:Dropdown(name, options, cb, default)
		text(row(16), name, U(), U(1,0,1,0))
		local head = button(g, "", U(), U(1,0,0,24))
		local opts = new("Frame", g, {Size=U(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
			BackgroundTransparency=1, Visible=false})
		stack(opts, 2)
		local cur, known = nil, {}
		local function pick(v)
			cur = v
			head.Text = v
			opts.Visible = false
			cb(v)
		end
		head.Activated:Connect(function() opts.Visible = not opts.Visible end)
		for _, v in options do
			known[v] = true
			button(opts, v, U(), U(1,0,0,22)).Activated:Connect(function() pick(v) end)
		end
		registry[#registry + 1] = {key = title .. "/" .. name, get = function() return cur end,
			set = function(v) if known[v] then pick(v) end end}
		pick(default or options[1])
	end

	function api:Button(label, cb)
		local b = button(g, label, U(), U(1,0,0,26))
		b.Activated:Connect(cb)
		return b
	end

	function api:Label(str)
		local l = text(row(16), str, U(), U(1,0,1,0))
		l.TextTransparency = 0.2
		return l
	end

	-- plain text box, not part of the saved settings
	function api:Input(placeholder)
		local b = new("TextBox", row(26), {Size=U(1,0,1,0), BackgroundColor3=C.item, BorderSizePixel=0, Text="",
			PlaceholderText=placeholder, PlaceholderColor3=rgb(120,118,125), ClearTextOnFocus=false,
			Font=Enum.Font.GothamMedium, TextSize=12, TextColor3=C.text, TextXAlignment=Enum.TextXAlignment.Left})
		new("UICorner", b, {CornerRadius=UDim.new(0,8)})
		new("UIPadding", b, {PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10)})
		outline(b)
		return b
	end

	-- scrollable single-select list: list:set(names), list.selected, list.on_pick(name)
	function api:List(height)
		local sf = new("ScrollingFrame", g, {Size=U(1,0,0,height or 110), BackgroundColor3=C.item, BorderSizePixel=0,
			ScrollBarThickness=3, ScrollBarImageColor3=C.accent, CanvasSize=U(),
			AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollingDirection=Enum.ScrollingDirection.Y})
		new("UICorner", sf, {CornerRadius=UDim.new(0,8)})
		outline(sf)
		stack(sf, 2)
		new("UIPadding", sf, {PaddingTop=UDim.new(0,3), PaddingBottom=UDim.new(0,3),
			PaddingLeft=UDim.new(0,3), PaddingRight=UDim.new(0,6)})
		local list, items = {selected = nil, on_pick = nil}, {}
		local function paint()
			for n, b in items do
				b.BackgroundColor3 = n == list.selected and C.accent or C.panel
			end
		end
		function list:select(n)
			self.selected = n
			paint()
			if self.on_pick then self.on_pick(n) end
		end
		function list:set(names)
			for _, b in items do b:Destroy() end
			items = {}
			for i, n in names do
				local b = button(sf, n, U(), U(1,0,0,22))
				b.LayoutOrder, b.TextXAlignment = i, Enum.TextXAlignment.Left
				new("UIPadding", b, {PaddingLeft=UDim.new(0,8)})
				bevel(b)
				b.Activated:Connect(function() list:select(n) end)
				items[n] = b
			end
			if self.selected and not items[self.selected] then self.selected = nil end
			paint()
		end
		return list
	end

	function api:Copyable(label, value)
		text(row(16), label, U(), U(1,0,1,0))
		local r = row(28)
		local f = link_box(r, U(), U(1,-64,1,0), value)
		copy_button(r, U(1,-58,0,0), U(0,58,1,0), f, label)
	end

	-- keep rows in creation order
	g.ChildAdded:Connect(function(c)
		if c:IsA("GuiObject") then c.LayoutOrder = #g:GetChildren() end
	end)
	return api
end

-- snow
local snowOn = true
local flake, flakeColor = "❄", C.snow
task.spawn(function()
	while gui.Parent do
		if not snowOn then task.wait(0.4) continue end
		local x = math.random()
		local f = text(main, flake, U(x,0,0,40), UDim2.fromOffset(14,14))
		f.TextColor3 = flakeColor
		f.TextTransparency, f.ZIndex = 0.65, 5
		local t = TS:Create(f, TweenInfo.new(math.random(5,9), Enum.EasingStyle.Linear), {Position=U(x,0,1,-14)})
		t.Completed:Once(function() f:Destroy() end)
		t:Play()
		task.wait(0.4)
	end
end)

-- FPS, ping and clock in the top bar
do
	local stats = text(top, "", U(1,-340,0,0), U(0,256,1,0))
	stats.TextXAlignment, stats.RichText = Enum.TextXAlignment.Right, true
	local function paint(value, good, okay)
		local hex = good and "#50e68c" or okay and "#ffc846" or "#ff5064"
		return '<font color="' .. hex .. '">' .. value .. '</font>'
	end
	local frames, last = 0, os.clock()
	game:GetService("RunService").RenderStepped:Connect(function()
		frames += 1
		local now = os.clock()
		if now - last < 0.5 then return end
		local fps = math.floor(frames / (now - last))
		local ping = math.floor(Players.LocalPlayer:GetNetworkPing() * 2000)
		frames, last = 0, now
		if not main.Visible then return end
		stats.Text = paint(fps .. " FPS", fps >= 50, fps >= 30) .. "  |  "
			.. paint(ping .. " ms", ping < 100, ping < 200) .. "  |  " .. os.date("%H:%M")
	end)
end

-- drag and minimize
local drag, start, origin
top.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		drag, start, origin = i, i.Position, main.Position
		i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then drag = nil end
		end)
	end
end)
UIS.InputChanged:Connect(function(i)
	if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = i.Position - start
		main.Position = U(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
	end
end)
mini.Activated:Connect(function()
	body.Visible = not body.Visible
	main.Size = UDim2.fromOffset(700, body.Visible and 440 or 40)
end)

-- pop open / close
local busy = false
local function toggle()
	if busy then return end
	busy = true
	local base = scale.Scale
	local opening = not main.Visible
	if opening then
		scale.Scale = base*0.8
		main.Visible = true
	end
	local t = TS:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back,
		opening and Enum.EasingDirection.Out or Enum.EasingDirection.In), {Scale = opening and base or base*0.8})
	t:Play()
	t.Completed:Wait()
	if not opening then
		main.Visible = false
		scale.Scale = base
	end
	busy = false
end

local closeBtn = button(top, "X", U(1,-64,0,7), UDim2.fromOffset(26,26))
closeBtn.TextSize = 13
closeBtn.Activated:Connect(toggle)

-- floating logo button: opens and closes the whole UI (drag to move it)
local LOGO_ID = "" -- upload your logo, then put "rbxassetid://..." here
local logo = button(gui, LOGO_ID == "" and "</>" or "", UDim2.new(0,16,0.5,-30), UDim2.fromOffset(60,60))
logo:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1,0)
logo:FindFirstChildOfClass("UIStroke").Color = C.accent
logo:FindFirstChildOfClass("UIStroke").Thickness = 2
logo.TextSize = 18
if LOGO_ID ~= "" then
	local img = new("ImageLabel", logo, {Image=LOGO_ID, Size=U(1,0,1,0), BackgroundTransparency=1})
	new("UICorner", img, {CornerRadius=UDim.new(1,0)})
else
	-- logo drawn with shapes: V emblem, </> and Santa hat
	logo.Text = ""
	logo.Size = UDim2.fromOffset(84,84)
	logo.BackgroundColor3 = rgb(20,30,52)
	local cyan, violet, silver, white = rgb(70,225,245), rgb(155,100,250), rgb(95,100,118), rgb(250,250,255)

	local function shape(x, y, w, h, color, rot)
		local f = new("Frame", logo, {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromOffset(x,y),
			Size=UDim2.fromOffset(w,h), BackgroundColor3=color, BorderSizePixel=0, Rotation=rot or 0, ZIndex=2})
		new("UICorner", f, {CornerRadius=UDim.new(1,0)})
		return f
	end
	local function line(x1, y1, x2, y2, t, color)
		local dx, dy = x2-x1, y2-y1
		shape((x1+x2)/2, (y1+y2)/2, math.sqrt(dx*dx+dy*dy)+t/2, t, color, math.deg(math.atan2(dy,dx)))
	end
	local function triangle(l, r, y, tip, t, color)
		line(l,y, r,y, t, color)
		line(l,y, 42,tip, t, color)
		line(r,y, 42,tip, t, color)
	end
	triangle(10, 74, 25, 76, 3, cyan)
	triangle(16, 68, 29, 68, 5, silver)
	triangle(22, 62, 33, 59, 2, violet)

	new("TextLabel", logo, {Text="</>", Font=Enum.Font.GothamBold, TextSize=13, TextColor3=white,
		BackgroundTransparency=1, Position=UDim2.fromOffset(27,37), Size=UDim2.fromOffset(30,16), ZIndex=3})

	-- hat: stacked red bars, white brim and pompom
	for i = 0, 7 do
		shape(43 - i*2.2, 25 - i*2 + math.max(0, i-4)*3, 30 - i*3.2, 6, rgb(215,35,45), -12)
	end
	shape(44, 29, 36, 8, white, -12)
	shape(23, 26, 10, 10, white)
	shape(72, 10, 2, 12, cyan)
	shape(72, 10, 12, 2, cyan)
end
-- your photo, embedded as pixels (falls back to the drawn logo if blocked)
local photo_image
do
	local DATA = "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Dyw9DSc3DyM0ECIyEiM0FSU2Fyc5Fyk7Fig6Fic4FCQ0ECEwDyAuESAvEiAvDR0tDh8vDh8vEiMzFCMzDBwsDR0tDBwsDBwsCxsrCxsrDBwrDBwqDB0sEiIxCxopCxsqCxoqDRkpDBkpCxkpChkoDBonCxglDRwoDhwpIS88KDZDChcjChciChcgDBcgDBYhDBYiDBcjCxUgCxUfChUeCxQeCxQeDBQfChQeCRMeCRQfChYfChUgDBYiDRcjDRcjDBYiDxgmDRckCxYjCxYkCxckChcjChcjCxklCxgnDBknDBonDRknDRknDRknDRopDRsoDRsnDhwoChgmDRsoDRopDhsqDhsqDBwrCxsqCxsqDBwrDBwrDBwrDh4tFCM0Dx4vDR0tDBwsDR0tDR0sDBwrEiIxO0hYJDNCCRopDR4uDB0tDh4wFSQ2DiMxDSc1ECw+ETZKCjBDJn2TWd7wFU5pDy1IFCpGFSpFDihAGlNrYeb0JXSJDTFGEzZKEC1ADyg5DiMzDSAvDR4uDR4uDx8vEB8vEB8vDx8vDh4vDR0uDR0uCxsqFSMyFSMzDR0tDh8vDR4uDR0tDBwsCxsrCxsrDBwsDBwsDBsrCxorDBsqDBsrDBsrChkpCxopCxspCxspDRkpDRkpDRkpDBonDBkmDBgkDBonDBonDBkmFCEuCxYjChYhCxchCxYhDBYhDhgkDBYhCxUgDBYgEBkkDBQfDBQfDBQf"
	local ok, err = pcall(function()
		local map, abc = {}, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		for i = 1, 64 do map[string.byte(abc, i)] = i - 1 end
		local px = buffer.create(128*128*4)
		for p = 0, 128*128 - 1 do
			local a, b, c, d = string.byte(DATA, p*4 + 1, p*4 + 4)
			local n = map[a]*262144 + map[b]*4096 + map[c]*64 + map[d]
			buffer.writeu32(px, p*4, bit32.byteswap(n*256 + 255))
		end
		local image = game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(128,128)})
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(128,128), px)
		photo_image = image
	end)
	if not ok then warn("Photo not shown: " .. tostring(err)) end
end
local function add_photo(parent, z)
	if not photo_image then return nil end
	local label = new("ImageLabel", parent, {Size=U(1,0,1,0), BackgroundTransparency=1, ZIndex=z or 4})
	label.ImageContent = Content.fromObject(photo_image)
	new("UICorner", label, {CornerRadius=UDim.new(1,0)})
	return label
end
add_photo(logo, 4)

-- smaller button, black ring, grows and tilts on hover
local ring = logo:FindFirstChildOfClass("UIStroke")
ring.Color, ring.Thickness = Color3.new(0,0,0), 5
local size = new("UIScale", logo, {Scale=0.72})
local function hover(scaleTo, tilt)
	TS:Create(size, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Scale=scaleTo}):Play()
	TS:Create(logo, TweenInfo.new(0.2), {Rotation=tilt}):Play()
end
logo.MouseEnter:Connect(function() hover(0.82, -8) end)
logo.MouseLeave:Connect(function() hover(0.72, 0) end)

local press, from, pressAt, moved
logo.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		press, from, pressAt, moved = i, logo.Position, i.Position, false
	end
end)
UIS.InputChanged:Connect(function(i)
	if press and (i == press or i.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = i.Position - pressAt
		if d.Magnitude > 6 then moved = true end
		logo.Position = U(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y)
	end
end)
UIS.InputEnded:Connect(function(i)
	if press and (i == press or i.UserInputType == Enum.UserInputType.MouseButton1) then
		press = nil
		if not moved then toggle() end
	end
end)

-- your settings
task.defer(function()
	for _, o in gui:GetDescendants() do bevel(o) end
end)
-- names of the enabled combat features, for the HUD list (assigned inside the combat block)
local get_combat_active = function() return {} end
-- combat + visuals tabs
do
	local RunService = game:GetService("RunService")
	local lp = Players.LocalPlayer
	local COLORS = {Red=rgb(235,55,80), Green=rgb(80,230,140), Blue=rgb(45,120,255), White=rgb(255,255,255),
		Purple=rgb(155,100,250), Cyan=rgb(70,225,245), Yellow=rgb(255,200,70), Orange=rgb(235,140,30)}
	local AIM_PARTS = {Head={"Head"}, Torso={"UpperTorso","Torso"}, Root={"HumanoidRootPart"},
		Closest={"Head","UpperTorso","Torso","HumanoidRootPart"}}
	local R15_BONES = {{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
		{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
		{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
		{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
		{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
	local R6_BONES = {{"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"}}

	local S = {
		aim = {on=false, key="RMB", center="Auto", team=true, vis=true, sticky=true, part="Head",
			prio="Closest to FOV center", fov=120, showFov=true, dist=800, smooth=40, predict=0,
			release=150, grace=250, ff=true, mark=true, info=false, btn=true, btnSize=72,
			fill=false, fillA=15},
		sil = {on=false, part="Head", prio="Closest to FOV center", fov=100, showFov=true, fill=false, fillA=15,
			hit=100, dist=800, team=true, vis=true, ff=true, predict=0, method="All", mark=true, onlyFire=true},
		trig = {on=false, delay=80, lockedOnly=false},
		esp = {on=false, box=true, name=true, hp=true, hpNum=false, dist=true, trace=false, traceFrom="Bottom",
			skel=false, chams=false, team=true, teamColor=false, color="Red", maxDist=1500, size=13},
		world = {full=false, fog=false, fovOn=false, fov=70, cross=false, crossSize=8},
	}

	local overlay = new("ScreenGui", lp:WaitForChild("PlayerGui"),
		{Name="ClaudeHubOverlay", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=-1})

	local fovRing = new("Frame", overlay, {AnchorPoint=Vector2.new(0.5,0.5), BackgroundTransparency=1, Visible=false})
	new("UICorner", fovRing, {CornerRadius=UDim.new(1,0)})
	local fovStroke = new("UIStroke", fovRing, {Color=C.accent, Thickness=1.5})

	local SIL_COLOR = rgb(70,225,245)
	local silRing = new("Frame", overlay, {AnchorPoint=Vector2.new(0.5,0.5), BackgroundTransparency=1, Visible=false})
	new("UICorner", silRing, {CornerRadius=UDim.new(1,0)})
	local silStroke = new("UIStroke", silRing, {Color=SIL_COLOR, Thickness=1.5})
	local silMark = new("Frame", overlay, {AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromOffset(18,18),
		BackgroundTransparency=1, Visible=false})
	new("UICorner", silMark, {CornerRadius=UDim.new(1,0)})
	new("UIStroke", silMark, {Color=SIL_COLOR, Thickness=2})

	local lockMark = new("Frame", overlay, {AnchorPoint=Vector2.new(0.5,0.5), Size=UDim2.fromOffset(22,22),
		BackgroundTransparency=1, Visible=false})
	new("UICorner", lockMark, {CornerRadius=UDim.new(1,0)})
	new("UIStroke", lockMark, {Color=rgb(80,230,140), Thickness=2})
	local lockInfo = new("TextLabel", overlay, {BackgroundTransparency=1, Font=Enum.Font.Code, TextSize=14,
		TextColor3=rgb(80,230,140), TextStrokeTransparency=0, Size=UDim2.fromOffset(260,16),
		Position=U(0.5,0,0,60), AnchorPoint=Vector2.new(0.5,0), Visible=false})

	local cross = new("Frame", overlay, {AnchorPoint=Vector2.new(0.5,0.5), Position=U(0.5,0,0.5,0),
		Size=UDim2.fromOffset(0,0), BackgroundTransparency=1, Visible=false})
	local arms = {}
	for i = 1, 4 do
		arms[i] = new("Frame", cross, {BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0})
	end
	local function layout_cross()
		local n, gap, t = S.world.crossSize, 3, 2
		arms[1].Position, arms[1].Size = UDim2.fromOffset(-gap-n, -t/2), UDim2.fromOffset(n, t)
		arms[2].Position, arms[2].Size = UDim2.fromOffset(gap, -t/2), UDim2.fromOffset(n, t)
		arms[3].Position, arms[3].Size = UDim2.fromOffset(-t/2, -gap-n), UDim2.fromOffset(t, n)
		arms[4].Position, arms[4].Size = UDim2.fromOffset(-t/2, gap), UDim2.fromOffset(t, n)
	end
	layout_cross()

	local function make_label()
		return new("TextLabel", overlay, {BackgroundTransparency=1, Font=Enum.Font.Code, TextSize=13,
			TextColor3=Color3.new(1,1,1), TextStrokeTransparency=0, Size=UDim2.fromOffset(200,14),
			AnchorPoint=Vector2.new(0.5,0), Visible=false})
	end
	local function make_line()
		return new("Frame", overlay, {AnchorPoint=Vector2.new(0.5,0.5), BorderSizePixel=0,
			BackgroundColor3=Color3.new(1,1,1), Visible=false})
	end
	local function set_line(f, a, b, thickness, color)
		local d = b - a
		f.Position = UDim2.fromOffset((a.X+b.X)/2, (a.Y+b.Y)/2)
		f.Size = UDim2.fromOffset(d.Magnitude, thickness)
		f.Rotation = math.deg(math.atan2(d.Y, d.X))
		f.BackgroundColor3 = color
		f.Visible = true
	end

	local entries = {}
	local function make_entry()
		local e = {}
		e.box = new("Frame", overlay, {BackgroundTransparency=1, BorderSizePixel=0, Visible=false})
		e.box_stroke = new("UIStroke", e.box, {Thickness=1.5})
		e.name, e.info = make_label(), make_label()
		e.hp_bg = new("Frame", overlay, {BackgroundColor3=Color3.new(0,0,0), BorderSizePixel=0, Visible=false})
		e.hp_fill = new("Frame", e.hp_bg, {BorderSizePixel=0, AnchorPoint=Vector2.new(0,1), Position=U(0,1,1,0)})
		e.trace = make_line()
		e.bones = {}
		for i = 1, #R15_BONES do e.bones[i] = make_line() end
		return e
	end
	local function hide_entry(e)
		e.box.Visible, e.name.Visible, e.info.Visible, e.hp_bg.Visible, e.trace.Visible = false, false, false, false, false
		for _, b in e.bones do b.Visible = false end
		if e.hl then e.hl.Enabled = false end
	end
	local function destroy_entry(e)
		e.box:Destroy(); e.name:Destroy(); e.info:Destroy(); e.hp_bg:Destroy(); e.trace:Destroy()
		for _, b in e.bones do b:Destroy() end
		if e.hl then e.hl:Destroy() end
	end
	Players.PlayerRemoving:Connect(function(p)
		if entries[p] then destroy_entry(entries[p]); entries[p] = nil end
	end)

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude

	local function valid(p, skip_team)
		if p == lp then return end
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		if skip_team and lp.Team and p.Team == lp.Team then return end
		return char, hum
	end
	local function visible(cam, part, char)
		ray.FilterDescendantsInstances = {lp.Character}
		local o = cam.CFrame.Position
		local hit = workspace:Raycast(o, part.Position - o, ray)
		return hit == nil or hit.Instance:IsDescendantOf(char)
	end

	-- aimbot
	-- Touch has no cursor: GetMouseLocation() is the last finger position, which made the FOV and the
	-- target selection follow the finger. On touch the FOV centre is now fixed to the screen centre.
	local IS_TOUCH = UIS.TouchEnabled and not UIS.MouseEnabled
	local LOCK_COLOR = rgb(80,230,140)
	local locked, lost_at
	local btn_down, btn_toggled, btn_input, btn_drag = false, false, nil, nil

	local function aim_origin(view)
		local m = S.aim.center
		if m == "Cursor" or (m == "Auto" and not IS_TOUCH) then return UIS:GetMouseLocation() end
		return view / 2
	end
	local function same_input(a, b)
		return a == b or (a.UserInputType == Enum.UserInputType.MouseButton1
			and b.UserInputType == Enum.UserInputType.MouseButton1)
	end

	-- on-screen AIM button: drag it while the menu is open, use it while the menu is closed
	local aim_btn = button(gui, "AIM", UDim2.new(1,-110,0.5,-36), UDim2.fromOffset(72,72))
	aim_btn.Visible, aim_btn.ZIndex, aim_btn.TextSize = false, 20, 16
	aim_btn:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1,0)
	aim_btn:FindFirstChildOfClass("UIStroke").Color = C.accent
	aim_btn.InputBegan:Connect(function(i)
		local t = i.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end
		if main.Visible then
			btn_drag = {input=i, start=i.Position, origin=aim_btn.Position}
		elseif S.aim.key == "On-screen button (toggle)" then
			btn_toggled = not btn_toggled
		else
			btn_down, btn_input = true, i
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if btn_drag and (i == btn_drag.input or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d, o = i.Position - btn_drag.start, btn_drag.origin
			aim_btn.Position = UDim2.new(o.X.Scale, o.X.Offset + d.X, o.Y.Scale, o.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if btn_drag and same_input(i, btn_drag.input) then btn_drag = nil end
		if btn_input and same_input(i, btn_input) then btn_down, btn_input = false, nil end
	end)

	local function has_ff(char, cfg)
		return (cfg or S.aim).ff and char:FindFirstChildOfClass("ForceField") ~= nil
	end
	local function aim_held()
		if UIS:GetFocusedTextBox() then return false end
		local k = S.aim.key
		if k == "Auto (in FOV)" then return true end
		if k == "On-screen button (hold)" then return btn_down end
		if k == "On-screen button (toggle)" then return btn_toggled end
		if k == "RMB" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
		if k == "LMB" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end
		return UIS:IsKeyDown(Enum.KeyCode[k])
	end
	local function best_part(cam, char, origin, cfg)
		local best, best_d
		for _, n in AIM_PARTS[(cfg or S.aim).part] do
			local part = char:FindFirstChild(n)
			if part and part:IsA("BasePart") then
				local v = cam:WorldToViewportPoint(part.Position)
				if v.Z > 0 then
					local d = (Vector2.new(v.X, v.Y) - origin).Magnitude
					if not best_d or d < best_d then best, best_d = part, d end
				end
			end
		end
		return best, best_d
	end
	-- cfg is S.aim (aimbot) or S.sil (silent aim): both carry team/vis/ff/part/prio/fov/dist
	local function find_target(cam, origin, cfg)
		cfg = cfg or S.aim
		local pick, pick_score
		local cam_pos = cam.CFrame.Position
		for _, p in Players:GetPlayers() do
			local char, hum = valid(p, cfg.team)
			if char and not has_ff(char, cfg) then
				local part, d2 = best_part(cam, char, origin, cfg)
				if part and d2 <= cfg.fov then
					local dist = (part.Position - cam_pos).Magnitude
					if dist <= cfg.dist and (not cfg.vis or visible(cam, part, char)) then
						local score = cfg.prio == "Closest to FOV center" and d2
							or cfg.prio == "Closest distance" and dist or hum.Health
						if not pick_score or score < pick_score then pick, pick_score = part, score end
					end
				end
			end
		end
		return pick
	end

	-- lock-on: keep the current target until it dies, leaves the (larger) release radius, goes out of
	-- range, or stays hidden longer than the grace time. returns keep, can_aim_now
	local function keep_lock(cam, origin, now)
		if not (S.aim.sticky and locked and locked.Parent) then return false end
		local char = locked.Parent
		local p = Players:GetPlayerFromCharacter(char)
		if not p or not valid(p, S.aim.team) or has_ff(char) then return false end
		local v = cam:WorldToViewportPoint(locked.Position)
		if v.Z <= 0 then return false end
		if (Vector2.new(v.X, v.Y) - origin).Magnitude > S.aim.fov * S.aim.release / 100 then return false end
		if (locked.Position - cam.CFrame.Position).Magnitude > S.aim.dist then return false end
		if S.aim.vis and not visible(cam, locked, char) then
			lost_at = lost_at or now
			return now - lost_at <= S.aim.grace / 1000, false
		end
		lost_at = nil
		return true, true
	end

	-- returns true when the camera was driven this frame
	local function aim_step(cam, origin, dt)
		local keep, aim_now = keep_lock(cam, origin, os.clock())
		local target = locked
		if not keep then
			lost_at = nil
			target = find_target(cam, origin)
			aim_now = target ~= nil
		end
		locked = target
		if not target or not aim_now then return false end
		local pos = target.Position + target.AssemblyLinearVelocity * (S.aim.predict / 1000)
		local cf = cam.CFrame
		local goal = CFrame.lookAt(cf.Position, pos)
		if S.aim.smooth <= 0 then
			cam.CFrame = goal
		else
			local speed = 2 + 58 * (1 - S.aim.smooth / 100)
			cam.CFrame = cf:Lerp(goal, 1 - math.exp(-speed * dt))
		end
		return true
	end

	-- triggerbot: activates the tool you are holding while the FOV center is on a valid target
	local last_shot = 0
	local function trigger_step(cam, origin)
		if S.trig.lockedOnly and not locked then return end
		local char = lp.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not tool then return end
		local r = cam:ViewportPointToRay(origin.X, origin.Y)
		ray.FilterDescendantsInstances = {char}
		local hit = workspace:Raycast(r.Origin, r.Direction * S.aim.dist, ray)
		local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
		local p = model and Players:GetPlayerFromCharacter(model)
		if not p or not valid(p, S.aim.team) then return end
		local now = os.clock()
		if now - last_shot >= S.trig.delay / 1000 then
			last_shot = now
			tool:Activate()
		end
	end

	-- silent aim: the camera is not touched; the game's own aim queries (Mouse.Hit/Target, workspace:Raycast,
	-- FindPartOnRay*, camera ScreenPointToRay/ViewportPointToRay) are redirected to the chosen target part.
	-- Needs an executor with hookmetamethod, getnamecallmethod, newcclosure and checkcaller. The hooks stay
	-- installed and pass straight through while silent aim is off or the menu is destroyed.
	-- Nothing inside the hooks may do a method call (a:b()) on anything: a nested __namecall would overwrite
	-- the namecall method of the call being forwarded.
	local SIL = {
		shot_window = 0.10, -- seconds one hit-chance roll stays valid, so one shot = one roll (uncalibrated)
		near_radius = 40,   -- studs from camera/character within which a ray counts as a shot (uncalibrated)
		min_dot = 0.5,      -- min cosine between ray direction and camera look vector to count as a shot (uncalibrated)
	}
	local FIND_RAY = {FindPartOnRay=true, FindPartOnRayWithIgnoreList=true, FindPartOnRayWithWhitelist=true}
	local CAM_RAY = {ScreenPointToRay=true, ViewportPointToRay=true}
	local sil_target, sil_roll, sil_roll_at = nil, true, 0
	local hooks, hooks_dead = {nc=false, idx=false}, false
	local old_nc, old_idx
	local mouse = lp:GetMouse()
	local mouse_down, touch_n, fire_until = false, 0, 0
	local sil_conns = {}

	sil_conns[#sil_conns + 1] = UIS.InputBegan:Connect(function(i)
		local t = i.UserInputType
		if t == Enum.UserInputType.MouseButton1 then mouse_down = true
		elseif t == Enum.UserInputType.Touch then touch_n += 1
		else return end
		fire_until, sil_roll_at = os.clock() + 0.3, 0 -- a new press always gets a fresh hit-chance roll
	end)
	sil_conns[#sil_conns + 1] = UIS.InputEnded:Connect(function(i)
		local t = i.UserInputType
		if t == Enum.UserInputType.MouseButton1 then mouse_down = false
		elseif t == Enum.UserInputType.Touch then touch_n = math.max(0, touch_n - 1) end
	end)
	sil_conns[#sil_conns + 1] = UIS.WindowFocusReleased:Connect(function() mouse_down, touch_n = false, 0 end)

	local function firing()
		return mouse_down or touch_n > 0 or os.clock() < fire_until
	end
	local function sil_should_hit()
		local now = os.clock()
		if now - sil_roll_at > SIL.shot_window then
			sil_roll_at = now
			sil_roll = S.sil.hit >= 100 or math.random(1, 100) <= S.sil.hit
		end
		return sil_roll
	end
	local function sil_active()
		local t = sil_target
		if not (S.sil.on and t and t.Parent) then return false end
		if S.sil.onlyFire and not firing() then return false end
		return sil_should_hit()
	end
	local function sil_point()
		local t = sil_target
		return t.Position + t.AssemblyLinearVelocity * (S.sil.predict / 1000)
	end
	local function method_on(name)
		local m = S.sil.method
		return m == "All" or m == name
	end
	-- a ray counts as a shot when it starts near the camera/character and points roughly where the camera looks
	local function looks_like_shot(origin, dir)
		local cam = workspace.CurrentCamera
		if not cam or dir.Magnitude < 1e-3 then return false end
		local u, l = dir.Unit, cam.CFrame.LookVector
		if u.X * l.X + u.Y * l.Y + u.Z * l.Z < SIL.min_dot then return false end
		if (origin - cam.CFrame.Position).Magnitude <= SIL.near_radius then return true end
		local char = lp.Character
		local root = char and char.PrimaryPart
		return root ~= nil and (origin - root.Position).Magnitude <= SIL.near_radius
	end
	local function dir_to_target(origin, len)
		local d = sil_point() - origin
		if d.Magnitude < 1e-3 then return nil end
		return d.Unit * len
	end

	local function nc_hook(self, ...)
		local method = getnamecallmethod()
		if S.sil.on and not hooks_dead and sil_target then
			if self == workspace then
				if method == "Raycast" then
					if method_on("Raycast") and not checkcaller() then
						local args = table.pack(...)
						local origin, dir = args[1], args[2]
						if typeof(origin) == "Vector3" and typeof(dir) == "Vector3"
							and looks_like_shot(origin, dir) and sil_active() then
							local nd = dir_to_target(origin, dir.Magnitude)
							if nd then
								args[2] = nd
								if setnamecallmethod then setnamecallmethod(method) end
								return old_nc(self, table.unpack(args, 1, args.n))
							end
						end
					end
				elseif FIND_RAY[method] then
					if method_on("FindPartOnRay") and not checkcaller() then
						local args = table.pack(...)
						local ray = args[1]
						if typeof(ray) == "Ray" and looks_like_shot(ray.Origin, ray.Direction) and sil_active() then
							local nd = dir_to_target(ray.Origin, ray.Direction.Magnitude)
							if nd then
								args[1] = Ray.new(ray.Origin, nd)
								if setnamecallmethod then setnamecallmethod(method) end
								return old_nc(self, table.unpack(args, 1, args.n))
							end
						end
					end
				end
			elseif CAM_RAY[method] and method_on("Camera ray") and self == workspace.CurrentCamera
				and not checkcaller() then
				local r = old_nc(self, ...)
				if typeof(r) == "Ray" and sil_active() then
					local nd = dir_to_target(r.Origin, r.Direction.Magnitude)
					if nd then return Ray.new(r.Origin, nd) end
				end
				return r
			end
		end
		return old_nc(self, ...)
	end

	local function idx_hook(self, key)
		if self == mouse and (key == "Hit" or key == "Target") and S.sil.on and not hooks_dead and sil_target
			and method_on("Mouse.Hit/Target") and not checkcaller() and sil_active() then
			if key == "Hit" then return CFrame.new(sil_point()) end
			return sil_target
		end
		return old_idx(self, key)
	end

	-- installs only the hooks the chosen method needs. returns ok, short_reason
	local function ensure_silent_hooks()
		if not (hookmetamethod and getnamecallmethod and newcclosure and checkcaller) then
			return false, "needs hookmetamethod executor"
		end
		local m = S.sil.method
		local want_nc = m ~= "Mouse.Hit/Target"
		local want_idx = m == "All" or m == "Mouse.Hit/Target"
		local why
		if want_nc and not hooks.nc then
			local ok, e = pcall(function() old_nc = hookmetamethod(game, "__namecall", newcclosure(nc_hook)) end)
			hooks.nc = ok
			if not ok then
				why = "namecall hook failed"
				warn("Silent aim __namecall hook: " .. tostring(e))
			end
		end
		if want_idx and not hooks.idx then
			local ok, e = pcall(function() old_idx = hookmetamethod(game, "__index", newcclosure(idx_hook)) end)
			hooks.idx = ok
			if not ok then
				why = "index hook failed"
				warn("Silent aim __index hook: " .. tostring(e))
			end
		end
		return (not want_nc or hooks.nc) and (not want_idx or hooks.idx), why
	end

	-- for your own game without an executor: the weapon code can ask for the redirected aim point itself
	shared.VibeSilentAim = {
		active = sil_active,
		point = function() return sil_active() and sil_point() or nil end,
		target = function() return sil_target end,
	}
	gui.Destroying:Connect(function()
		hooks_dead, sil_target = true, nil
		for _, c in sil_conns do c:Disconnect() end
		shared.SilentAim = nil
	end)

	-- filled / outlined FOV circle shared by aimbot and silent aim
	local function draw_ring(ring, stroke, cfg, origin, color)
		ring.Size = UDim2.fromOffset(cfg.fov * 2, cfg.fov * 2)
		ring.Position = UDim2.fromOffset(origin.X, origin.Y)
		ring.BackgroundColor3 = color
		ring.BackgroundTransparency = cfg.fill and 1 - cfg.fillA / 100 or 1
		stroke.Color = color
	end

	-- esp
	local function esp_color(p)
		if S.esp.teamColor and p.Team then return p.TeamColor.Color end
		return COLORS[S.esp.color]
	end
	local function trace_origin(view, mouse)
		local m = S.esp.traceFrom
		if m == "Bottom" then return Vector2.new(view.X/2, view.Y) end
		if m == "Center" then return view / 2 end
		if m == "Top" then return Vector2.new(view.X/2, 0) end
		return mouse
	end
	local function draw_player(e, p, char, hum, root, cam, cam_pos, view, mouse)
		local rp = root.Position
		local top_y, bot_y = -math.huge, math.huge
		for _, part in char:GetChildren() do
			if part:IsA("BasePart") then
				local y, h = part.Position.Y, part.Size.Y / 2
				if y + h > top_y then top_y = y + h end
				if y - h < bot_y then bot_y = y - h end
			end
		end
		if top_y == -math.huge then return false end
		local tv = cam:WorldToViewportPoint(Vector3.new(rp.X, top_y, rp.Z))
		local bv = cam:WorldToViewportPoint(Vector3.new(rp.X, bot_y, rp.Z))
		if tv.Z <= 0 or bv.Z <= 0 then return false end
		local h = bv.Y - tv.Y
		if h < 2 or h > view.Y * 4 then return false end
		local w, cx = h * 0.55, (tv.X + bv.X) / 2
		if cx + w < 0 or cx - w > view.X then return false end
		local x0, y0 = cx - w/2, tv.Y
		local col = esp_color(p)

		e.box.Visible = S.esp.box
		e.box.Position, e.box.Size = UDim2.fromOffset(x0, y0), UDim2.fromOffset(w, h)
		e.box_stroke.Color = col

		e.name.Visible = S.esp.name
		if S.esp.name then
			e.name.Text, e.name.TextSize, e.name.TextColor3 = p.DisplayName, S.esp.size, col
			e.name.Position = UDim2.fromOffset(cx, y0 - S.esp.size - 3)
		end

		local info = {}
		if S.esp.dist then table.insert(info, math.floor((rp - cam_pos).Magnitude) .. "st") end
		if S.esp.hpNum then table.insert(info, math.floor(hum.Health) .. "hp") end
		e.info.Visible = #info > 0
		if #info > 0 then
			e.info.Text, e.info.TextSize, e.info.TextColor3 = table.concat(info, "  "), S.esp.size, col
			e.info.Position = UDim2.fromOffset(cx, y0 + h + 2)
		end

		local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		e.hp_bg.Visible = S.esp.hp
		if S.esp.hp then
			e.hp_bg.Position, e.hp_bg.Size = UDim2.fromOffset(x0 - 6, y0 - 1), UDim2.fromOffset(4, h + 2)
			e.hp_fill.Size = U(1, -2, ratio, 0)
			e.hp_fill.BackgroundColor3 = Color3.fromHSV(ratio * 0.33, 1, 1)
		end

		if S.esp.trace then
			set_line(e.trace, trace_origin(view, mouse), Vector2.new(cx, bv.Y), 1.5, col)
		else
			e.trace.Visible = false
		end

		local bones = S.esp.skel and (hum.RigType == Enum.HumanoidRigType.R15 and R15_BONES or R6_BONES) or {}
		for i, line in e.bones do
			local pair = bones[i]
			local a = pair and char:FindFirstChild(pair[1])
			local b = pair and char:FindFirstChild(pair[2])
			local drawn = false
			if a and b then
				local av, bvp = cam:WorldToViewportPoint(a.Position), cam:WorldToViewportPoint(b.Position)
				if av.Z > 0 and bvp.Z > 0 then
					set_line(line, Vector2.new(av.X, av.Y), Vector2.new(bvp.X, bvp.Y), 1.5, col)
					drawn = true
				end
			end
			if not drawn then line.Visible = false end
		end

		if S.esp.chams then
			if not e.hl or e.hl.Parent ~= char then
				if e.hl then e.hl:Destroy() end
				e.hl = new("Highlight", char, {DepthMode=Enum.HighlightDepthMode.AlwaysOnTop,
					FillTransparency=0.5, OutlineTransparency=0})
			end
			e.hl.FillColor, e.hl.OutlineColor, e.hl.Enabled = col, col, true
		elseif e.hl then
			e.hl.Enabled = false
		end
		return true
	end
	local function esp_step(cam, view, mouse)
		if not S.esp.on then
			for _, e in entries do hide_entry(e) end
			return
		end
		local cam_pos = cam.CFrame.Position
		for _, p in Players:GetPlayers() do
			local e = entries[p]
			local char, hum = valid(p, S.esp.team)
			local drawn = false
			if char then
				local root = char:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - cam_pos).Magnitude <= S.esp.maxDist then
					e = e or make_entry()
					entries[p] = e
					drawn = draw_player(e, p, char, hum, root, cam, cam_pos, view, mouse)
				end
			end
			if not drawn and e then hide_entry(e) end
		end
	end

	-- world
	local FULL_KEYS = {"Brightness", "ClockTime", "GlobalShadows", "Ambient", "OutdoorAmbient"}
	local FOG_KEYS = {"FogStart", "FogEnd"}
	local full_saved, fog_saved, fov_saved
	local function snapshot(keys)
		local t = {}
		for _, k in keys do t[k] = Lighting[k] end
		return t
	end
	local function restore(t)
		if t then for k, v in t do Lighting[k] = v end end
	end
	local function world_step(cam)
		if S.world.full then
			Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 2, 14, false
			Lighting.Ambient, Lighting.OutdoorAmbient = rgb(178,178,178), rgb(178,178,178)
		end
		if S.world.fog then Lighting.FogStart, Lighting.FogEnd = 100000, 100000 end
		if S.world.fovOn then cam.FieldOfView = S.world.fov end
	end

	local function step(dt)
		local cam = workspace.CurrentCamera
		if not cam then return end
		local view = cam.ViewportSize
		local origin = aim_origin(view)

		if S.aim.on and not main.Visible and aim_held() then
			aim_step(cam, origin, dt)
		else
			locked, lost_at = nil, nil
		end

		if S.sil.on and not main.Visible then
			sil_target = find_target(cam, origin, S.sil)
		else
			sil_target = nil
		end

		local aim_ring = S.aim.on and S.aim.showFov
		fovRing.Visible = aim_ring
		if aim_ring then draw_ring(fovRing, fovStroke, S.aim, origin, locked and LOCK_COLOR or C.accent) end
		local sil_ring = S.sil.on and S.sil.showFov
		silRing.Visible = sil_ring
		if sil_ring then draw_ring(silRing, silStroke, S.sil, origin, sil_target and LOCK_COLOR or SIL_COLOR) end

		local sil_mark_on = false
		if S.sil.on and S.sil.mark and sil_target then
			local v = cam:WorldToViewportPoint(sil_target.Position)
			if v.Z > 0 then
				silMark.Position = UDim2.fromOffset(v.X, v.Y)
				sil_mark_on = true
			end
		end
		silMark.Visible = sil_mark_on

		local mark_on, info_on = false, false
		if locked and S.aim.on then
			local v = cam:WorldToViewportPoint(locked.Position)
			if v.Z > 0 then
				if S.aim.mark then
					lockMark.Position = UDim2.fromOffset(v.X, v.Y)
					mark_on = true
				end
				if S.aim.info then
					local char = locked.Parent
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					local p = char and Players:GetPlayerFromCharacter(char)
					if hum and p then
						lockInfo.Text = ("LOCK  %s  %dhp  %dst"):format(p.DisplayName,
							math.floor(hum.Health), math.floor((locked.Position - cam.CFrame.Position).Magnitude))
						info_on = true
					end
				end
			end
		end
		lockMark.Visible, lockInfo.Visible = mark_on, info_on

		local btn_mode = S.aim.key == "On-screen button (hold)" or S.aim.key == "On-screen button (toggle)"
		aim_btn.Visible = S.aim.on and S.aim.btn and btn_mode
		if aim_btn.Visible then
			aim_btn.Text = main.Visible and "DRAG" or "AIM"
			aim_btn.BackgroundColor3 = (btn_down or btn_toggled) and C.accent or C.item
		end

		if S.trig.on and not main.Visible then trigger_step(cam, origin) end
		world_step(cam)
		esp_step(cam, view, origin)
	end
	RunService:BindToRenderStep("VibeStep", Enum.RenderPriority.Camera.Value + 1, step)
	gui.Destroying:Connect(function()
		RunService:UnbindFromRenderStep("VibeStep")
		restore(full_saved); restore(fog_saved)
		if fov_saved and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = fov_saved end
		overlay:Destroy()
	end)

	get_combat_active = function()
		local t = {}
		if S.aim.on then t[#t + 1] = "Aimbot" end
		if S.sil.on then t[#t + 1] = "Silent Aim " .. S.sil.hit .. "%" end
		if S.trig.on then t[#t + 1] = "Triggerbot" end
		if S.esp.on then t[#t + 1] = "ESP" end
		return t
	end

	-- combat tab
	local combat = addTab("Combat")
	local a = group(combat[1], "Aimbot")
	a:Checkbox("Enabled", false, function(v) S.aim.on = v; btn_toggled = false; locked, lost_at = nil, nil end)
	a:Dropdown("Aim mode / key", {"Auto (in FOV)", "On-screen button (hold)", "On-screen button (toggle)",
		"RMB", "LMB", "Q", "E", "LeftShift"},
		function(v) S.aim.key = v; btn_toggled = false; locked, lost_at = nil, nil end,
		IS_TOUCH and "Auto (in FOV)" or "RMB")
	a:Checkbox("Team check", true, function(v) S.aim.team = v end)
	a:Checkbox("Visible check", true, function(v) S.aim.vis = v end)
	a:Checkbox("Lock-on (stay on target)", true, function(v) S.aim.sticky = v end)
	a:Checkbox("Skip forcefielded", true, function(v) S.aim.ff = v end)
	a:Checkbox("Show lock marker", true, function(v) S.aim.mark = v end)
	a:Checkbox("Show target info", false, function(v) S.aim.info = v end)

	local sil_status
	local function sil_hooks_refresh()
		local ok, why = ensure_silent_hooks()
		if ok then
			sil_status.Text = "Hooks: ready (" .. (hooks.nc and "namecall" or "") .. (hooks.nc and hooks.idx and " + " or "")
				.. (hooks.idx and "index" or "") .. ")"
		else
			sil_status.Text = "Hooks: " .. tostring(why)
			notify("Silent aim: " .. tostring(why))
		end
	end
	local sa = group(combat[1], "Silent Aim")
	sa:Checkbox("Enabled", false, function(v)
		S.sil.on, sil_target = v, nil
		if v then sil_hooks_refresh() end
	end)
	sa:Dropdown("Redirect method", {"All", "Raycast", "FindPartOnRay", "Camera ray", "Mouse.Hit/Target"},
		function(v) S.sil.method = v; if S.sil.on then sil_hooks_refresh() end end)
	sa:Slider("Hit chance %", 1, 100, 100, function(v) S.sil.hit = v end)
	sa:Checkbox("Only while firing", true, function(v) S.sil.onlyFire = v end)
	sa:Checkbox("Team check", true, function(v) S.sil.team = v end)
	sa:Checkbox("Visible check", true, function(v) S.sil.vis = v end)
	sa:Checkbox("Skip forcefielded", true, function(v) S.sil.ff = v end)
	sa:Checkbox("Show target marker", true, function(v) S.sil.mark = v end)
	sil_status = sa:Label("Hooks: not installed")

	local mb = group(combat[1], "Mobile")
	mb:Checkbox("Show on-screen AIM button", true, function(v) S.aim.btn = v end)
	mb:Slider("AIM button size", 48, 120, 72, function(v)
		S.aim.btnSize = v
		aim_btn.Size = UDim2.fromOffset(v, v)
	end)

	local t = group(combat[1], "Triggerbot")
	t:Checkbox("Enabled (uses held tool)", false, function(v) S.trig.on = v end)
	t:Checkbox("Only while locked", false, function(v) S.trig.lockedOnly = v end)
	t:Slider("Delay ms", 0, 500, 80, function(v) S.trig.delay = v end)

	local tg = group(combat[2], "Targeting")
	tg:Dropdown("FOV center", {"Auto", "Screen center", "Cursor"}, function(v) S.aim.center = v end)
	tg:Dropdown("Target part", {"Head", "Torso", "Root", "Closest"}, function(v) S.aim.part = v end)
	tg:Dropdown("Priority", {"Closest to FOV center", "Closest distance", "Lowest health"}, function(v) S.aim.prio = v end)
	tg:Slider("FOV radius px", 10, 600, 120, function(v) S.aim.fov = v end)
	tg:Checkbox("Show FOV ring", true, function(v) S.aim.showFov = v end)
	tg:Checkbox("Fill FOV circle", false, function(v) S.aim.fill = v end)
	tg:Slider("FOV fill opacity %", 1, 60, 15, function(v) S.aim.fillA = v end)
	tg:Slider("Max distance", 50, 3000, 800, function(v) S.aim.dist = v end)

	local sf = group(combat[2], "Silent Aim Targeting")
	sf:Slider("FOV radius px", 10, 600, 100, function(v) S.sil.fov = v end)
	sf:Checkbox("Show FOV ring", true, function(v) S.sil.showFov = v end)
	sf:Checkbox("Fill FOV circle", false, function(v) S.sil.fill = v end)
	sf:Slider("FOV fill opacity %", 1, 60, 15, function(v) S.sil.fillA = v end)
	sf:Dropdown("Target part", {"Head", "Torso", "Root", "Closest"}, function(v) S.sil.part = v end)
	sf:Dropdown("Priority", {"Closest to FOV center", "Closest distance", "Lowest health"}, function(v) S.sil.prio = v end)
	sf:Slider("Max distance", 50, 3000, 800, function(v) S.sil.dist = v end)
	sf:Slider("Prediction ms", 0, 300, 0, function(v) S.sil.predict = v end)

	local tn = group(combat[2], "Tuning")
	tn:Slider("Smoothing (0 = snap)", 0, 95, 40, function(v) S.aim.smooth = v end)
	tn:Slider("Prediction ms", 0, 300, 0, function(v) S.aim.predict = v end)
	tn:Slider("Lock release FOV %", 100, 300, 150, function(v) S.aim.release = v end)
	tn:Slider("Lost-sight grace ms", 0, 1000, 250, function(v) S.aim.grace = v end)

	-- visuals tab
	local vis = addTab("Visuals")
	local e1 = group(vis[1], "ESP")
	e1:Checkbox("Enabled", false, function(v) S.esp.on = v end)
	e1:Checkbox("Boxes", true, function(v) S.esp.box = v end)
	e1:Checkbox("Names", true, function(v) S.esp.name = v end)
	e1:Checkbox("Health bar", true, function(v) S.esp.hp = v end)
	e1:Checkbox("Health number", false, function(v) S.esp.hpNum = v end)
	e1:Checkbox("Distance", true, function(v) S.esp.dist = v end)
	e1:Checkbox("Tracers", false, function(v) S.esp.trace = v end)
	e1:Checkbox("Skeleton", false, function(v) S.esp.skel = v end)
	e1:Checkbox("Chams (highlight)", false, function(v) S.esp.chams = v end)
	e1:Checkbox("Skip teammates", true, function(v) S.esp.team = v end)
	e1:Checkbox("Use team colors", false, function(v) S.esp.teamColor = v end)

	local e2 = group(vis[2], "ESP settings")
	e2:Dropdown("Color", {"Red", "Green", "Blue", "White", "Purple", "Cyan", "Yellow", "Orange"}, function(v) S.esp.color = v end)
	e2:Dropdown("Tracer origin", {"Bottom", "Center", "Top", "Mouse"}, function(v) S.esp.traceFrom = v end)
	e2:Slider("Max distance", 100, 5000, 1500, function(v) S.esp.maxDist = v end)
	e2:Slider("Text size", 10, 20, 13, function(v) S.esp.size = v end)

	local wd = group(vis[2], "World")
	wd:Checkbox("Fullbright", false, function(v)
		S.world.full = v
		if v then full_saved = full_saved or snapshot(FULL_KEYS) else restore(full_saved); full_saved = nil end
	end)
	wd:Checkbox("No fog", false, function(v)
		S.world.fog = v
		if v then fog_saved = fog_saved or snapshot(FOG_KEYS) else restore(fog_saved); fog_saved = nil end
	end)
	wd:Checkbox("Custom camera FOV", false, function(v)
		S.world.fovOn = v
		local cam = workspace.CurrentCamera
		if v then fov_saved = fov_saved or (cam and cam.FieldOfView)
		elseif fov_saved and cam then cam.FieldOfView = fov_saved; fov_saved = nil end
	end)
	wd:Slider("Camera FOV", 30, 120, 70, function(v) S.world.fov = v end)
	wd:Checkbox("Crosshair", false, function(v) S.world.cross = v; cross.Visible = v end)
	wd:Slider("Crosshair size", 2, 20, 8, function(v) S.world.crossSize = v; layout_cross() end)
end

-- extra tabs: Player, Misc, HUD
local hud_ready = false
do
	local RunService = game:GetService("RunService")
	local StatsService = game:GetService("Stats")
	local lp = Players.LocalPlayer
	local conns = {}
	local function track(c) conns[#conns + 1] = c end

	-- ===== Player =====
	local P = {speedOn=false, speed=16, jumpOn=false, jump=50, infJump=false, noclip=false,
		gravOn=false, gravity=196, afk=false, flyOn=false, flySpeed=60, spinOn=false, spinSpeed=360,
		clickTp=false, spectate=false, timeOn=false, time=14, capOn=false, cap=120}
	local saved, noclipped = {}, {}
	local function hum_of()
		local c = lp.Character
		return c and c:FindFirstChildOfClass("Humanoid")
	end
	local function restore_speed()
		local h = hum_of()
		if h and saved.speed then h.WalkSpeed = saved.speed end
		saved.speed = nil
	end
	local function restore_jump()
		local h = hum_of()
		if h and saved.jump then
			h.UseJumpPower, h.JumpPower = saved.useJump, saved.jump
		end
		saved.jump, saved.useJump = nil, nil
	end
	local function restore_gravity()
		if saved.gravity then workspace.Gravity = saved.gravity end
		saved.gravity = nil
	end
	local function restore_noclip()
		for part in noclipped do
			if part.Parent then part.CanCollide = true end
		end
		table.clear(noclipped)
	end
	-- fly: LinearVelocity + AlignOrientation on the root part, camera-relative (WASD / left stick, Space/E up, Shift/Q down)
	local fly = {}
	local function fly_stop()
		for _, o in fly.parts or {} do
			if o.Parent then o:Destroy() end
		end
		fly.parts, fly.lv, fly.ao = nil, nil, nil
		local h = hum_of()
		if h and fly.stand ~= nil then h.PlatformStand = fly.stand end
		fly.stand = nil
	end
	local function fly_start()
		local char = lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local h = hum_of()
		if not (root and h) then return false end
		local att = new("Attachment", root, {Name="VibeFlyAttachment"})
		local lv = new("LinearVelocity", root, {Name="VibeFlyVelocity", Attachment0=att, MaxForce=math.huge,
			VelocityConstraintMode=Enum.VelocityConstraintMode.Vector, RelativeTo=Enum.ActuatorRelativeTo.World,
			VectorVelocity=Vector3.zero})
		local ao = new("AlignOrientation", root, {Name="VibeFlyAlign", Attachment0=att,
			Mode=Enum.OrientationAlignmentMode.OneAttachment, MaxTorque=math.huge, Responsiveness=40,
			CFrame=root.CFrame.Rotation})
		fly.parts, fly.lv, fly.ao = {att, lv, ao}, lv, ao
		fly.stand = h.PlatformStand
		h.PlatformStand = true
		return true
	end
	-- camera-space input: x = right, z = forward
	local function move_input(hum, cf)
		local v = Vector3.zero
		if not UIS:GetFocusedTextBox() then
			if UIS:IsKeyDown(Enum.KeyCode.W) then v += Vector3.new(0, 0, 1) end
			if UIS:IsKeyDown(Enum.KeyCode.S) then v += Vector3.new(0, 0, -1) end
			if UIS:IsKeyDown(Enum.KeyCode.D) then v += Vector3.new(1, 0, 0) end
			if UIS:IsKeyDown(Enum.KeyCode.A) then v += Vector3.new(-1, 0, 0) end
		end
		if v.Magnitude < 0.01 then
			local md = hum.MoveDirection
			local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
			if md.Magnitude > 0.01 and flat.Magnitude > 0.01 and right.Magnitude > 0.01 then
				v = Vector3.new(md:Dot(right.Unit), 0, md:Dot(flat.Unit))
			end
		end
		return v
	end

	-- players
	local function others()
		local list = {}
		for _, p in Players:GetPlayers() do
			if p ~= lp then
				local c = p.Character
				local r = c and c:FindFirstChild("HumanoidRootPart")
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if r and h and h.Health > 0 then list[#list + 1] = {player=p, root=r, hum=h} end
			end
		end
		return list
	end
	local function nearest()
		local c = lp.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not root then return nil end
		local best, bd
		for _, e in others() do
			local d = (e.root.Position - root.Position).Magnitude
			if not bd or d < bd then best, bd = e, d end
		end
		return best
	end
	local function goto_entry(e)
		local c = lp.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not root then return false end
		root.CFrame = e.root.CFrame * CFrame.new(0, 0, 3)
		return true
	end
	local spec = {target=nil, index=0, was=false}
	local function spec_stop()
		spec.target = nil
		local cam, h = workspace.CurrentCamera, hum_of()
		if cam and h then cam.CameraSubject = h end
	end

	-- world / performance
	local clock_saved, boost_saved, cap_applied
	local function time_restore()
		if clock_saved then Lighting.ClockTime = clock_saved end
		clock_saved = nil
	end
	local function boost_on()
		if boost_saved then return end
		boost_saved = {shadows=Lighting.GlobalShadows, fx={}}
		Lighting.GlobalShadows = false
		for _, o in Lighting:GetChildren() do
			if o:IsA("PostEffect") then boost_saved.fx[o] = o.Enabled; o.Enabled = false end
		end
		pcall(function()
			boost_saved.quality = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
		pcall(function()
			boost_saved.deco = workspace.Terrain.Decoration
			workspace.Terrain.Decoration = false
		end)
	end
	local function boost_off()
		local b = boost_saved
		if not b then return end
		boost_saved = nil
		Lighting.GlobalShadows = b.shadows
		for o, was in b.fx do
			if o.Parent then o.Enabled = was end
		end
		if b.quality then pcall(function() settings().Rendering.QualityLevel = b.quality end) end
		if b.deco ~= nil then pcall(function() workspace.Terrain.Decoration = b.deco end) end
	end
	local function cap_set(on)
		if not setfpscap then return false end
		if on then
			pcall(setfpscap, P.cap)
			cap_applied = true
		elseif cap_applied then
			pcall(setfpscap, 0) -- UNC: 0 removes the cap
			cap_applied = nil
		end
		return true
	end

	local function restore_all()
		restore_speed(); restore_jump(); restore_gravity(); restore_noclip()
		fly_stop(); time_restore(); boost_off(); cap_set(false)
		if spec.was then spec_stop() end
	end

	track(RunService.Stepped:Connect(function()
		local char = lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		if P.speedOn then
			saved.speed = saved.speed or hum.WalkSpeed
			hum.WalkSpeed = P.speed
		end
		if P.jumpOn then
			if not saved.jump then saved.jump, saved.useJump = hum.JumpPower, hum.UseJumpPower end
			hum.UseJumpPower, hum.JumpPower = true, P.jump
		end
		if P.gravOn then
			saved.gravity = saved.gravity or workspace.Gravity
			workspace.Gravity = P.gravity
		end
		if P.noclip then
			for _, part in char:GetDescendants() do
				if part:IsA("BasePart") and part.CanCollide then
					part.CanCollide = false
					noclipped[part] = true
				end
			end
		end
	end))
	track(UIS.JumpRequest:Connect(function()
		if not P.infJump then return end
		local h = hum_of()
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end))
	track(lp.CharacterAdded:Connect(function()
		saved, noclipped = {}, {}
	end))
	track(lp.Idled:Connect(function()
		if not P.afk then return end
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.new())
		end)
	end))

	track(lp.CharacterAdded:Connect(function()
		fly.parts, fly.lv, fly.ao, fly.stand = nil, nil, nil, nil
	end))
	track(RunService.Heartbeat:Connect(function(dt)
		local char = lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local cam = workspace.CurrentCamera

		if P.flyOn and root and hum and hum.Health > 0 and cam then
			if not (fly.lv and fly.lv.Parent) then
				if not fly_start() then return end
			end
			local cf = cam.CFrame
			local mv = move_input(hum, cf)
			local dir = cf.LookVector * mv.Z + cf.RightVector * mv.X
			if not UIS:GetFocusedTextBox() then
				if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) or hum.Jump then dir += Vector3.yAxis end
				if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.Q) then dir -= Vector3.yAxis end
			end
			if dir.Magnitude > 1 then dir = dir.Unit end
			fly.lv.VectorVelocity = dir * P.flySpeed
			local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			if flat.Magnitude > 0.01 then fly.ao.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit) end
		elseif P.spinOn and root then
			root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(P.spinSpeed) * dt, 0)
		end

		if P.spectate and cam then
			local t = spec.target
			if not (t and t.hum.Parent and t.hum.Health > 0) then
				t = nearest()
				spec.target = t
			end
			if t then cam.CameraSubject = t.hum end
		end

		if P.timeOn then
			clock_saved = clock_saved or Lighting.ClockTime
			Lighting.ClockTime = P.time
		end
	end))
	-- Ctrl + left click: teleport to the clicked point
	track(UIS.InputBegan:Connect(function(i, processed)
		if processed or not P.clickTp then return end
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 or not UIS:IsKeyDown(Enum.KeyCode.LeftControl) then return end
		local char = lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		if not (root and cam) then return end
		local m = UIS:GetMouseLocation()
		local ray = cam:ViewportPointToRay(m.X, m.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {char}
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 3000, params)
		if hit then
			root.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3.5, 0)) * root.CFrame.Rotation
			notify("Teleported")
		end
	end))

	local pl = addTab("Player")
	local mv = group(pl[1], "Movement")
	mv:Checkbox("Custom walk speed", false, function(v) P.speedOn = v; if not v then restore_speed() end end)
	mv:Slider("Walk speed", 8, 200, 16, function(v) P.speed = v end)
	mv:Checkbox("Custom jump power", false, function(v) P.jumpOn = v; if not v then restore_jump() end end)
	mv:Slider("Jump power", 20, 300, 50, function(v) P.jump = v end)
	mv:Checkbox("Infinite jump", false, function(v) P.infJump = v end)
	mv:Checkbox("Noclip", false, function(v) P.noclip = v; if not v then restore_noclip() end end)
	local ph = group(pl[2], "Physics")
	ph:Checkbox("Custom gravity", false, function(v) P.gravOn = v; if not v then restore_gravity() end end)
	ph:Slider("Gravity", 10, 300, 196, function(v) P.gravity = v end)

	mv:Checkbox("Fly (WASD, Space up, Shift down)", false, function(v)
		P.flyOn = v
		if not v then fly_stop() end
	end)
	mv:Slider("Fly speed", 10, 300, 60, function(v) P.flySpeed = v end)
	local ex = group(pl[2], "Extras")
	ex:Checkbox("Spin", false, function(v) P.spinOn = v end)
	ex:Slider("Spin speed deg/s", 30, 1440, 360, function(v) P.spinSpeed = v end)
	ex:Checkbox("Ctrl + click teleport", false, function(v) P.clickTp = v end)
	local tp = group(pl[1], "Players")
	tp:Button("Teleport to nearest player", function()
		local e = nearest()
		if e and goto_entry(e) then notify("Teleported to " .. e.player.Name) else notify("No players found") end
	end)
	tp:Button("Teleport to random player", function()
		local list = others()
		local e = list[math.random(math.max(#list, 1))]
		if e and goto_entry(e) then notify("Teleported to " .. e.player.Name) else notify("No players found") end
	end)
	tp:Checkbox("Spectate nearest player", false, function(v)
		P.spectate = v
		if not v and spec.was then spec_stop() end
		spec.was = v
	end)
	tp:Button("Spectate next player", function()
		if not P.spectate then notify("Turn on spectate first") return end
		local list = others()
		if #list == 0 then notify("No players found") return end
		spec.index = spec.index % #list + 1
		spec.target = list[spec.index]
		notify("Spectating " .. spec.target.player.Name)
	end)

	-- ===== Misc =====
	local misc = addTab("Misc")
	local mg = group(misc[1], "Utility")
	mg:Checkbox("Anti-AFK", false, function(v) P.afk = v end)
	mg:Button("Reset character", function()
		local h = hum_of()
		if h then h.Health = 0 end
	end)
	mg:Button("Rejoin this server", function()
		notify("Rejoining...")
		pcall(function()
			game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
		end)
	end)
	mg:Button("Copy server id", function()
		if setclipboard then
			setclipboard(game.JobId)
			notify("Server id copied")
		else
			notify("Clipboard not supported here")
		end
	end)

	local function copy_notify(str, what)
		if copy_text(str) then notify(what .. " copied") else notify("Clipboard not supported here") end
	end
	local cp = group(misc[2], "Copy")
	cp:Button("Copy Discord link", quick_copy)
	cp:Button("Copy my position", function()
		local c = lp.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if root then
			local p = root.Position
			copy_notify(string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z), "Position")
		else
			notify("No character")
		end
	end)
	cp:Button("Copy place id", function() copy_notify(tostring(game.PlaceId), "Place id") end)
	local perf = group(misc[2], "Performance")
	perf:Checkbox("FPS boost (shadows, effects)", false, function(v)
		if v then boost_on() else boost_off() end
	end)
	perf:Checkbox("Custom FPS cap", false, function(v)
		P.capOn = v
		if v and not setfpscap then notify("FPS cap not supported here") return end
		cap_set(v)
	end)
	perf:Slider("FPS cap", 30, 360, 120, function(v)
		P.cap = v
		if P.capOn then cap_set(true) end
	end)
	local vis_tab
	for _, p in pages do
		if p.tab.Text == "Visuals" then vis_tab = p end
	end
	if vis_tab then
		local tm = group(vis_tab[2], "Time of day")
		tm:Checkbox("Custom time", false, function(v)
			P.timeOn = v
			if not v then time_restore() end
		end)
		tm:Slider("Clock time (hours)", 0, 24, 14, function(v) P.time = v end)
	end

	-- ===== HUD (top centre, fixed in place) =====
	local H = {on=true, brand=true, mods=true, name=true, fps=true, ping=true, clock=true, players=false, pos=false,
		speed=false, hp=false, mem=false}
	local hud = new("Frame", gui, {AnchorPoint=Vector2.new(0.5,0), Position=U(0.5,0,0,6),
		Size=UDim2.fromOffset(0,0), AutomaticSize=Enum.AutomaticSize.XY, BackgroundColor3=C.bg,
		BackgroundTransparency=0.2, BorderSizePixel=0, Visible=false, ZIndex=30, Active=false})
	new("UICorner", hud, {CornerRadius=UDim.new(0,10)})
	new("UIStroke", hud, {Color=C.accent, Thickness=1.5})
	new("UIPadding", hud, {PaddingLeft=UDim.new(0,12), PaddingRight=UDim.new(0,12),
		PaddingTop=UDim.new(0,6), PaddingBottom=UDim.new(0,6)})
	local hud_label = new("TextLabel", hud, {BackgroundTransparency=1, AutomaticSize=Enum.AutomaticSize.XY,
		Size=UDim2.fromOffset(0,0), RichText=true, Font=Enum.Font.GothamMedium, TextSize=13,
		TextColor3=C.text, Text="", ZIndex=31})
	local mods = new("Frame", gui, {AnchorPoint=Vector2.new(1,0), Position=U(1,-10,0,10), Size=UDim2.fromOffset(0,0),
		AutomaticSize=Enum.AutomaticSize.XY, BackgroundColor3=C.bg, BackgroundTransparency=0.25,
		BorderSizePixel=0, Visible=false, ZIndex=30})
	new("UICorner", mods, {CornerRadius=UDim.new(0,10)})
	new("UIStroke", mods, {Color=C.accent, Thickness=1.5})
	new("UIPadding", mods, {PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10),
		PaddingTop=UDim.new(0,6), PaddingBottom=UDim.new(0,6)})
	local mods_label = new("TextLabel", mods, {BackgroundTransparency=1, AutomaticSize=Enum.AutomaticSize.XY,
		Size=UDim2.fromOffset(0,0), RichText=true, Font=Enum.Font.GothamMedium, TextSize=13, TextColor3=C.text,
		TextXAlignment=Enum.TextXAlignment.Left, ZIndex=31, Text=""})
	local function paint(value, good, okay)
		local hex = good and "#50e68c" or okay and "#ffc846" or "#ff5064"
		return '<font color="' .. hex .. '">' .. value .. '</font>'
	end
	local SEP = '  <font color="#7a7a88">|</font>  '
	local frames, last = 0, os.clock()
	track(RunService.Heartbeat:Connect(function()
		frames += 1
		local now = os.clock()
		if now - last < 0.25 then return end
		local fps = math.floor(frames / (now - last) + 0.5)
		frames, last = 0, now

		local active = {}
		for _, n in get_combat_active() do active[#active + 1] = n end
		if P.flyOn then active[#active + 1] = "Fly" end
		if P.noclip then active[#active + 1] = "Noclip" end
		if P.speedOn then active[#active + 1] = "Speed " .. P.speed end
		if P.jumpOn then active[#active + 1] = "Jump power" end
		if P.infJump then active[#active + 1] = "Infinite jump" end
		if P.spinOn then active[#active + 1] = "Spin" end
		if P.gravOn then active[#active + 1] = "Gravity" end
		local show_mods = H.mods and hud_ready and #active > 0
		mods.Visible = show_mods
		if show_mods then
			local bar = '<font color="#' .. C.accent:ToHex() .. '">|</font> '
			mods_label.Text = bar .. table.concat(active, "\n" .. bar)
		end

		if not (H.on and hud_ready) then hud.Visible = false return end
		local parts = {}
		if H.brand then
			parts[1] = '<b><font color="#' .. C.accent:ToHex() .. '">VIBE.LUA</font></b>'
		end
		if H.name then
			parts[#parts + 1] = lp.DisplayName == lp.Name and lp.Name or (lp.DisplayName .. " (@" .. lp.Name .. ")")
		end
		if H.fps then parts[#parts + 1] = paint(fps .. " FPS", fps >= 50, fps >= 30) end
		if H.ping then
			local ping = math.floor(lp:GetNetworkPing() * 2000)
			parts[#parts + 1] = paint(ping .. " ms", ping < 100, ping < 200)
		end
		if H.clock then parts[#parts + 1] = os.date("%H:%M:%S") end
		if H.players then parts[#parts + 1] = #Players:GetPlayers() .. "/" .. Players.MaxPlayers .. " players" end
		local char = lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if H.pos and root then
			local p = root.Position
			parts[#parts + 1] = string.format("%d, %d, %d", math.floor(p.X), math.floor(p.Y), math.floor(p.Z))
		end
		if H.speed and root then
			local v = root.AssemblyLinearVelocity
			parts[#parts + 1] = math.floor(Vector3.new(v.X, 0, v.Z).Magnitude) .. " st/s"
		end
		if H.hp and hum then
			parts[#parts + 1] = math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth) .. " hp"
		end
		if H.mem then parts[#parts + 1] = math.floor(StatsService:GetTotalMemoryUsageMb()) .. " MB" end
		hud.Visible = #parts > 0
		hud_label.Text = table.concat(parts, SEP)
	end))

	local ht = addTab("HUD")
	local hg = group(ht[1], "Top HUD")
	hg:Checkbox("Show HUD", true, function(v) H.on = v end)
	hg:Checkbox("Player name", true, function(v) H.name = v end)
	hg:Checkbox("FPS", true, function(v) H.fps = v end)
	hg:Checkbox("Ping", true, function(v) H.ping = v end)
	hg:Checkbox("Clock", true, function(v) H.clock = v end)
	hg:Checkbox("Brand tag", true, function(v) H.brand = v end)
	hg:Checkbox("Active modules list (top right)", true, function(v) H.mods = v end)
	local hg2 = group(ht[2], "More info")
	hg2:Checkbox("Player count", false, function(v) H.players = v end)
	hg2:Checkbox("Position", false, function(v) H.pos = v end)
	hg2:Checkbox("Speed", false, function(v) H.speed = v end)
	hg2:Checkbox("Health", false, function(v) H.hp = v end)
	hg2:Checkbox("Memory", false, function(v) H.mem = v end)
	hg2:Slider("Text size", 10, 20, 13, function(v) hud_label.TextSize = v end)

	gui.Destroying:Connect(function()
		for _, c in conns do c:Disconnect() end
		restore_all()
	end)
end

local ui = addTab("UI Settings")
local community = group(ui[1], "Community")
community:Copyable("Discord invite", DISCORD)
open_community = function() show(ui) end
local menu = group(ui[1], "Menu")
local bind = Enum.KeyCode.RightShift
menu:Dropdown("Menu bind", {"RightShift", "Insert", "M"}, function(v) bind = Enum.KeyCode[v] end)
local panic_key
menu:Dropdown("Panic key (unload)", {"None", "End", "Delete", "Home"},
	function(v) panic_key = v ~= "None" and Enum.KeyCode[v] or nil end)
local panic_conn
panic_conn = UIS.InputBegan:Connect(function(i, typing)
	if not typing and panic_key and i.KeyCode == panic_key then
		panic_conn:Disconnect()
		gui:Destroy()
	end
end)
local unload_at = -10
local unload_btn
unload_btn = menu:Button("Unload script", function()
	if os.clock() - unload_at > 3 then
		unload_at = os.clock()
		unload_btn.Text = "Press again to unload"
		task.delay(3.1, function()
			if unload_btn.Parent and os.clock() - unload_at > 3 then unload_btn.Text = "Unload script" end
		end)
		return
	end
	panic_conn:Disconnect()
	gui:Destroy()
end)
local theme = group(ui[2], "Window")
theme:Slider("Opacity %", 50, 100, 100, function(v) main.BackgroundTransparency = 1 - v/100 end)
UIS.InputBegan:Connect(function(i, typing)
	if not typing and i.KeyCode == bind then toggle() end
end)
local window = group(ui[1], "Size")
window:Slider("Menu size %", 60, 120, 100, function(v)
	local view = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(v/100, view.X/720, view.Y/480)
end)

window:Checkbox("Falling particles", true, function(on) snowOn = on end)
window:Checkbox("Toast notifications", true, function(on) notifyOn = on end)

-- name = {accent, left colour, right colour, particle, particle colour}
local themes = {
	Christmas = {rgb(124,93,250), rgb(92,18,34), rgb(16,40,96), "❄", rgb(240,246,255)},
	Winter = {rgb(50,150,220), rgb(22,48,72), rgb(40,70,110), "❅", rgb(200,235,255)},
	Spring = {rgb(215,90,150), rgb(70,30,55), rgb(28,70,45), "✿", rgb(255,175,205)},
	Summer = {rgb(230,140,30), rgb(90,55,10), rgb(10,65,90), "✦", rgb(255,220,90)},
	Autumn = {rgb(200,95,40), rgb(85,35,12), rgb(60,45,15), "🍂", rgb(230,140,60)},
	Halloween = {rgb(235,110,20), rgb(60,20,80), rgb(15,12,20), "🎃", rgb(255,150,40)},
}
local function setTheme(name)
	local t = themes[name]
	local old = C.accent
	C.accent, flake, flakeColor = t[1], t[4], t[5]
	for _, o in gui:GetDescendants() do
		if o:IsA("GuiObject") and o.BackgroundColor3 == old then
			o.BackgroundColor3 = C.accent
		elseif o:IsA("UIStroke") and o.Color == old then
			o.Color = C.accent
		end
	end
	main:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, t[2]), ColorSequenceKeypoint.new(0.5, C.bg),
		ColorSequenceKeypoint.new(1, t[3])})
	main:FindFirstChildOfClass("UIStroke"):FindFirstChildOfClass("UIGradient").Color =
		ColorSequence.new(t[1], t[5])
end
local look = group(ui[2], "Theme")
look:Dropdown("Season", {"Christmas", "Winter", "Spring", "Summer", "Autumn", "Halloween"}, setTheme)
-- custom accent: same recolouring as a season, but only the accent changes
local function setAccent(col)
	local old = C.accent
	C.accent = col
	for _, o in gui:GetDescendants() do
		if o:IsA("GuiObject") and o.BackgroundColor3 == old then
			o.BackgroundColor3 = col
		elseif o:IsA("UIStroke") and o.Color == old then
			o.Color = col
		end
	end
	main:FindFirstChildOfClass("UIStroke"):FindFirstChildOfClass("UIGradient").Color = ColorSequence.new(col, flakeColor)
end
look:Slider("Accent hue", 0, 360, 252, function(v) setAccent(Color3.fromHSV(v / 360, 0.63, 0.98)) end)
local cfgbox = group(ui[2], "Configs")
local cfg_status = cfgbox:Label("Autoload: none")
local cfg_name = cfgbox:Input("Config name...")
local cfg_list = cfgbox:List(110)
local cfg_armed
local function refresh_autoload_label()
	cfg_status.Text = "Autoload: " .. (get_autoload() or "none")
end
local function refresh_configs(quiet)
	local names, can_list = list_configs()
	cfg_list:set(names)
	refresh_autoload_label()
	if not can_list and not quiet then notify("Config list needs listfiles") end
end
cfg_list.on_pick = function(n) cfg_name.Text = n end

cfgbox:Button("Save as typed name", function()
	local ok, name = write_config(cfg_name.Text)
	if ok then
		refresh_configs()
		cfg_list:select(name)
	end
end)
cfgbox:Button("Save over selected", function()
	local sel = cfg_list.selected
	if not sel then notify("Select a config first") return end
	if write_config(sel) then refresh_configs() end
end)
cfgbox:Button("Load selected", function()
	read_config(cfg_list.selected or cfg_name.Text)
end)
local del_btn
del_btn = cfgbox:Button("Delete selected", function()
	local sel = cfg_list.selected
	if not sel then notify("Select a config first") return end
	local now = os.clock()
	if not (cfg_armed and cfg_armed.name == sel and now - cfg_armed.at <= 3) then
		cfg_armed = {name = sel, at = now}
		del_btn.Text = "Press again to delete"
		task.delay(3.1, function()
			if cfg_armed and os.clock() - cfg_armed.at > 3 then cfg_armed = nil end
			if not cfg_armed then del_btn.Text = "Delete selected" end
		end)
		return
	end
	cfg_armed = nil
	del_btn.Text = "Delete selected"
	if remove_config(sel) then
		if get_autoload() == sel then set_autoload(nil) end
		cfg_list.selected = nil
		refresh_configs()
	end
end)
cfgbox:Button("Set selected as autoload", function()
	local sel = cfg_list.selected
	if not sel then notify("Select a config first") return end
	notify(set_autoload(sel) and ('Autoload: "' .. sel .. '"') or "Save failed")
	refresh_autoload_label()
end)
cfgbox:Button("Clear autoload", function()
	notify(set_autoload(nil) and "Autoload cleared" or "Save failed")
	refresh_autoload_label()
end)
cfgbox:Button("Refresh list", function() refresh_configs() end)
refresh_configs(true)
show(pages[1])
run_autoload() -- every widget exists now, so the autoload config can be applied

-- click bounce on every menu button
for _, b in main:GetDescendants() do
	if b:IsA("TextButton") and not b:GetAttribute("NoBounce") then
		local pop = new("UIScale", b, {})
		b.Activated:Connect(function()
			pop.Scale = 0.9
			TS:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), {Scale=1}):Play()
		end)
	end
end

-- hover: the button outline eases to the accent colour and back to whatever it was
for _, b in main:GetDescendants() do
	if b:IsA("TextButton") then
		local st = b:FindFirstChildOfClass("UIStroke")
		if st then
			local base = st.Color
			local was_accent = base == C.accent
			b.MouseEnter:Connect(function() tw(st, {Color=C.accent}, 0.12) end)
			b.MouseLeave:Connect(function() tw(st, {Color=was_accent and C.accent or base}, 0.18) end)
		end
	end
end

-- rotating red/blue border glow
local glow = main:FindFirstChildOfClass("UIStroke"):FindFirstChildOfClass("UIGradient")
TS:Create(glow, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation=385}):Play()

-- loading screen: full-screen intro, then the two halves of the screen slide apart to reveal the menu
main.Visible, logo.Visible = false, false
do
	local RunService = game:GetService("RunService")
	local TextService = game:GetService("TextService")
	local STAGE_TIME = 0.45 -- seconds per loading stage; raise it for a longer intro
	local red, blue, white = rgb(235,55,80), rgb(45,120,255), Color3.new(1,1,1)
	local ink = rgb(8,9,15)
	local center = Vector2.new(0.5, 0.5)
	local CX, CY = 210, 125 -- photo centre inside the 420x420 stage

	local lg = new("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"),
		{Name="VibeLoader", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=1000})
	gui.Destroying:Connect(function() lg:Destroy() end)

	-- two curtain halves (opaque, slide apart at the end)
	local mid = ink:Lerp(C.accent, 0.2)
	local function curtain(y, top_half)
		local f = new("Frame", lg, {Position=U(0,0,y,0), Size=U(1,0,0.5,1), BackgroundColor3=white,
			BorderSizePixel=0, ZIndex=1})
		new("UIGradient", f, {Rotation=90, Color=ColorSequence.new(top_half and ink or mid, top_half and mid or ink)})
		return f
	end
	local curtain_top, curtain_bot = curtain(0, true), curtain(0.5, false)

	local content = new("CanvasGroup", lg, {Size=U(1,0,1,0), BackgroundTransparency=1, BorderSizePixel=0,
		ZIndex=2, GroupTransparency=1})
	local stage = new("Frame", content, {AnchorPoint=center, Position=U(0.5,0,0.5,0),
		Size=UDim2.fromOffset(420,420), BackgroundTransparency=1, ZIndex=3})
	local fit = new("UIScale", stage, {})
	local function refit()
		local v = lg.AbsoluteSize
		fit.Scale = math.min(1, v.X/440, v.Y/450)
	end
	lg:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()
	local inner = new("Frame", stage, {Size=U(1,0,1,0), BackgroundTransparency=1})
	local zoom = new("UIScale", inner, {})

	-- soft pulsing glow behind the photo
	for i = 1, 5 do
		local d = 120 + i*46
		local g = new("Frame", inner, {AnchorPoint=center, Position=UDim2.fromOffset(CX,CY), Size=UDim2.fromOffset(d,d),
			BackgroundColor3=C.accent, BackgroundTransparency=0.92 + i*0.012, BorderSizePixel=0, ZIndex=1})
		new("UICorner", g, {CornerRadius=UDim.new(1,0)})
		local s = new("UIScale", g, {})
		TS:Create(s, TweenInfo.new(1.8 + i*0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i*0.12),
			{Scale=1.1}):Play()
	end

	-- slow light beams sweeping across the screen
	local beam_colors = {C.accent, red, blue}
	for i = 1, 3 do
		local b = new("Frame", content, {AnchorPoint=center, Position=U(-0.3,0,0.5,0), Size=U(0,140 + i*30,1.8,0),
			Rotation=18, BackgroundColor3=beam_colors[i], BorderSizePixel=0, ZIndex=1})
		new("UIGradient", b, {Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
			NumberSequenceKeypoint.new(0.5,0.9), NumberSequenceKeypoint.new(1,1)})})
		task.delay(i*2.2, function()
			if not lg.Parent then return end
			TS:Create(b, TweenInfo.new(11 + i*2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
				{Position=U(1.3,0,0.5,0)}):Play()
		end)
	end

	-- falling particles use the current theme's flake
	local alive = true
	task.spawn(function()
		while alive and lg.Parent do
			local x, sz = math.random(), math.random(8, 18)
			local f = new("TextLabel", content, {Text=flake, Position=U(x,0,-0.05,0), Size=UDim2.fromOffset(sz,sz),
				BackgroundTransparency=1, TextColor3=flakeColor, TextSize=sz, Font=Enum.Font.GothamMedium,
				TextTransparency=0.55 + math.random()*0.3, ZIndex=2})
			local drift = math.clamp(x + (math.random() - 0.5)*0.2, 0, 1)
			local t = TS:Create(f, TweenInfo.new(math.random(40, 80)/10, Enum.EasingStyle.Linear),
				{Position=U(drift,0,1.05,0), Rotation=math.random(-180, 180)})
			t.Completed:Once(function() f:Destroy() end)
			t:Play()
			task.wait(0.14)
		end
	end)

	-- two rings around the photo: gradient sweep one way, bright arcs the other way
	local function ring(d, thick, colors, transp)
		local f = new("Frame", inner, {AnchorPoint=center, Position=UDim2.fromOffset(CX,CY),
			Size=UDim2.fromOffset(d,d), BackgroundTransparency=1, ZIndex=4})
		new("UICorner", f, {CornerRadius=UDim.new(1,0)})
		local s = new("UIStroke", f, {Thickness=thick, Color=white, Transparency=1,
			ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
		local g = new("UIGradient", s, {Color=colors, Transparency=transp or NumberSequence.new(0)})
		local sc = new("UIScale", f, {Scale=0.5})
		return s, g, sc
	end
	local s1, g1, sc1 = ring(160, 4, ColorSequence.new({ColorSequenceKeypoint.new(0, red),
		ColorSequenceKeypoint.new(0.33, C.accent), ColorSequenceKeypoint.new(0.66, blue),
		ColorSequenceKeypoint.new(1, red)}))
	local s2, g2, sc2 = ring(182, 2, ColorSequence.new(rgb(70,225,245), white), NumberSequence.new({
		NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.2,0), NumberSequenceKeypoint.new(0.4,1),
		NumberSequenceKeypoint.new(0.6,1), NumberSequenceKeypoint.new(0.8,0), NumberSequenceKeypoint.new(1,1)}))
	TS:Create(g1, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Rotation=360}):Play()
	TS:Create(g2, TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Rotation=-360}):Play()

	-- the photo (same embedded pixels as the floating logo)
	local photo = new("Frame", inner, {AnchorPoint=center, Position=UDim2.fromOffset(CX,CY),
		Size=UDim2.fromOffset(132,132), BackgroundColor3=rgb(20,30,52), BorderSizePixel=0, Rotation=-25, ZIndex=5})
	new("UICorner", photo, {CornerRadius=UDim.new(1,0)})
	local pscale = new("UIScale", photo, {Scale=0})
	if not add_photo(photo, 6) then
		local g = text(photo, "</>", U(), U(1,0,1,0))
		g.TextXAlignment, g.Font, g.TextSize, g.TextColor3 = Enum.TextXAlignment.Center, Enum.Font.GothamBold, 34, white
	end

	-- title: one label per letter, red to blue
	local word = "VIBE.LUA"
	local word_row = new("Frame", inner, {AnchorPoint=center, Position=UDim2.fromOffset(210,236),
		Size=UDim2.fromOffset(420,44), BackgroundTransparency=1, ZIndex=4})
	new("UIListLayout", word_row, {FillDirection=Enum.FillDirection.Horizontal,
		HorizontalAlignment=Enum.HorizontalAlignment.Center, VerticalAlignment=Enum.VerticalAlignment.Center,
		Padding=UDim.new(0,2), SortOrder=Enum.SortOrder.LayoutOrder})
	local letters = {}
	for i = 1, #word do
		local ch, w = word:sub(i, i), 26
		pcall(function() w = TextService:GetTextSize(ch, 36, Enum.Font.GothamBold, Vector2.new(200,60)).X + 2 end)
		local holder = new("Frame", word_row, {Size=UDim2.fromOffset(w,44), BackgroundTransparency=1, LayoutOrder=i})
		letters[i] = new("TextLabel", holder, {Size=U(1,0,1,0), Position=UDim2.fromOffset(0,16), BackgroundTransparency=1,
			Text=ch, Font=Enum.Font.GothamBold, TextSize=36, TextColor3=red:Lerp(blue, (i-1)/(#word-1)),
			TextTransparency=1, ZIndex=5})
	end

	-- status line (old text slides up and out, new text slides in from below)
	local status_label
	local function set_status(msg)
		local old = status_label
		local l = new("TextLabel", inner, {AnchorPoint=center, Position=UDim2.fromOffset(210,288), Size=UDim2.fromOffset(380,20),
			BackgroundTransparency=1, Text=msg, Font=Enum.Font.GothamMedium, TextSize=13, TextColor3=C.text,
			TextTransparency=1, ZIndex=4})
		status_label = l
		TS:Create(l, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{Position=UDim2.fromOffset(210,278), TextTransparency=0.1}):Play()
		if old then
			TS:Create(old, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{Position=UDim2.fromOffset(210,266), TextTransparency=1}):Play()
			task.delay(0.3, function() old:Destroy() end)
		end
	end

	-- progress bar with a moving sheen and a percentage readout
	local track = new("Frame", inner, {AnchorPoint=center, Position=UDim2.fromOffset(210,304), Size=UDim2.fromOffset(320,6),
		BackgroundColor3=rgb(30,31,42), BorderSizePixel=0, ZIndex=4})
	new("UICorner", track, {CornerRadius=UDim.new(1,0)})
	local fill = new("Frame", track, {Size=U(0,0,1,0), BackgroundColor3=white, BorderSizePixel=0,
		ClipsDescendants=true, ZIndex=5})
	new("UICorner", fill, {CornerRadius=UDim.new(1,0)})
	new("UIGradient", fill, {Color=ColorSequence.new({ColorSequenceKeypoint.new(0, red),
		ColorSequenceKeypoint.new(0.5, C.accent), ColorSequenceKeypoint.new(1, blue)})})
	local sheen = new("Frame", fill, {Size=U(0.35,0,1,0), Position=U(-0.4,0,0,0), BackgroundColor3=white,
		BackgroundTransparency=0.3, BorderSizePixel=0, ZIndex=6})
	new("UIGradient", sheen, {Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
		NumberSequenceKeypoint.new(0.5,0.2), NumberSequenceKeypoint.new(1,1)})})
	TS:Create(sheen, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 0.2),
		{Position=U(1.1,0,0,0)}):Play()
	local pct = text(inner, "0%", U(0,110,0,314), UDim2.fromOffset(200,16))
	pct.TextXAlignment, pct.TextSize, pct.TextTransparency, pct.ZIndex = Enum.TextXAlignment.Center, 11, 0.45, 4

	-- rotating tips under the bar, plus a version tag at the bottom
	local TIPS = {
		"Press any key or click to skip this intro",
		"UI Settings > Configs: save, load and autoload setups",
		"Silent Aim has its own FOV, hit chance and fill circle",
		"Drag the top bar to move the menu",
		"Set a panic key in UI Settings to unload instantly",
		"Accent hue in UI Settings recolours the whole menu",
	}
	local tip_label = text(inner, TIPS[1], U(0,60,0,331), UDim2.fromOffset(300,14))
	tip_label.TextXAlignment, tip_label.TextSize, tip_label.TextTransparency, tip_label.ZIndex =
		Enum.TextXAlignment.Center, 10, 0.4, 4
	local ver_tag = text(inner, "vibe.lua " .. VERSION, U(0,60,0,404), UDim2.fromOffset(300,12))
	ver_tag.TextXAlignment, ver_tag.TextSize, ver_tag.TextTransparency, ver_tag.ZIndex =
		Enum.TextXAlignment.Center, 10, 0.6, 4

	-- discord card: caption + selectable link + copy button
	local card = new("CanvasGroup", inner, {AnchorPoint=Vector2.new(0.5,0), Position=UDim2.fromOffset(210,360),
		Size=UDim2.fromOffset(360,56), BackgroundTransparency=1, GroupTransparency=1, ZIndex=6})
	local cap = text(card, "JOIN THE DISCORD  -  tap the link to select it", U(), U(1,0,0,14))
	cap.Font, cap.TextSize, cap.TextColor3 = Enum.Font.GothamBold, 10, DISCORD_COL
	local dbox = link_box(card, U(0,0,0,18), U(1,-72,0,34), DISCORD)
	copy_button(card, U(1,-66,0,18), U(0,66,0,34), dbox, "Discord link", true)

	-- one render step: ease the bar toward its target, wave the title letters
	local target, shown, waving, t0 = 0, 0, false, os.clock()
	local step = RunService.RenderStepped:Connect(function(dt)
		shown += (target - shown) * math.min(1, dt*5)
		if target >= 1 and 1 - shown < 0.004 then shown = 1 end
		fill.Size = U(shown, 0, 1, 0)
		pct.Text = math.floor(shown*100 + 0.5) .. "%"
		if waving then
			local t = os.clock() - t0
			for i, l in letters do
				l.Position = UDim2.fromOffset(0, math.sin(t*3 + i*0.7) * 2.5)
			end
		end
	end)

	-- any key / click / touch after the first 0.8 s skips the remaining stages
	local skip, t_start = false, os.clock()
	local skip_conn = UIS.InputBegan:Connect(function(i)
		local t = i.UserInputType
		if os.clock() - t_start > 0.8 and (t == Enum.UserInputType.Keyboard
			or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
			skip = true
		end
	end)
	local function pause(seconds)
		local stop_at = os.clock() + seconds
		while not skip and os.clock() < stop_at do task.wait(0.03) end
	end

	local opened = false
	local function run()
		-- intro: everything fades in, photo pops with a spin, rings expand
		TS:Create(content, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {GroupTransparency=0}):Play()
		TS:Create(pscale, TweenInfo.new(0.8, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale=1}):Play()
		TS:Create(photo, TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Rotation=0}):Play()
		for _, r in {{s1, sc1, 0.15}, {s2, sc2, 0.3}} do
			task.delay(r[3], function()
				TS:Create(r[2], TweenInfo.new(0.9, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Scale=1}):Play()
				TS:Create(r[1], TweenInfo.new(0.6), {Transparency=0}):Play()
			end)
		end
		task.wait(0.35)
		for i, l in letters do
			task.delay(i*0.06, function()
				TS:Create(l, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{Position=UDim2.fromOffset(0,0), TextTransparency=0}):Play()
			end)
		end
		task.wait(0.45)
		TS:Create(pscale, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale=1.05}):Play()
		task.wait(0.3)
		TS:Create(card, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{GroupTransparency=0, Position=UDim2.fromOffset(210,346)}):Play()
		task.delay(0.35, function() waving = true end) -- after the letter tweens have landed

		local stages = {{"Booting core...", 0.16}, {"Config: " .. (get_autoload() or "none"), 0.34},
			{"Hooking inputs...", 0.55}, {"Building interface...", 0.76}, {"Syncing theme...", 0.92}, {"Ready", 1}}
		for i, s in stages do
			if skip then break end
			set_status(s[1])
			target = s[2]
			tip_label.Text, tip_label.TextTransparency = TIPS[i % #TIPS + 1], 1
			tw(tip_label, {TextTransparency=0.4}, 0.3)
			pause(STAGE_TIME)
		end
		if skip then
			set_status("Ready")
			target = 1
		end
		task.wait(skip and 0.3 or 0.35)

		-- exit: letters fly up, the stage zooms and fades, then the curtains part while the menu pops open
		waving = false
		for i, l in letters do
			task.delay(i*0.03, function()
				TS:Create(l, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{Position=UDim2.fromOffset(0,-26), TextTransparency=1}):Play()
			end)
		end
		TS:Create(zoom, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale=1.18}):Play()
		TS:Create(content, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {GroupTransparency=1}):Play()
		task.wait(0.3)
		-- exit burst: one ring expands from the centre while the curtains part
		local burst = new("Frame", lg, {AnchorPoint=center, Position=U(0.5,0,0.5,0), Size=UDim2.fromOffset(200,200),
			BackgroundTransparency=1, ZIndex=3})
		new("UICorner", burst, {CornerRadius=UDim.new(1,0)})
		local burst_stroke = new("UIStroke", burst, {Color=white, Thickness=3})
		local burst_scale = new("UIScale", burst, {Scale=0.6})
		TS:Create(burst_scale, TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Scale=9}):Play()
		TS:Create(burst_stroke, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {Transparency=1}):Play()
		local open_info = TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
		TS:Create(curtain_top, open_info, {Position=U(0,0,-0.5,0)}):Play()
		TS:Create(curtain_bot, open_info, {Position=U(0,0,1,0)}):Play()
		hud_ready = true
		logo.Visible = true
		size.Scale = 0
		TS:Create(size, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale=0.72}):Play()
		opened = true
		task.spawn(toggle)
		task.delay(0.9, function()
			notify(("Welcome, %s  -  %s toggles the menu"):format(Players.LocalPlayer.DisplayName, bind.Name))
		end)
		task.wait(0.85)
	end

	local ok, err = pcall(run)
	if not ok then warn("Loader error: " .. tostring(err)) end
	alive = false
	step:Disconnect()
	skip_conn:Disconnect()
	if lg.Parent then lg:Destroy() end
	if not opened and gui.Parent then
		hud_ready = true
		logo.Visible = true
		toggle()
	end
end
