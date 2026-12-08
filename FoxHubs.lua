--[[
    FOX HUBS  //  CYBER EDITION  v3.0
    Jenis    : LocalScript saja (StarterPlayer > StarterPlayerScripts)
    Keybind  : RightShift = buka/tutup UI | F = Fly | Space/E naik | Q/Ctrl turun
    Unik     : ESP Enemy Tagging - tandai player ENEMY (merah), FRIEND (hijau), WATCH (kuning),
               warna ESP, tracer, dan peringatan musuh dekat otomatis mengikuti tanda.
]]

----------------------------------------------------------------
-- SERVICES
----------------------------------------------------------------
local Players         = game:GetService("Players")
local TweenService    = game:GetService("TweenService")
local UIS             = game:GetService("UserInputService")
local RunService      = game:GetService("RunService")
local Lighting        = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local VirtualUser     = game:GetService("VirtualUser")

local LP  = Players.LocalPlayer
local Cam = workspace.CurrentCamera

----------------------------------------------------------------
-- THEME
----------------------------------------------------------------
local C = {
	bg    = Color3.fromRGB(9, 9, 12),
	item  = Color3.fromRGB(21, 21, 28),
	red   = Color3.fromRGB(255, 30, 62),
	deep  = Color3.fromRGB(60, 6, 16),
	green = Color3.fromRGB(0, 255, 120),
	cyan  = Color3.fromRGB(0, 210, 255),
	text  = Color3.fromRGB(236, 236, 242),
	sub   = Color3.fromRGB(140, 140, 155),
	line  = Color3.fromRGB(52, 12, 22),
}
local F_TITLE = Enum.Font.Michroma
local F_UI    = Enum.Font.Jura
local F_CODE  = Enum.Font.Code
local FULL    = UDim.new(1, 0)

----------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------
local function New(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function Tw(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function Corner(o, r) return New("UICorner", {CornerRadius = r or UDim.new(0, 8)}, o) end

local spinners, conns = {}, {}

local function Neon(o, th)
	local s = New("UIStroke", {Thickness = th or 2, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
	local g = New("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.red),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(70, 0, 14)),
			ColorSequenceKeypoint.new(1, C.red),
		}),
	}, s)
	table.insert(spinners, g)
	return s
end

-- Logo rubah (digambar dari bentuk, tanpa emoji)
local function MakeLogo(parent, size, pos)
	local h = New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = pos or UDim2.fromScale(0.5, 0.5), Size = size, BackgroundTransparency = 1}, parent)
	New("UIAspectRatioConstraint", {AspectRatio = 1}, h)
	local function sq(x, y, s, col, z)
		local f = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(s, s),
			Rotation = 45, BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z,
		}, h)
		New("UICorner", {CornerRadius = UDim.new(0.12, 0)}, f)
		return f
	end
	sq(0.2, 0.2, 0.26, C.red, 1)
	sq(0.8, 0.2, 0.26, C.red, 1)
	sq(0.2, 0.22, 0.12, Color3.fromRGB(70, 0, 14), 2)
	sq(0.8, 0.22, 0.12, Color3.fromRGB(70, 0, 14), 2)
	sq(0.5, 0.56, 0.46, C.red, 3)
	sq(0.5, 0.66, 0.2, Color3.fromRGB(255, 200, 210), 4)
	sq(0.36, 0.52, 0.08, C.bg, 5)
	sq(0.64, 0.52, 0.08, C.bg, 5)
	sq(0.5, 0.78, 0.07, C.bg, 5)
	return h
end

----------------------------------------------------------------
-- GUI ROOT
----------------------------------------------------------------
for _, p in ipairs({LP:FindFirstChildOfClass("PlayerGui"), (gethui and gethui()) or nil}) do
	local old = p and p:FindFirstChild("FoxHubs")
	if old then old:Destroy() end
end

local Gui = New("ScreenGui", {
	Name = "FoxHubs", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
local okParent = pcall(function() Gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not okParent or not Gui.Parent then Gui.Parent = LP:WaitForChild("PlayerGui") end

local TracerLayer = New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0}, Gui)

----------------------------------------------------------------
-- TOAST
----------------------------------------------------------------
local Toast = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -70),
	Size = UDim2.fromOffset(250, 38), BackgroundColor3 = C.bg, ZIndex = 50,
}, Gui)
Corner(Toast, UDim.new(0, 8))
local ToastStroke = New("UIStroke", {Color = C.red, Thickness = 1.5}, Toast)
local ToastDot = New("Frame", {Size = UDim2.fromOffset(8, 8), Position = UDim2.new(0, 12, 0.5, -4), BackgroundColor3 = C.red, ZIndex = 51}, Toast)
Corner(ToastDot, FULL)
local ToastLbl = New("TextLabel", {
	Size = UDim2.new(1, -36, 1, 0), Position = UDim2.fromOffset(30, 0), BackgroundTransparency = 1, ZIndex = 51,
	Font = F_UI, TextSize = 15, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "",
}, Toast)

local toastId, toastOn = 0, true
local function Notify(text, col)
	if not toastOn then return end
	toastId += 1
	local id = toastId
	ToastLbl.Text = text
	ToastStroke.Color = col or C.red
	ToastDot.BackgroundColor3 = col or C.red
	Tw(Toast, 0.4, {Position = UDim2.new(0.5, 0, 0, 16)}, Enum.EasingStyle.Back)
	task.delay(1.7, function()
		if id == toastId then Tw(Toast, 0.3, {Position = UDim2.new(0.5, 0, 0, -70)}) end
	end)
end

----------------------------------------------------------------
-- ORB (logo bulat + ring berdenyut)
----------------------------------------------------------------
local ORB = 58
local Orb = New("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 55, 0.5, 0),
	Size = UDim2.fromOffset(0, 0), BackgroundColor3 = C.bg, Text = "", AutoButtonColor = false, ZIndex = 5,
}, Gui)
Corner(Orb, FULL)
Neon(Orb, 2.5)
New("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(30, 6, 12), Color3.fromRGB(8, 8, 10)), Rotation = 90}, Orb)
MakeLogo(Orb, UDim2.fromScale(0.62, 0.62), UDim2.fromScale(0.5, 0.52))

local Ring = New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, Orb)
Corner(Ring, FULL)
local RingStroke = New("UIStroke", {Color = C.red, Thickness = 2, Transparency = 0.2}, Ring)
TweenService:Create(Ring, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1), {Size = UDim2.fromScale(1.75, 1.75)}):Play()
TweenService:Create(RingStroke, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1), {Transparency = 1}):Play()

