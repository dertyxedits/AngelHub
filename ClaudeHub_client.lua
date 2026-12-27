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

local gui = new("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), {Name="ClaudeHub", ResetOnSpawn=false})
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
text(top, "CLAUDEHUB", UDim2.fromOffset(12,0), U(0,200,1,0))
local mini = button(top, "-", U(1,-34,0,7), UDim2.fromOffset(26,26))
box(main, UDim2.fromOffset(0,40), U(1,0,0,1), C.accent)

local body = new("Frame", main, {Position=UDim2.fromOffset(0,41), Size=U(1,0,1,-41), BackgroundTransparency=1})
local side = box(body, U(), U(0,150,1,0), C.panel)
stack(side, 4)
side:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0,18)
new("UIPadding", side, {PaddingTop=UDim.new(0,8), PaddingLeft=UDim.new(0,8), PaddingRight=UDim.new(0,8)})
local VERSION = "v4"
local ver = text(side, "ClaudeHub  " .. VERSION, U(), U(1,0,0,16))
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

-- config manager. named configs: ClaudeHub/configs/<name>.json, autoload choice: ClaudeHub/autoload.txt
-- needs writefile/readfile/isfile; the list needs listfiles, delete needs delfile
local CONFIG_DIR = "ClaudeHub"
local CONFIG_SUB = CONFIG_DIR .. "/configs"
local AUTOLOAD_FILE = CONFIG_DIR .. "/autoload.txt"
local LEGACY_FILE = "VibeMenuConfig.json"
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
	local DATA = "GCs7K0NTK0ZUWXODUmx9LEJRTWBxYniMaIGWRmByM09YKkVMN1hhPFxnPVlkP1xjKktOJkNMJzxUMkVfITlOGzRDFCk4EyU1Fys7KT5MECEwCRcnChYmDhsrDBgoDBgoDRkpCxcnChcnDRooEyAwChYmDhoqCxgoCBgnCxgoChkpChopCRspCBooChopChopCRopChsqCxwsChsrChsrCxwsCxwsChsrDB0tESIyChsrDB0tDB0tChsrCBkpCRoqChsrCxwsDBwsDR0tChsrChsrDh8vDB0tCRoqCRoqDBwsCRkpCRkpChoqChoqChoqBxgoDB0tChgpDBkqDh0tEyQ0FSIzCRUmCBkpDR8uChcoER0vDyAvESIyESIyDyAwCx0rChwqCx0sCRkqCxsrKztLDh4uFyc3IDFAJzlHLkBPMUNPITI8IzQ7LEZMKURNSmFtPVVhKkVPNUxaL0pWL0tXWW18Z3qNTWF1TF5wJjNBT2FwOlBdITdEO1FfIzlHGTE/L0ZWVXCCVnKAYX2LYX6MWHKCY32ReZWnWHmJQF5oS2ZvOFhjMFBaS2dzRWFsRGJqRFxnJDdNIDJKIjpOJkRRL0xZHzVFIDdHGCw7DR0sDRsrDhsrCRYmCxYnDBgoDBgpDBgpCxUlGSQxEBoqDBYnDxkqDBgoCRgnDBkpBRUkCBgnCRspCRspCRooChopChwqCRkoCxwsDB0tChsrChsrCxwsEyQ0DB0tCxwsDB0tDR0tDR0tDBwsEyQ0ECExCBoqChsrCxsrDR0tCxwsChsrCRoqCRoqCRoqCxwsDh4uDx8vDR0tChoqCxsrChsrCBkpBhcnCxgpDBkqCBgoFSY2FCEyCRQlCBcnChsrEB8wCxkqDh8vDx8vDyAwDyAwDR4tDR8tDiAvChsrCRoqGio6ITJCJDVFIjNEIjREJzlIJzlFJzZAJzE1P1BQSGFmT2h0S2VxMEtVN1NfTGl1RWJuY3iHeIyfYXaLZHmNbYCSeIubZHeHWWx8MEZUHTNBIzhEHjI7OU9bKUBJMkxYX3aGZXuJS2FwVG9/QWNsSWp0R2FtRmFtOFVgPFpmX3uHU252WW92FSYzFic2HjNAHzdDKUZSLUZUIDNCIDZEIzdFFic3Dh0tCxgoCxcnDhkqDxgoEBQkHx8tIiEuFhYlFBgnEBcoDxgpCxopCBcmHSw8Dh4tChopChopCRspCBooDBwsDx8vChsrChsrDB0tChsrChsrESIyDB0tDB0tCxwsCxwsDB0tDB0tFic3EiMzCRoqCxwsDR0tCxwsChsrCxwsCxwsDh8vCxwsCxwsDBwsDx8vDR4uESIyDB0tChsrCxsrChoqCBkpCBkpChkpCBYnCBYnDBoqCxkpCBUmDh4uDR4uBxgoCRkpChoqDBwsBxcmChopDB4sCx0sFCU1Fyg4JDVFITJCM0RUPU9eITJBLzxIQkZJbl1Ma2NTS11cXneASGJtPlVgOVBdOE5bP1diOE5YRFlmTmBvfI+fdoiaR1lnN0lXM0hTKUBKQFVgHzM9FysyHjM7Izg+GjA9OlFheZCgnrXHjqW2aYOPOFNbCyUuFTA5KkVOJUZPI0VNIzhDOEhQFScyEyUyITVBGyw5Giw6FCk2HTE+IDRBJjtJGSo5DBsrCxgoCxcoEhgnFhUkJyArNSYxLBgkLxwoJBkoGBgnERYpDBsqBxgmJjVFESEwCRgnChopChsqChwqChoqDR0tCxwsChsrChsrChsrCxwsChsrCxwsCxwsCxwsDB0tDB0tDB0tCRoqChsrDB0tCxwsDB0tCxwsChsrDR4uDB0tChsrChsrCRkpFSU1DR0tChsrDR4uCxwsChsrDBwsESExDB0tCxwsCBgoCxsrChoqCRopDBoqChcoBRQkECIxDh8vBhcmDx8vCxsrFyc2ESIxChsqECEyGCk5IDFBJTZGJzhIMEJRHC09JjVDQUxXS0M928Kpo5B3Mzs0J0FEN1FWNEdRFCczEiMwMEJPZHaDiZqqnK2+domZOEpYGy03IDU9IDg+IjpAOE1UEyYuFisyIDU6GS4yKD9LR2NyL0xWcIiXip+uhpqqhpyod46cgJyqTWp1NlJdLUFOER4rCBQkDB0sEiMyFyc2Gy07GCo4EiMxFSY0Gyw6Fyc1EyEvDBkpCxcnDRcoEhQjIxsnPS84Vi4yYiEkTR0mPR4qJRsoFBgnDxwqCxwrBBQjCRkoCxsqDx8uDBwrDBwsCxsrDBwsCxwsDB0tDB0tDB0tDB0tDB0tDR4uCxwsCxwsChsrDB0tDB0tCxwsCxwsCxwsChsrCxwsCxwsDR4uDh8vDR4uCxwsCxsrDBwsDBwsDBwsDB0tCxwsCxwsChsrDB0tDR4uChoqChsqCRopChkqCRoqChoqChopBxcmDx8uGiw7EiQ1DyAwCBooKDlJPlBeNEZUGCs6GCo6Hi8/Lj9PO0xcNkdXIzRCDxwqHCc1LTVBPjo8ZFNLSjs3JSktLTxDNUdOTV9ra32NcYSUe4ydgpOli5yvZXeJL0ZUXXGDNkpXFy82K0BIITM8HS84ChsoEyUyGi83Jjs/Jz5JLEhUGjlCRF9sYHiGOU9fgJels8rar8bWiKCtRFlnLThICBYlDh8vAxEhDBoqDRoqDh4tDR8tEiQyDx4qHSUtISImGB0jDhgjFCAvEhsqGRkmMiUxSh4mxGhd75eElEg/VCQtPCUvGhkmEyAuDR0sCxspDBwrCxsqECAvDBwsCxsrDBwsCxsrCxwsDR4uDh8vDB0tDR4uCxwsDR4uCxwsDB0tECExDB0tDB0tDB0tCxwsDB0tDB0tCxwsChsrEyQ0EyQ0CxwsCxwsCxwsDBwsChoqDBwsCBkpCRoqDB0tChsrDyAwDh8vCxssCxwrChsqDBorCxsrChoqCxsqCBgoFSQzJzNDCxclHis2GSQwOUdVR1pnRVdlJThHGCs6Gis7MkNTNEVVHzBAJTVEMzdIKic0OzdELCIuLSg1Mi48HR8uOEBQR1dlhJaloLHDmaq9fZGhPlJhXnCBRVtqHTlDQFdlQ1hnHjc+IDY+Ex4qDBcjBhcmCBopFyw8HzZEHDJAFCw4GjU8JUBKIDxIVG+AbYeXepKfssfVnbPCUGd2XHKCP1JiJTdHJzdHEBspBhIgDRsoBxckCBckEhslQzcsknpcQzYqFRojDBglDxYlJyYyMB4qWh0i3nls/9e/7INxbTE1OR8pHRklEB0rFSY1CxsqDBoqCxsqChopDBwrCxsqDB0tDiAwCx0rCx0rCxwsDB0tCxwsDB0tCxwsDB0tDB0tECExDh8vDh8vDR4uDR4uDh8vDh4uDB0tDB0tDB0tChsrCxwsDR0tDB0tCxwsEiMzDB0tGSo6Fic3Dh8vDh8vCxwsCBkpGCk5Dh4uChoqDBwsDyAwCxsrDBorER4uFR8pGR0mIiYqJCcsMjU5MTg/PkxYOE1dHTRFJDhHNEVVKz1MIDFBGis6JjZGPENWIh4tLiUzKSEtOzhJOTpKXWV2ZXOEUWBvlae2qbnJe4qZdYmXVGh2HjVCIztGIjhEIjdDIDU/HzY+Gy03DBYgDBUgKkVbFTBBDSAyESM0Fyg4DyEvGzM8NVNdHz1IT2x5QWFtNVVeY3+Kkaq4pcDPjai1TGRwRltoRFViFiEsBxIfCBYjCxonDhwpDRQcYks55MecXEo3EBUeDBglGiQvGRkmKxkmTyEqey4xwlZP3GdbdTo8OiYxGxgmER4tEyQzCRopEB8vDBwrCxsqDBwrChopEyQ0Gis7DBwrECEwDR4uDB0tDR4uDR4uDB0tDh8vDR4uDB0tDR4uDx8wECAwDx8uEB4uDx0uECExDyAwCxwsECExESExDh4uESIyCxwsDyAwCRoqGCk5FSY2ChsrDB0tDB0tDB0tCxsrCxsrCxsrDR0tDB0tCxsrDx4tFh8rJScuOTQxRDktWkYxW0w9Pzw7KjE5IjRCHTVHL0RVKz9PHC08FCUwFyYyEB4vGiQ2FRopDQ8dHSAtTlRmVF5wUWBuhpqpm6/AgJKhW2x5QFJcSVtlTl5qKjpFNkpRKTtDIDI7IDM+EyMyHSk1DxkjDhgiJURcGzVIDSEvHS8+CxknEB8tFik5KEBOIjtHMU9bTGt3OFpiKEZPYn6NlrC+wdXhrcLPbICNLjpGDhgkDRsnCxspDx4tFiUyDBYhKCMhQDEjKSMfFRwkGycxDxokEhckJhspQCArTCErUyEpXCgsRiQsKxwoGBsoDxsqCxwqEiAwDx4uDR0sDBwrDBwrDBwrDB0tDB0tECAwGys7Dh8vDB0tCxwsDR4uDh8vDR8uDR8uDx8wEB8wEyEwFSIyFiEuGCIvFiEwEyAwESEwDB0sGyw8HCw8DBwsDx8wDh0uDR0tDB0tCRspCRspCxwsCxwsCxwsCxwsCxwsDBwsDR0tDBwsFyg4DyAwDxwsHCEsMzEuVUIznHxR6sKEsIdWRzwuNTk6Hiw4HTNFIj1NHjZFESQxEiAqDxwmExwsExorExorFh4uFh4tLjhIY3KDqbrIs8TSjaCyUWh1NElTQlBcV19sU1JfPjdAPD5CNEFGJTlAEyQyERwrDhYhFB4pGyc0GSxDMkNaITVFEyQzBxYkEx4pGiAoICgvKDM7KT9ITGh3NFBaKD9JPllnXnqHgp2pqL7NeZCfQV9pLEVQJDRCCxwsBhcmCRckDRgkFh0mFxwkGR4lIiw0ER0mDxkmFB0rHyAtMiYyLxwnOiMsMx8oOC45MjNAERonDhwqDx0tLjdIEB0tCxsqDBwrECEwITNBDB0tDh8vDR4uDR4uDh8vECExFCU1DR4uDR4uESIyFiY2EiAwFSEwGSIvGCAuNzIzNTI1GiEtGiIvFiEwEyEyDx4uDR0tDh4uESExECAwDR0tCxwsHi4+IDFBDB0tDB0tCxwsCxwsDB0tDh8vDB0tChwsFSc2DyEwDxwsHyUrPDcxb1Q358KC///K0qdqTjwsKywsJC86JTlHECQyFCY0CxwrDBkoDhopDRclDBMiDhYkITE9OEtXPlJgc4eXma6/eI2aZHiGWGx7MUROO0BMXEtViFthf09VVUBGOz9JITM9Hy88EBklDBUdHCk2HCk4MEJYM0RbFSU2DR4tEyQzEhwlKyQfSjclSzkpNzg6PVBeLUFMFzA1QmJtMk9YNE9UOldecomTPVtjKERNGSg0JDRCIDI/CRcjEBslFBsjHyQoLC0xHSElFx4lGyIuEhooExkmFxklHBonIB0qFRYhRUxZVWFuCRckDRwrDBsrDBwqDBwrDR0sDR0sDh8tFCUzFSU1DR0tDR8vDR4uChsrHC09KzxMChsrDh8vESEzFiM0FyIxHiQyJCYxHSErbVJBYEs+HiIsJCYvGyEuGiMzFCIyECAwDx8vDx8vDx8vESIyECExHi8/ITJCDyAwDB0tDR4uDh8vCxwsDh8vEiMzESMzEiQ0CxwrEiEvHiQrNC8sdVxA8Lx32rFxfF88QjcsKSksFB8qEyIxFycyEiEuCRYmER4vGCQ1EBopEBgmCxQgFiQsJjpDTGBtgJOhOlRfMEhTOE5aQlhmJzpFQkdRWDY+zYiDxIB+Wj1GNTlEHjA8KDE6IiMnGiAlGiYyESIvKjxLLT9OFSc2Fyw7Fyo7GCQuKiAauZlp0a94NiYeEBskFys2FSs0NllhPlhiDB4lHTtBbYWPXn6FME5VFCIsMkBNLz5MBBEeFx8oJygoPTo3LiojMi0nLCopIiQqFBsmDxkkDhglERkmERkmERonERwpDhwpChonChsoDBwqDR0sEiIxDh4tDx8uDR0sDx8uFiY1DBwsDh8vDyAwDh8vDyAwDh8vDyAwECAwEyEwFSEwICUxKSoyMjA1JyUql2dGgFxDJyYsNjM1MjI3IiYwFyAwFCExECEvDh8uDh4uEyQ0FCY2DyAvFyg4DyAwDR4uDyAwDyAwDB0tDR4uDx8vDh8wDyAwDR8tHi88FyErKCorRz0wbFg9WEYwRDcsMC4sHiIpEhwpDRspDhwpFyUzHSk4GiQ0ERgpExkoERkmDhciGCUtLENKaICKaX2KJj5HER4qRldmMkdUJDA+Ki82OCMpaTk6ek1QVktUKDQ9IzE7QDUwYUs2PjQsGiEmDx8oFCYzJztIL0ZUIDRFEyQ0FycyLSwrfWVJjW1HLiQeChYgFik4DRwtKUFOS2ZzECAuL0dSOVNgMk1YGC84GSYwBhIfBhMhGCMtKi4xNSwmaFE7pYdealE3RTgrLispGyAnDxokCxgmDRknDRknDBonDhwoDx0qCxsoCxsoDBwpCxspDx8uEyMyDx8uDh4uDx8vESEwDx8uECAwESExESIyECExDh8vESExFCIzGyQzICYxJycxPjg7PTM0PS4tuYJToXFIOi4vOjAvb2FYNDM1HiQwGyYyEiEwEyMzECAwDx8vDh4uDh8vECAwDx8vESExECExDh8vDyAwDB0tCxwsDB0tDB0uDyAwDh8uEx8sHiUtKyorLSonMi4rLSsrICMrFR4qEh4uDRkoCxgnERorGR4tJCczIiItGhkjFhkjFBcjGiUvGSs2OE1bOUxaMEJPCxMhS1tqIjA7EBUhHSIqLCsvPjg9VU1XPUNNHy04JSoxZ1A78NenbVtBGyAhESEoIjZCGCs3ITZBJDpGHzJBDyAvIzE2QUI9PDY0JCowJDRALEBPFCM1EiEwNUhWKTpLNUhXIDI/HCw4GCYyCxckFCApHyozHycxICMmOiwhvJhp//fNzq+BZk0yPTIrHiEmERskDhkkDBonDBomDBknDhspEB4rDBwpCRkmDBwpGys6Dh4tECAvDx8uDh4uEiIyITBAECAwESExESExECExDyAwFCU1FSMzFyMzHSMyMjA3OjQ0Ny8vTDs1XDww2KtnyJZbWD00VEM8MysqOjY1LzA3GyMvGCQyFCQ0ECAwEyMzFiY2DR0tECAwDx8vDR0tDB0tDR4uDh4uDR4uDB0tDB0tDB0tDR4uDB0tECAvFiEuHSQtHiMrHCIpGR4pFR4sDx4uCxspHik7Iys+EhYlGxkmJBskNCUrRTczMCgpHRslERYiHyo3HSk6LDhIJTJCDRMhJjE9CxMeDBAbExokICcvMztELDhDGCYxGiczHh8nSzwwf2ZHSjwtHSMnFSctGiw3EiMuFSYyGiw5IzhJIjdIGC07Hy85Hys2KDZGRVdmRVdnIzRHDRopFiQxKzlHFCIvERsmCRQdEx4oHigyHiozER0oEBkkISMnOi4jmn1S/++/+9iffF8/OzEnHyImEhskChYiBhQgChklDBonDRsoDRwpCxsoKDhHKTlIDR0sECAvDx8uDx8uEB8vESEwECAwEyMzESExESEyEiIyECExEyQ2FyQ0HSQ0IiYyJSIoVkdBYElAaEw9f1Y77c2I5L9+e1Q8aVBAXEpATkNAJycuJCgyGiQwFSMyEiIyDx8vECAwECAwCxsrBhYlHy8+NEVUCRkpFSU1ECAwDR0tECAwDR8tDB4tDyAwECExEyIxGSY1ER4sER4rFCIwCxwpDR4tCRcmKTRHMzhNGBYkLiApPiInTyUkZT8xRy8nNy0uJigwGh8rDBQhExsqExsqERglDxUjDhIeDxMeDRMfGiQvHCs2HS46EiAsFyIuFRoiIiAiJSAfHSAkFSIrFyozDR0pDR0pFyk2FCY1IjZHIzhJGy8/DyEvFyk3NEVUUWNxRFVmGyk7Eh0rER0qERwlFR8pFx4lICYsIykvGyIrDRgjDBklExwnHCAmMy0mTTopknJKw5xpYk04LCglIycuDxkjJzZEOUtZDhwqDBonDRwpDBwpDBwpFCQyESEwChspDx8tDx4uESAwEiAvDBoqDx8vESExECAwEyMzEiIyEiIyFCIzHCQ0HyQwQTo7gG1iSzguimxbkGVPpnhI+uGf9tmSmms8jmROgmVTcl5NZlhOJSYtICYyFyMxEyAxFCMzEiIyDh4uJDREIDA/Dh4tFSY2DB0sFSQ0ESExDR4uDh4uDR8tDB0tESIyCxwsLT5OP09fCxwrECAvFic1DB4sCxwrDhwsDRgpFRgnJx8qPyMoazQs0XZWvWZJVSslMiAiJyMrIyQwHyQwFxwoERYiDhMgERcjERUgERUgFBsmEhwnFCEsFiUyFSIvEBslDRUeDxUcExwlER4rER4rEB4pECIxEyUzFCY0EiUyFCUzGCo7HTJCFio6GSs6MEJRSVxpXW57FyY0DholEh0lHyUrMDI0QT88OTQuLCopHCAmFB0lDxslEBsmFx8mJSQjNS4nPDEmPDImMSwnIyMlGCEoDBgjKjpHTF5tGCc2DRsoDx0qDhwpDRwpDBwpDh0qDx8sDh4rEyIxEyIzGiQxcGtnLTM8Dx8vEyMyFSU1EyMzFSU1GiU1ISczKCcxQTg2cFlMVzovbUY2voxn7sN5+Oet9+Of675yuodlZD0tblREWElAKikvJikzHSUxGCMyFiMzFyMzEiAuJzZEIzNBDBkpDx8uDx8uDx8uECAvEiEwDx0sECAuDh4uDx8vCxwsFCQ0GSk5DR0tDR0tDh4uDh4uDBwsDBwsERssGhooKx8qSCYnqmBJ/+a28qR2aiwjOCElIBkhFRUhFxklHB8nHyEpHSAoGRwjGBwjGh0iGR0jEhcgFBslHCcxHio2ERsmCxQdDRUgGig3ITVEGy07GSc2Fyc3NkZWGCg3Dh4rEB0qEyExITRDIjhKHS9BIjNCITFAIC88GSYvHSYtJysvNTIvSEA2cV5LZk85SjwvMS4sGiAmER0nGCYyFB4nGB0lISImJSQlJyYnICInGyAoFB4nDhsoCxklDh0rEiAuDhwpDRsoEyEtDx4rEB8sER8sEh8sDhspLz1MGik4HCUyWFNQKy42GSMwGiUyGCMxFyIwGyUzHyUzJSUwMCotPy8pWDwviWNDt4ZR4q1f+NaE/Pnc+/fX+NuM4LVtsYlXeVs9UjwyPjMwLCkwIyYwHiYyGyUyGCIwGSMxFyAuGCAvLDdFFyIzEx8vEyIvFSAuHSEtNDI4GR8qFSAuEB8vDh4uDBwsChoqDR0tDR0tDBwsDBwsCxsrDBwsEBorMjFAOCs1RCQlxWxS/613sGBAWSQeOCAhJBkhLB8hNSIhKRwfGhgfHiEjLS0qOjYuQDwyLy4oIyMlHSAoIyo2JjA8HCgyFiAqHSYyIS08Lz5NKjhIIC09DhssJjNEEiAxCBYkDBUiFBwsHi09IzJCHyk2HCUyGyYyHCcxGyQsGiAnIyQmOC8nfmVI4cah0rSLak80QjkwIyUpGCMtFSMwDhsoGic0FiArISozFx8oFB4nDhokDBgjDhspDhonEiAtFCIvDBonDx0qDhwpDx0qFyItGSMuHCMwGiMvGCItGSMuHSUxHCErICUxHCMtJCcvLCszMC02JykzKy41W0s/kmJBv3pF5ZJP9bJo+tKT+eax+/vY/v/3/v/5+vna+eKm/c6A+qxV5ZJKv3hDiVo7TT02IykzJCo0LCszJygwHSMuGyIvMjhEICQwHyUzHSQwISMtVUpFh3JkS0BBHh8sFyIvECAvDx8uDh4tDB0tDB0tDR0tDR0tESExCxsqERwrJSg3JyArNx8lhEMzmk07XycgSCMiMCEnMCUpYDQnk1M3ZDkrKCEhKCYlPjUsWkYyY1I5SkEuPzkxMzQ1NjtDLzg/LDU/KjA6NzhFOzlGQzlJQDlILzA+ESAvEB8uEx8tFhwpHRwlIh0mLCs3LiozKiUrGxojEhknDRclDRYhExoiJCUlPzUsnX1U//rT++vDimlESDktKisuGSIsCxgkDB0qJTZEEyIuJTVCEB4qCholGis3Hi08ChgmDhwpEB4rER8sEyIvER8tGiMuJCozIykyIicxIygwJikxJScuJiguJCUtJCQrOTAtWz81XkM6Qzc3KysxHiQwHiUvJigvNCwtRjMsZEIvkF07v4VU25xa68GC+vrg+fXV67582ZxauH5Nj2E9Y0Y0QjMvLysuIiYwHCQxHSUxLCwyRzk4VT85SzcyLyYqJiEnLSguJyUtOzQ0gGxhl31saFhRKCUqIiMsGB8qDhspEB8vDR4uDB0tDR0sDR0sEiIxDR0sEiExFB4uGRoqKR4pMR4kNx4iOyEkOCcuJCErKyEjeEUws2tGeUYwMSUiOzIqZEcvsYxlwaN8gWlMTkM1LCsqGiEpFSEpKzdBOkJOSEdSWE1YVDI+TDI+TEFOEiIvDhwnFRsmHhojKRwgOSEiTS8rRCclMB4eIRsiFRYiEBcmEBgkEx0kISQmQTYublQ31rSE+NKgfWFAQzcqJSgpExwlDRolChomCBchCxslDBwoDBwqCBgnKTtJMD9OCRckDx0qDx0pDx0qFSEsMjU6LzE2GyAqFx4oHB8qHyIpLCouLiosKyMnTDUsiFY6k1s/YEI1LiktHiMrJCUwJycxJygyJigxJikyKSgwRDs9bVZPXzkouYJV66ta8tic8M+N661grn5YVzotRjYyNC4yKiwyJykyJCkzJSk0JSozISYvHCEtLCgtWz41lGRKhmlZcVhPW0U+W0U9hGxdl3xsdGBWRzs5WUlEW0xGOzg7FCAwDx8uDR0sDBwsDBwsCxsrDh4uECAvDx0tERssFxonIBwnIxsnHRgjGBckGRwnHxsiRi4lZTwsRS4lMiooRzgtf1k27tWj//jJqYhkWUw7ODgzISwzJDNALj1MRUpXXlBbgUxXvlpgpExTa0JKJzlHGik2ERIdIhgfMh4eeTon2oZitGJJTCIdMB4kGxYiERckDxgkERoiGyAmMi0sSz0xbFU7k3lXVEIxNzApHiEnERojCxgjDBkmCxwmChslDhsoFCEvEBwsCxkpCBgnERwrEBwpEBsnGyMsSUZFODU4Fx0oGR4qJCQqLCgqSDk1QSkgXj0so2tDuXREcUgyLCUmJiInPi0tRjQ0OC8zJikxHSYzHSY1ICk1Jyo1OTU5TT89eVlHj2JJrnZC88WB8cJ5pnNEkmlQgGFNPzQwLy8zKi43Hyg2HCY0HSYzJSk0ODA1RzU1QS8xKiUrOCsqmXtnx6iPsJF5kG9dlXlppo5/i3RogWZajHNjoYd0XU9KEx8tEiIyDBwrDx8uDx8uDRwtDR0tDB0sDBwrESAvEBwqEhkoERknGCEwLjZGFyEuFBsmGhskIR4jIyEkLCYlSDctfFg56seR8NKejGpHVUY1OTk1Jzc/JjhGMD1KPjxHWzlEs1Zd/8y47o6JfDQ4L0FULD5PFhklKR4mRi0xolAx/9mv65NvZiQaNh8jHxgkFBglHScxDxkiFRwkISIoLCoqNi8qNC0mMS0qIyIlFh0lEBwmEh8rDRsoESMuCRsmEB0pJjJADhgnEyEwGio6DxspER0pERomPTs6S0RAFBomHCAqKScsMykoUT00mnpopHVL0pBTpm5BUTovQC4sZTwxZT0zRTExISQtGiY2GCg6FSQ0GiY3Hyk5Iyk2JCcySj07Yk1CTjYufFM46qli46Zfd084UDkwYUxCRDw5IycxIis6MDdCICw5EiIzEyE0EyEzJCY0SDQ0cEQ5az8zYUM4gGFRsZF6zrehnH9sjW9gfWJVp417inVofmthPzg6FSAwDx8vDBwsECEwESIzCxsrDB0rCx0rCxsqDR0sCxsqDxsrDBgpEiAwJDFBCxgkDhkmDRckHCUwGx8oJSMmPzQvWkEvsYxqoX5aYkgvRzovMjMzKDlCJzpIMD9MNDE/Tyw4oFRZ/5mV4nZ2cDIzIDVFIzdFHicyJx0kPiQoeTwn7IJOzmhFUyIdMh4iGxYhEBYjEx0nChQeDxojFh0kGRwkHR8kHyEnGxwlFRojDxokDRomDx4rDRwpCRsnChsoDRopDBgnEBooGSczJzdEDhooEB0rJiwzW1BKKikvGx4nKyUmY1JIfGRhoYBh17qKxp51pX9lcEk4fkkzg0w4XUM/IicyEB4tEiExFCU2FSY3FCU1Fic3Gig3HSc1MjI8OTQ5PjY1jXRcV0A31oRDzH9AUTozRjg1LSowNzU7KS44FCMyLDVAHSs5ECE0EyM2EyQ2EiQ3EiAyICQvTDMye0c4ilxKi2tbg2RUt52J0Lumlnpnd1xNhW9jTUA/JSUuFSAuDR0tDx8vEyQ2PVdtL0pdChsrDR8tCRkoChopChopDBsrDBoqChcnBxQjDRspDBknCxcmDRkmEBkmGx0oKCcqOjEsSjsuUD8vRjovLysqHiEoFiAsFCQyJzRBIyEuRzI8ckBFzFJcq0VMUiswIzdBLj1CMDMvNS0pPisoSSUdgkExcDktORwdKBokFxUjDxYjFyEtFiEsFyIsEh0mDxcgEBchERYhDhUfFB8pDRsnCxglChYkFSQxECAsCRkmDhooDxspEBwqDxwoER4rGyQtKzI5TERDa1ZNJSImNCwqV0A0ZEIusJV23sOXsIttk2RQo25VkFU3YkAzKigvISk3IzBBFyY2EyMyEyQ0FSY4Fyk6EiQ1EiEzGSY0JS06JCo4MTM7UEQ/NS8vunA7rmM0NS0vNjA0NTU9Jiw4Hik2GCc3ECI0EyM1FSU4EyQ2EyU2EyQ2FiU1GiQzGiEvKiUsd1VHq4h5rJSHlXRgpohxuJ6GrZJ9imxcXEdAKiUrGyEuEB4uDR4tDyAxOlBlMUlcChopDx4tGis5Dh4uCRkpDhsrDhsrCxgoDRkpDRoqDhoqDBgnCxclDRgmERolGR8nIiMmKCgoMS8uLCotHR8mExolDhcjFR4uFh0uGRooLiQvTDM8XS83VjA3RjlFKTxASlBGvayNc2FJMCYmMiAjLBgcKhgeJhkhGRUhERUjDBUiERwnHys3DxwlDRojChUhDBUhDBYjCxcjChgjCxkmDBgoDBgoChckCxklEBwqDhooDhooDhonEBsnDhonFB4pMjEzcllLZUxCPzQtSDYsaEUtvKBr2L6QimlXpndiyYtmoXVdNCkmISUvIic0GSQzFCU1FSQ1FiY1GCk6DyE1DCAyKj1PN0hbKDhIFiY2ESAzGiQ1Jik1Jyg0mlg1j1ExJScyKyw2JSw6HCk4FSU2FiY2EyQ1FSY3Gy1AEiQ4EyU4EiQ1EiMzFyQzHSIvTkRDcV9SlX5zrZGEnnpolnNhf11J0LaZw6aJhWNQUDo1KicwHyYyEB8tCx0qCxwrCxwqCxwqCRgnDR4sDBwsDBwsDRwrChcnCxgoDBgoDRkpDBgoCxcnCxcnChcnDRgkEBolEhslFh4nGB0lFhwmFBomFBglFBonDRYmDRQlEhooLjM/S0pZPztIPT5LNTtIIzhASVRMxbeXd25ZMDhAJCg0HyMvICMxICc1HSQxEBgjDhgiCxYhER0pER0pCBQhCBUiCBUiCRckCRclChkmChgmDBgnDBgoER0sDhoqDRgoDRkpDxspDhooEBwoFiAsFRomPTUxh2VOcVFBQTApYkApxZxcuJFiimdWgWBUq3xogmRUh3duOTQ3GiAuGCY2EyQ0EyY1Fic2FSY2BhosNEBSn4ud0LnL1b/S0MLSvcPOjZ6uR1hpJzE/ERwsbkUybUY0ICY0JCs4GSk4Fig4FSY2FCU1EyQ1EiU1EiU3EyY4ESU2ECU2ESMyEiM0GSMxWlBNiHRoc19VcVpNjW9ftpeHmnNfaks4ooFo37aReFRDLSIpLCkvGiAuEh4sESAtEiAvDRwrDhwrDBwsDR0uCBgnCxsqCxgoDBgmDhopDRkpDRkpDBgoCxcnCxcnChYkDBgkCxckIy88FiEtEBYiIxonKhkmHxYlEBUjDBcmGSk2LDpJJzJDJzJCIi4+KDVFIj1NJT9HKDk3Kjg7JzpHJDdHJTpJKkBOOFFdKjxHFCIrCxYgDBciDhomDRklCRUiCxonDBsoBxYjCBckCRYmDxwsEBwsChYmEBwsDxsqCxcmDRknDx4pEBwoGyArGR4lKCMnXkU4iF9HTzQrYj8q051YgFkzOx8VfUQpillEdWRgLigtJicvGyQvFiY0FSc2Fic3Fig3DCAwFCg4dXqI2qy55XiI2lxr11Vi3Wlz5JKc8cnR3bvIx7fDfIKQUEBCPTU3FyY2Hy07GSo6Fic5FSY3FCU3EyQ2EiU0EyU1ECQ1EyUyJCszEiExDyIzFCQ0ICc0MzQ6OzY6PDI1bFZJjnVnlXFhbUI0Oygkg1tBxYRQVDMoNSgqKSYuHCArGyEsGR4pGB4sFSExDBoqESIxGSk4CRgnDBkpDBgoDBgoDBgoDhoqCxcnDBgnCxclDxsnDhomCRUhDxsoDhomFxgjPBwkUCAnNxwnFRQiCxUjEiAtJjZFSVlpUmFxSllqRldnFjA/FzNBJUNPI0FMIj5JJkJNJkJNLUlUL0xUJD5GGSw2DxwnDxkjDBYiChYiChcjChomECIvCRooCRcnCxgoDBkpDBkpCxkoCBkmEB8sDBglDRsmDRkkGiIqKiUpXEtFWT41dlI9dlA9dEkt1JVOgFUwQCskf0gwaj8wIyIpOzxGICg2EyAuEyUzGCs6FCY2DBwuCR0uN0RTqoCQ75ej2lxh5E9S5z1A3TQ36js53igr00xY0ml513qI3ZmlxXeIjFhsOTNGESQzFic5GCk7FSY4EyY3EyU2EiU1EiU1EiMzS0hGr6CMREJEFCQ0ECIyEiIzEyExGCIuJicwY1RNgWlaUkE6YDotbD0tLB4dc0ovxoFIVzYpMSYqKyYsNS0wW0tHIR4mHSMxDhooFyczJTZCBxckCxsqCxgpCxgpCxgoChgmDRsoCxkmBxYjGys4ITE/XG18EB4rCRQhGBklNxokYzc+VD1GGxwoGSczHzA+Rlloe42gfI2gYXSINkpZRFptKkRSHDhCHjpDJkNMKkhQJEJJHDlAHTg/Hzg/Gis1DxolDRYhDRcjDBcjDRklCRciFCQyDh4tCxgoDxssChcnCxgoCxkoDh8sDx4rDxomFh8pGCAqHR4kXEpDo4Nzr4hwimBGh1Qz1ZRKhVg3Ri4pg0wyVzgtFB0qGSIvGCU1EyMyECMvFyk4CxwsHi8+WWt2oKCp3Ke15mt23kA/8UM/0zE0nhEXsRYc4jU24DM34Cwy1T1H0DdByygvzzlC1U1eznKJlXeIMD9PECM2GSk7FCY4EyY3EyY2EiU0ECExTElIrJyJQEBBEyM0ECIyECIyECIyEiIxFiIxMDA3T0dEKyguHyApWDUsekQwOygnilY0yYNHVDMpRzAthWhYoYNwY1BHIyAnHCAsEhwoDhonCxooDBwrDhkrDBcpCxcoCxknDRsoDx0rDRwpCRglEiAvKjlKDxoqDBUkDxUkIRspMSEuKCQyFyQzL0VUOFBfM0xdZ4CUU2t9L0ZVLkVTaoSbV3CCL0hVHThFIDxHHzlFITtGHDM9ESYvFCUvDhgkFB0oKjRADhgjDRgiCxYjDhspCxonCRcmCxgoCxgnCxgoCBooChopDRspDhklFh0nGhwlGx0jNy0tgWVWrot1uZR7r3tW05BGiFYxRy4pgEw1VDsyFyAqGyMvFCIxECExEiMzFSc1CRopSFRiw8TP787V6aew1ouV2kFB+EA0zTEwaAIIkQ0SzyEl4Do+10hOuhAYsBQcuBUdwh4mxBgfwiYwyEpa43iNuYCWMztMDiQ1GCs8FCg5EiU2EyY3GCs8EiEzJSs2ESExDiIzECI0ECIzEiU2ECMyDyAwFCIyGiIwGR8tHiIuGh8rWjcteUMuUTQqoWQ5yoVKe1I+l3Viq4lzgWZYOi4tIh4kICEpGR0qDxooEh8sDRgqDRgqDBcoDBgoCRYmDBsqDRwpChYkDhcpCREkEBYpDhYnGSQzFiEvGCU0HjFCEy0+KUNXQlhuTmV7S2R7K0VVITlGL0ZVOVRlYn2TaoObVWt/O1ZiITlHGyo3FiYwDBsmDhklDRYmEx0qHCYyEh0pIzA6FyMwDxspEB4rChcnCxgoDRgoCxgoCRkoDRsqDhgnODM2UkI+Wkc+VUM+WEE6kGxasIx1u41u3JpdrnFDdFNFlmhPbkw+HSMpHiQuFCAvDyEwECAxFSY1CxwuWWZz1cDPzIGU0V1w36Ou5YiK7zQv3Dc0YQYKewkP0SMk7DAx1iEopQsTkQYPqA4YtxQewRggzigt1nZ8ymZxuCo7yFdrq15uMC0/CB0zECE1FSc4FSg5Fig4ESM2ESQ1DyIyFik6EyY3DyEzESI0DiEwDh8vDh8vEB8vEB4uFCAvHCQvJCQsflJAlWRKg1tKxINRz5Zim3Jeq4dwjm1bWEE6V0ZAZ1RLTUA/NDA1ERspDhopDBgoCxcnCxcnCxgoCRgoDRsoFCAuDxcqFBsvERksEx0uExwrCRckEyUyJDdHM0hbcIabXneNNE5kGTBAFSw7HThGN1JiEio3MExbUWx/gJStZ36QLUlVHC87GSo1CxwqDhsoGic2EBsqDRgmER0qIS04HCc0CRUjDBgnCxYoDBgpDRoqCxgoDRoqDxwsEBkmQzY2oH9upIRwiGpckHJjrYZvtI510Zxtz5psjGJNsIxyxp+GeGBVIiEnGCEwEyExDyAwFCU1DR4uNUVU26m22F1vwDhGyWV210hU6Soo7Dk4iBAVbwcL3Scr5ysuxx0kmQoTlwkTwBklzh8o0SApzyMq1k9S00RFzD9DvSkypx4qsT9OqGV4Zmt8LUNTCx4wFSU5FCQ2EiM0EiM0ESI0EyU3EyQ2ESI0DyAyECExEiMzDh4uDx8vFiY2ECAvFyMvJCMrdlxRxZ2ErolykWRNzpxzyJZuq4dvrYlymHtpiW5fooNxnoBvRjo6EBomDhspDRgoDhoqCxcnDBkqCRgpGSY0HSc3ERwsFB8vDxsrEBwsFCAwGSo4HS47GSw6PlJnZnyRO1ZqHDlLHTRCGS8+HDdHL0taID1IHDhDMUxbWHOGgJ2wbImdZn2QIzlHLUVSKjxJEiAsDhsoDxspDBgmCxckChYlDBkoCxcoCxYoDBgqChopCRopDBkpDhsrEhspKiUqg2hcq4l2t5aCqYt4lmZJ06N80JBar35fuJB1v5qCm3poXUtHGx8oFSIvECAwDyAwFyg4BBcne32N6HiH1EhTyTY+zy444iwx0yYovB8kYQIHpBgb3ycpuBceiAQMoA0XyyUu1SQs0yMrzB0kyhQbxB0hyTw9zmZpymhw0pWd17i/7uTp9fT54u/1k6OtGy9CEyU3FCU3EyM2ESI0ESI0ESI0ESI0ECEyECExECEyDx8vEiIyGyo5ESEwESAtGx4oX0tFoX5rvpuEvJV8rn5hw4JRyZt7jWJMp4ZxtpWCoIBufmNWLicsEBspDBspDRkpER0sChYmEx8wESAwChsqChgoCxgoCxgoDBkpDRgpFCMzGTA+DyEuSF1uYnmPMUpdGDNEKEVUFy07EiU0ESc1Eio3GjhGL1JiKUhXHDVCLklVSWl2cI6daISTOlZhK0NNHzU+FSQxCxclDxspEyAuFyQ0CxwqDB0sDxsrDBgpChopChopDBkpDhsrFx8tIh8nXUlFhGZZi2hVwp+HvJBu1KZ8y5hwvZV8p4Bpj2ZSeFxSLSktHSQuEiEtDyEwECIwESIwDCIvoHiK0kZWyycuzyMn4Ccowh4fsBkcfxAVXQUJthofthcckQYPqREZyRwjyx8jyh0hwxIawB4kvzA4xWJr3LW57eru8PL38///5PD02eXs0t3m0+Hs7/7/eIqYCR0uFyg6EyQ2EiM1ESM0ESQ1ECM0FSU3EyM0DR8uDh8wDh8vDR0sDx8uER8tHiIuNi0vdlxPh2NQs4luzaeKtoZmxJd2q4RrwJ6HhWNRgmVYVEM/GxwjERspDRoqDRoqEBwsDBgoCxgoCxkoDh4tCxsqChkoCRkoCBknCRglDRwrEiQzIjZIRV5wQlhrGjA+KUJOKD5NEic2FCY1ESQzECUzGC48ITtHKkdTHzVCGjE8FzM+L05YWXaCXnuLMUpWGi86EiItDBgmDhooESAuIC8+Cx0rDB4sChspCRopChgoCxkpDBkpDBoqFiAvJSQuMyYmaE1Cqod0dks0roFg7tGy1rCOfU41km5Zk3FfOysoKSowGiQuECEvECIwFic1DB8sIDA/vWV1xSMrvRcXyiEhxiMmjA8SkxYaRgIFaQsQqxwgoBAZrA8Zxx0juxofrQwToxAXyISI6Nba7uvw8/r/9f7/7vP26O3x3+Tn2OLlyNjhwdLescfVw9vq1OTtLj9OEiM0FSY3EyU1EiM1ECI0ECM0ECEzECExDyEwDiAuDyEvECAvDx8uER8sHiItMCkuNyclkHFhnXZedkoz0a+V686ynnhjZ0EvropyZUtAKyAiHyErDhomDx0sDhsrDBgoDBgoDBgoChgnDh4tCxsqChkoChopCBooBxckHCs6JThGM09fKEpbEys6Fyo1HTI+Fyk4FSc2CRkpDiAvFyw7HTM9HTI9FSgzFyg0IjlETXJ8KEVPME9ZZYiWR2FvFy05Dh4rCxkmDxspDhwpDRsoDR0sChspCRspCRooCRopCxopDxwsDhwsExwrIR8nXUhCjWxbi2tYvJ+JxY1iz5hso3dXuZeDqol1hmVTdFtPLy0vGyUvEiIvDiEvEiMxCB4rQjhJxFhoxBwenw8RoRgbqB0icQsRYAkOQwAEfA4UnBUapBYcqxUbpg8TlgsSp0tR17K37u7w9Pz+7/T57fH17O3y7O/06+/z6O7x4ezwzd3ovtLercjVsc3b4fP6ZHN+Dx0tHSo5FiU1FCQ0ESEyDyAwECEyECExECExDh8vECIxDyAvDx4uFCIvHyMvOS4xeV5TeVpJoHxmwqGMqHtc055xw4xkv56Gj2xWiWpZX0pBHh4mERspEB4sDhsrCxgoCxgoDBkpChkpCBkoChspChopChonCBgnDRsqER0tESEwLUpYHT1OEy89FikzESMuDBwqChwpBBQkEyU0HzNBGS86IDZBHzI9ESEuEiQvLUhTKkRPIjlEJD5FPl9mM01YDiAsEiMwCxonDhooEyAuEiIxDBwrDBwrCxopDRsrDRoqDRoqDxwtFB0tNi4vjG1fpoVytpmFvY1pxHxKv5V3mXBXmHVfpod1q4p2jHBdWEtIGyArFCMwDiEvFiYzBiAuaTtOyjM+xxcWnRQXfA8UiRkgUgUOQgEKWwMMjBwhmi0yigwQiAoRnz9F2a6y9PL0+v//8vX58PH28fP47/L37O/06uzx6Ozx4evu1+br0ODo0+Lrwdfgs8rX0uj0w8/VKzM+JCo3Iio3HSc3FyU1GSo6ECExECEyESIyECExDh8vDyAwDx8vFSIyHSErXkxGnHtpsI95sI12oXpjmm1TyJ59zohWq4Jlu5mBsI12jXBgMCotEhsoDBonCxgoDRopDBkpCBcnChspDR8tChspCxsqFyc1CBUlCRYmCRcmFig2Fik4Gi9AEig3CxwpDBwmBxYjCxonCRkoEyQ0ECMyGiw2Gy84HTA7GCk1Dx8rESAtESQwHi86GCs0IDxFS252N09bDx4tEyQyDR0sChcnCRkoBhYlDhwtDhwtCxcoEB0uEB0tDBgpEBgoVkdGr497oIBslW5Y0phqtIlqropyoHtjoYBtel1RknFhqIp3cFxWHyQuEiIwECIwEyMxBB8ufjtI0CYrxBkarRkdbAoPYg8YPAELTQMQZgcRghMaegkOdxAWrXN88ent9v3/8vT57+/08PL48PP47/L37fD16+707O/06Ozx3+rr2ubp0+Do1eHpwc/cqr7Qq8fY4vL2SElRHxsmLC04Jik1ICk4Hi07EiIzECExECExECExDh8vECExECExFCIyIyUve2VZp4l0nHxphWNSpIFsmXRfsYluxJh0yZRrlGlTqYdyooRxTkRCDhYjEB0qDhsqEh8uCxgoHC07DiAuEiIxCxsqDBwrDBwrECAvCRgoCRcmDB0rChoqDiAvCxwrChopChglCBYjS1hkOElXCx4tFik4EiQuGCs1HzE9Fyc0Dx4oChgiDBsnEBwmEB4pGi46JTtHKT1JChopEyMyDR4sCRkoDR0rIzJCDRorDhssFyY3Dx4vChcnGig3HSg2MS42Tz49X0lEkl5Cr21GjWpYupV/oH5sYkg+SDk1YVFLWElDNzM4HCY0DyEwDyAwEyMzByEvgjVCzSAixBwdshogawcOWQ0WRw4ZVg4cZgcSdhcgkVBaxbO95O/05fDy6vDz8PD18fL37/L37vL37fD17fD17O/z6Oru3+Pn1N3fx9Xdv9DdtMfZqbzQma3CkqvCvsvVrq2vYVpfLiUuJR4mIyYxICg0GSY0ECAvIDFAEiMzDh4uDiAvECExEyEwISYyPjg8TD45X0xGUjs2ZEY8mnZgvJV5lmtUxHhBlFs9YEY9Tz84NDI2HSUwDhonCxglDRooDRoqFig2CxwrCBgnDBwrCxsqDR0sKjxKJjdGBxYlCRooCBgmCxgnDBknDhgmDRglBRIeLDlHPU5eCx4tEyY1Gyw2IDM+ITRAGik2GSczChYgDxkkDBQdCxQfER8qCBcjCRklDBonCRckCxsoCxsqECEvWGd2Dh4uDBsrKDhIESExDBkqGyg5HCc3FBsoJCIsNycnnFg3ZkIyi2ZVtpB6mXlnVUVAKCctKCoxIicxFSMwESExEiMzESIyEiMxDSIxgTJBwiAiwhoXpRcbbggTURchSCAsWA0aVgoVm4GQztjk1+bu3+vs6PDy6ezx7O7z8PH27e7z7fD16u/y6+/z4ejszNbfwM7btsnXprjJmaKzj5CihHiDhnV2lXlsak1Dv8jO6fb7vr3BgXt/SUZOIyQuIyk0FyExEiExECEwECAwDh8vDyExECAxEyEvGSEvIiYyIyQtKSQoX0lCn3xouJN7kWpUiFAxt2k3PCUfLScnGh0nHycxGyYxEh8sDBkpDRsrCBooDB4sChspDBsrChoqCBkpEyQ0Gyw8CBooBxknEB0qEhgkHhwkJR8lHR0mDxgkBxQiBxUkDR8tCx8uFScxKDpGIDQ9ECErDxsnFB4pGCIsDRUgDBckDxspDBkmCxglCxkmChkmCxsoDBwrCxwrBxkoChsrDBsrCRkpCxsrDRwsDBsrDRspJSw4KCk0YTswlFc6LSIldVBFpXxogGRWMCwzHyQxGiIwFyQ0EiIyDyAvEiMzEyMzESMxFSQznjJAvBgZuBkajxEYeBIfPyIxRiArYhgpgW6CtsDSxMzW0tnf3uXp19/i2uLl5+vv7O/07u/06Ovu3+frx9Pds8PVoau7lZSfgm1wbkZBYiwiZygWfDYWqVws5ZVO36pknpR4jY2K1+bq7/v92eLlUlBXIyIsISY1GCIyESIxECEwDyAwECExDyAwDyAxFSMzFSIzGyQzJCYxOC4wjGtdsolxg1hESSggvnM8c0QsMScoISIqERsnHy44EiEuChooDR0sChwqChwqChsqChkoChoqCBkpCBkpCBkpCBooCBkoEBsoHR4nOS8xPS8uLiMlFxojCxYjCxgmCxknDR0sESAsGyw4Fio1FCUwDBUiChQgEhwmEBokCxclDBgnCxcnCxgoCBcmCxwqChopCxsqChwqChsrChoqCxoqChsrChsrDBwsDh4tFB8vISYzKCQullY8aUM4Oy41TzIuWEVDNy0yGR8vFSIzESAxESExECAwECExECExEiIyECMzHyQzrjZCui8znREXfw8bbRoqVkJCiF1olHygn6/Lq7nLt8DPxtDZ0dnh09zi3eXq5Ovv4eft197kxtLdtsXVmaKyd3B8UCwsUSIXYicTgz0en1wxtnA724RG9qVd/MZ8/+CX+t6czq59p6ygosrS0OfsxMjNKSMtLCo2ISg3FSQzESExECExDyAwDh8vDyAwDyAwDR4uGyo4ISo4ICQvRTY1aU9EajcmVDYuk1o1sm0+OiYmJiQqGSEsDh0qChsqEiQyESMxBxknCx0rCx0rChwqCxsqKjxLHC08BxknChopCRkoFBwpJiQsOjY1OzMxKCMnGR8oCxUgDBYlChYkChkmChUeDBciEB8pDBcjCxUhCxUhCRUhChUiChYkChYkCxgnCRYmEyMyECMxDR0sDh4tChwqChsrChoqCxsrChsrDB0tDB0tDRwsFB0tHSAsPSoppGJAMCcrTjc3PzE0Fh0sGSEuEyExDyExDyAvECAwDR4tGis7FSY2EyMzDyU1Myg2tzI7q0RKegsUbxYqc0E/loB6pq/Om6vGj5+4n67CsLvLwszX2OLo1N3l2ePrzNfgs8TSqLjLjJKjbV5nTCYiOhELOhMMRhwWXygcgDgio1IuyoFO7bd5/t2e/eet/OSs+9+g/+Oc1cqnkbnAk6an1entjYqPJh0mJygzIyo4GCU1ECExDyExDh8wDh8wDyAwDh8vDyEyESExGSQzJCUuIyImXjktb0AwZj0r0odLWjUpKiUoGx8pEx4tDR0sCRspCx0rDyEvCRspCx0rCx0rDR4tJTZEFSUyCBckCRspChwqIis3LCw0KysxKSkxFxojDhYiDBYhDBUkCxYjChcjDRYfDRYfDRYeDRYfCRUeFCAsLTpHIjA+DhooDRspChglDBspTWBtIzVDCBgnDh8uChwqChwqCxwsCxwsCxwsDB0tDR0tJykwQzo6Ghwmb0Y1jFk8JiIqYj84KCYwGSQzEyAxESExECExDh8vDyAwDyAwESIyDyAwFSY0Dic2TDNAwC02ihkfZwwbh0FEm3NajpKjnLTTgZOwipqzl6W8rbrLxNDazNfhx9Hds8HQpLXIlaCvbF5jQRkWPBUORhwUVCYcZywfeDEhfjMhfTIfdiwediobkkQpyZBn+OjF//zc++av/t6V4MSTzcm4r49lkaeo1OPmoJ+kLiozJCcyGiQzFiQ0DyAxESIzESEyDR4wECEzHC0+DyAwFSMyKC45ISUsPiwphUs4XDstvHlBjVU1MiUmICIpFB4pEB4tGSs5DB4tESMxChwqChwqChwqBRYkBRYkBhckCxooChspDR8sIy04Ki05HiItGyArFh0pERolDhciDRUiDBYiDRYkDxghDxghDhcgDRcgCxciMj5LRVJdPEtXHCo4ESEuChgnDh4tHzE/Dh8uCRkoChopCx0rCx0rCxwsChsrDB0tDh8vDBopYVNOoYt7JR4gmWNBYkIzQSwuYj42FSAwGSU1ESAwDyAwDyAwDh8vDyAwDyAwECExEyU0FCQzABknVzFBrSArdgUPeiEtoGZVYEIypKGonbHRgpSyjp63mqi9qLXFrLrJqrjHobHCk6O1enaCUzAuShkPYicbdjAfiTUelzsgnz4hmz0ijzokfzUkdTIkdDQlczEigiwWtFg06L6Y//rL/+CY7seL3MCf/8J3qopld2lj2uPjW1hfJB8oISg2FiIyECAwECEzECEzDh8xDh8xDyAxDh4uECExGCY0HyQvKigsekQxVTAokFw1tXQ/PygjKikrGSIsEh4sEyQxDB4sChwqCx0rCx0rChwqLDxLEyQzBxkoCBkoCBkoCx0rGCMwHSYxGCEuDhklERwoEx0oDhkjDRYhDhkkDRYkDhghDhghDBQeDBQgCxgjLz5JQ1NcOkpYFiQzCxgmDBkpDBoqCRkoChopDyEuDB0rDB0sDB0tDR8tECIwDR4uDyAvDx4vIiQuMS0yOisosnhOPCwoWjYtSTQyEiEyFiQ1ECExDyAwDyAwDiAvDyAvEiMzEyQ0DB0tIC8+Sllpf0tbhAgQfQoWhDU8YUU6l2hCsYZyqr3bkqG/hpWzm6m+oa7BlqW7lKa6hpCfWkRGUR4TcSoZgzUgfjQfdzUidDkmdTwofT8pjUMomUAioUAgmT8khTcjejUlfDsniTggoz4X15hr//C79c+R6byK+rNq+bRwl2xNpKKdmIV2LyIpJygzJC08FyY2Dh8vDx8xDh8xDh8wDh8vDh8vECExEyMyHSUxHSEsXzovYzkrYkEsyI9PVzYrLyoqHyMsFB8sDh8sECEwDR8tDB4sCRspESMxZniHKj1LBRclCxwqCBooCBooCxkmGiYyICw6PkpYIjA9CBMgDhklFB8rDBgiCxckCxQeCxUeDRYeDRUfChUgEyAtJzdDGSk3FiMzDRopDBkpDBkpCxsqCRkoIjNCESIyCxwsCx0sDyEvEyUzDh8vDB0tDh8uFiIxGh0sYUI0sXtRLSAibj8wMioxFSU1ESIyESIyDh8vDh8vDiAvDyEwEiMzDB8vPUxcydHb7PL82c/ao299l1puXDZAf2FB8qVdoFUqrK6+qLzbgZGyjJy2gZGpjaC8cW98WS8mbCYTcTMgWDMlUTwzWUM8X0U9Ykc+Z0xDbVRMcF1YcV9YclVKhEkxo0gkpEYlhjkigjwmjkInp0IZ0oda+uWx/8+H/7Nm/KFT6ZhSe1xHsZV8bFNHJSArJSg2FyMzECExDyAxDh8xDh8wDR4uDh8vESIzEiEwIyozFR4qPSwpdUIwQykiwYhJdUoyOy8uKyouGSErDR4qEiQwDB4sCx4rCx0sCh0rECMxCx0rESMxECEvBxknCBkoCRcmDhooEh4sQ09cJTJABhIfFyQvKjdDBREeCxgiDBMfDRMfCRIbCxQeDhYhDBYkCxgmCRklDBwqDx4tDRoqDhsrChgoCRspChspCxwrCx0rDB4sDiAuDiAvJjRBRU5ZESExGCMxIiAqj2NHnGtIPSgmeEQ0HiEuEh8xDh8vDyAwECExDh8vDyEwESIyChsrKjpK0tzq7fP68PL28PT57e3zxsvana3FzZZq8I5DyXU2oYJ7rcTmlKTBgpKugJOtYF5sWSMXdDAbWDUpTT45YUY/dkM2gTwphTkkhjgjhzgkiDkkij0piko4i2JUhHRud2ZdjE0xs1Epm0QllEYmq1YwvFMl14tZz6Fx1Jtj3ZVW75RM1Y1Sg2JRsI9wQDM1JCUyGSQzEiExDyAyDyAyECEzDh8wDB0tDh8vDR8uGCUzFyEsMCopfkgyQicir3pDhls5OSosJiQnJCcvNz1ECRglCx0rDR8rCh0rDB4sChwqChwqEiQyDiAuCBgnCBgmDRonDBgmDRknChcjCxgnDBgmChYhCxgkEx8tDxolDRIfChEcHygyExsnCxQfDRckDhgnDRknChonCBgnChkpCxopChopCRooChwqCx0rCx0rDR8sCx0rNEBMW2Fpa2x1XGFqISk2OS4zonBJf1g9VjMub0AzFx4uFSAxDyAwECExDR4uDyAwEiMzEyQ2BhcoZHSE2eTv4OXr9fX5+Pb78vL14OTqucvhtqmr441J6JJMsW1Hopmmq73UlKnEcXB9ZicXazEgTDs2Zk1Efj0ufDAeai8iWjEsTzIxSjI1SDI0TTIyVjIvZC4ldS0chzsokmVWe3Jrbks5uFsrv10tt1kuzm05sVEoYhgLaCIUdysYoUAgrVUtZkY3nYRvl3RcHyArHSU1EyIyDiAyDyAyDh8xDyAxDR4uDB0tDB0tFCMzGiMvHyEmgUw0TS0ll2c7mGtAMSEjU0xJXlxeaWlrTlFUIS83CRwrDB4sCxwqCxwqDB4sDR8tCRspBxcmCBgnDRopEBwsER4uCRckDBkpDBclCxcjDBgkER0oEBokDRQfCxEdHycyFRwpDRYhEBsoDRgnDRgmCRYjHCs6EyQzESEwCBgnCBgoDB0tDh8vCx0rECEwDh8tKDNBX2Rta2xzY2RsICg0MiMlrntMZkYzXTEoYjsxEx0uEyAxECAwDh4uFiY2FCU1Dh8vECExDR0unai4ztnk3ePq7vL28PL27vD15enwtcPWpqzC1IZO/rJluHlQWR8VdV9jYU1TcTEhczcjUENBdk5CfjAcbCwhSjA0NC84LC04Kys7Kis6KSs6KSs6Kyw6MS06PzE5WTAsbicZhkUzgW5jZks/yGc01msz0W02hjkfeisakTUegTQeaToraVZOpJSOm2laXDcvJCYxHSQ0FSMzDh8yDyAyDh8xDh0wDR0tDx8vDh4uChoqJzA+JS04ckIxVzAoelM0r39MNCAfXVNSd3l/cnd/Xl5iHCgxCx8uFCU1HC09CRoqChsrCBkoEyUzFyk4BxknCBcnChcoCRYmCxkmDBgnCxckChYjEh4qEx0pCxQgDhUfDhUfChAcDhQiFh4qFyIvCxclDhgnBhIgMD1MFiY1BhYkCxsqCxsqCxwsDR4uDB0tESIyDyEvIS8+QkpWVltkPEJNJys3PSgjuopXVzsscDstUjQxFB0vEh8wDh4uDx4uEiIyECAwDR4uEiIyCBgol6CvwMnXxM7X2+Tq4efs4OXqzdXfl6jCoq3J0o5e77dxk0ksbCcWVRsNcSYRiD8oXExJhlREdioZVjAuNi45Kys4KCo5JCo5ISk6Hyk6Hyk6Hyk6Iik6Jik6KSs5Lyw5QTE4XicdhDslhm1gaEk6224y0WItlDQXlT8hbT4rZFZPjoaCtaCbtaWkVkBCJSEsICYzGCIxEyExDh8yDh8xDR4wDh0vDh4uDx8vDh4uCxoqIis4Jy43YTktXzMnY0Qvv49ZPCQhZVxbdHN0ZWVpZWZpKTQ9ChwrDR4uECExDBwtChsrCBooEyUyHS89BxknCBcmChcoCRknCxgmDhopDxwpChYjChYiDRYjDhYjDhQgDRQeDRMfDxUhDRUgDBUgDhgmDhclDRglCRYlBhYlCBgnDx8uDx4uDx8uHi49CxwqDR8tDR8uDB8uGik2JDA9ChglISEsUTYry6h5XkAzej4sQy0rFB0tER4uDR4uDB0tDB0tDh4uDh4uEiIyBxcnZnKBtcDTl6S4r7zMw87YvcfSmKa6jKPFoJin15JUyIZRhS0VgTYiiTUfoUkpYUtFj2JRgi8bTC8vLSw3Kyo3JCk5Hig5Gig4GSc4Fyg4Fyc4GCk6Gis7Gyg6ICg6Jik4LCo2OjA4XikijUAqcF9WfUkvqEkiaT0tZFdPkYmEnomCsKKihoaLc3+FLigwJik2HCY1FSMzESExDx8vDR0uDyAwDx8vDh4uDR0tCxwsDxwtExooJyguVjQqbj0vWDoowI5UTjMqNjM0QUBCZmFgLTM+HCo3EyQ0EiQyCRspCxwsCxwsCh0rCx0rBxknCBooCRgmCBkoCRknCxsoDBopER8sChUhDhciEBgkDRUgEBYjDhQgDRMfDhUgDhYhDRUgDhYjDBYiEiAsGSk3CBgnCRkoChopCBknCRooDh4tCxsqDB0rDR4uEiMzGSg1FCAtJCo0OzE0XUEx3sWXgl9Pg0IvSDEwFyAvEB4uDR0tDB0tDB0tECAwDx8vDh4uDx8vHyw8i5iwipu7gZOtj5+0jp62iZy6o6/KpG9a25ROn04tgDIciTQeukokb0IxfGRbjz0jWC8uMC05Kyw4Hig3Gig4Fyc4FiY2FiQ3Fyc5HSo7HSU2GiIzHSk6Gik5Gyg6Iig5LCo4OjA7ZSkei000Y1pSal5Wn4V4uJmLv7W1f32BfoeOSE9YX3J9IyEtHiY1FiMzECIyECAwDx8vChsrHS4+GSo6ChsrDR4uDB0tDBssGyU1ISYwcUw8fEUxTjElwZBVWz0wKyktHiMsIikxECAuEiU0Fic2EiQyDyEvDB0tChsrChwqCxwqCRspCBooBxkmCRkoCRkoCRkoBxYlCRUjCxUhDRYhEBgjDRUgDBQgDBUhDRUfDhcfDRYfDhYhDRYjDhgkDBsnCBklChonCRkoCRkoFyg3Gy07CBgnChopCxsqDiAvECIwHyo3GCEuT0tQmYF+h2RQ3cONhV9JpHVoi25rHyIxDx4vDyAwDR0tDR0tDR0tDyAwGSo6ESIxFSIyJCk7ZWuCjJiykZ+7l6C7pp6pkmFQvHE6045Tgi0ZfzUgoj4gqU0qY1ZRmllBaCwgNTE7Kys3Hig5GSc3Gik5Gyk6Fyc4Fic4HSg5Lys5Zk9JdFxOOjE6JCo6Gig4Gyg5Iig5KSo5PS83eTEgqG9XpXFbiE04Z05MbHeBeY2beYuVNj1KSl1sFx8uGCU1EiMzDyExDyAwDR4uDh8vDB0tDR4uDR4uDB0tDB0tCxwsGiU1GB8saEg7klQ5SCsiwpVcVTYoLysuIicyEyEtFyUyFSU1DB8sCx0rDiAuChwqChwqCRwqChwqCBooCBsoCRopDRkpDBkpCxgoEh8rChYiDBQgDBQhDBUgDRUgCxMeEhslERojDBUeDRYgDhUhDhUiDhYjCxciChkjCxolDBonBxckNUZWNEVUBBQjGCg3EyMyDB4tECIxHSg2HyczNDE5bFpam3dg2r6DhmBJnG1fXEZDGh4sER8wDR4uDR0tDR0tDR0tDx8vFSY2ECIxGSUyIyQvLCAmdlZOXEVIilZCllAuqVws8LJut2tBeygXejIcsEYifEQxiWtgjT4mQS8yLS04Iio4Gyg5Iio5JiY1JSQ0ISo7Gio6Jyo7Riwt7Nq76NCwSikpMyczKiw7HSg4HCc5ISk2JSo4TjIycDcsQyopMCgxNDA9Ky48epOhcYeUFyAwIzJCEyMzEiMzDyAwESIyFCU1DB0tDR4uDR4uDR4uDB0tDB0tDR4uCxwsEBssFRwqSzQumVY3Z0QuxppnXz4tPzY0JCgvFiMwFiQyFCMxDh8vDR8tCx0rCx0rCx0rDB4sCx0rCBooCRspEiIxDRkpDRoqDBkpER0pCRUhChQdCxUfDBYgDBQfDhUfDhUfDxYgDRYfDBIeDxUhDhYhDxYjCxgiChghCxgjCRomCBkkDB0rChooChoqFSc2ECIwCx4sESIwISo3Iik0LSszWkxMmXZf4MSLhmFMkmldUz8+HSEvEiAwDR4tDR0tDR0tDh4uDh4vDh8vEyIwHCMwJyQwSTczmnNcYzsrxXxE0YpR7KNh98B7ok0uey8agDEdpEMiakxCnmRPajAhMjA8Jyo4HSg4KS07MSUwXz83eFtNJCU0Ii09Lyg3dVFE//7jsI95cUM4iWNNPyUsLy47ICc5Gig5ICk5Jyo3KSs3Kyw4LCs2Kis5HSEyWXSDUm58Dx0sFCU0EiQ0ECExDyAwESIyECExDR4uDyAwDh8vDB0tDB0tDB0tCxwsCx0tEiAvFx8uRC0pomFCZEIvzZ5rcUw4Rzo2JCcuFCIvIzJBJzZFDR8tDR8sCx0rDB4sCx0rECIwChwqCRspCRkoChcnChcnDBoqCxkoBxUiChQgChQeCxUfDBYgDBQfDRMfDBIeDBQdDhcgGB8rDhQgEBgjDxckDRklChgkDBonDBomCxgkCxcmCRglDB0qDB4sBxknHTA+MUJQJi04Fh8rQkFJiXp6lnZh2b+KeFQ/pnhqiGxnJCUyEx4vDh4uDR0tDR0tDh4uDh4uDyAvFiAwHiMvJSEsXkY7spJ8lmVH/sR2+7lt/r9w7bRzlTsgfDIejjUdkkEka1ZOl1E4TC0tLy87KCk2Liw4OCUua0M67Ny3s5R3IxsnKzE+OyYssJN////mh1RCgE5D//jUo31mRCMmMC05Iik5HSc4ICY4ISk3ICg2Hig3HSk6FB8vO1ttOlprDx0tEyU2ESEzDyAwECExDyAwDyAwDh8vDR4uDR4uDB0tDB0tDB0tDB0tCxwsEiAvGCIvSzErikoyXz4u06d1fVdBQTQyJykvISgyLDNBJTJCDSAuDSAsDB4sChwqChwqCRspChwqCRspCxsqChgoCRYmCxgoCxgoCBYjCxUhCxUfCxUfDBUfDBMfCxMgCREdGiIsFB0mERojDhYhDhYhDhYhCxUhChYkCxglChckDBgkDhgnDxwqCxsqDR0sCxsqECIwHSw5LTE9GiEtKCs1PjU1XkIv38aWd1lJgUMvWjs3HiEuFB8vDB0sDRwsDh4uDh0uECAwEyIyFh8uJCczKCEsb1FBq4dxp3JJ/9yJ+st8/9WF36ZoijAYfDMfnDwgh0Ipdl1ShkMrPiwxLy43NS84PCUud05A8Nup//DBfldJKiQyLi07Ti0t5dC279y9YjIsZDo44Mmt///SrYJgSicrMyw6Hyc5GiU3GSU2GSU3GCU2GCg4CxoqQmBwQV9wCxkrEyQ2ESAyECAxDyAwDyAwDh8vDh8vDR4uDR4uDB0tCxwsCxwsDh8vDyAwEh4uFR4rVDUsekEsXD4v1Kh4dE47SDg0Li4yHyYvHSUuEyEtDh8vDiAuCx0rCxsrChsrCRspCRspCRopCBkoCBkoCxkpCRUlDhsrDxwqCRUgCxUgDBYgDBQfDBQfCxMeDhYhCxQeDBUdDBMeDxUhDhYhChIeIio1Hyg0ChQgERomDBYjDRknER8sChkoCxsqDBsqChopEyIvMzhEICk2Gh8rOTI0UDIiwqVwVj8wfDssVTErGh4rFB0sEiIxEiIyDx8vDR0tESExFSQ0Fx8vJCYzJSApdldCoHlksHdH/9aC+tKK/+ih1ZxlhSsWfzYgpkIhgUQvfmBSdzsoOiw0Ny42OyUuiV5L+tGS+dSVhlY+OiYvLC05LiYzcEY5/+68u5Z3QyYrPS83WDIt06t///S0v45jSCgsKSU2GyY3FCQ0FCQ0EyQ0FCQ0Dh0uJztLJjpKDh4wEiM1ESExECAwDyAwDyAwEiMzDh8vDR4uDR4uDB0tDR4uCxwsDx8vFCQ0Ex8uFh0pYDktdT4rWDorxJNhcUs5Y09GMC0wICQuGSMtEyEtDR4tDB4sCx0sChsrCRwrCRspCRspCRkoCBgnBxgnBxUlCRUlDRkpDBkoCBQfCxUhCRMdCxMeDBQfCxQdCxQdDBMdDRQdDRMfDRMhDhQhDRMhExsoExsoDhUiExsqDRUiDxgmDxspCxonChopChopDBwrECAwKTA9Ki04GR8rMi0wRSkft5JaWD8seDorajwwFxspFRwrFSQ0FCQ0DR0tDh4uDR4uEB8uGiAxJCUxJh8neVdCm3NdtnJA+5pL7JJO+LVv1pViiS4XiTkjsEonfUYxgF9TdTsoOS40OCkxkF1D+q1j661uhUk4QCYtLSw4Jis4NiQwo3BO/9+WhVlFMCUyKSo2Nig0YS4qxYpg/8x8yIJLQjA0HiU2FSU0EiMzEiMzESIyEiMzDx8wDh8wESI0ESI0ECEzECEzECEzDyAwGSo6DyAwDh8vDR4vDBwtECAwECExDB0tCx0tEhwqFBsmb0IxajcnakczuoxZXjsualVJMCosLCUpHSArER4tDR0tDB0tDB4tChsqCRspCx0rDBoqChYnDBgoCRYmCRUlCRQmCxYoERwtDRckCBIeFB8qEBokChIdDBMdCxIcDBMdDRQeDhQfDRMgDhQgEBYkDBQhCxMgDhYjDhUkDhYjDRYkCxclChkmDR0sDBsqDBwrDB0tJS46NjM3HSMrLSwwPykkqYNSdlg7ZTAlfUAxGBsnFx8rDh4sDx4vDh4uDR0tDh4uEiAwGSAwIiMvJh8neVVBmnFbuHE/9oA14m4t7YA814pUmjccnkIlvVEqf0gwfV5UekAtOi41OykyrW1G/4853IRFcT82PyowKik2KCk2Ryww3Zpc861jWDUyLSk4Iyg0OCoyVi0vr3NP/59K6JpRUTo6HiM1FiU1EiMzESIyESIyESIyFCU5EiM3ECEzESI0ESIzESI0DyAyECEwDR4uDR4uDR4uDR4vDR0tDR0tDR4uEiMzJjdJKDJCFholgkcwWy0iglw/sIhZXz4yXUo+V0Q8not4Rjo4FB4qDR4tDB0sCx0sChwqDR8tCxwrER8uHio6ChYmChYmCRUlChUnDBcpCxclChUgCBMfFyEtFiAqChIdDxYgCxIcDhUfDRQeDhUfDhUfDRQeEhgkDxUhDRUgDBciDhklDRcjDRcjDBgkCxkmDx0rER4uDBwrDR0tHio4Nzc/Nzg+LCswMyEfnHZKmXVPTyUejko0HhwmGR8rEB8tEh8vDh0tDx8vDx8wEyAwGCAvJCYxJSApcU47nnFZr20/73Yx32Qq4XAy2YpSs0ciuU8nzForiUwudVxTg0g1OiwyOi43QiUrp2I8/5dI5Y5NYkE4MCMuNSgzbEQ4/aZUw3ZAPCcvLCw3LCczQiwxs3tT/6FP34ZFYTcxLiMyICg3FCU1EiQzEiMzEiM0ECM0HC5BHC1BDyAyEiM1ECExEiMzESIyDyAwDyAwDR4uDh8vDR4uDB0tDR4uDB0uFCU3SVxxSlZpIR4likkwTCMcnndQoXhRbUs5X0o+cltM3863ZVNIGB4rDR4tDB4sCxwrChwqChwqCBooDBwrFSExCxcnChYmCRUlCRYnDBkoCRUhFiIuFB8rDhciFB4pChQeCRIbChMcDRYfDRYfDRQeDRQeDRQeDRMfDRMfDRUgDRYgDhciDRcjDRcjCxcjCxkmDBonDRkpCxspCxsqFiQzOD5KNT1IMjA0RTEshWJAsIpaPR8alEw1QS8uHSIsER4tDx4tDR4tEB8vEyIyEh8vFyAuJigzJyEqZkM1oHBVomI+5Wst0lgizloj3IlPy1op0Fgk22Epo1gwaFRNkVM9PykuMS02Mys1RSgwnV49/n8x53o3b0g6PCIsnl49/5ZDj1E2MyUvLCo1Py81vHdL/4g4znM3XjUyNicwJSk4GiY2Gyg3HCg2GiY2GCU1FSQ1EyM0ESIzECEzEiM1DyAwGis7GSo6DB0tDyAwDR4uDh8vDR4uDB0tDR4uDiAvESIzIDBCJi09MiUljEgvSCYeu5Nii2dGc1JBaVNFPzEtTToyJyImDxspDR4tDiAuDR8tChwqCRspJjhGEiIxCBQkDBgoCBUlDxwrCxgnCRcmCRUhEBwoEBsnDBUgDhgjCRMdChMcChMcCxMcDhUfEBUhDhMfDBMdDhQgDhUhDRUgDRUhDhYkDhYjDhYjCxclCxkmDBomCxkoDBspDB4qDR8uKzRAOUNRSEdMY05EZkk0w5tkPSQdiUkzVjYvGyAqFB4tDh4tDh4uEiI0FCM1Dx4tFSAuHSEtKSQtWDkvn2xOkFc71WIqv00eukkb0XtE3m4x3F8i4WMlyGgyZE1GnGROTy0qLyw2KCk1MCs1QCQsiUw0/oQ3uWs9SCYr0HA5+IE5YzszMSkyJic3WT83/4U5w2k2TSwtMiUxJik3Hic3ISg2HCEyHR4qJCY0JCo4Hyg2Gyc2FiU0FyY1EiQzECMyDyAwDx8vDR4uDR4uDR4uDR4vDR4uDh8vDyAwDx8wEiMyFR8wGR0pVTYsi0kvUTMmy6NtiGNGaU09ZlBFJygvHCIrFR8sESIxDyEvDB4sDR8tBhgmHCw7RVNhCRknCRknDR0rBxclCRUiCxkmChglCRUhCBIeCBIeCRMfCRMdCRMdCREbCRIbChIbDRQeERQgERciEhkjDRMfDhYhDRUgDhYhDhYkDhYjDhYjDRcmDBgmDBklDBooCxooDR8rEiIxDx8uNkJPUVNcVEtLZko70adueFc/gk05fUk5JSQrGR4rEx4tDx4tJjlSIzVNDRsqFR8uHSEvKyYvRS8snWhHf1A5wlwrrEIcpz4auF4054BA42Uh4mQl53MyeE88lm9gdz4tNSw0Kio1ICc1LSo1OCQvhlE5mFc6aTw18nk0wmc1PiwxLis3HSQ0UDg2oGM9QiovMCczIig1HCY2JCg2Oi0yfFVNaGdsNTM9IBkkGxolHR8sIyk2Hyk4FiQ0FyY2EiMzDh8vEyQ0ESIyDR4uDiAuCBooJjdGJDVFCxwsESEwGyIwHB4pgkozeD4qeFU41axyhl9Ef2BMRDY0HCUyKTlJDB4tDiAuDB4sCx0rChwqCRspDR0sGyk4BxcnCBgnCRopCBglBxQhCRckChglCRQhCBMfCBIeCBIeCRMdCBIcDRYfCxIcChEbCxIcDRMdEhgjExklDBMfDxciDRUgDBQgDBQhDhcjDhYjDhckDBglCxkkCxkkCxonDR0sDh4sCRopMDtFS0tNXVZVbVpTwJpnroVYbEQynFtBLCQnHh4oGR4rFR8tFyY4FSU2FCExFSEvHCEuKicvMyYpk19AeE88sVYsmjkZjjMXizkd3oRK6Gso3mgr5mwvqWQ5dV9YomNJRCkpMCw3JCg1ICY0Kik1MycxQCQtnlo5/4QzhlA4LCUyJSk4HiY3KSc1KiIwKSY0ICg3HCY2Jyg0JiYyd0Q6uoZwt6Wcury8goiPfnyDV1RbJyMtKSs4JSs5GCMzFCEyDx8vIjFDFyg5Cx0sDR8uCx0rDB4sECEwESExFh8vICAsMygqnlY3ZDcnvZVkvJRjhl1EdVpKIB4mER0rEiQzCRspChwqECIwCx4rDiAuChwqBxcmBBQkDBsqCxkmCRckBxUiBxMhCBYjDBgmDRgkCRMfCBIeCRMdCBIcCBIcEBkiChIbDRQeEBchEBkiExwlDRMfDRMfDRUgCxMeFR0qFh4rDRUiDhYjDBYjChYkDhwoEB4pBhUiIDFAITJBCBgnFCEtFSMwQkFDeWRZqIVgzKNvZ0U0qmRGTzAoNjA1Mi41Gh8tEh4rDx4rER8vFSEwHCMwJiUuKSIre042hVhAm1AslDkZdCsXZyEOuG9G6nk51WMuyFou03M8bk49mXVleEEwNioxMCw2JCc0HyYzJSg1LSUye0cyp1w3STI0IyQyGSY1GCg3GyY2HiY3GyY1Gyc3Iyg2Kys0RCsrrGpTZlZQaExAeWNepqiq2OLj8/z9h4SHIhsiIh8qJSY0HSQzFiIyECAwDh8vDyAwDR4uDyAwESEwDx4vFx8wLi01ODA1XTgroFg3gFQ727R4rYJadlRDLicsFh4qDxwrCRspIjNBFSc1CRspDR8tDR8tCRspCBkoChkoCxkmDx0pChckBxUiBhIgCBUjDxknDxklCRMfBxEdCBIcCBIcBxEbDBEcCxAbFBomFh8oERojGSIrDxYhDRMfDRUgBw8aJSs3KS87ChEfDxkkDBgmChckDhspDR0qCRglDx4rER8sDhwoDh0qLDxNDh0rMiwug15H6MCFmXNTmV1Egk89d2hiXFBQHRwkGyIvEyAvEB8uFyIzGSEwISIvKiQtWDcsmWJAgkYumkAeYCISWR0Qf0Aq6I1P1mApw1ow0GQxrWg8ZFBKsHpgYDMrNCw3Ly04Iic0ICU0Jyg0KiUxJyIwJyYzIis4GSg4FSY1GCc3Gic2Gyc0Iic2Lis1NSUsn15LfmFXbEk35LmHrI9qcVJAZVFNk6OqyeDnnKKpVVVcIiEqJCUxGyIxFCAwDx8vECAwDB0vFCU3Hi09Fh8vHBslbmBdemVehUYrmlk6rn5W4bl+j2RJOi0qERUhEh4qDx4sCBgnOUpZHS89BxknCxwsBxgoCBkoCRopBxgmCBgnCBYkCBUiBxMhChUiDxooDhknERslCRMdBxEbCBIcCBIcCRMdDBEcERYgDRIeDBMdDRQdDRQfFBolDBIeDhUgDBQfDBIeDxUhDRYhCxUiEBwqDBgmDBonDBsoDRomEBknFhoiHx0iEBklGSg0Ex4pHSMrRDAtxJ5wwpZog1ZAu5GAnIZ6jntyWExLGhokGiIxGSU1FSExFR8tHR8tKCUvOCcpnFs6cUUwm0cmYSISWSAUWhoOvnlN6Hg41WAsz10r43g8jVo6fmNauHpcWjMrKx4nKSYyKSs3Jio4JSg3Iyc0HyY1Hic2HCc1GyY0Hic1Ji06KCk2KCErMiImklVEnXNkXkg/yHNA3IpX/+aq88iIuJBndV9VaWhwoJaV4c/Bmo6IKiUvIyMxGR8wEh4vDx8wEiM1DyAyFB8wGRsnW1FTmoZ8ppCCsn9mhE0w0qNvtIpdSSsoLSkwS05bEh4qDBwrCx0rBxknCRspCx0rCBkpBxgoBxonBxonBxknCBgnCBYjCRUjBhIgChUhDhknCxckDRchCRIcCBIcCBIcCBIcCRMdFR0nDxghCxIcERYiDRIeCg8bCxEdEBUhDxUhDRUgDxYjFx8sJzI+FB8sChYjDBglCxkmDBonDBsmDRUhW09Im4p6KSYmDBgjFx8oHh8nKSIld1dAyJpohmFKuIFlvZJ6hnVsZFRPPjk8HiEvKjFBFR4tFx0sHCAwJCMvKyMsd0MtgU0zej8phDUbVRwOVRsPcDYk5Y9R5Wck4Woy4mou7YpGfVU8gmResIBng3d4RTpBKiIqIR0nJyYxKis3KCo3Jyk1Kiw4KCs4JCYxIB0nKyIqTURKmGlYmm9eXEY+vXJH1WYwyGg37s+n/suC/7xr8atkuYFRflhCgV9Su5N7lmxWIR8pGyAwGCAyEx8vEx8wFiAxHB8uPTc+ZFdVmYyF0rOiuYlwlmZKzJ5kck04PSwsKSQpMzdBEx0pDxwqCxsrDBwsChwqChwqCBooCBgnBhclBhcmBhckCxsoChckCBQiDRklChQfChQeCxUfChQeChQeCRMdCBIcCBIcCBIcDBUeCxQdChEbFBonCxEdDBEeCQ8bDBIeDxQgERgkHSYyGyUxFiEtERsnCxcjCxcjChglCxglDBsmChYhPjg2bmJYHSAnGiArGRcfPDQ2UD87WTkvtYRUjmJBpYp9yqqZl4mDk4aANSstJyYsLCk0NzE4LCgwGBolISMuKiUtPCgmk1IyYTkpo0onYiMRVCQXTBkSml0685FI6Gwo6HU083417pdPeFE6ZUxKr7CzydTbv8LGk46QOzE3Kh8lLSQrLiQrKiAoJhsiPzQ5cG1yrrO4yMO/hmthXkY7unVKxmIyxGAwx2Es4aZ6/+ak+rhr9Klh55ZR0n5BbkQ0kF9JdUUxICArISQxGx4rKCkyMzA4MS0zLictPC8wiXp1k4J527uosY56pHRKsINVVTkzVUVAQTY0FxQaGh4pER0oCxsrChoqChwqChwqCBooBxcmESAuDx4sBxckChglDBonCRQjDBYjCxQfChQeChQeChQeChQeCRMdBxEbBxEbBxEbChIbChIbChAbCA4aDBMeDxUgGR8rERcjCREcDxggHSYvGCEsDBQfDBQfDBYkChckDBcjCxcjChglDRwpDholDhYgDhkmMS81cWNghHJrfWlihm9niWFCzal8fVhCvbGmrJuTa1ROc2lkTkJBaFxYa11YdWhkcmhoJCUvIyIsKCIpbDwog0sxhEYunkUlXSMXXCcbWh8SwX1L+ppJ8Hww8oM5+pBC96hcnnBHZkU6fnByrLa+7Pn+4d7etq+vw8HDyMnLpqSnnJqdxMjKtra9lYqKZVBIfFc+x3lKvmE1s1kwxmMxx2As3Ztio3BMiUgtcjQhcygSjj0gclBFnl4+NiQmJSItKCo0bmlrb2NjaVpWc2RgWEZCiXt2blpSqpSKvqeZiWVV2LqYmGlLgGdee2dfinZsdmpmMC4zDxspCxwrChwqCx0qChwqCx0rBhclIzNAKDhFHCk3Ex8sDhooCBQhBxMeChQeCRMdChQeCxMeCRIcCBIbBxAaBxEaBxIaCRIbCBIbCQ8bChAbDBMcCxIbGB4pERcjCREbEBkhERoiDRYgDRUgDRUgDBUhCxYiDBcjCxcjCRglCxonDBsoDR0nEhwnIyEnbVpTt6SZkHxxj3VpeFZE5NOrx6qItJyOvaqem4Z8koF6ZFNOeWplmYuEqZuQUUdHHB8rHCAuKiQuNyQmllY5g2dZnVQ1kT0kbywdaisbdi0Z045V/qpb+Y5A+pVI/qdc/8Z62651kGVHZEE3nKOrzeHs2On1x9HapaSttrvGmpOce2hoYktEdFE6sXRF2nxEvmE0rl00wmEyyWIt25dajFIzUhAIVRoPXB4Smj8gc1JIoWxYYzMkKCIrIiQvHh8tWVBTrqCZlYV9g3RseWZdr56WsqObyaucq45/zaqL4MepimJPk35ykX1xsZ6QZFROIyElER0rCRopCRspChwqChwqChwqBxknDBwpESIuDh0rGiUyFyIuFB8qDBgiCBMcCRMdCxUfCxQfEBgjCRIbCxIeCRIbCBEbCBIbCxUeCxUdCA8aChEbCxIcChIbCRAbDhUfDxghDBQeDRYgDBUhDBQgDRUgDBUfCxUhDBkkCRgiCRgkCxgnDBonEBsmGxwlXlNTc2JbgGldt6SVmYBwuJ6GyqZ1r5SEuZODj1lCf3BriHx4tK6pc2Jdc2ZhSkRJFBonGCAuIiErKyQsVjIpqnpkaVVLpFExkjwlfjIdfDEbfi4Xy4lY/8N2/a5g/LBq/cJ//9iY/9+k3bJ8s6CLqb/Nh3ZtcVdLZ0Y1cE8+hF9EpHhPx4dR4IZG2XM3wGIztWM4vF0x13E6351flVU0WhgNYicYYiMYiDQbcT4ukXx6l1pGMiElJyUtGyEwFBoqTEdNbmNgdmZgtqqlnpWPk4N7p2xPyqeVtpyNy6N5r491m4R4x7uyhHBmb1xTV0tJGRkiEBwpCBspCRspChwqCRspBxknBxknBBUiHC05HSo4GiQwHSYxHCYwGiItDxgjCRMdChQeChIdCxMeCRIbDhghCRIdCRIcDRUfChIbChMbChIcChAbChEbCxMcChAbDRQeEBghDBQeDBMdDBIdDRQfCxQeER0mLz1FER8nCxghCxckCxkkDBonEyApFBwnGhojZFhVg25kd1xQqpeKva6mxaaEw6F8eUs3sY9/u7m2iHZxaVhTfnBqUUdHGxsmFh8tFB8uGR8tJiUtLCEld01BrJ2XblNEtGBEl0YzjjskfTIbfSkTvnpQ+9mY/9uZ/NSV+9ih/N2n/+qu6dGnwbup98B68LJr76lf759U8ppO8I9H43471HE3yms4w2Y3wGM224ZP2pddkUcnah8ObCkYayYXhjMadDklYltgqI2LQikpLCcuHSEvEx4vER4uFRolT0lMhHNrc11VkoB4z8jCypuEi2lZ1sOrvKGGtqOYnoh8bFNIjntzbF9bHx4nFhwqDRopChwqDBsrChwqCBooBxknBhgmCRglDx0qGyYyHSYxHCQvGyMuGyMuERkkHicyDxkjBw8aCREcBxAZBxEaCBIcCREcCRAaBg0XFRwmFRwmBw4YChIbChMaChAaChAbDBMdDBMcERggDhUeDBIeCxMdEBwkIi02DxokChchChYiCxckDBglDRslDxkkGB0oMCcpX0tElX9zgmtgblFGmH9v59a0tJ2HmXhpsHddiG5jh3lySz45LygsGx8uEB4sDx4tFR8uHCEsKycsMiMkqJSRopqWhG5ktm9dm0UujDwjgzYegiwSrVo25buI/++2//C5/eKs/Nyk7sqU4raC/8B5+69j96BT8JJG54Y/4H073HY513A21HE614hS4aFlyH1KizQacSMVdS8edikWmTsfiUUqVEVGp5SWf3N3JRwiJiYwFh4wDhwtECAvHSU0Ly0zU0VCj3x0i2xftXdco4R40cGy7ufXkHZpZks/c1tQj3xyX0xEOi4tICMuJjNEECEwCRspCxsqCBooBxkoCBgmCRcjDBonHSk3ICk1KzM9GyMuGyQvGiEsEBYiDhYhCxMeCA8aCRIdEBgjCBAaCBEbCRAaCRAaCRAaCRAaCRAaCRAaCBAZCRIZChEbChEaCxIbCxIaDhUdDBMcCxIdDBQdCRUdChQeCxUhCRUfCBQhChYkDBgmDBgkERolHiAqMygrZFBKmoV6e2NdX0U9hW1iyLql79/Ckm9domtRq35mj3dsVUE8MysuHyEvER0sDR8tEB8tFh0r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AgsUAgsUAwwVAwwVAgwVAgwVAgwVAgwVAgwVAgwVAgwVAgwVAw0WAw0WAw0WAw0WAwwVAwwVAgsUAgsUAgsUAgsUAgsUAgsUAwwVAwwVAwwVAgsUAgsUAgsUAgsUAgsUAQoTAQoTAgsUAQoTAQoTAQoTAQcTAQcTAggUAggUAggUAwkVAgsUAwsVAwwVAwwVBA0WAwwVBAwWBAwXAw0XBA0XBQ4XAgsUAwsWBg4ZBQ4XBA0WBAwXBAwXBQsXBQsXBA0WBA0WBA0WBQ4XBQ4XBQ4XBg8YBg8YBg8YBg8YBg8YBg8YBg8YBg8YBg8XBg8XBg8XBg8XBQ0WBg0XBgwYBgwYBQ4XBQ4XBQ4XBQ4XBQ4XBQ0WBA0WBA0WBA4WBA0WBA0WBA0WBA0WBQ4XBQ4XBQ8XBA0WBAoUBA0WBg8YBg8WBQ4VBg8WBQ4VBA0WBA0WBA4VBA0VBAwVAwwVAwoUAgkTAggUAggUAQcTAQcTAggUAggUAgsUAgsUAgsUAgsUAgsUAwwVAgwVAgwVAgwVAgwVAgwVAgwVAwwVAwwVAgwVAw0WAw0WAw0WAw0WAw0WAwwVAwwVAwwVAgsUAgsUAgsUAgsUAgsUAgsUAwwVAwwVAgsUAgsUAwwVAgsUAgsUAgsUAQoTAQoTAgsUAgsUAQsTAggUAQcTAQcTAggUAggUAggUAgcTAggUAwsVBA0WAwwVAwwVBAwXAwsWAwsWAwsWBAwWBQ4XBAwXBAwXBA0WBA0WBA0XBAwXBQsXBQsXBA0WBA0WBA0WBA0WBA0WBA0WBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4YBg4YBg8YBQ4XBQ0XBQ0WBgwYBQwXBQ4XBA0WBA0WBAwWBA0WBA0WBQ4XBQ4XBA0WBA0WBQ4XBQ4XBQwWBA0WBA0WBQ4XBg0XBg8YBQ4XBQ4XBQ4WBQ4WBA0VBA0VBA0WBA0WBQwXBAsWAwoUAwkTAggUAggUAggUAQcTAggUAggUAQoTAgsUAgsUAgsUAgsUAwwVAwwVAwwVAgwVAgwVAgwVAgwVAgwVAgwVAwwVAwwVAw0WAw0WAw0WAw0WAw0WAw0WAwwVAwwVAwwVAwwVAgsUAgsUAgsUAwwVAgsUAgsUAgsUAgsUAwwVAwwVAwwVAwwVAwwVAgsUAgsUAgsUAgsUAgsUAggUAQcTAQcTAggUAggUAggUAggWAggVAgcUAgkUAgsVAwwWAw0WAgwVAwoWAwkVAwoWAwsWBAoWBAsWBA0XBA4XBA4XBA4XBQ8YBQ8YBA4XBA4XBQ8YBQ4XBA4XBA4XBA4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBA0WBQwWBg0XBA0WBA0WBQwWBQ0WBQ4XBQ4XBQ4XBQ4XBg0XBg0XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ0XBQ4XBQ0XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBA0WBQ4VBQ4VBQ4XBAwVAwoUAwkUAgkTAwoUAwoUAgkTAggUAwgUAQcTAggUAQoTAwwVAgsUAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAgwVAgwVAw0WAw0WAw0WAw0WAw0WAw0WBA0WAwwVAwwVAwwVAwwVAgsUAgsUAgsUAgsUAgsUAgsUAwwVAwwVAwwVAwwVAwwVAwwVAwwVAgsUAwwVAgsUAgsUAgsUAQoUAQcTAggUAgcTAggUAggWAggWAwgWAggWAggUAwoVAgwVAw0WBAwXAwsWAwsWAwsWAwkVAwoWAwwVAwwWBA4WBA4XBA4XBA4XBA4XBQ8YBQ8YBQ8YBQ8YBQ8YBQ8YBhAZBg8YBg8YBg8YBg8YBg8YBQ4XBg0XBg0XBQ4XBQ4XBQ4XBg4YBg8YBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBQ4XBg8YBg8YBQ8XBQ8XBg8XBg8YBQ4XBg8YBQ4XBQ4VBA0UAwsUAgoUAwoUAwoUAwoUAgkTAwoUAgkTAgkTAwgTAgkTAgkTAgsUAwwVBA0WBA0WAw0WAgwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAw0WAw0WAw0WAw0WAw0WAw0WAw0WAw0WAwwUAwwWAwwVAwwVAwwVAwwVAwwVAgsUAgsUAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAgsUAgsUAgsUAgsUAgsUAggUAggUAggUAggVAggWAwkXAggWAggWAggUAwkVAgoVAwsWBAwXAg0XAwwVAwsWAwsWAwsWAwwVAwwVAw0WBA4XBA4XBQ8YBQ8YBQ8YBg8YBg8YBg8WBQ8YBg8YBg8WBg8WBg8WBg8WBg8WBg8WBg8WBg8WBg8WBg8YBg8YBg8YBg8XBg8YBQ4XBg8YBg8YBg8YBg8YBg8YBg8YBg8YBQ4XBQ4XBg8YBQ4XBg8YBg8YBg8YBRAXBRAXBQ8YBQ4XBA0VAwwUAgkUAgkTAwkVAgkUAwoUAwoUAwoUAgkTAgkTAgkTAwoUAwoUAwwVAwwVAwwVBA0WBA0WBA0WBA0WAwwVAgwVAgwVAwwVAwwVAwwVAwwVAw0WAgwVBA0WAw0WAw0WAw0WAw0WAw0WAw0WAw0WBQ0UAwwUAwsVAwwVAgsUAgsUAgsUAgsUAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAwwVAgsUAwwVAwwVAgsUAgsUAgsUAgsUAgoUAgoUAggUAggUAggWAggWAggWAggWAggUAggUAggUAggUAwoVAwwWAw0WAgwWAwsWAwsWAwwVBA0WAwwVBA0WAw0WBA4XBA4XBA4XBQ4XBQ4XBQ4VBQ4XBQ4XBg8WBg8VBQ4VBQ4VBg8WBQ8VBg8WBg8WBg8WBg8WBg8VBQ4VBQ4VBQ4WBQ4WBg8YBg8YBQ4XBQ4XBg8YBQ4XBg8YBg8YBQ4XBQ4XBQ4XBQ4XBQ4XBg8YBQ4YBQ4XBQwWAwoUAgkUAgkUAggUAggVAwkVAwkVAwoUAgkTAwoUAwoUAwoUAwoUBAwVBA0WBA0WBA0WAwwVBA0WAwwVBA0WAwwVBAwVAwwVAwwVAwwVBA0WAwwVAw0WAgwVAw0WBA0WAw0WBA0WBA0WAw0WAw0WAw0WAw0W"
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
	shared.ClaudeHubSilentAim = {
		active = sil_active,
		point = function() return sil_active() and sil_point() or nil end,
		target = function() return sil_target end,
	}
	gui.Destroying:Connect(function()
		hooks_dead, sil_target = true, nil
		for _, c in sil_conns do c:Disconnect() end
		shared.ClaudeHubSilentAim = nil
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
	RunService:BindToRenderStep("ClaudeHubStep", Enum.RenderPriority.Camera.Value + 1, step)
	gui.Destroying:Connect(function()
		RunService:UnbindFromRenderStep("ClaudeHubStep")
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
		local att = new("Attachment", root, {Name="ClaudeHubFlyAttachment"})
		local lv = new("LinearVelocity", root, {Name="ClaudeHubFlyVelocity", Attachment0=att, MaxForce=math.huge,
			VelocityConstraintMode=Enum.VelocityConstraintMode.Vector, RelativeTo=Enum.ActuatorRelativeTo.World,
			VectorVelocity=Vector3.zero})
		local ao = new("AlignOrientation", root, {Name="ClaudeHubFlyAlign", Attachment0=att,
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
			parts[1] = '<b><font color="#' .. C.accent:ToHex() .. '">CLAUDEHUB</font></b>'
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
		{Name="ClaudeHubLoader", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=1000})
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
	local word = "CLAUDEHUB"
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
	local ver_tag = text(inner, "ClaudeHub " .. VERSION, U(0,60,0,404), UDim2.fromOffset(300,12))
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
