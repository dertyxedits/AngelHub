-- Luau | AngelFly.client.lua | Roblox client, own character only | LocalScript in StarterPlayerScripts, or executor
-- Coordinates: Roblox world, Y up, right-handed, studs, radians. Character front = -Z, back = +Z. Speed = level * 20 studs/s (uncalibrated, tune SPEED_STUDS_PER_LEVEL).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local SPEED_MIN, SPEED_MAX = 1, 10
local SPEED_STUDS_PER_LEVEL = 20
local UI_SCALE = 1 -- lower it for a smaller panel, 0.85 is a good small size
local FOV_KICK = 12 -- extra field of view in degrees at full speed, 0 turns the speed zoom off
local CARD_W, CARD_H, CARD_MIN_H = 188, 140, 34
local RING_N, RING_R = 14, 0.95

local rgb = Color3.fromRGB
local WHITE3 = Color3.new(1, 1, 1)

local THEMES = {
	{ name = "Seraph", icon = "☀️", p = rgb(255, 215, 120), a = rgb(255, 250, 240), top = rgb(255, 252, 242), bot = rgb(255, 236, 196), ink = rgb(110, 78, 24) },
	{ name = "Frost", icon = "❄️", p = rgb(140, 208, 255), a = rgb(236, 250, 255), top = rgb(244, 251, 255), bot = rgb(198, 226, 255), ink = rgb(34, 74, 128) },
	{ name = "Rose", icon = "🌸", p = rgb(255, 166, 198), a = rgb(255, 242, 247), top = rgb(255, 246, 249), bot = rgb(255, 212, 228), ink = rgb(140, 44, 88) },
	{ name = "Dusk", icon = "🌙", p = rgb(188, 160, 255), a = rgb(255, 228, 250), top = rgb(248, 242, 255), bot = rgb(212, 198, 255), ink = rgb(74, 46, 128) },
}

local WING_LAYERS = {
	{ len = { 3.6, 3.4, 3.1, 2.8, 2.4, 2.0, 1.6 }, spread = { 0.05, 0.22, 0.4, 0.6, 0.82, 1.05, 1.3 },
		w = 0.5, dy = 0, lag = 0.16, lag0 = 0, tint = 0.9, alpha = 0.08 },
	{ len = { 2.3, 2.0, 1.7, 1.4 }, spread = { 0.12, 0.42, 0.74, 1.06 },
		w = 0.38, dy = -0.22, lag = 0.14, lag0 = 0.08, tint = 0.3, alpha = 0.22 },
}

if shared.AngelFlyCleanup then pcall(shared.AngelFlyCleanup) end

local registry, cleaned = {}, false
local flying, upHeld, downHeld = false, false, false
local speedLevel, themeIdx = 1, 1
local theme = THEMES[1]
local bv, bg, fx
local minimized = false
local fxMove, pitchS, rollS, fovS = 0, 0, 0, 0
local baseFov

local function track(conn) registry[#registry + 1] = conn return conn end

local function tw(obj, t, props, style, dir)
	TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props):Play()
end

local function isPress(i)
	return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
end

-- gui ---------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "AngelFly"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
	return c
end

local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Size = UDim2.fromOffset(CARD_W, CARD_H)
main.Position = UDim2.new(0, 14 + CARD_W / 2, 0.5, 0)
main.BackgroundTransparency = 1
main.Parent = gui
local mainScale = Instance.new("UIScale")
mainScale.Scale = 0.4
mainScale.Parent = main

local halo = Instance.new("Frame")
halo.AnchorPoint = Vector2.new(0.5, 0.5)
halo.Size = UDim2.fromOffset(58, 12)
halo.Position = UDim2.new(0.5, 0, 0, -6)
halo.BackgroundTransparency = 1
halo.Parent = main
corner(halo, 6)
local haloStroke = Instance.new("UIStroke")
haloStroke.Thickness = 3
haloStroke.Parent = halo

local card = Instance.new("Frame")
card.Name = "Card"
card.Size = UDim2.fromOffset(CARD_W, CARD_H)
card.BackgroundColor3 = WHITE3
card.BorderSizePixel = 0
card.ClipsDescendants = true
card.Parent = main
corner(card, 14)
local cardGrad = Instance.new("UIGradient")
cardGrad.Rotation = 90
cardGrad.Parent = card
local cardStroke = Instance.new("UIStroke")
cardStroke.Thickness = 2.5
cardStroke.Color = WHITE3
cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cardStroke.Parent = card
local cardStrokeGrad = Instance.new("UIGradient")
cardStrokeGrad.Parent = cardStroke