----------------------------------------------------------------
-- WINDOW
----------------------------------------------------------------
local vp = Cam.ViewportSize
local W, H = math.min(580, vp.X - 24), math.min(380, vp.Y - 24)
local WIN_SIZE = UDim2.fromOffset(W, H)
local lastPos = UDim2.fromScale(0.5, 0.5)

local Win = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = lastPos, Size = UDim2.fromOffset(ORB, ORB),
	BackgroundColor3 = C.bg, ClipsDescendants = true, Visible = false, ZIndex = 5,
}, Gui)
local WinCorner = Corner(Win, FULL)
Neon(Win, 2)
New("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(8, 8, 11), Color3.fromRGB(28, 6, 13)), Rotation = 60}, Win)

local Content = New("CanvasGroup", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1}, Win)

-- header
local Header = New("Frame", {Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1}, Content)
MakeLogo(Header, UDim2.fromOffset(32, 32), UDim2.fromOffset(30, 25))
local TitleGhost = New("TextLabel", {
	Position = UDim2.fromOffset(54, 6), Size = UDim2.new(0.5, 0, 0, 22), BackgroundTransparency = 1, TextTransparency = 1,
	Text = "FOX HUBS", Font = F_TITLE, TextSize = 17, TextColor3 = C.cyan, TextXAlignment = Enum.TextXAlignment.Left,
}, Header)
New("TextLabel", {
	Position = UDim2.fromOffset(54, 6), Size = UDim2.new(0.5, 0, 0, 22), BackgroundTransparency = 1,
	Text = "FOX HUBS", Font = F_TITLE, TextSize = 17, TextColor3 = C.red, TextXAlignment = Enum.TextXAlignment.Left,
}, Header)
New("TextLabel", {
	Position = UDim2.fromOffset(55, 29), Size = UDim2.new(0.6, 0, 0, 12), BackgroundTransparency = 1,
	Text = "// CYBER EDITION  v3.0", Font = F_CODE, TextSize = 10, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left,
}, Header)

local Close = New("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(28, 28),
	BackgroundColor3 = C.deep, Text = "X", Font = F_TITLE, TextSize = 13, TextColor3 = C.text, AutoButtonColor = false,
}, Header)
Corner(Close, UDim.new(0, 7))
New("UIStroke", {Color = C.red, Thickness = 1}, Close)
Close.MouseEnter:Connect(function() Tw(Close, 0.2, {BackgroundColor3 = C.red}) end)
Close.MouseLeave:Connect(function() Tw(Close, 0.2, {BackgroundColor3 = C.deep}) end)

local UserChip = New("TextLabel", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -46, 0.5, 0), Size = UDim2.fromOffset(120, 20),
	BackgroundColor3 = C.item, Text = "@" .. LP.Name, Font = F_CODE, TextSize = 10, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd,
}, Header)
Corner(UserChip, FULL)
New("UIStroke", {Color = C.line, Thickness = 1}, UserChip)

local Divider = New("Frame", {Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, Content)
New("UIGradient", {
	Color = ColorSequence.new(C.red, Color3.fromRGB(40, 0, 8)),
	Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)}),
}, Divider)

-- sidebar + pages
local Side = New("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 56), Size = UDim2.new(0, 128, 1, -64), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, Content)
New("UIListLayout", {Padding = UDim.new(0, 4)}, Side)
New("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 2)}, Side)

local VLine = New("Frame", {Position = UDim2.fromOffset(133, 58), Size = UDim2.new(0, 1, 1, -70), BackgroundColor3 = C.line, BorderSizePixel = 0}, Content)
local Pages = New("Frame", {Position = UDim2.fromOffset(142, 56), Size = UDim2.new(1, -152, 1, -64), BackgroundTransparency = 1, ClipsDescendants = true}, Content)

-- sudut bracket cyberpunk
local function Bracket(x, y)
	local f = New("Frame", {
		AnchorPoint = Vector2.new(x, y), Position = UDim2.new(x, x == 0 and 5 or -5, y, y == 0 and 5 or -5),
		Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, ZIndex = 20,
	}, Content)
	New("Frame", {AnchorPoint = Vector2.new(x, y), Position = UDim2.fromScale(x, y), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 20}, f)
	New("Frame", {AnchorPoint = Vector2.new(x, y), Position = UDim2.fromScale(x, y), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 20}, f)
end
Bracket(0, 0) Bracket(1, 0) Bracket(0, 1) Bracket(1, 1)

-- scanline
local Scan = New("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.red, BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 15}, Content)
New("UIGradient", {
	Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)}),
	Rotation = 90,
}, Scan)

----------------------------------------------------------------
-- DRAG
----------------------------------------------------------------
local function Drag(handle, target, onClick)
	local dragging, moved, start, orig = false, false, nil, nil
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, moved, start, orig = true, false, i.Position, target.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					dragging = false
					if onClick and not moved then onClick() end
				end
			end)
		end
	end)
	table.insert(conns, UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - start
			if d.Magnitude > 6 then moved = true end
			if moved then target.Position = UDim2.new(orig.X.Scale, orig.X.Offset + d.X, orig.Y.Scale, orig.Y.Offset + d.Y) end
		end
	end))
end

----------------------------------------------------------------
-- BUKA / TUTUP
----------------------------------------------------------------
local opened, busy = false, false
local function OrbCenter() return Orb.AbsolutePosition + Vector2.new(ORB / 2, ORB / 2) end

local function Open()
	if busy or opened then return end
	busy, opened = true, true
	local oc = OrbCenter()
	Win.Position = UDim2.fromOffset(oc.X, oc.Y)
	Win.Size = UDim2.fromOffset(ORB, ORB)
	WinCorner.CornerRadius = FULL
	Content.GroupTransparency = 1
	Win.Visible = true
	Orb.Visible = false
	Tw(Win, 0.6, {Position = lastPos, Size = WIN_SIZE}, Enum.EasingStyle.Back)
	Tw(WinCorner, 0.6, {CornerRadius = UDim.new(0, 14)})
	task.delay(0.25, function() Tw(Content, 0.4, {GroupTransparency = 0}) end)
	task.delay(0.65, function() busy = false end)
end

local function CloseUI()
	if busy or not opened then return end
	busy, opened = true, false
	lastPos = Win.Position
	Tw(Content, 0.2, {GroupTransparency = 1})
	task.delay(0.15, function()
		local oc = OrbCenter()
		Tw(Win, 0.55, {Position = UDim2.fromOffset(oc.X, oc.Y), Size = UDim2.fromOffset(ORB, ORB)}, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
		Tw(WinCorner, 0.55, {CornerRadius = FULL})
	end)
	task.delay(0.72, function()
		Win.Visible = false
		Orb.Size = UDim2.fromOffset(0, 0)
		Orb.Visible = true
		Tw(Orb, 0.45, {Size = UDim2.fromOffset(ORB, ORB)}, Enum.EasingStyle.Back)
		busy = false
	end)
end

Drag(Orb, Orb, function() if opened then CloseUI() else Open() end end)
Drag(Header, Win)
Close.MouseButton1Click:Connect(CloseUI)

----------------------------------------------------------------
-- TABS
----------------------------------------------------------------
local tabs = {}
local function SelectTab(t)
	for _, o in ipairs(tabs) do
		local active = (o == t)
		Tw(o.btn, 0.25, {BackgroundTransparency = active and 0.78 or 1})
		Tw(o.bar, 0.25, {BackgroundTransparency = active and 0 or 1})
		Tw(o.lbl, 0.25, {TextColor3 = active and C.text or C.sub})
		Tw(o.dia, 0.25, {BackgroundColor3 = active and C.red or Color3.fromRGB(70, 70, 82), Rotation = active and 135 or 45})
		if active then
			o.page.Visible = true
			o.page.Position = UDim2.fromOffset(16, 0)
			Tw(o.page, 0.35, {Position = UDim2.fromOffset(0, 0)})
		else
			o.page.Visible = false
		end
	end
end

local function AddTab(name)
	local btn = New("TextButton", {
		Size = UDim2.new(1, -8, 0, 31), BackgroundColor3 = C.red, BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, Side)
	Corner(btn, UDim.new(0, 7))
	local bar = New("Frame", {Position = UDim2.new(0, 0, 0.2, 0), Size = UDim2.new(0, 3, 0.6, 0), BackgroundColor3 = C.red, BackgroundTransparency = 1, BorderSizePixel = 0}, btn)
	Corner(bar, FULL)
	local dia = New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = Color3.fromRGB(70, 70, 82), BorderSizePixel = 0}, btn)
	local lbl = New("TextLabel", {
		Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1,
		Text = name:upper(), Font = F_UI, TextSize = 14, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left,
	}, btn)
	local page = New("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.red, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, Pages)
	New("UIListLayout", {Padding = UDim.new(0, 6)}, page)
	New("UIPadding", {PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8)}, page)
	local t = {btn = btn, bar = bar, lbl = lbl, dia = dia, page = page}
	table.insert(tabs, t)
	btn.MouseButton1Click:Connect(function() SelectTab(t) end)
	btn.MouseEnter:Connect(function() if not page.Visible then Tw(lbl, 0.2, {TextColor3 = C.text}) end end)
	btn.MouseLeave:Connect(function() if not page.Visible then Tw(lbl, 0.2, {TextColor3 = C.sub}) end end)
	return page
end

----------------------------------------------------------------
-- KOMPONEN UI
----------------------------------------------------------------
local function Section(page, text)
	local f = New("Frame", {Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1}, page)
	New("TextLabel", {
		Size = UDim2.new(1, 0, 1, -4), BackgroundTransparency = 1, Text = "// " .. text:upper(),
		Font = F_CODE, TextSize = 12, TextColor3 = C.red, TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	local l = New("Frame", {Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, f)
	New("UIGradient", {
		Color = ColorSequence.new(C.red, Color3.fromRGB(40, 0, 8)),
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)}),
	}, l)
end

local function Info(page, text, h)
	return New("TextLabel", {
		Size = UDim2.new(1, 0, 0, h or 40), BackgroundTransparency = 1, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		Text = text, Font = F_CODE, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left,
	}, page)
end

local function ItemFrame(page, h)
	local f = New("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.item}, page)
	Corner(f, UDim.new(0, 8))
	local st = New("UIStroke", {Color = C.line, Thickness = 1}, f)
	return f, st
end

local function Toggle(page, name, desc, cb)
	local f, st = ItemFrame(page, desc and 46 or 36)
	New("TextLabel", {
		Position = UDim2.fromOffset(12, desc and 5 or 0), Size = UDim2.new(1, -80, 0, desc and 20 or 36), BackgroundTransparency = 1,
		Text = name, Font = F_UI, TextSize = 15, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	if desc then
		New("TextLabel", {
			Position = UDim2.fromOffset(12, 24), Size = UDim2.new(1, -80, 0, 16), BackgroundTransparency = 1,
			Text = desc, Font = F_CODE, TextSize = 10, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left,
		}, f)
	end
	local sw = New("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(46, 22), BackgroundColor3 = C.red}, f)
	Corner(sw, FULL)
	local swStroke = New("UIStroke", {Color = C.red, Thickness = 1, Transparency = 0.6}, sw)
	local knob = New("Frame", {Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1)}, sw)
	Corner(knob, FULL)
	local hit = New("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ""}, f)

	local on, obj = false, {}
	function obj.Set(v, silent)
		on = v
		Tw(sw, 0.28, {BackgroundColor3 = v and C.green or C.red})
		Tw(swStroke, 0.28, {Color = v and C.green or C.red})
		Tw(knob, 0.28, {Position = v and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3)}, Enum.EasingStyle.Back)
		Tw(st, 0.28, {Color = v and Color3.fromRGB(0, 140, 70) or C.line})
		if not silent then
			cb(v)
			Notify(name .. (v and "  ON" or "  OFF"), v and C.green or C.red)
		end
	end
	function obj.Get() return on end
	hit.MouseButton1Click:Connect(function() obj.Set(not on) end)
	hit.MouseEnter:Connect(function()
		Tw(f, 0.2, {BackgroundColor3 = Color3.fromRGB(30, 30, 40)})
		if not on then Tw(st, 0.2, {Color = Color3.fromRGB(120, 22, 44)}) end
	end)
	hit.MouseLeave:Connect(function()
		Tw(f, 0.2, {BackgroundColor3 = C.item})
		if not on then Tw(st, 0.2, {Color = C.line}) end
	end)
	return obj
end

local function Slider(page, name, min, max, def, cb, dec)
	dec = dec or 0
	local f = ItemFrame(page, 50)
	New("TextLabel", {
		Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.6, 0, 0, 16), BackgroundTransparency = 1,
		Text = name, Font = F_UI, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	local val = New("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(70, 16), BackgroundTransparency = 1,
		Text = tostring(def), Font = F_CODE, TextSize = 13, TextColor3 = C.red, TextXAlignment = Enum.TextXAlignment.Right,
	}, f)
	local track = New("Frame", {Position = UDim2.new(0, 12, 0, 34), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = Color3.fromRGB(40, 40, 50)}, f)
	Corner(track, FULL)
	local rel0 = (def - min) / (max - min)
	local fill = New("Frame", {Size = UDim2.new(rel0, 0, 1, 0), BackgroundColor3 = C.red}, track)
	Corner(fill, FULL)
	New("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(150, 10, 30), C.red)}, fill)
	local knob = New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(rel0, 0, 0.5, 0), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1)}, track)
	Corner(knob, FULL)
	New("UIStroke", {Color = C.red, Thickness = 2}, knob)
	local hit = New("TextButton", {Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = ""}, f)

	local dragging = false
	local function update(x)
		local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local m = 10 ^ dec
		local v = math.floor((min + (max - min) * rel) * m + 0.5) / m
		val.Text = tostring(v)
		fill.Size = UDim2.new(rel, 0, 1, 0)
		knob.Position = UDim2.new(rel, 0, 0.5, 0)
		cb(v)
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			Tw(knob, 0.15, {Size = UDim2.fromOffset(18, 18)})
			update(i.Position.X)
		end
	end)
	table.insert(conns, UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			update(i.Position.X)
		end
	end))
	table.insert(conns, UIS.InputEnded:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			Tw(knob, 0.15, {Size = UDim2.fromOffset(14, 14)})
		end
	end))