local buttons = {}

local function paintBtn(b)
	local g = b:FindFirstChildOfClass("UIGradient")
	local s = b:FindFirstChildOfClass("UIStroke")
	if b:GetAttribute("on") then
		g.Color = ColorSequence.new(theme.p, theme.a:Lerp(theme.p, 0.4))
	else
		g.Color = ColorSequence.new(WHITE3:Lerp(theme.p, 0.1), WHITE3:Lerp(theme.p, 0.42))
	end
	b.TextColor3 = theme.ink
	s.Color = theme.p
end

local function mkBtn(text, x, y, w, h)
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundColor3 = WHITE3
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Parent = card
	corner(b, 8)
	local s = Instance.new("UIStroke")
	s.Thickness = 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 3), UDim.new(0, 3)
	pad.Parent = b
	local sc = Instance.new("UIScale")
	sc.Parent = b
	track(b.InputBegan:Connect(function(i)
		if isPress(i) then tw(sc, 0.08, { Scale = 0.92 }) end
	end))
	track(b.InputEnded:Connect(function(i)
		if isPress(i) then tw(sc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back) end
	end))
	buttons[#buttons + 1] = b
	paintBtn(b)
	return b
end

local title = Instance.new("TextButton")
title.AutoButtonColor = false
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(8, 6)
title.Size = UDim2.fromOffset(172, 26)
title.Font = Enum.Font.GothamBold
title.TextScaled = true
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "🪽 AngelFly"
title.Parent = card
local titlePad = Instance.new("UIPadding")
titlePad.PaddingTop, titlePad.PaddingBottom = UDim.new(0, 3), UDim.new(0, 3)
titlePad.PaddingRight = UDim.new(0, 56)
titlePad.Parent = title

local minBtn = mkBtn("–", 128, 8, 24, 22)
local closeBtn = mkBtn("X", 156, 8, 24, 22)
local flyBtn = mkBtn("fly 🕊️", 8, 36, 108, 34)
local themeBtn = mkBtn(theme.icon .. " " .. theme.name, 120, 36, 60, 34)
local minusBtn = mkBtn("-", 8, 74, 34, 26)
local plusBtn = mkBtn("+", 146, 74, 34, 26)
local upBtn = mkBtn("UP ☁️", 8, 104, 84, 30)
local downBtn = mkBtn("DOWN", 96, 104, 84, 30)

local pipHolder = Instance.new("Frame")
pipHolder.Position = UDim2.fromOffset(46, 74)
pipHolder.Size = UDim2.fromOffset(96, 26)
pipHolder.BackgroundTransparency = 1
pipHolder.Parent = card
local pips = {}
for i = 1, SPEED_MAX do
	local pip = Instance.new("Frame")
	pip.Size = UDim2.new(1 / SPEED_MAX, -2, 0.5, 0)
	pip.Position = UDim2.new((i - 1) / SPEED_MAX, 1, 0.25, 0)
	pip.BorderSizePixel = 0
	pip.Parent = pipHolder
	corner(pip, 3)
	pips[i] = pip
end

local body = { flyBtn, themeBtn, minusBtn, plusBtn, upBtn, downBtn, pipHolder }
local flyGrad = flyBtn:FindFirstChildOfClass("UIGradient")

local function paintAll()
	cardGrad.Color = ColorSequence.new(theme.top, theme.bot)
	cardStrokeGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, theme.p),
		ColorSequenceKeypoint.new(0.5, theme.a),
		ColorSequenceKeypoint.new(1, theme.p),
	})
	haloStroke.Color = theme.p
	title.TextColor3 = theme.ink
	for _, b in ipairs(buttons) do paintBtn(b) end
end

local function refresh()
	for i, pip in ipairs(pips) do
		local on = i <= speedLevel
		pip.BackgroundColor3 = on and theme.p or theme.ink
		pip.BackgroundTransparency = on and 0 or 0.82
	end
	flyBtn.Text = flying and "land 🌤️" or "fly 🕊️"
	flyBtn:SetAttribute("on", flying)
	paintBtn(flyBtn)
	title.Text = flying and "🪽 AngelFly ✨" or "🪽 AngelFly"