end

local function Button(page, name, cb)
	local b = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = C.deep, Text = name, Font = F_UI, TextSize = 15,
		TextColor3 = C.text, AutoButtonColor = false,
	}, page)
	Corner(b, UDim.new(0, 8))
	New("UIStroke", {Color = C.red, Thickness = 1}, b)
	b.MouseEnter:Connect(function() Tw(b, 0.2, {BackgroundColor3 = C.red}) end)
	b.MouseLeave:Connect(function() Tw(b, 0.2, {BackgroundColor3 = C.deep}) end)
	b.MouseButton1Click:Connect(function()
		Tw(b, 0.08, {Size = UDim2.new(1, -8, 0, 32)})
		task.delay(0.08, function() Tw(b, 0.2, {Size = UDim2.new(1, 0, 0, 36)}, Enum.EasingStyle.Back) end)
		cb()
	end)
end

----------------------------------------------------------------
-- STATE
----------------------------------------------------------------
local function Hum() local c = LP.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function Root() local c = LP.Character return c and c:FindFirstChild("HumanoidRootPart") end

local S = {
	fly = false, flySpeed = 60, noclip = false, god = false,
	speedOn = false, speed = 50, jumpOn = false, jump = 100, infjump = false, autojump = false, antisit = false,
	spin = false, spinSpeed = 20, clicktp = false, gravOn = false, gravity = 196.2,
	fovOn = false, fov = 70, afk = true,
	-- ESP
	esp = false, espName = true, espDist = true, espHp = true, espTracer = false, espTeam = false, espOnly = false,
	espFill = 0.6, alert = false, alertRange = 60,
}

----------------------------------------------------------------
-- FLY
----------------------------------------------------------------
local bv, bg
local flyUp, flyDown = false, false
local MobileFly = New("Frame", {Size = UDim2.fromOffset(60, 124), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -90), BackgroundTransparency = 1, Visible = false}, Gui)
local function FlyBtn(txt, y, setter)
	local b = New("TextButton", {Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(60, 56), BackgroundColor3 = C.bg, Text = txt, Font = F_TITLE, TextSize = 14, TextColor3 = C.red, AutoButtonColor = false}, MobileFly)
	Corner(b, UDim.new(0, 12))
	New("UIStroke", {Color = C.red, Thickness = 2}, b)
	b.MouseButton1Down:Connect(function() setter(true) end)
	b.MouseButton1Up:Connect(function() setter(false) end)
	b.MouseLeave:Connect(function() setter(false) end)
end
FlyBtn("UP", 0, function(v) flyUp = v end)
FlyBtn("DN", 68, function(v) flyDown = v end)

local function stopFly()
	if bv then bv:Destroy() bv = nil end
	if bg then bg:Destroy() bg = nil end
	local h = Hum()
	if h then h.PlatformStand = false end
	MobileFly.Visible = false
end
local function startFly()
	local r, h = Root(), Hum()
	if not r or not h then return end
	stopFly()
	bv = New("BodyVelocity", {MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero}, r)
	bg = New("BodyGyro", {MaxTorque = Vector3.new(1e9, 1e9, 1e9), P = 9e4, CFrame = r.CFrame}, r)
	h.PlatformStand = true
	MobileFly.Visible = UIS.TouchEnabled
end

----------------------------------------------------------------
-- ESP + TAG SYSTEM (fitur unik)
----------------------------------------------------------------
local TagColor = {enemy = Color3.fromRGB(255, 30, 62), friend = Color3.fromRGB(0, 255, 120), watch = Color3.fromRGB(255, 200, 0)}
local TagName  = {enemy = "ENEMY", friend = "FRIEND", watch = "WATCH"}
local Tags = {}   -- [UserId] = "enemy" | "friend" | "watch"
local rows = {}   -- baris di tab Players

local function colorOf(p)
	local t = Tags[p.UserId]
	if t then return TagColor[t] end
	if S.espTeam and p.Team then return p.TeamColor.Color end
	return C.cyan
end

local esp = {}
local function destroyESP(p)
	local o = esp[p]
	if not o then return end
	for _, v in pairs(o) do pcall(function() v:Destroy() end) end
	esp[p] = nil
end
local function buildESP(p)
	destroyESP(p)
	if p == LP then return end
	local c = p.Character
	local head = c and c:FindFirstChild("Head")
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	if not (c and head and hrp) then return end
	local o = {}
	o.hl = New("Highlight", {Name = "FoxESP", Adornee = c, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, FillTransparency = S.espFill, OutlineTransparency = 0}, c)
	o.bb = New("BillboardGui", {Name = "FoxTag", Adornee = head, Size = UDim2.fromOffset(160, 50), StudsOffset = Vector3.new(0, 2.6, 0), AlwaysOnTop = true}, c)
	o.name = New("TextLabel", {Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = F_UI, TextSize = 16, TextStrokeTransparency = 0.3, Text = ""}, o.bb)
	o.info = New("TextLabel", {Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Font = F_CODE, TextSize = 11, TextStrokeTransparency = 0.4, Text = ""}, o.bb)
	o.hpBg = New("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 36), Size = UDim2.fromOffset(70, 5), BackgroundColor3 = Color3.fromRGB(20, 20, 20), BorderSizePixel = 0}, o.bb)
	o.hpFill = New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.green, BorderSizePixel = 0}, o.hpBg)
	o.tracer = New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.red, BorderSizePixel = 0, Visible = false}, TracerLayer)
	esp[p] = o
end

local function updateESP()
	local camPos = Cam.CFrame.Position
	local vs = Cam.ViewportSize
	for p, o in pairs(esp) do
		local c = p.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if not (hum and hrp and o.hl.Parent) then
			o.tracer.Visible = false
		else
			local tag = Tags[p.UserId]
			local show = S.esp and (not S.espOnly or tag ~= nil)
			local col = colorOf(p)
			o.hl.Enabled = show
			o.hl.FillColor, o.hl.OutlineColor, o.hl.FillTransparency = col, col, S.espFill
			o.bb.Enabled = show and (S.espName or S.espDist or S.espHp)
			if o.bb.Enabled then
				o.name.Visible, o.info.Visible, o.hpBg.Visible = S.espName, S.espDist, S.espHp
				o.name.TextColor3, o.info.TextColor3 = col, col
				o.name.Text = (tag and ("[" .. TagName[tag] .. "] ") or "") .. p.DisplayName
				o.info.Text = string.format("%dm", math.floor((hrp.Position - camPos).Magnitude * 0.28))
				local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
				o.hpFill.Size = UDim2.fromScale(ratio, 1)
				o.hpFill.BackgroundColor3 = C.red:Lerp(C.green, ratio)
			end
			if show and S.espTracer then
				local v, on = Cam:WorldToViewportPoint(hrp.Position)
				if on then
					local a, b = Vector2.new(vs.X / 2, vs.Y), Vector2.new(v.X, v.Y)
					local d = b - a
					o.tracer.Visible = true
					o.tracer.BackgroundColor3 = col
					o.tracer.Size = UDim2.fromOffset(d.Magnitude, 1.5)
					o.tracer.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
					o.tracer.Rotation = math.deg(math.atan2(d.Y, d.X))
				else
					o.tracer.Visible = false
				end
			else
				o.tracer.Visible = false
			end
		end
	end
end

local function refreshESP()
	for p in pairs(esp) do destroyESP(p) end
	if S.esp then
		for _, p in ipairs(Players:GetPlayers()) do buildESP(p) end
	end
end

local function hookPlayer(p)
	p.CharacterAdded:Connect(function()
		if S.esp then task.wait(0.7) buildESP(p) end
	end)
end

local function ApplyTag(p, t)
	Tags[p.UserId] = t
	if rows[p] then rows[p].refresh() end
end

-- Peringatan musuh dekat
local Alert = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -80), Size = UDim2.fromOffset(290, 36),
	BackgroundColor3 = Color3.fromRGB(32, 4, 10), ZIndex = 40,
}, Gui)
Corner(Alert, UDim.new(0, 8))
local AlertStroke = New("UIStroke", {Color = C.red, Thickness = 2}, Alert)
local AlertLbl = New("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Font = F_UI, TextSize = 16, TextColor3 = C.red, ZIndex = 41}, Alert)
local alertShown = false
local function setAlert(show, text)
	if show then
		AlertLbl.Text = text
		if not alertShown then
			alertShown = true
			Tw(Alert, 0.35, {Position = UDim2.new(0.5, 0, 0, 64)}, Enum.EasingStyle.Back)
		end
	elseif alertShown then
		alertShown = false
		Tw(Alert, 0.3, {Position = UDim2.new(0.5, 0, 0, -80)})
	end
end

----------------------------------------------------------------
-- LIGHTING / CLICK TP / MISC LOGIC
----------------------------------------------------------------
local L0 = {Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart}

local function tpTo(pos)
	local r = Root()
	if not r then return end
	local ray = Cam:ViewportPointToRay(pos.X, pos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {LP.Character}
	local res = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	if res then r.CFrame = CFrame.new(res.Position + Vector3.new(0, 3, 0)) end
end
table.insert(conns, UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	if S.clicktp and i.UserInputType == Enum.UserInputType.MouseButton1 and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
		tpTo(UIS:GetMouseLocation())
	end
end))
table.insert(conns, UIS.TouchTapInWorld:Connect(function(pos, processed)
	if S.clicktp and not processed then tpTo(pos) end
end))
table.insert(conns, UIS.JumpRequest:Connect(function()
	if S.infjump then local h = Hum() if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end))
LP.Idled:Connect(function()
	if S.afk then VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new()) end
end)

-- HUD & Crosshair
local Hud = New("TextLabel", {
	Position = UDim2.new(0, 10, 0, 10), Size = UDim2.fromOffset(170, 22), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2,
	Text = "", Font = F_CODE, TextSize = 13, TextColor3 = C.red, Visible = false,
}, Gui)
Corner(Hud, UDim.new(0, 6))
New("UIStroke", {Color = C.red, Thickness = 1}, Hud)
local Cross = New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Visible = false}, Gui)
New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.red, BorderSizePixel = 0}, Cross)
New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.red, BorderSizePixel = 0}, Cross)

local fpsAcc, fpsN, alertT, glitchT = 0, 0, 0, 0
local savedCF