end

-- effects: two-layer wings, halo ring, aura, ribbon, sparkles, shockwave --
local function shockwave(pos, color, size)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.2
	p.Size = Vector3.new(0.15, 2, 2)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = workspace.CurrentCamera or workspace
	tw(p, 0.7, { Size = Vector3.new(0.15, size, size), Transparency = 1 })
	Debris:AddItem(p, 0.9)
end

local function buildFx(char, root)
	local pc, ac = theme.p, theme.a
	local head = char:FindFirstChild("Head")
	local ringBase = head or root
	local ringY = head and 1.25 or 3.2

	local folder = Instance.new("Folder")
	folder.Name = "AngelFX"
	folder.Parent = char

	local fade, feathers, ring = {}, {}, {}

	local function mkPart(size, color, alpha)
		local part = Instance.new("Part")
		part.Size = size
		part.Color = color
		part.Material = Enum.Material.Neon
		part.Transparency = 1
		part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, true
		part.CastShadow = false
		part.Parent = folder
		if alpha then fade[#fade + 1] = { part = part, alpha = alpha } end
		return part
	end
	local function weld(p0, p1)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = p0, p1
		w.Parent = p1
		return w
	end

	for side = -1, 1, 2 do
		for layer, spec in ipairs(WING_LAYERS) do
			local n = #spec.len
			for i = 1, n do
				local len = spec.len[i]
				local part = mkPart(Vector3.new(len, 0.07, spec.w), ac:Lerp(pc, spec.tint * (i - 1) / (n - 1)), spec.alpha)
				feathers[#feathers + 1] = {
					weld = weld(root, part), side = side, len = len,
					spread = spec.spread[i], lag = spec.lag * (i - 1) + spec.lag0,
					dy = spec.dy + (i - 1) * 0.012,
				}
				if layer == 1 and i == 1 then
					local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
					a0.Position = Vector3.new(side * len / 2, 0, -0.25)
					a1.Position = Vector3.new(side * len / 2, 0, 0.25)
					a0.Parent, a1.Parent = part, part
					local t = Instance.new("Trail")
					t.Attachment0, t.Attachment1 = a0, a1
					t.Lifetime = 0.55
					t.Color = ColorSequence.new(pc, ac)
					t.Transparency = NumberSequence.new(0.2, 1)
					t.LightEmission = 1
					t.FaceCamera = true
					t.Parent = part
				end
			end
		end
	end

	for k = 1, RING_N do
		local part = mkPart(Vector3.new(0.62, 0.08, 0.14), pc, 0.05)
		ring[k] = { weld = weld(ringBase, part), part = part, ang = (k - 1) / RING_N * math.pi * 2 }
	end

	local core = mkPart(Vector3.new(0.2, 0.2, 0.2), ac)
	weld(root, core).C0 = CFrame.new(0, 0.4, 0.5)

	local ca0, ca1 = Instance.new("Attachment"), Instance.new("Attachment")
	ca0.Position, ca1.Position = Vector3.new(0, 1.2, 0.2), Vector3.new(0, -1.4, 0.2)
	ca0.Parent, ca1.Parent = core, core
	local ribbon = Instance.new("Trail")
	ribbon.Attachment0, ribbon.Attachment1 = ca0, ca1
	ribbon.Lifetime = 0.9
	ribbon.Color = ColorSequence.new(pc, ac)
	ribbon.Transparency = NumberSequence.new(0.35, 1)
	ribbon.LightEmission = 0.8
	ribbon.FaceCamera = true
	ribbon.Parent = core

	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Color = ColorSequence.new(pc, ac)
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Transparency = NumberSequence.new(0, 1)
	sparkle.Lifetime = NumberRange.new(0.6, 1.2)
	sparkle.Speed = NumberRange.new(1, 3)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.RotSpeed = NumberRange.new(-90, 90)
	sparkle.Acceleration = Vector3.new(0, -2, 0)
	sparkle.Rate = 14
	sparkle.Parent = core

	local drift = Instance.new("ParticleEmitter")
	drift.Color = ColorSequence.new(ac)
	drift.LightEmission = 0.3
	drift.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.1) })
	drift.Transparency = NumberSequence.new(0.1, 1)
	drift.Lifetime = NumberRange.new(1.5, 2.5)
	drift.Speed = NumberRange.new(0.5, 2)
	drift.SpreadAngle = Vector2.new(180, 180)
	drift.Rotation = NumberRange.new(0, 360)
	drift.RotSpeed = NumberRange.new(-180, 180)
	drift.Acceleration = Vector3.new(0, -6, 0)
	drift.Rate = 5
	drift.Parent = core

	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = pc, 14, 1.5
	light.Parent = core

	local hl = Instance.new("Highlight")
	hl.Adornee = char
	hl.FillTransparency = 1
	hl.OutlineColor = pc
	hl.OutlineTransparency = 1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = folder

	local obj = {
		folder = folder, feathers = feathers, ring = ring, fade = fade,
		sparkle = sparkle, drift = drift, light = light, hl = hl,
		ringY = ringY, phase = 0, spin = 0,
	}

	for _, f in ipairs(fade) do tw(f.part, 0.4, { Transparency = f.alpha }) end
	tw(hl, 0.4, { OutlineTransparency = 0.4 })
	sparkle:Emit(30)
	drift:Emit(12)
	return obj