----------------------------------------------------------------
-- LOOP UTAMA
----------------------------------------------------------------
table.insert(conns, RunService.Heartbeat:Connect(function(dt)
	Cam = workspace.CurrentCamera
	local now = os.clock()

	-- animasi UI
	for _, g in ipairs(spinners) do g.Rotation = (g.Rotation + dt * 90) % 360 end
	Scan.Position = UDim2.new(0, 0, (now * 0.22) % 1, -20)
	if glitchT > 0 then
		glitchT -= dt
		if glitchT <= 0 then TitleGhost.TextTransparency = 1 TitleGhost.Position = UDim2.fromOffset(54, 6) end
	elseif math.random() < 0.004 then
		glitchT = 0.1
		TitleGhost.TextTransparency = 0.3
		TitleGhost.Position = UDim2.fromOffset(54 + math.random(-3, 3), 6 + math.random(-1, 1))
	end
	if alertShown then AlertStroke.Transparency = 0.5 * (0.5 + 0.5 * math.sin(now * 10)) end

	-- HUD
	if Hud.Visible then
		fpsAcc += dt fpsN += 1
		if fpsAcc >= 0.5 then
			Hud.Text = string.format("FPS %d   PING %dms", math.floor(fpsN / fpsAcc + 0.5), math.floor(LP:GetNetworkPing() * 1000))
			fpsAcc, fpsN = 0, 0
		end
	end

	-- ESP
	updateESP()

	local h, r = Hum(), Root()

	-- peringatan musuh dekat
	alertT += dt
	if alertT > 0.2 then
		alertT = 0
		local best, bd
		if S.alert and r then
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and Tags[p.UserId] == "enemy" then
					local pr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if pr then
						local d = (pr.Position - r.Position).Magnitude
						if d <= S.alertRange / 0.28 and (not bd or d < bd) then best, bd = p, d end
					end
				end
			end
		end
		if best then setAlert(true, string.format("ENEMY NEARBY  -  %s  -  %dm", best.DisplayName, math.floor(bd * 0.28)))
		else setAlert(false) end
	end

	if not h or not r then return end

	-- fly
	if S.fly and bv and bg then
		local cf = Cam.CFrame
		local dir = Vector3.zero
		local md = h.MoveDirection
		if md.Magnitude > 0 then
			local fl = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			local fr = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
			fl = fl.Magnitude > 0.01 and fl.Unit or Vector3.zero
			fr = fr.Magnitude > 0.01 and fr.Unit or Vector3.zero
			dir += cf.LookVector * md:Dot(fl) + cf.RightVector * md:Dot(fr)
		end
		if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) or flyUp then dir += Vector3.yAxis end
		if UIS:IsKeyDown(Enum.KeyCode.Q) or UIS:IsKeyDown(Enum.KeyCode.LeftControl) or flyDown then dir -= Vector3.yAxis end
		if dir.Magnitude > 1 then dir = dir.Unit end
		bv.Velocity = dir * S.flySpeed
		bg.CFrame = cf
	end

	if S.speedOn then h.WalkSpeed = S.speed end
	if S.jumpOn then h.UseJumpPower = true h.JumpPower = S.jump end
	if S.god then h.MaxHealth = math.huge h.Health = h.MaxHealth end
	if S.spin and not S.fly then r.CFrame *= CFrame.Angles(0, math.rad(S.spinSpeed), 0) end
	if S.gravOn then workspace.Gravity = S.gravity end
	if S.fovOn then Cam.FieldOfView = S.fov end
	if S.antisit and h.Sit then h.Sit = false end
	if S.autojump and h.MoveDirection.Magnitude > 0 then h.Jump = true end
end))