end

local function updateFx(o, dt, mv, t)
	o.phase += dt * (4.5 + mv * 8)
	o.spin += dt * (1.8 + mv * 2.4)
	local amp = 0.5 - mv * 0.18
	local lift0 = 0.45 - mv * 0.2
	local sweep = mv * 0.4
	for _, f in ipairs(o.feathers) do
		local flap = math.sin(o.phase - f.lag) * amp
		f.weld.C0 = CFrame.new(f.side * 0.5, 0.9 + f.dy, 0.55)
			* CFrame.Angles(0, 0, f.side * (lift0 + flap))
			* CFrame.Angles(0, -f.side * (f.spread + sweep), 0)
			* CFrame.new(f.side * f.len / 2, 0, 0)
	end
	local y = o.ringY + math.sin(t * 2.5) * 0.08
	for k, r in ipairs(o.ring) do
		r.weld.C0 = CFrame.new(0, y, 0) * CFrame.Angles(0, r.ang + o.spin, 0) * CFrame.new(0, 0, RING_R)
		r.part.Color = theme.p:Lerp(theme.a, 0.5 + 0.5 * math.sin(t * 4 + k * 0.7))
	end
	o.sparkle.Rate = 14 + mv * 50
	o.drift.Rate = 5 + mv * 10
	o.light.Brightness = 1.5 + mv * 1.5
	o.hl.OutlineTransparency = 0.35 + 0.25 * math.sin(t * 3)
end

local function fadeOut(o)
	for _, f in ipairs(o.fade) do tw(f.part, 0.3, { Transparency = 1 }) end
	tw(o.hl, 0.3, { OutlineTransparency = 1 })
	o.sparkle.Enabled = false
	o.drift.Enabled = false
	o.light.Enabled = false
	for _, d in ipairs(o.folder:GetDescendants()) do
		if d:IsA("Trail") then d.Enabled = false end
	end
	task.delay(1.4, function() o.folder:Destroy() end)
end

-- flight ------------------------------------------------------------
local function stopFly(instant)
	local wasFlying = flying
	flying, upHeld, downHeld = false, false, false
	if bv then bv:Destroy() bv = nil end
	if bg then bg:Destroy() bg = nil end
	if fx then
		local old = fx
		fx = nil
		if instant then old.folder:Destroy() else fadeOut(old) end
	end
	local cam = workspace.CurrentCamera
	if baseFov and cam then
		if instant then cam.FieldOfView = baseFov else tw(cam, 0.45, { FieldOfView = baseFov }) end
	end
	baseFov, fovS = nil, 0
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if wasFlying and not instant and root then
		shockwave(root.Position - Vector3.new(0, 2.8, 0), theme.a, 12)
	end
	if hum then hum.PlatformStand = false end
end

local function startFly()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and root and hum.Health > 0) then return end
	stopFly()
	fxMove, pitchS, rollS, fovS = 0, 0, 0, 0
	bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.one * 1e6
	bv.Velocity = Vector3.zero
	bv.Parent = root
	bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.one * 1e6
	bg.P, bg.D = 1e4, 500
	bg.CFrame = root.CFrame
	bg.Parent = root
	hum.PlatformStand = true
	local cam = workspace.CurrentCamera
	baseFov = cam and cam.FieldOfView or nil
	fx = buildFx(char, root)
	updateFx(fx, 0, 0, os.clock())
	local feet = root.Position - Vector3.new(0, 2.8, 0)
	shockwave(feet, theme.p, 22)
	task.delay(0.12, function() shockwave(feet, theme.a, 16) end)
	flying = true