table.insert(conns, RunService.Stepped:Connect(function()
	if S.noclip and LP.Character then
		for _, p in ipairs(LP.Character:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
		end
	end
end))

LP.CharacterAdded:Connect(function(c)
	c:WaitForChild("HumanoidRootPart")
	task.wait(0.4)
	if S.fly then startFly() end
end)

----------------------------------------------------------------
-- KATEGORI
----------------------------------------------------------------
local PgPlayer  = AddTab("Player")
local PgMove    = AddTab("Movement")
local PgEsp     = AddTab("ESP")
local PgPlayers = AddTab("Players")
local PgWorld   = AddTab("World")
local PgCam     = AddTab("Camera")
local PgTp      = AddTab("Teleport")
local PgMisc    = AddTab("Misc")
local T = {}

-- PLAYER ------------------------------------------------------
Section(PgPlayer, "Karakter")
T.god = Toggle(PgPlayer, "God Mode", "Kunci darah penuh (tergantung game)", function(v)
	S.god = v
	if not v then local h = Hum() if h then h.MaxHealth = 100 h.Health = 100 end end
end)
T.speed = Toggle(PgPlayer, "Speed", "Atur kecepatan jalan", function(v)
	S.speedOn = v
	if not v then local h = Hum() if h then h.WalkSpeed = 16 end end
end)
Slider(PgPlayer, "Walk Speed", 16, 300, 50, function(v) S.speed = v end)
T.jump = Toggle(PgPlayer, "Super Jump", "Atur kekuatan lompat", function(v)
	S.jumpOn = v
	if not v then local h = Hum() if h then h.JumpPower = 50 end end
end)
Slider(PgPlayer, "Jump Power", 50, 400, 100, function(v) S.jump = v end)
T.infjump = Toggle(PgPlayer, "Infinite Jump", "Lompat terus di udara", function(v) S.infjump = v end)
T.autojump = Toggle(PgPlayer, "Bunny Hop", "Lompat otomatis saat bergerak", function(v) S.autojump = v end)
T.antisit = Toggle(PgPlayer, "Anti Sit", "Tidak bisa terduduk paksa", function(v) S.antisit = v end)
T.spin = Toggle(PgPlayer, "Spin", "Karakter berputar", function(v) S.spin = v end)
Slider(PgPlayer, "Spin Speed", 5, 60, 20, function(v) S.spinSpeed = v end)
Button(PgPlayer, "Reset Karakter", function()
	local h = Hum()
	if h then h.Health = 0 end
end)

-- MOVEMENT ----------------------------------------------------
Section(PgMove, "Gerakan")
T.fly = Toggle(PgMove, "Fly  [F]", "WASD + Space/E naik, Q/Ctrl turun", function(v)
	S.fly = v
	if v then startFly() else stopFly() end
end)
Slider(PgMove, "Fly Speed", 10, 300, 60, function(v) S.flySpeed = v end)
T.noclip = Toggle(PgMove, "Noclip", "Tembus tembok & objek", function(v) S.noclip = v end)
T.clicktp = Toggle(PgMove, "Click Teleport", "Ctrl + Klik (PC) / Tap layar (HP)", function(v) S.clicktp = v end)

-- ESP ---------------------------------------------------------
Section(PgEsp, "ESP Player")
T.esp = Toggle(PgEsp, "Aktifkan ESP", "Warna mengikuti tanda ENEMY / FRIEND / WATCH", function(v)
	S.esp = v
	refreshESP()
end)
-- legenda warna
local Legend = New("Frame", {Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1}, PgEsp)
New("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), VerticalAlignment = Enum.VerticalAlignment.Center}, Legend)
for _, e in ipairs({{"ENEMY", TagColor.enemy}, {"FRIEND", TagColor.friend}, {"WATCH", TagColor.watch}, {"NETRAL", C.cyan}}) do
	local chip = New("Frame", {Size = UDim2.fromOffset(62, 20), BackgroundColor3 = C.item}, Legend)
	Corner(chip, FULL)
	New("UIStroke", {Color = e[2], Thickness = 1}, chip)
	local dot = New("Frame", {Position = UDim2.new(0, 7, 0.5, -3), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = e[2]}, chip)
	Corner(dot, FULL)
	New("TextLabel", {Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1, Text = e[1], Font = F_CODE, TextSize = 9, TextColor3 = e[2]}, chip)
end
T.espName  = Toggle(PgEsp, "Nama + Tag", nil, function(v) S.espName = v end)
T.espDist  = Toggle(PgEsp, "Jarak", nil, function(v) S.espDist = v end)
T.espHp    = Toggle(PgEsp, "Health Bar", nil, function(v) S.espHp = v end)
T.espTrace = Toggle(PgEsp, "Tracer", "Garis dari bawah layar ke player", function(v) S.espTracer = v end)
T.espTeam  = Toggle(PgEsp, "Warna Tim", "Pakai warna tim jika player belum ditandai", function(v) S.espTeam = v end)
T.espOnly  = Toggle(PgEsp, "Hanya Player Bertanda", "Sembunyikan ESP player netral", function(v) S.espOnly = v end)
Slider(PgEsp, "Transparansi Isi", 0, 1, 0.6, function(v) S.espFill = v end, 2)
T.espName.Set(true, true) T.espDist.Set(true, true) T.espHp.Set(true, true)
Section(PgEsp, "Peringatan Musuh")
T.alert = Toggle(PgEsp, "Enemy Alert", "Banner merah jika ENEMY mendekat", function(v)
	S.alert = v
	if not v then setAlert(false) end
end)
Slider(PgEsp, "Jarak Peringatan (m)", 10, 300, 60, function(v) S.alertRange = v end)

-- PLAYERS (tagging) -------------------------------------------
Section(PgPlayers, "Tandai Player")
Info(PgPlayers, "Tekan ENEMY (merah), FRIEND (hijau) atau WATCH (kuning). Tekan lagi untuk menghapus tanda.", 40)
Button(PgPlayers, "Tandai Semua = ENEMY", function()
	for p in pairs(rows) do ApplyTag(p, "enemy") end
	Notify("Semua player ditandai ENEMY", TagColor.enemy)
end)
Button(PgPlayers, "Hapus Semua Tanda", function()
	for p in pairs(rows) do ApplyTag(p, nil) end
	Notify("Semua tanda dihapus", C.cyan)
end)
local ListHolder = New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, PgPlayers)
New("UIListLayout", {Padding = UDim.new(0, 6)}, ListHolder)
local EmptyLbl = Info(ListHolder, "Tidak ada player lain di server.", 20)

local function updateEmpty() EmptyLbl.Visible = next(rows) == nil end

local function addRow(p)
	if p == LP or rows[p] then return end
	local f, st = ItemFrame(ListHolder, 70)
	local bar = New("Frame", {Position = UDim2.fromOffset(0, 8), Size = UDim2.new(0, 3, 1, -16), BackgroundColor3 = C.cyan, BorderSizePixel = 0}, f)
	Corner(bar, FULL)
	local av = New("ImageLabel", {
		Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.fromRGB(10, 10, 14),
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=60&h=60",
	}, f)
	Corner(av, FULL)
	New("TextLabel", {
		Position = UDim2.fromOffset(52, 6), Size = UDim2.new(1, -160, 0, 18), BackgroundTransparency = 1, Text = p.DisplayName,
		Font = F_UI, TextSize = 15, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, f)
	New("TextLabel", {
		Position = UDim2.fromOffset(52, 24), Size = UDim2.new(1, -160, 0, 14), BackgroundTransparency = 1, Text = "@" .. p.Name,
		Font = F_CODE, TextSize = 10, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, f)

	local function mini(txt, x, cb)
		local b = New("TextButton", {
			Position = UDim2.new(1, x, 0, 10), Size = UDim2.fromOffset(44, 20), BackgroundColor3 = C.deep, Text = txt,
			Font = F_CODE, TextSize = 10, TextColor3 = C.text, AutoButtonColor = false,
		}, f)
		Corner(b, UDim.new(0, 6))
		New("UIStroke", {Color = C.red, Thickness = 1, Transparency = 0.4}, b)
		b.MouseEnter:Connect(function() Tw(b, 0.15, {BackgroundColor3 = C.red}) end)
		b.MouseLeave:Connect(function() Tw(b, 0.15, {BackgroundColor3 = C.deep}) end)
		b.MouseButton1Click:Connect(cb)
	end
	mini("TP", -100, function()
		local r = Root()
		local pr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r and pr then r.CFrame = pr.CFrame * CFrame.new(0, 0, 3) Notify("TP ke " .. p.DisplayName, C.green)
		else Notify("Player tidak tersedia", C.red) end
	end)
	mini("VIEW", -52, function()
		local ph = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if not ph then Notify("Player tidak tersedia", C.red) return end
		if Cam.CameraSubject == ph then
			Cam.CameraSubject = Hum()
			Notify("Spectate selesai", C.cyan)
		else
			Cam.CameraSubject = ph
			Notify("Spectate " .. p.DisplayName, C.green)
		end
	end)

	local box = New("Frame", {Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 0, 22), BackgroundTransparency = 1}, f)
	New("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5)}, box)
	local btns = {}
	for _, t in ipairs({"enemy", "friend", "watch"}) do
		local b = New("TextButton", {
			Size = UDim2.new(1 / 3, -4, 1, 0), Text = TagName[t], Font = F_UI, TextSize = 13, AutoButtonColor = false,
			BackgroundColor3 = C.bg, TextColor3 = TagColor[t],
		}, box)
		Corner(b, UDim.new(0, 6))
		local bs = New("UIStroke", {Color = TagColor[t], Thickness = 1, Transparency = 0.5}, b)
		b.MouseButton1Click:Connect(function()
			local new = (Tags[p.UserId] ~= t) and t or nil
			ApplyTag(p, new)
			Notify(p.DisplayName .. (new and ("  ->  " .. TagName[new]) or "  ->  netral"), new and TagColor[new] or C.cyan)
		end)
		btns[t] = {b = b, s = bs}
	end

	local function refresh()
		local cur = Tags[p.UserId]
		for t, x in pairs(btns) do
			local on = (cur == t)
			Tw(x.b, 0.2, {BackgroundColor3 = on and TagColor[t] or C.bg, TextColor3 = on and C.bg or TagColor[t]})
			Tw(x.s, 0.2, {Transparency = on and 0 or 0.5})
		end
		Tw(bar, 0.2, {BackgroundColor3 = cur and TagColor[cur] or C.cyan})
		Tw(st, 0.2, {Color = cur and TagColor[cur] or C.line})
	end
	rows[p] = {frame = f, refresh = refresh}
	refresh()
	updateEmpty()
end

local function removeRow(p)
	if rows[p] then rows[p].frame:Destroy() rows[p] = nil end
	destroyESP(p)
	updateEmpty()
end

for _, p in ipairs(Players:GetPlayers()) do addRow(p) hookPlayer(p) end
Players.PlayerAdded:Connect(function(p) addRow(p) hookPlayer(p) end)
Players.PlayerRemoving:Connect(removeRow)

-- WORLD -------------------------------------------------------
Section(PgWorld, "Lingkungan")
T.grav = Toggle(PgWorld, "Custom Gravity", "Ubah gravitasi dunia", function(v)
	S.gravOn = v
	if not v then workspace.Gravity = 196.2 end
end)
Slider(PgWorld, "Gravity", 0, 400, 196, function(v) S.gravity = v end)
Slider(PgWorld, "Jam Dunia", 0, 24, 14, function(v) Lighting.ClockTime = v end, 1)
Slider(PgWorld, "Brightness", 0, 6, 2, function(v) Lighting.Brightness = v end, 1)
T.fb = Toggle(PgWorld, "Fullbright", "Terang di mana-mana", function(v)
	if v then
		Lighting.Brightness = 2 Lighting.ClockTime = 14 Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(190, 190, 190)
	else
		Lighting.Brightness = L0.Brightness Lighting.ClockTime = L0.ClockTime
		Lighting.GlobalShadows = L0.GlobalShadows Lighting.Ambient = L0.Ambient
	end
end)
T.fog = Toggle(PgWorld, "No Fog", "Hilangkan kabut", function(v)
	if v then Lighting.FogEnd = 1e6 Lighting.FogStart = 1e6
	else Lighting.FogEnd = L0.FogEnd Lighting.FogStart = L0.FogStart end
end)
T.shadow = Toggle(PgWorld, "No Shadows", "Matikan bayangan (FPS naik)", function(v)
	Lighting.GlobalShadows = not v
end)

-- CAMERA ------------------------------------------------------
Section(PgCam, "Kamera")
T.fov = Toggle(PgCam, "Custom FOV", "Ubah sudut pandang", function(v)
	S.fovOn = v
	if not v then Cam.FieldOfView = 70 end
end)
Slider(PgCam, "FOV", 30, 120, 70, function(v) S.fov = v end)
Button(PgCam, "Unlock Zoom Kamera", function()
	LP.CameraMaxZoomDistance = 100000
	LP.CameraMinZoomDistance = 0
	Notify("Zoom kamera dibuka", C.green)
end)
Button(PgCam, "Berhenti Spectate", function()
	local h = Hum()
	if h then Cam.CameraSubject = h end
	Notify("Kamera kembali normal", C.green)
end)
Section(PgCam, "Overlay")
T.hud = Toggle(PgCam, "FPS / Ping HUD", "Tampilkan FPS dan ping", function(v) Hud.Visible = v end)
T.cross = Toggle(PgCam, "Crosshair", "Titik bidik di tengah layar", function(v) Cross.Visible = v end)

-- TELEPORT ----------------------------------------------------
Section(PgTp, "Teleport")
Button(PgTp, "Simpan Posisi", function()
	local r = Root()
	if r then savedCF = r.CFrame Notify("Posisi disimpan", C.green) end
end)
Button(PgTp, "Teleport ke Posisi Tersimpan", function()
	local r = Root()
	if r and savedCF then r.CFrame = savedCF Notify("Kembali ke posisi tersimpan", C.green)
	else Notify("Belum ada posisi tersimpan", C.red) end
end)
Button(PgTp, "Teleport ke Spawn", function()
	local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	local r = Root()
	if sp and r then r.CFrame = sp.CFrame + Vector3.new(0, 4, 0) Notify("TP ke Spawn", C.green)
	else Notify("Spawn tidak ditemukan", C.red) end
end)
Button(PgTp, "Tampilkan Koordinat", function()
	local r = Root()
	if r then
		local p = r.Position
		Notify(string.format("%d, %d, %d", p.X, p.Y, p.Z), C.green)
	end
end)

-- MISC --------------------------------------------------------
Section(PgMisc, "Lainnya")
T.afk = Toggle(PgMisc, "Anti AFK", "Tidak ke-kick karena diam", function(v) S.afk = v end)
T.afk.Set(true, true)
T.notif = Toggle(PgMisc, "Notifikasi", "Tampilkan pop-up status", function(v) toastOn = v end)
T.notif.Set(true, true)
Button(PgMisc, "Rejoin Server", function() TeleportService:Teleport(game.PlaceId, LP) end)
Section(PgMisc, "Keybind")
Info(PgMisc, "RightShift  : Buka / Tutup UI\nF  : Fly ON/OFF\nSpace / E  : Naik     Q / Ctrl  : Turun", 52)
Button(PgMisc, "Hancurkan UI", function()
	for _, t in pairs(T) do if t.Get() then t.Set(false) end end
	for _, c in ipairs(conns) do c:Disconnect() end
	stopFly()
	for p in pairs(esp) do destroyESP(p) end
	Gui:Destroy()
end)

SelectTab(tabs[1])

----------------------------------------------------------------
-- KEYBIND
----------------------------------------------------------------
table.insert(conns, UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	if i.KeyCode == Enum.KeyCode.RightShift then
		if opened then CloseUI() else Open() end
	elseif i.KeyCode == Enum.KeyCode.F then
		T.fly.Set(not T.fly.Get())
	end
end))

----------------------------------------------------------------
-- INTRO
----------------------------------------------------------------
task.delay(0.3, function()
	Tw(Orb, 0.7, {Size = UDim2.fromOffset(ORB, ORB)}, Enum.EasingStyle.Back)
	Notify("FOX HUBS loaded", C.red)
end)