end

track(RunService.RenderStepped:Connect(function(dt)
	if not flying then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not (hum and root and root.Parent and bv and bg and fx and cam and hum.Health > 0) then
		stopFly()
		refresh()
		return
	end
	local t = os.clock()
	local a = 1 - math.exp(-dt * 10)
	local cf = cam.CFrame
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
	local md = hum.MoveDirection
	local f = look.Magnitude > 1e-3 and md:Dot(look.Unit) or 0
	local r = right.Magnitude > 1e-3 and md:Dot(right.Unit) or 0
	local vert = (upHeld and 1 or 0) - (downHeld and 1 or 0)
	local dir = cf.LookVector * f + cf.RightVector * r + Vector3.yAxis * vert
	if dir.Magnitude > 1 then dir = dir.Unit end
	local bob = vert == 0 and math.cos(t * 2) * 1.2 or 0
	bv.Velocity = dir * speedLevel * SPEED_STUDS_PER_LEVEL + Vector3.new(0, bob, 0)

	local moveMag = math.min(1, md.Magnitude + math.abs(vert) * 0.5)
	fxMove += (moveMag - fxMove) * a
	pitchS += (-math.rad(32) * f + math.rad(12) * vert - pitchS) * a
	rollS += (-math.rad(24) * r - rollS) * a
	if look.Magnitude > 1e-3 then
		bg.CFrame = CFrame.lookAt(root.Position, root.Position + look) * CFrame.Angles(pitchS, 0, rollS)
	end

	updateFx(fx, dt, fxMove, t)

	if FOV_KICK > 0 and baseFov then
		fovS += (fxMove * (speedLevel / SPEED_MAX) * FOV_KICK - fovS) * a
		cam.FieldOfView = baseFov + fovS
	end
end))

-- ui animation (always on, cheap) ------------------------------------
track(RunService.RenderStepped:Connect(function()
	local t = os.clock()
	cardStrokeGrad.Rotation = (t * 50) % 360
	halo.Position = UDim2.new(0.5, 0, 0, -6 + math.sin(t * 2) * 2)
	haloStroke.Transparency = flying and 0.45 * (0.5 + 0.5 * math.sin(t * 5)) or 0.1
	flyGrad.Rotation = flying and (t * 140) % 360 or 90
end))

-- controls ----------------------------------------------------------
local function hold(btn, setter)
	track(btn.InputBegan:Connect(function(i) if isPress(i) then setter(true) end end))
	track(btn.InputEnded:Connect(function(i) if isPress(i) then setter(false) end end))
end
hold(upBtn, function(v) upHeld = v end)
hold(downBtn, function(v) downHeld = v end)

track(plusBtn.Activated:Connect(function() speedLevel = math.min(SPEED_MAX, speedLevel + 1) refresh() end))
track(minusBtn.Activated:Connect(function() speedLevel = math.max(SPEED_MIN, speedLevel - 1) refresh() end))
track(flyBtn.Activated:Connect(function()
	if flying then stopFly() else startFly() end
	refresh()
end))

track(themeBtn.Activated:Connect(function()
	themeIdx = themeIdx % #THEMES + 1
	theme = THEMES[themeIdx]
	themeBtn.Text = theme.icon .. " " .. theme.name
	paintAll()
	refresh()
	if fx then
		fx.folder:Destroy()
		fx = nil
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if char and root then fx = buildFx(char, root) end
	end
end))

track(minBtn.Activated:Connect(function()
	minimized = not minimized
	for _, o in ipairs(body) do o.Visible = not minimized end
	tw(card, 0.3, { Size = UDim2.fromOffset(CARD_W, minimized and CARD_MIN_H or CARD_H) }, Enum.EasingStyle.Back)
end))

local dragging, dragStart, startPos
track(title.InputBegan:Connect(function(i)
	if isPress(i) then dragging, dragStart, startPos = true, i.Position, main.Position end
end))
track(UserInputService.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end))
track(UserInputService.InputEnded:Connect(function(i) if isPress(i) then dragging = false end end))

track(UserInputService.WindowFocusReleased:Connect(function() upHeld, downHeld = false, false end))
track(player.CharacterAdded:Connect(function() stopFly(
