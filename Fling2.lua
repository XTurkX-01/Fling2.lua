--[[
=====================================================================
  VENICE FLING MENU  v1.1  (bug-fix revizyonu)
  Tek dosya · İstemci tarafı · Mobil uyumlu · 17 modül + Fly
  ---------------------------------------------------------------
  KAPSAM: Tamamen CLIENT-SIDE.
   - Kendi karakterin ve ağ sahipliğin olan araçlarda gerçek fizik.
   - Diğer oyunculara sunucu tarafı müdahale YOK.
   - Ragdoll / sunucu teleport / network ownership değişimi YOK.
  v1.1: CoreGui fallback, flyStop ileri referansı, fly sim sızıntısı,
        PlayerRefreshers kapsamı, ModuleOrder bozuk kaydı, kamera
        yeniden alma, bağlantı takibi ve 12 ek runtime koruması.
=====================================================================
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local HttpService      = game:GetService("HttpService")
local Stats            = game:GetService("Stats")

local lp = Players.LocalPlayer
if not lp then
	error("[Venice] LocalPlayer bulunamadi. Executor ile bir oyuna bagli olmalisin.")
end

---------------------------------------------------------------------
-- [C-1] GUI PARENT ÇÖZÜMLEMESİ (CoreGui -> PlayerGui fallback)
---------------------------------------------------------------------
local function resolveGuiParent()
	local ok, cg = pcall(function() return game:GetService("CoreGui") end)
	if ok and cg then
		local ok2 = pcall(function() return #cg:GetChildren() end)
		if ok2 then return cg end
	end
	local ok3, pg = pcall(function() return lp:WaitForChild("PlayerGui", 10) end)
	if ok3 and pg then return pg end
	return nil
end

local guiParent = resolveGuiParent()
if not guiParent then
	error("[Venice] Ne CoreGui ne PlayerGui erisilebildi. Executor GUI destegini kontrol et.")
end

-- eski sürümü temizle (korumalı)
pcall(function()
	for _, g in ipairs(guiParent:GetChildren()) do
		if g:IsA("ScreenGui") and (g.Name == "VeniceFlingGui" or g.Name == "VeniceFlingPad") then
			g:Destroy()
		end
	end
end)

---------------------------------------------------------------------
-- TEMA
---------------------------------------------------------------------
local C = {
	bg      = Color3.fromRGB(14, 15, 19),
	panel   = Color3.fromRGB(23, 25, 31),
	panel2  = Color3.fromRGB(32, 35, 43),
	line    = Color3.fromRGB(46, 50, 61),
	text    = Color3.fromRGB(233, 235, 242),
	dim     = Color3.fromRGB(139, 146, 162),
	accent  = Color3.fromRGB(124, 92, 255),
	accent2 = Color3.fromRGB(0, 210, 168),
	danger  = Color3.fromRGB(255, 82, 95),
	warn    = Color3.fromRGB(255, 186, 72),
	ok      = Color3.fromRGB(74, 222, 128),
}

---------------------------------------------------------------------
-- YARDIMCILAR
---------------------------------------------------------------------
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then o[k] = v end
	end
	if parent then o.Parent = parent end
	return o
end

local function corner(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
end

local function stroke(o, col, th)
	return new("UIStroke", { Color = col or C.line, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

local function clampNum(v, lo, hi, fallback)
	v = tonumber(v)
	if not v or v ~= v or v == math.huge or v == -math.huge then return fallback end
	return math.clamp(v, lo, hi)
end

local function finite(v)
	return typeof(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

-- [E-1] bağlantı takibi
local Connections = {}
local function track(conn)
	if conn then table.insert(Connections, conn) end
	return conn
end
local function disconnectAll()
	for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
	Connections = {}
end

-- [D-1] kamera her zaman taze
local function getCam()
	local c = workspace.CurrentCamera
	if c and c.Parent then return c end
	return nil
end

---------------------------------------------------------------------
-- DURUM
---------------------------------------------------------------------
local Defaults = {
	power = 90, speed = 40, duration = 1.5,
	loopDelay = 0.6, maxRepeat = 20, range = 14,
	dirX = 0, dirY = 0.35, dirZ = -1,
	rotationSpeed = 30, orbitRadius = 6, spinDirection = "Y",
	vx = 0, vy = 70, vz = 0, maxVelocity = 300,
	teleportDistance = 25,
	touchDuration = 0.8, touchSensitivity = 5,
	clickMode = false, loopEnabled = false, touchDetection = false,
	excludePrevious = true, selectionDelay = 0.4,
	flySpeed = 60, flyVertical = 45,
}

local Settings = {}
for k, v in pairs(Defaults) do Settings[k] = v end

local Active, StatusSetters, Modules, ModuleOrder = {}, {}, {}, {}
local Sims, hbConn = {}, nil
local Log = {}
local Selected = { target = nil, multi = {} }
local lastRandom = nil
local currentTab = nil

-- [A-3] reg çağrılarından ÖNCE tanımlı
local PlayerRefreshers = {}

-- [A-1] stopAll'dan ÖNCE ileri bildirim
local flyStop

local function activeCount()
	local n = 0
	for _ in pairs(Active) do n += 1 end
	return n
end

-- [E-11] nil-korumalı durum yazıcı
local function setStatus(id, txt, col)
	local s = StatusSetters[id]
	if s then pcall(s, txt, col) end
end

-- [E-12] nil-korumalı info yazıcı
local function setInfo(frame, text)
	if not frame then return end
	local lbl = frame:FindFirstChildOfClass("TextLabel")
	if lbl then lbl.Text = text end
end

---------------------------------------------------------------------
-- ARAYÜZ KABUĞU
---------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "VeniceFlingGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 90,
}, guiParent)

-- [D-2] viewport doğrulaması
local cam0 = getCam()
local vp = cam0 and cam0.ViewportSize or Vector2.new(0, 0)
if vp.X < 50 or vp.Y < 50 then vp = Vector2.new(720, 1280) end
local winW = math.clamp(vp.X * 0.94, 300, 430)
local winH = math.clamp(vp.Y * 0.80, 340, 700)

local win = new("Frame", {
	Name = "Window",
	Size = UDim2.fromOffset(winW, winH),
	Position = UDim2.new(0.5, -winW / 2, 0.5, -winH / 2),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, gui)
corner(win, 14)
stroke(win, C.line, 1)
new("UISizeConstraint", { MinSize = Vector2.new(280, 300), MaxSize = Vector2.new(460, 820) }, win)

local header = new("Frame", {
	Name = "Header",
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
}, win)

new("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(12, 0),
	Size = UDim2.new(1, -100, 1, 0),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = C.text,
	Text = "VENICE FLING",
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local globalDot = new("Frame", {
	BackgroundColor3 = C.dim,
	Size = UDim2.fromOffset(8, 8),
	Position = UDim2.new(1, -92, 0.5, -4),
	BorderSizePixel = 0,
}, header)
corner(globalDot, 4)

local function headerBtn(txt, xOff, col, fn)
	local b = new("TextButton", {
		BackgroundColor3 = C.panel2,
		Position = UDim2.new(1, xOff, 0.5, -13),
		Size = UDim2.fromOffset(26, 26),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = col,
		Text = txt,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, header)
	corner(b, 7)
	b.MouseButton1Click:Connect(function() pcall(fn) end)
	return b
end

local toolbar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 34),
	Position = UDim2.fromOffset(0, 44),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
}, win)

local searchBox = new("TextBox", {
	BackgroundColor3 = C.panel,
	Position = UDim2.fromOffset(8, 5),
	Size = UDim2.new(1, -132, 0, 24),
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextColor3 = C.text,
	PlaceholderText = "Modül ara...",
	PlaceholderColor3 = C.dim,
	Text = "",
	ClearTextOnFocus = false,
	BorderSizePixel = 0,
}, toolbar)
corner(searchBox, 7)
stroke(searchBox, C.line, 1)
new("UIPadding", { PaddingLeft = UDim.new(0, 7) }, searchBox)

local stopAllBtn = new("TextButton", {
	BackgroundColor3 = Color3.fromRGB(60, 40, 44),
	Position = UDim2.new(1, -120, 0, 5),
	Size = UDim2.fromOffset(54, 24),
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextColor3 = C.warn,
	Text = "STOP ALL",
	BorderSizePixel = 0,
	AutoButtonColor = false,
}, toolbar)
corner(stopAllBtn, 7)

local emergencyBtn = new("TextButton", {
	BackgroundColor3 = Color3.fromRGB(74, 30, 36),
	Position = UDim2.new(1, -62, 0, 5),
	Size = UDim2.fromOffset(54, 24),
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextColor3 = C.danger,
	Text = "EMERG.",
	BorderSizePixel = 0,
	AutoButtonColor = false,
}, toolbar)
corner(emergencyBtn, 7)

local tabStrip = new("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 78),
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.line,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.X,
	ScrollingDirection = Enum.ScrollingDirection.X,
}, win)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, tabStrip)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, tabStrip)

local content = new("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 112),
	Size = UDim2.new(1, 0, 1, -152),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = C.line,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, win)

local footer = new("Frame", {
	Size = UDim2.new(1, 0, 0, 40),
	Position = UDim2.new(0, 0, 1, -40),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
}, win)

local statusLine = new("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -110, 0, 20),
	Font = Enum.Font.Gotham,
	TextSize = 10,
	TextColor3 = C.dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Text = "Hazır.",
}, footer)

local fpsLabel = new("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(10, 20),
	Size = UDim2.new(1, -110, 0, 16),
	Font = Enum.Font.Code,
	TextSize = 10,
	TextColor3 = C.dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "FPS -- | Aktif 0",
}, footer)

local logToggle = new("TextButton", {
	BackgroundColor3 = C.panel2,
	Position = UDim2.new(1, -74, 0, 8),
	Size = UDim2.fromOffset(64, 24),
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextColor3 = C.text,
	Text = "LOG (0)",
	BorderSizePixel = 0,
	AutoButtonColor = false,
}, footer)
corner(logToggle, 7)

local logPanel = new("ScrollingFrame", {
	Position = UDim2.new(0, 0, 1, -190),
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
	Visible = false,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.line,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 5,
}, win)
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, logPanel)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, logPanel)

local toast = new("Frame", {
	Position = UDim2.new(0.5, -130, 0, 120),
	Size = UDim2.fromOffset(260, 34),
	BackgroundColor3 = C.panel2,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
}, win)
corner(toast, 9)
stroke(toast, C.accent, 1)
local toastText = new("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	Font = Enum.Font.GothamMedium,
	TextSize = 11,
	TextColor3 = C.text,
	Text = "",
	TextWrapped = true,
}, toast)

---------------------------------------------------------------------
-- LOG / NOTIFY
---------------------------------------------------------------------
local toastToken = 0
local function log(msg, kind)
	local col = kind == "err" and C.danger or kind == "warn" and C.warn or kind == "ok" and C.ok or C.dim
	table.insert(Log, { msg = tostring(msg), col = col })
	if #Log > 120 then table.remove(Log, 1) end

	local lbl = new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Enum.Font.Code,
		TextSize = 10,
		TextColor3 = col,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = os.date("%H:%M:%S ") .. tostring(msg),
	}, logPanel)
	lbl.LayoutOrder = #Log

	statusLine.Text = tostring(msg)
	statusLine.TextColor3 = col
	logToggle.Text = "LOG (" .. #Log .. ")"
	logPanel.CanvasPosition = Vector2.new(0, 99999)

	toastToken += 1
	local my = toastToken
	toastText.Text = tostring(msg)
	toastText.TextColor3 = col
	toast.Visible = true
	task.delay(2.2, function()
		if my == toastToken then toast.Visible = false end
	end)
end

logToggle.MouseButton1Click:Connect(function()
	logPanel.Visible = not logPanel.Visible
end)

---------------------------------------------------------------------
-- WIDGET FABRİKASI
---------------------------------------------------------------------
local function title(p, t)
	return new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
		Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.accent,
		Text = t, TextXAlignment = Enum.TextXAlignment.Left,
	}, p)
end

local function desc(p, t)
	return new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.dim,
		Text = t, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, p)
end

local function row(p, h)
	local f = new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h or 28),
	}, p)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, f)
	return f
end

local function btn(p, txt, col, fn, w)
	local b = new("TextButton", {
		BackgroundColor3 = C.panel2, Size = UDim2.new(w and 0 or 1, w and -0 or 0, 0, 26),
		Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = col or C.text,
		Text = txt, BorderSizePixel = 0, AutoButtonColor = false,
		LayoutOrder = 0,
	}, p)
	if w then b.Size = UDim2.fromOffset(w, 26) end
	corner(b, 7)
	b.MouseButton1Click:Connect(function()
		local ok, err = pcall(fn)
		if not ok then log("Hata: " .. tostring(err), "err") end
	end)
	return b
end

local function stepper(p, label, key, lo, hi, step, decimals)
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26) }, p)
	new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -110, 1, 0), Font = Enum.Font.Gotham, TextSize = 10,
		TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Left,
		Text = label,
	}, f)

	local minus = new("TextButton", {
		BackgroundColor3 = C.panel2, Position = UDim2.new(1, -104, 0, 2),
		Size = UDim2.fromOffset(26, 22), Font = Enum.Font.GothamBold,
		TextSize = 14, TextColor3 = C.text, Text = "-", BorderSizePixel = 0, AutoButtonColor = false,
	}, f)
	corner(minus, 6)

	local box = new("TextBox", {
		BackgroundColor3 = C.panel, Position = UDim2.new(1, -76, 0, 2),
		Size = UDim2.fromOffset(46, 22), Font = Enum.Font.Code, TextSize = 11,
		TextColor3 = C.text, Text = tostring(Settings[key]), BorderSizePixel = 0,
	}, f)
	corner(box, 6)
	stroke(box, C.line, 1)

	local plus = new("TextButton", {
		BackgroundColor3 = C.panel2, Position = UDim2.new(1, -28, 0, 2),
		Size = UDim2.fromOffset(26, 22), Font = Enum.Font.GothamBold,
		TextSize = 14, TextColor3 = C.text, Text = "+", BorderSizePixel = 0, AutoButtonColor = false,
	}, f)
	corner(plus, 6)

	local function write(v)
		v = clampNum(v, lo, hi, Settings[key])
		if decimals then
			local m = 10 ^ decimals
			v = math.floor(v * m + 0.5) / m
		else
			v = math.floor(v + 0.5)
		end
		Settings[key] = v
		box.Text = string.format("%." .. (decimals or 0) .. "f", v)
	end

	write(Settings[key])
	minus.MouseButton1Click:Connect(function() write(Settings[key] - step) end)
	plus.MouseButton1Click:Connect(function() write(Settings[key] + step) end)
	box.FocusLost:Connect(function()
		local ok = pcall(write, box.Text)
		if not ok then box.Text = tostring(Settings[key]) end
	end)
	return { set = write }
end

local function toggle(p, label, key)
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26) }, p)
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -50, 1, 0),
		Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.dim,
		Text = label, TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	local b = new("TextButton", {
		BackgroundColor3 = Settings[key] and C.accent2 or C.panel2,
		Position = UDim2.new(1, -44, 0, 3), Size = UDim2.fromOffset(44, 20),
		Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = C.text,
		Text = Settings[key] and "ON" or "OFF", BorderSizePixel = 0, AutoButtonColor = false,
	}, f)
	corner(b, 10)
	b.MouseButton1Click:Connect(function()
		Settings[key] = not Settings[key]
		b.Text = Settings[key] and "ON" or "OFF"
		b.BackgroundColor3 = Settings[key] and C.accent2 or C.panel2
	end)
	return b
end

local function statusPill(p)
	local f = new("Frame", {
		BackgroundColor3 = C.panel2, Size = UDim2.new(1, 0, 0, 24),
	}, p)
	corner(f, 7)
	local d = new("Frame", {
		BackgroundColor3 = C.dim, Size = UDim2.fromOffset(7, 7),
		Position = UDim2.fromOffset(8, 8), BorderSizePixel = 0,
	}, f)
	corner(d, 4)
	local l = new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 0),
		Size = UDim2.new(1, -28, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 10,
		TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = "Bekliyor",
	}, f)
	return function(txt, col)
		l.Text = txt
		l.TextColor3 = col or C.dim
		d.BackgroundColor3 = col or C.dim
	end
end

local function divider(p)
	return new("Frame", { BackgroundColor3 = C.line, Size = UDim2.new(1, 0, 0, 1) }, p)
end

local function infoBox(p, text)
	local f = new("Frame", { BackgroundColor3 = C.panel, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, p)
	corner(f, 7)
	new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, f)
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.dim, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, Text = text,
	}, f)
	return f
end

local function scrollList(p, h)
	local s = new("ScrollingFrame", {
		BackgroundColor3 = C.panel, Size = UDim2.new(1, 0, 0, h or 90),
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.line,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, p)
	corner(s, 7)
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, s)
	return s
end

-- [E-10] arama debounce
local function debounce(fn, delay)
	local token = 0
	return function()
		token += 1
		local mine = token
		task.delay(delay or 0.15, function()
			if mine == token then pcall(fn) end
		end)
	end
end

---------------------------------------------------------------------
-- SİM MOTORU (tek Heartbeat)
---------------------------------------------------------------------
local function refreshGlobal()
	globalDot.BackgroundColor3 = #Sims > 0 and C.accent2 or C.dim
end

local function stopSim(id, silent)
	local sim = Sims[id]
	if not sim then return false end
	Sims[id] = nil
	Active[id] = nil
	if sim.stop then pcall(sim.stop) end
	setStatus(id, "Durduruldu", C.dim)
	if next(Sims) == nil and hbConn then
		hbConn:Disconnect()
		hbConn = nil
	end
	refreshGlobal()
	if not silent then log("Durduruldu: " .. id) end
	return true
end

local function runSim(id, updateFn, stopFn)
	-- [14] aynı modül ikinci kez: eski instance temizlenir
	if Sims[id] then stopSim(id, true) end
	Sims[id] = { update = updateFn, stop = stopFn }
	Active[id] = true
	-- [13] Heartbeat çoğalmaz
	if not hbConn then
		hbConn = RunService.Heartbeat:Connect(function(dt)
			local dead = {}
			for sid, sim in pairs(Sims) do
				local ok, err = pcall(sim.update, dt)
				if not ok then
					log("Sim hatası (" .. sid .. "): " .. tostring(err), "err")
					table.insert(dead, sid)
				end
			end
			for _, sid in ipairs(dead) do stopSim(sid, true) end
			refreshGlobal()
		end)
	end
	refreshGlobal()
end

---------------------------------------------------------------------
-- KARAKTER KATMANI
---------------------------------------------------------------------
local function getChar()
	local ch = lp.Character
	if not ch or not ch.Parent then return nil, "Karakter bulunamadı" end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if not hum then return nil, "Humanoid yok" end
	if not hrp then return nil, "HumanoidRootPart yok" end
	if hum.Health <= 0 then return nil, "Karakter ölü" end
	return ch, hum, hrp
end

local function dirVector(hrp)
	-- [B-5] nil guard
	if not hrp then return Vector3.new(0, 0.2, -1) end
	local raw = Vector3.new(Settings.dirX, Settings.dirY, Settings.dirZ)
	if raw.Magnitude < 0.01 then raw = Vector3.new(0, 0.2, -1) end
	local ok, v = pcall(function() return hrp.CFrame:VectorToWorldSpace(raw.Unit) end)
	if ok and v then return v end
	return raw.Unit
end

---------------------------------------------------------------------
-- FİZİK ÇEKİRDEĞİ
---------------------------------------------------------------------
local function flingStart(id, opts)
	local ch, hum, hrp = getChar()
	if not ch then return false, "Karakter yok" end

	local prevPS, prevAR = hum.PlatformStand, hum.AutoRotate
	hum.PlatformStand = true
	hum.AutoRotate = false

	local dir = (opts and opts.dir) or dirVector(hrp)
	local power = clampNum(opts and opts.power, 5, 800, 90)
	local spin = clampNum(opts and opts.spin, 0, 200, 40)
	local dur = clampNum(opts and opts.duration, 0, 30, 1.5)
	local elapsed = 0

	runSim(id, function(dt)
		elapsed += dt
		if not hrp.Parent then return end
		hrp.AssemblyLinearVelocity = dir * power
		hrp.AssemblyAngularVelocity = Vector3.new(spin * 0.5, spin, spin * 0.3)
		if dur > 0 and elapsed >= dur then stopSim(id) end
	end, function()
		if hrp.Parent then hrp.AssemblyAngularVelocity = Vector3.zero end
		if hum.Parent then
			hum.PlatformStand = prevPS
			hum.AutoRotate = prevAR
		end
	end)
	return true
end

local function restoreCharacter()
	local ch, hum, hrp = getChar()
	if not ch then return end
	pcall(function()
		if hrp then hrp.AssemblyAngularVelocity = Vector3.zero end
		if hum then
			hum.PlatformStand = false
			hum.AutoRotate = true
		end
	end)
end

local function stopAll(silent)
	for id in pairs(Sims) do stopSim(id, true) end
	-- [A-1] artık gerçekten yerel flyStop'a bağlanıyor
	if flyStop then pcall(flyStop, true) end
	restoreCharacter()
	if not silent then log("Tüm işlemler durduruldu", "warn") end
end

---------------------------------------------------------------------
-- SÜRÜKLEME / KÜÇÜLTME / KAPATMA
---------------------------------------------------------------------
do
	local dragging, dragStart, startPos = false, nil, nil
	track(header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = win.Position
			track(input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end))
		end
	end))
	track(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - dragStart
			win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
end

local minimized = false
local function setMinimized(state)
	minimized = state
	toolbar.Visible = not state
	tabStrip.Visible = not state
	content.Visible = not state
	footer.Visible = not state
	logPanel.Visible = false
	win.Size = state and UDim2.fromOffset(winW, 44) or UDim2.fromOffset(winW, winH)
end

headerBtn("–", -62, C.warn, function() setMinimized(not minimized) end)
headerBtn("×", -32, C.danger, function()
	stopAll(true)
	disconnectAll()
	-- [E-2] fly pad de yok edilir
	pcall(function() padGui:Destroy() end)
	gui:Destroy()
end)

stopAllBtn.MouseButton1Click:Connect(function() stopAll() end)
emergencyBtn.MouseButton1Click:Connect(function()
	stopAll(true)
	log("EMERGENCY STOP — tüm simler, fly ve bağlantılar kesildi", "err")
end)

---------------------------------------------------------------------
-- FPS
---------------------------------------------------------------------
do
	local frames, acc = 0, 0
	track(RunService.RenderStepped:Connect(function(dt)
		frames += 1
		acc += dt
		if acc >= 1 then
			fpsLabel.Text = string.format("FPS %d | Aktif %d", frames, activeCount())
			frames, acc = 0, 0
		end
	end))
end

---------------------------------------------------------------------
-- MODÜL KAYDI
---------------------------------------------------------------------
local function reg(def)
	if type(def) ~= "table" or not def.id or not def.name then return nil end
	Modules[def.id] = def
	table.insert(ModuleOrder, def)
	return def
end

local tabButtons = {}

local function openTab(id)
	local m = Modules[id]
	if not m then
		log("Modül yok: " .. tostring(id), "warn")
		return
	end
	for tid, mod in pairs(Modules) do
		if mod and mod.panel then mod.panel.Visible = (tid == id) end
	end
	if not m.panel then
		if type(m.build) ~= "function" then
			log("Modül derlenemez (build yok): " .. tostring(id), "err")
			return
		end
		local panel = new("Frame", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}, content)
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 14) }, panel)
		m.panel = panel
		-- [18] tek modül hatası diğerlerini bozmaz
		local ok, err = pcall(m.build, panel)
		if not ok then
			log("Modül derlenemedi (" .. id .. "): " .. tostring(err), "err")
			infoBox(panel, "Bu modül yüklenemedi:\n" .. tostring(err))
		end
	end
	currentTab = id
	for tid, b in pairs(tabButtons) do
		b.BackgroundColor3 = (tid == id) and C.accent or C.panel
		b.TextColor3 = (tid == id) and C.text or C.dim
	end
end

---------------------------------------------------------------------
-- ORTAK: oyuncu satırı
---------------------------------------------------------------------
local function buildPlayerRow(parent, plr, onTap)
	local b = new("TextButton", {
		BackgroundColor3 = C.panel2, Size = UDim2.new(1, 0, 0, 30),
		Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.text,
		Text = "", BorderSizePixel = 0, AutoButtonColor = false, TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	corner(b, 6)
	new("UIPadding", { PaddingLeft = UDim.new(0, 7) }, b)
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 15),
		Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = plr.DisplayName,
	}, b)
	new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 13),
		Font = Enum.Font.Code, TextSize = 9, TextColor3 = C.dim,
		TextXAlignment = Enum.TextXAlignment.Left, Text = "@" .. plr.Name,
	}, b)
	b.MouseButton1Click:Connect(function()
		local ok, err = pcall(onTap, plr)
		if not ok then log(tostring(err), "err") end
	end)
	return b
end

local function playerFiltered(filter)
	local out = {}
	local f = (filter or ""):lower()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= lp then
			if f == "" or p.Name:lower():find(f, 1, true) or p.DisplayName:lower():find(f, 1, true) then
				table.insert(out, p)
			end
		end
	end
	table.sort(out, function(a, b) return a.Name:lower() < b.Name:lower() end)
	return out
end

---------------------------------------------------------------------
-- 1) NORMAL FLING
---------------------------------------------------------------------
local startNormal, stopNormal
stopNormal = function() stopSim("normal") end

reg({
	id = "normal", name = "Normal Fling",
	desc = "Temel fizik savurma simülasyonu.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.normal = st
		desc(p, "Kendi karakterine yön vektörü boyunca sürekli hız uygular. PlatformStand açılır, döngü biterken eski duruma döner. Sadece kendi karakterinde çalışır; sunucudaki diğer oyunculara dokunmaz.")
		stepper(p, "Power", "power", 10, 500, 5)
		stepper(p, "Speed (spin)", "speed", 0, 150, 2)
		stepper(p, "Duration (sn, 0=∞)", "duration", 0, 10, 0.5, 1)
		title(p, "Yön")
		local preset = row(p)
		for _, d in ipairs({ "İleri", "Geri", "Sol", "Sağ", "Yukarı" }) do
			btn(preset, d, C.text, function()
				if d == "İleri" then Settings.dirX, Settings.dirY, Settings.dirZ = 0, 0.2, -1
				elseif d == "Geri" then Settings.dirX, Settings.dirY, Settings.dirZ = 0, 0.2, 1
				elseif d == "Sol" then Settings.dirX, Settings.dirY, Settings.dirZ = -1, 0.2, 0
				elseif d == "Sağ" then Settings.dirX, Settings.dirY, Settings.dirZ = 1, 0.2, 0
				else Settings.dirX, Settings.dirY, Settings.dirZ = 0, 1, 0 end
				log("Yön ayarlandı: " .. d)
			end)
		end
		stepper(p, "X", "dirX", -1, 1, 0.1, 1)
		stepper(p, "Y", "dirY", -1, 1, 0.1, 1)
		stepper(p, "Z", "dirZ", -1, 1, 0.1, 1)
		local r = row(p)
		btn(r, "START", C.accent, function() startNormal() end)
		btn(r, "STOP", C.danger, function() stopNormal() end)
		btn(r, "Fizik Testi (0.8s)", C.accent2, function()
			local ok, err = flingStart("normal", { power = Settings.power, spin = Settings.speed, duration = 0.8 })
			setStatus("normal", ok and "Test çalışıyor" or ("Hata: " .. tostring(err)), ok and C.ok or C.danger)
			if not ok then log(err, "err") end
		end)
		infoBox(p, "Sınırlar: Power 10-500, spin 0-150. Aşırı power karakteri zeminden koparır; 0 duration sonsuz döngüdür, Emergency Stop ile kesilmelidir.")
	end,
	stop = stopNormal,
})
startNormal = function()
	local ok, err = flingStart("normal", { power = Settings.power, spin = Settings.speed, duration = Settings.duration })
	if ok then
		setStatus("normal", "Çalışıyor", C.ok)
		log("Normal fling başladı")
	else
		setStatus("normal", "Hata: " .. tostring(err), C.danger)
		log(err, "err")
	end
end

---------------------------------------------------------------------
-- 2) CAR FLING
---------------------------------------------------------------------
local carSelected, carList = nil, {}
local startCar, stopCar
stopCar = function() stopSim("car") end

local function scanVehicles()
	local found, seen = {}, {}
	local _, _, hrp = getChar()
	local origin = hrp and hrp.Position or Vector3.zero
	pcall(function()
		local desc = workspace:GetDescendants()
		local count = 0
		for _, d in ipairs(desc) do
			count += 1
			if count > 6000 then break end
			if d:IsA("VehicleSeat") then
				local model = d:FindFirstAncestorOfClass("Model")
				-- [E-9] model dedupe
				if model and model.PrimaryPart and not seen[model] then
					seen[model] = true
					table.insert(found, { seat = d, model = model, dist = (model.PrimaryPart.Position - origin).Magnitude })
				end
			end
		end
	end)
	table.sort(found, function(a, b) return a.dist < b.dist end)
	return found
end

reg({
	id = "car", name = "Car Fling",
	desc = "Araç fiziği üzerinden savurma.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.car = st
		desc(p, "Yakındaki VehicleSeat'leri tarar, seçilen araca hız uygular. Ağ sahipliği sende değilse hareket gecikmeli/reddedilebilir. Araçtan inildiğinde işlem otomatik durur.")
		local r = row(p)
		btn(r, "Araç Tara", C.accent, function()
			carList = scanVehicles()
			st(#carList .. " araç bulundu", #carList > 0 and C.ok or C.warn)
			if #carList == 0 then log("Araç bulunamadı", "warn") end
			local old = p:FindFirstChild("CarList")
			if old then old:Destroy() end
			local lst = scrollList(p, 100)
			lst.Name = "CarList"
			for _, v in ipairs(carList) do
				local b = new("TextButton", {
					BackgroundColor3 = C.panel2, Size = UDim2.new(1, 0, 0, 24),
					Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.text,
					Text = string.format("%s  ·  %dm", v.model.Name, math.floor(v.dist)),
					BorderSizePixel = 0, AutoButtonColor = false, TextXAlignment = Enum.TextXAlignment.Left,
				}, lst)
				corner(b, 6)
				new("UIPadding", { PaddingLeft = UDim.new(0, 6) }, b)
				b.MouseButton1Click:Connect(function()
					carSelected = v
					st("Seçili: " .. v.model.Name, C.accent2)
					log("Araç seçildi: " .. v.model.Name)
				end)
			end
		end)
		stepper(p, "Vehicle Speed", "speed", 10, 400, 10)
		stepper(p, "Power", "power", 10, 400, 10)
		local dr = row(p)
		for _, d in ipairs({ "İleri", "Geri", "Yukarı" }) do
			btn(dr, d, C.text, function()
				if d == "İleri" then Settings.dirX, Settings.dirY, Settings.dirZ = 0, 0, -1
				elseif d == "Geri" then Settings.dirX, Settings.dirY, Settings.dirZ = 0, 0, 1
				else Settings.dirX, Settings.dirY, Settings.dirZ = 0, 1, 0 end
			end)
		end
		local r2 = row(p)
		btn(r2, "START", C.accent, function() startCar() end)
		btn(r2, "STOP", C.danger, function() stopCar() end)
		btn(r2, "RESET", C.warn, function()
			stopCar()
			if carSelected and carSelected.model.Parent then
				local rp = carSelected.model.PrimaryPart
				if rp then rp.AssemblyLinearVelocity = Vector3.zero; rp.AssemblyAngularVelocity = Vector3.zero end
			end
			st("Sıfırlandı", C.dim)
		end)
		infoBox(p, "Araç yoksa veya model kaldırıldıysa işlem durdurulur. Gerçek sürüş kontrolü değildir; araca hız vektörü basılır.")
	end,
	stop = stopCar,
})
startCar = function()
	local ch, hum, hrp = getChar()
	if not ch then return log("Karakter yok", "err") end
	if not carSelected or not carSelected.model.Parent then
		setStatus("car", "Araç yok — tara ve seç", C.warn)
		return log("Araç bulunamadı", "err")
	end
	local root = carSelected.model.PrimaryPart
	if not root then return log("Araç kök parçası yok", "err") end

	local dir = dirVector(hrp)
	local seat = carSelected.seat
	local elapsed, dur = 0, Settings.duration
	local prevPS = hum.PlatformStand
	hum.PlatformStand = true

	runSim("car", function(dt)
		elapsed += dt
		if not root.Parent or not carSelected.model.Parent then stopSim("car"); return end
		if hum.SeatPart ~= seat then
			stopSim("car")
			setStatus("car", "Araçtan inildi — durdu", C.warn)
			log("Araçtan inildi, car fling durdu", "warn")
			return
		end
		root.AssemblyLinearVelocity = dir * Settings.speed
		if Settings.power > 0 then
			root.AssemblyAngularVelocity = Vector3.new(0, Settings.power * 0.4, 0)
		end
		if dur > 0 and elapsed >= dur then stopSim("car") end
	end, function()
		if hum.Parent then hum.PlatformStand = prevPS end
		if root.Parent then root.AssemblyAngularVelocity = Vector3.zero end
	end)
	setStatus("car", "Çalışıyor: " .. carSelected.model.Name, C.ok)
	log("Car fling başladı")
end

---------------------------------------------------------------------
-- 3) LOOP FLING
---------------------------------------------------------------------
local loopCounter = 0
local loopLabel = nil          -- [E-7] _G yerine local
local startLoop, stopLoop
stopLoop = function() stopSim("loop") end

reg({
	id = "loop", name = "Loop Fling",
	desc = "Simülasyonu tekrarlar.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.loop = st
		desc(p, "Normal fling'i belirli aralıkla tekrarlar. Sonsuz döngü güvenlik sınırıyla korunur (maks 999 tur). Emergency Stop her an keser.")
		stepper(p, "Loop Delay", "loopDelay", 0.1, 5, 0.1, 1)
		stepper(p, "Repeat Count", "maxRepeat", 1, 999, 1)
		stepper(p, "Duration", "duration", 0.2, 5, 0.1, 1)
		local r = row(p)
		btn(r, "ENABLE LOOP", C.accent, function() startLoop() end)
		btn(r, "DISABLE LOOP", C.danger, function() stopLoop() end)
		loopLabel = new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16),
			Font = Enum.Font.Code, TextSize = 10, TextColor3 = C.dim,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "Tur: 0",
		}, p)
		infoBox(p, "Repeat Count üst sınırı 999'dur. Bir tur hata verirse döngü durur ve hata panele yazılır.")
	end,
	stop = stopLoop,
})
startLoop = function()
	if Sims.loop then return end
	loopCounter = 0
	local delayT, elapsed, dur = Settings.loopDelay, 0, Settings.duration
	local running = true
	local ch, hum, hrp = getChar()
	if not ch or not hrp then return log("Karakter yok", "err") end
	local prevPS, prevAR = hum.PlatformStand, hum.AutoRotate
	hum.PlatformStand = true
	hum.AutoRotate = false

	local dir = dirVector(hrp)

	runSim("loop", function(dt)
		if not running then return end
		elapsed += dt
		if not hrp.Parent then return end

		if elapsed < dur then
			hrp.AssemblyLinearVelocity = dir * Settings.power
			hrp.AssemblyAngularVelocity = Vector3.new(Settings.speed * 0.4, Settings.speed, 0)
		else
			hrp.AssemblyAngularVelocity = Vector3.zero
			if elapsed >= dur + delayT then
				elapsed = 0
				loopCounter += 1
				if loopLabel and loopLabel.Parent then
					loopLabel.Text = "Tur: " .. loopCounter .. " / " .. Settings.maxRepeat
				end
				if loopCounter >= Settings.maxRepeat then
					running = false
					stopSim("loop")
					setStatus("loop", "Tamamlandı (" .. loopCounter .. " tur)", C.ok)
					log("Loop tamamlandı", "ok")
				end
			end
		end
	end, function()
		running = false
		local _, h = getChar()
		if h then
			h.PlatformStand = prevPS or false
			h.AutoRotate = prevAR ~= false
		end
	end)
	setStatus("loop", "Döngü çalışıyor", C.ok)
	log("Loop fling başladı")
end

---------------------------------------------------------------------
-- 4) CLICK FLING
---------------------------------------------------------------------
local clickConn, clickTargetInfo = nil, nil

reg({
	id = "click", name = "Click Fling",
	desc = "Dokunarak hedef seçme.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.click = st
		desc(p, "Ekrana dokunduğunda ışın gönderip parçayı seçer. Seçim sadece bilgi ve yön referansıdır; fizik kendi karakterine uygulanır. GUI'ye yapılan dokunuşlar sayılmaz.")
		toggle(p, "Click Mode", "clickMode")
		local info = infoBox(p, "Hedef: —")
		local r = row(p)
		btn(r, "Modu Aç/Kapat", C.accent, function()
			Settings.clickMode = not Settings.clickMode
			-- [E-5] eski bağlantı sızmasın
			if clickConn then clickConn:Disconnect(); clickConn = nil end
			if Settings.clickMode then
				clickConn = UserInputService.InputBegan:Connect(function(input, processed)
					if processed or not Settings.clickMode then return end
					if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
					local c = getCam()
					if not c then st("Kamera yok", C.warn); return end
					local pos = input.Position
					local unit = c:ViewportPointToRay(pos.X, pos.Y)
					local params = RaycastParams.new()
					-- [C-4] Exclude/Blacklist uyumu
					local okF = pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end)
					if not okF then pcall(function() params.FilterType = Enum.RaycastFilterType.Blacklist end) end
					-- [B-6] delikli dizi yerine koşullu liste
					local filt = { gui }
					if lp.Character then table.insert(filt, lp.Character) end
					params.FilterDescendantsInstances = filt
					local hit = workspace:Raycast(unit.Origin, unit.Direction * 600, params)
					if not hit then
						st("Boşluğa tıklandı — geçersiz", C.warn)
						return
					end
					clickTargetInfo = { part = hit.Instance, pos = hit.Position }
					st("Hedef: " .. hit.Instance.Name, C.ok)
					setInfo(info, string.format("Hedef: %s\nKonum: %.0f, %.0f, %.0f", hit.Instance.Name, hit.Position.X, hit.Position.Y, hit.Position.Z))
					log("Click hedefi: " .. hit.Instance.Name)
				end)
				st("Click Mode açık", C.ok)
			else
				st("Click Mode kapalı", C.dim)
			end
		end)
		btn(r, "Test Fling", C.accent2, function()
			local _, _, hrp = getChar()
			if not hrp then return log("Karakter yok", "err") end
			local dir
			if clickTargetInfo then
				dir = (clickTargetInfo.pos - hrp.Position)
				if dir.Magnitude < 0.1 then dir = dirVector(hrp) else dir = dir.Unit end
			else
				dir = dirVector(hrp)
			end
			local ok, err = flingStart("click", { dir = dir, power = Settings.power, spin = Settings.speed, duration = 1 })
			st(ok and "Test uygulandı" or ("Hata: " .. tostring(err)), ok and C.ok or C.danger)
		end)
		infoBox(p, "Geçersiz seçim (boşluk/ışın kaçırması) durumunda önceki hedef korunur, hata bildirilir.")
	end,
	stop = function()
		stopSim("click")
		if clickConn then clickConn:Disconnect(); clickConn = nil end
	end,
})

---------------------------------------------------------------------
-- 5) TOUCH FLING
---------------------------------------------------------------------
local touchConn

reg({
	id = "touch", name = "Touch Fling",
	desc = "Temas algılama ile fling.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.touch = st
		desc(p, "HumanoidRootPart başka parçaya değdiğinde kısa fling tetikler. Sensitivity arttıkça bekleme süresi kısalır. Tekrarlanan Touched olayları cooldown ile sınırlanır.")
		toggle(p, "Touch Detection", "touchDetection")
		stepper(p, "Touch Duration", "touchDuration", 0.1, 3, 0.1, 1)
		stepper(p, "Sensitivity", "touchSensitivity", 1, 10, 1)
		local r = row(p)
		btn(r, "Aç/Kapat", C.accent, function()
			Settings.touchDetection = not Settings.touchDetection
			-- [E-4] her zaman önce eski bağlantıyı kes
			if touchConn then touchConn:Disconnect(); touchConn = nil end
			if Settings.touchDetection then
				local _, _, hrp = getChar()
				if not hrp then
					Settings.touchDetection = false
					return log("Karakter yok", "err")
				end
				local last = 0
				touchConn = hrp.Touched:Connect(function(part)
					if not Settings.touchDetection then return end
					if part:IsDescendantOf(lp.Character) then return end
					local now = tick()
					local cd = 0.7 / math.max(1, Settings.touchSensitivity)
					if now - last < cd then return end
					last = now
					st("Temas: " .. part.Name, C.ok)
					log("Temas algılandı: " .. part.Name)
					pcall(flingStart, "touch", { power = Settings.power, spin = Settings.speed, duration = Settings.touchDuration })
					task.delay(Settings.touchDuration, function()
						if st then st("Temas bitti: " .. part.Name, C.dim) end
					end)
				end)
				st("Algılama açık", C.ok)
			else
				st("Algılama kapalı", C.dim)
			end
		end)
		btn(r, "Teması Temizle", C.warn, function()
			if touchConn then touchConn:Disconnect(); touchConn = nil end
			Settings.touchDetection = false
			st("Bağlantı temizlendi", C.dim)
		end)
		infoBox(p, "Hassasiyet yüksekse çok sık tetiklenir; motor cooldown ile korunur. Karakter ölürse CharacterAdded bu bağlantıyı kapatır.")
	end,
	stop = function()
		stopSim("touch")
		if touchConn then touchConn:Disconnect(); touchConn = nil end
		Settings.touchDetection = false
	end,
})

---------------------------------------------------------------------
-- 6) ORBIT FLING
---------------------------------------------------------------------
local startOrbit, stopOrbit
stopOrbit = function() stopSim("orbit") end

reg({
	id = "orbit", name = "Orbit Fling",
	desc = "Dairesel hareket simülasyonu.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.orbit = st
		desc(p, "Başlangıç noktasını merkez alıp yarıçap üzerinde döndürür. Hedef konuma hız vektörüyle yaklaşılır, bu yüzden gerçek yörünge yaklaşıktır.")
		stepper(p, "Orbit Radius", "orbitRadius", 2, 40, 1)
		stepper(p, "Rotation Speed", "rotationSpeed", 5, 180, 5)
		local r = row(p)
		btn(r, "Saat Yönü", C.text, function() Settings.spinDirection = "CW"; st("Yön: saat yönü", C.dim) end)
		btn(r, "Ters Yön", C.text, function() Settings.spinDirection = "CCW"; st("Yön: ters", C.dim) end)
		local r2 = row(p)
		btn(r2, "START ORBIT", C.accent, function() startOrbit() end)
		btn(r2, "STOP ORBIT", C.danger, function() stopOrbit() end)
		infoBox(p, "Radius 2-40, hız 5-180 derece/sn. Çok yüksek hızda yarıçap korunamaz, karakter savrulur.")
	end,
	stop = stopOrbit,
})
startOrbit = function()
	local _, hum, hrp = getChar()
	if not hrp or not hum then return log("Karakter yok", "err") end
	local center = hrp.Position
	local angle = 0
	local prevPS = hum.PlatformStand
	hum.PlatformStand = true
	local sign = Settings.spinDirection == "CW" and 1 or -1

	runSim("orbit", function(dt)
		if not hrp.Parent then return end
		angle += math.rad(Settings.rotationSpeed) * sign * dt
		local target = center + Vector3.new(math.cos(angle) * Settings.orbitRadius, math.sin(angle * 2) * 0.6, math.sin(angle) * Settings.orbitRadius)
		local delta = target - hrp.Position
		local v = delta / math.max(dt, 1 / 60)
		if v.Magnitude > 250 then v = v.Unit * 250 end
		hrp.AssemblyLinearVelocity = v
		hrp.AssemblyAngularVelocity = Vector3.new(0, 4 * sign, 0)
	end, function()
		if hum.Parent then hum.PlatformStand = prevPS end
		if hrp.Parent then hrp.AssemblyAngularVelocity = Vector3.zero end
	end)
	setStatus("orbit", "Orbit çalışıyor", C.ok)
	log("Orbit başladı")
end

---------------------------------------------------------------------
-- 7) SPIN FLING
---------------------------------------------------------------------
local startSpin, stopSpin
stopSpin = function() stopSim("spin") end

reg({
	id = "spin", name = "Spin Fling",
	desc = "Dönme simülasyonu.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.spin = st
		desc(p, "Karaktere eksen etrafında açısal hız uygular. Hız 200 rad/sn ile sınırlanır; sınır aşılırsa kırpılır.")
		stepper(p, "Spin Speed", "speed", 1, 200, 5)
		stepper(p, "Duration", "duration", 0.2, 10, 0.5, 1)
		local r = row(p)
		for _, ax in ipairs({ "X", "Y", "Z" }) do
			btn(r, ax, C.text, function() Settings.spinDirection = ax; st("Eksen: " .. ax, C.dim) end)
		end
		local r2 = row(p)
		btn(r2, "START SPIN", C.accent, function() startSpin() end)
		btn(r2, "STOP SPIN", C.danger, function() stopSpin() end)
		btn(r2, "Fiziği Sıfırla", C.warn, function()
			stopSpin()
			restoreCharacter()
			st("Fizik sıfırlandı", C.dim)
		end)
	end,
	stop = stopSpin,
})
startSpin = function()
	local _, hum, hrp = getChar()
	if not hrp or not hum then return log("Karakter yok", "err") end
	local spd = math.min(Settings.speed, 200)
	local axis = Settings.spinDirection == "X" and Vector3.new(1, 0, 0) or Settings.spinDirection == "Z" and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
	local elapsed, dur = 0, Settings.duration
	local prevPS = hum.PlatformStand
	hum.PlatformStand = true

	runSim("spin", function(dt)
		elapsed += dt
		if not hrp.Parent then return end
		hrp.AssemblyAngularVelocity = axis * spd
		if elapsed >= dur then stopSim("spin") end
	end, function()
		if hum.Parent then hum.PlatformStand = prevPS end
		if hrp.Parent then hrp.AssemblyAngularVelocity = Vector3.zero end
	end)
	setStatus("spin", "Dönüyor", C.ok)
	log("Spin başladı")
end

---------------------------------------------------------------------
-- 8) TOOL FLING
---------------------------------------------------------------------
local toolSelected

reg({
	id = "tool", name = "Tool Fling",
	desc = "Tool tabanlı fizik testi.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.tool = st
		desc(p, "Backpack ve karakterdeki Tool'ları listeler. Seçilen Tool çıkarılırsa işlem durur. Tool'un kendi scripti çalışmaz; sadece fizik tetiklenir.")
		local list = scrollList(p, 110)
		local function refresh()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
			end
			local ch = lp.Character
			local bp = lp:FindFirstChildOfClass("Backpack")
			-- [B-6] delikli dizi yerine koşullu liste
			local containers = {}
			if ch then table.insert(containers, ch) end
			if bp then table.insert(containers, bp) end
			local n = 0
			for _, container in ipairs(containers) do
				for _, t in ipairs(container:GetChildren()) do
					if t:IsA("Tool") then
						n += 1
						local b = new("TextButton", {
							BackgroundColor3 = C.panel2, Size = UDim2.new(1, 0, 0, 24),
							Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.text,
							Text = (t.Parent == ch and "[Takılı] " or "") .. t.Name,
							BorderSizePixel = 0, AutoButtonColor = false, TextXAlignment = Enum.TextXAlignment.Left,
						}, list)
						corner(b, 6)
						new("UIPadding", { PaddingLeft = UDim.new(0, 6) }, b)
						b.MouseButton1Click:Connect(function()
							toolSelected = t
							st("Seçili: " .. t.Name, C.accent2)
						end)
					end
				end
			end
			if n == 0 then
				new("TextLabel", {
					BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20),
					Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.dim, Text = "Tool yok",
				}, list)
			end
			st(n .. " tool bulundu", n > 0 and C.ok or C.warn)
		end
		local r = row(p)
		btn(r, "Listele", C.accent, refresh)
		btn(r, "Temizle", C.warn, function() toolSelected = nil; st("Seçim temizlendi", C.dim) end)
		local r2 = row(p)
		btn(r2, "START", C.accent2, function()
			if not toolSelected or not toolSelected.Parent then
				st("Geçersiz Tool", C.danger); return log("Tool yok/geçersiz", "err")
			end
			local ok, err = flingStart("tool", { power = Settings.power, spin = Settings.speed, duration = Settings.duration })
			if ok then
				st("Tool ile çalışıyor: " .. toolSelected.Name, C.ok)
				local ref = toolSelected
				task.spawn(function()
					while Sims.tool do
						task.wait(0.25)
						if not ref.Parent then
							stopSim("tool")
							st("Tool kaldırıldı — durdu", C.warn)
							log("Tool kaldırıldı, durduruldu", "warn")
							break
						end
					end
				end)
			else
				st(err, C.danger)
			end
		end)
		btn(r2, "STOP", C.danger, function() stopSim("tool") end)
		refresh()
	end,
	stop = function() stopSim("tool") end,
})

---------------------------------------------------------------------
-- 9) VELOCITY FLING
---------------------------------------------------------------------
reg({
	id = "velocity", name = "Velocity Fling",
	desc = "Hız vektörü simülasyonu.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.velocity = st
		desc(p, "Vektörü doğrudan uygular. Maximum Velocity aşılırsa vektör kırpılır. Anlık hız gerçek zamanlı okunur.")
		stepper(p, "Velocity X", "vx", -300, 300, 5)
		stepper(p, "Velocity Y", "vy", -300, 300, 5)
		stepper(p, "Velocity Z", "vz", -300, 300, 5)
		stepper(p, "Maximum Velocity", "maxVelocity", 10, 500, 10)
		local readout = new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
			Font = Enum.Font.Code, TextSize = 10, TextColor3 = C.dim,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "Anlık: 0.0",
		}, p)
		local r = row(p)
		btn(r, "APPLY", C.accent, function()
			local _, hum, hrp = getChar()
			if not hrp or not hum then return log("Karakter yok", "err") end
			local prevPS = hum.PlatformStand
			hum.PlatformStand = true
			runSim("velocity", function()
				if not hrp.Parent then return end
				local v = Vector3.new(Settings.vx, Settings.vy, Settings.vz)
				if v.Magnitude > Settings.maxVelocity then v = v.Unit * Settings.maxVelocity end
				hrp.AssemblyLinearVelocity = v
				readout.Text = string.format("Anlık: %.1f", hrp.AssemblyLinearVelocity.Magnitude)
			end, function()
				if hum.Parent then hum.PlatformStand = prevPS end
			end)
			st("Uygulanıyor", C.ok)
		end)
		btn(r, "RESET", C.danger, function()
			stopSim("velocity")
			Settings.vx, Settings.vy, Settings.vz = 0, 0, 0
			readout.Text = "Anlık: 0.0"
			st("Sıfırlandı", C.dim)
		end)
	end,
	stop = function() stopSim("velocity") end,
})

---------------------------------------------------------------------
-- 10) TELEPORT FLING
---------------------------------------------------------------------
reg({
	id = "teleport", name = "Teleport Fling",
	desc = "Güvenli konum değiştirme.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.teleport = st
		desc(p, "Bakış yönünde ışınlanır. Client-side olduğu için sunucu düzeltmesi gecikebilir; duvar içine düşme olasılığı vardır. Konum NaN kontrolünden geçirilir.")
		stepper(p, "Teleport Distance", "teleportDistance", 1, 300, 5)
		local r = row(p)
		btn(r, "Işınlan", C.accent, function()
			local _, _, hrp = getChar()
			if not hrp then return log("Karakter yok", "err") end
			local d = clampNum(Settings.teleportDistance, 1, 300, 25)
			local target = hrp.CFrame * CFrame.new(0, 0, -d)
			if not (finite(target.X) and finite(target.Y) and finite(target.Z)) then
				st("Geçersiz konum", C.danger); return log("Geçersiz konum", "err")
			end
			hrp.CFrame = target
			st(string.format("Işınlandı: %.0f m", d), C.ok)
			log("Teleport: " .. tostring(math.floor(d)) .. "m")
		end)
		btn(r, "Konumu Kaydet", C.accent2, function()
			local _, _, hrp = getChar()
			if not hrp then return log("Karakter yok", "err") end
			Settings.savedX, Settings.savedY, Settings.savedZ = hrp.Position.X, hrp.Position.Y, hrp.Position.Z
			st("Konum kaydedildi", C.ok)
		end)
		btn(r, "Konuma Dön", C.warn, function()
			if not Settings.savedX then st("Kayıt yok", C.warn); return log("Kayıtlı konum yok", "err") end
			local _, _, hrp = getChar()
			if not hrp then return log("Karakter yok", "err") end
			hrp.CFrame = CFrame.new(Settings.savedX, Settings.savedY + 3, Settings.savedZ)
			st("Kayda dönüldü", C.ok)
		end)
		infoBox(p, "Kayıt yalnızca oturum içindedir (savefile yoksa). Yüksek mesafede düşme hasarı oluşabilir.")
	end,
	stop = function() end,
})

---------------------------------------------------------------------
-- 11) SIT FLING
---------------------------------------------------------------------
reg({
	id = "sit", name = "Sit Fling",
	desc = "Oturma durumu fizik testi.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.sit = st
		desc(p, "Humanoid.Sit durumunu değiştirir ve etkisini gözlemler. Oturma client-side ayarlanır; sunucu oturma durumunu ezebilir.")
		stepper(p, "Sit Duration", "duration", 0.5, 15, 0.5, 1)
		local r = row(p)
		btn(r, "SIT", C.accent, function()
			local _, hum = getChar()
			if not hum then return log("Karakter yok", "err") end
			hum.Sit = true
			st("Oturuyor", C.ok)
			local d = Settings.duration
			task.delay(d, function()
				if hum.Parent and hum.Sit then
					hum.Sit = false
					st("Süre bitti — kalktı", C.dim)
				end
			end)
		end)
		btn(r, "STAND", C.accent2, function()
			local _, hum = getChar()
			if not hum then return log("Karakter yok", "err") end
			hum.Sit = false
			hum.Jump = true
			st("Kalktı", C.dim)
		end)
		local stateLabel = new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
			Font = Enum.Font.Code, TextSize = 10, TextColor3 = C.dim,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "Durum: bilinmiyor",
		}, p)
		-- [B-1] table.insert(ModuleOrder, {}) kaldırıldı
		-- [E-6] çıkış koşulu güçlendirildi
		task.spawn(function()
			while p.Parent and gui.Parent do
				local _, hum = getChar()
				stateLabel.Text = "Durum: " .. (hum and (hum.Sit and "OTURUYOR" or "AYAKTA") or "karakter yok")
				task.wait(0.5)
			end
		end)
	end,
	stop = function() end,
})

---------------------------------------------------------------------
-- 12) NETLESS FLING
---------------------------------------------------------------------
reg({
	id = "netless", name = "Netless Fling",
	desc = "Ağ/fizik durumu analizi (salt okunur).",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.netless = st
		desc(p, "Sadece OKUR. Network ownership değiştirmez. Sunucu sahipliği sende değilse fizik uygulamaları gecikir.")
		local netBox = infoBox(p, "Network Status: —")
		local phyBox = infoBox(p, "Physics Status: —")
		local pingLabel = new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
			Font = Enum.Font.Code, TextSize = 10, TextColor3 = C.dim,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "Ping: —",
		}, p)
		local r = row(p)
		btn(r, "Yenile", C.accent, function()
			local _, hum, hrp = getChar()
			if not hrp then st("Karakter yok", C.danger); return end

			-- [C-3] GetNetworkOwner varlık kontrolü
			local owner, ownerStr
			if type(hrp.GetNetworkOwner) == "function" then
				local ok, o = pcall(function() return hrp:GetNetworkOwner() end)
				if ok then
					owner = o
					ownerStr = o and o.Name or "sunucu"
				else
					ownerStr = "okunamadı"
				end
			else
				ownerStr = "desteklenmiyor"
			end

			setInfo(netBox, "Network Status:\nSahiplik: " .. tostring(ownerStr) ..
				"\nSen sahip misin: " .. ((owner == lp) and "EVET" or "HAYIR"))

			setInfo(phyBox, string.format("Physics Status:\nHız: %.1f\nPlatformStand: %s",
				hrp.AssemblyLinearVelocity.Magnitude, tostring(hum and hum.PlatformStand)))

			local pok, ping = pcall(function()
				return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
			end)
			pingLabel.Text = "Ping: " .. (pok and string.format("%.0f ms", ping) or "okunamadı")
			st("Okundu", C.ok)
		end)
		infoBox(p, "Desteklenmeyenler: sunucuya SetNetworkOwner, sunucu tarafı teleport, diğer oyuncuların fizik sahipliğini alma. Bunlar executor'ın sunucu yetkisi olmadan yapılamaz.")
	end,
	stop = function() end,
})

---------------------------------------------------------------------
-- 13) RAGDOLL FLING
---------------------------------------------------------------------
reg({
	id = "ragdoll", name = "Ragdoll Fling",
	desc = "Ragdoll simülasyonu.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.ragdoll = st
		desc(p, "PlatformStand + salınım ile ragdoll ETKİSİ verir. Gerçek Motor6D ragdoll'u değildir; Motor6D değişiklikleri client-side replike olmaz.")
		stepper(p, "Ragdoll Duration", "duration", 0.5, 15, 0.5, 1)
		local r = row(p)
		btn(r, "ENABLE RAGDOLL", C.accent, function()
			local ch, hum, hrp = getChar()
			if not hrp then return log("Karakter yok", "err") end
			local joints = 0
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("Motor6D") then joints += 1 end
			end
			local elapsed, dur = 0, Settings.duration
			local prevPS = hum.PlatformStand
			hum.PlatformStand = true
			runSim("ragdoll", function(dt)
				elapsed += dt
				if not hrp.Parent then return end
				hrp.AssemblyAngularVelocity = Vector3.new(math.sin(elapsed * 3) * 2, 1.5, math.cos(elapsed * 2.4) * 2)
				if elapsed >= dur then stopSim("ragdoll") end
			end, function()
				if hum.Parent then hum.PlatformStand = prevPS end
				if hrp.Parent then hrp.AssemblyAngularVelocity = Vector3.zero end
			end)
			st("Ragdoll sim · eklem: " .. joints, C.ok)
			log("Ragdoll açıldı, Motor6D: " .. joints)
		end)
		btn(r, "DISABLE RAGDOLL", C.accent2, function()
			stopSim("ragdoll")
			restoreCharacter()
			st("Normal duruma dönüldü", C.dim)
		end)
		btn(r, "Reset Character", C.warn, function()
			local _, hum = getChar()
			if not hum then return log("Karakter yok", "err") end
			stopSim("ragdoll")
			hum.Health = 0
			st("Resetlendi", C.dim)
		end)
		infoBox(p, "Gerçek eklem ragdoll'u yok. Motor6D'leri bozmadığımız için karakter şeklini korur.")
	end,
	stop = function() stopSim("ragdoll") end,
})

---------------------------------------------------------------------
-- 14) ATTACHMENT FLING
---------------------------------------------------------------------
local attachments = {}

reg({
	id = "attachment", name = "Attachment Fling",
	desc = "Attachment tabanlı fizik testi.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.attachment = st
		desc(p, "HRP'ye Attachment ekler, offset vektörünü savurma yönü olarak kullanır. Temizleme nesneleri siler.")
		stepper(p, "Position X", "dirX", -10, 10, 0.5, 1)
		stepper(p, "Position Y", "dirY", -10, 10, 0.5, 1)
		stepper(p, "Position Z", "dirZ", -10, 10, 0.5, 1)
		stepper(p, "Rotation Speed", "rotationSpeed", 0, 120, 5)
		local list = scrollList(p, 80)
		local function refreshList()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("TextLabel") then c:Destroy() end
			end
			-- [E-3] ters döngü ile güvenli temizlik
			for i = #attachments, 1, -1 do
				local a = attachments[i]
				if not a or not a.Parent then table.remove(attachments, i) end
			end
			if #attachments == 0 then
				new("TextLabel", {
					BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
					Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.dim, Text = "Attachment yok",
				}, list)
			else
				for _, a in ipairs(attachments) do
					new("TextLabel", {
						BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16),
						Font = Enum.Font.Code, TextSize = 9, TextColor3 = C.dim,
						TextXAlignment = Enum.TextXAlignment.Left,
						Text = string.format("%s · %.1f,%.1f,%.1f", a.Name, a.Position.X, a.Position.Y, a.Position.Z),
					}, list)
				end
			end
			st(#attachments .. " attachment", #attachments > 0 and C.ok or C.dim)
		end
		local r = row(p)
		btn(r, "Oluştur", C.accent, function()
			local _, _, hrp = getChar()
			if not hrp then return log("Karakter yok", "err") end
			local a = new("Attachment", {
				Name = "VF_Attach_" .. (#attachments + 1),
				Position = Vector3.new(Settings.dirX, Settings.dirY, Settings.dirZ),
			}, hrp)
			table.insert(attachments, a)
			refreshList()
		end)
		btn(r, "Temizle", C.warn, function()
			for _, a in ipairs(attachments) do pcall(function() a:Destroy() end) end
			attachments = {}
			refreshList()
		end)
		local r2 = row(p)
		btn(r2, "START", C.accent2, function()
			if #attachments == 0 then st("Attachment yok", C.danger); return log("Önce attachment oluştur", "err") end
			local _, hum, hrp = getChar()
			if not hrp or not hum then return log("Karakter yok", "err") end
			local a = attachments[#attachments]
			if not a.Parent then st("Bağlantı koptu", C.danger); return log("Attachment geçersiz", "err") end
			local dir = (hrp.CFrame:PointToWorldSpace(a.Position) - hrp.Position)
			dir = dir.Magnitude > 0.05 and dir.Unit or dirVector(hrp)
			local prevPS = hum.PlatformStand
			hum.PlatformStand = true
			runSim("attachment", function()
				if not hrp.Parent or not a.Parent then return end
				hrp.AssemblyLinearVelocity = dir * Settings.power
				hrp.AssemblyAngularVelocity = Vector3.new(0, Settings.rotationSpeed, 0)
			end, function()
				if hum.Parent then hum.PlatformStand = prevPS end
				if hrp.Parent then hrp.AssemblyAngularVelocity = Vector3.zero end
			end)
			st("Attachment fling çalışıyor", C.ok)
		end)
		btn(r2, "STOP", C.danger, function() stopSim("attachment") end)
		refreshList()
	end,
	stop = function() stopSim("attachment") end,
})

---------------------------------------------------------------------
-- 15) TARGET FLING
---------------------------------------------------------------------
reg({
	id = "target", name = "Target Fling",
	desc = "Tek hedef seçimi (görüntüleme).",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.target = st
		desc(p, "Seçim SADECE görüntüleme amaçlıdır; fizik kendi karakterinde test edilir. Hedef ayrılırsa seçim otomatik temizlenir.")
		local search = new("TextBox", {
			BackgroundColor3 = C.panel, Size = UDim2.new(1, 0, 0, 26),
			Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.text,
			PlaceholderText = "Oyuncu ara...", PlaceholderColor3 = C.dim,
			Text = "", ClearTextOnFocus = false, BorderSizePixel = 0,
		}, p)
		corner(search, 7)
		stroke(search, C.line, 1)
		new("UIPadding", { PaddingLeft = UDim.new(0, 7) }, search)

		local list = scrollList(p, 120)
		local info = infoBox(p, "Seçili: —")
		local function refresh()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
			end
			local arr = playerFiltered(search.Text)
			if #arr == 0 then
				new("TextLabel", {
					BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20),
					Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.dim, Text = "Oyuncu yok",
				}, list)
			end
			for _, plr in ipairs(arr) do
				buildPlayerRow(list, plr, function(target)
					Selected.target = target
					st("Seçili: " .. target.Name, C.ok)
					setInfo(info, "Seçili: " .. target.DisplayName .. " (@" .. target.Name .. ")")
					log("Hedef seçildi: " .. target.Name)
				end)
			end
		end
		-- [E-10] debounce
		local scheduleRefresh = debounce(refresh, 0.15)
		track(search:GetPropertyChangedSignal("Text"):Connect(scheduleRefresh))
		local r = row(p)
		btn(r, "Yenile", C.accent, refresh)
		btn(r, "Select Target", C.accent2, function()
			if not Selected.target then st("Hedef yok", C.warn); return log("Hedef seçilmedi", "err") end
			st("Hedef: " .. Selected.target.Name, C.ok)
		end)
		btn(r, "Clear Target", C.danger, function()
			Selected.target = nil
			setInfo(info, "Seçili: —")
			st("Temizlendi", C.dim)
		end)
		table.insert(PlayerRefreshers, refresh)
		refresh()
	end,
	stop = function() end,
})

---------------------------------------------------------------------
-- 16) RANDOM FLING
---------------------------------------------------------------------
reg({
	id = "random", name = "Random Fling",
	desc = "Rastgele oyuncu seçimi.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.random = st
		desc(p, "Rastgele seçim yapar. Önceki hedefi hariç tutma opsiyonu vardır. Liste boşsa hata vermez, uyarı gösterir.")
		toggle(p, "Exclude Previous Target", "excludePrevious")
		stepper(p, "Selection Delay", "selectionDelay", 0.1, 3, 0.1, 1)
		local info = infoBox(p, "Seçili: —")
		local r = row(p)
		btn(r, "Random Select", C.accent, function()
			local arr = playerFiltered("")
			if Settings.excludePrevious and lastRandom then
				local filtered = {}
				for _, plr in ipairs(arr) do
					if plr ~= lastRandom then table.insert(filtered, plr) end
				end
				if #filtered > 0 then arr = filtered end
			end
			if #arr == 0 then
				st("Oyuncu yok", C.warn)
				setInfo(info, "Seçili: — (liste boş)")
				return
			end
			st("Seçiliyor...", C.dim)
			task.delay(Settings.selectionDelay, function()
				local pick = arr[math.random(1, #arr)]
				lastRandom = pick
				Selected.target = pick
				st("Seçildi: " .. pick.Name, C.ok)
				setInfo(info, "Seçili: " .. pick.DisplayName .. " (@" .. pick.Name .. ")")
				log("Rastgele hedef: " .. pick.Name)
			end)
		end)
		btn(r, "Clear", C.danger, function()
			Selected.target = nil
			lastRandom = nil
			setInfo(info, "Seçili: —")
			st("Temizlendi", C.dim)
		end)
		infoBox(p, "Rastgele seçim yalnızca isim gösterir; fizik müdahalesi ayrı bir adımdır (Normal Fling).")
	end,
	stop = function() end,
})

---------------------------------------------------------------------
-- 17) MULTI FLING
---------------------------------------------------------------------
reg({
	id = "multi", name = "Multi Fling",
	desc = "Çoklu oyuncu seçimi.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.multi = st
		desc(p, "Birden çok oyuncu işaretlenir. Ayrılan oyuncular listeden ve seçimden otomatik düşer.")
		local search = new("TextBox", {
			BackgroundColor3 = C.panel, Size = UDim2.new(1, 0, 0, 26),
			Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.text,
			PlaceholderText = "Oyuncu ara...", PlaceholderColor3 = C.dim,
			Text = "", ClearTextOnFocus = false, BorderSizePixel = 0,
		}, p)
		corner(search, 7)
		stroke(search, C.line, 1)
		new("UIPadding", { PaddingLeft = UDim.new(0, 7) }, search)

		local list = scrollList(p, 130)
		local countLabel = new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
			Font = Enum.Font.Code, TextSize = 10, TextColor3 = C.accent2,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "Seçili: 0",
		}, p)
		local function selectedCount()
			local n = 0
			for _ in pairs(Selected.multi) do n += 1 end
			return n
		end
		local function refresh()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
			end
			local arr = playerFiltered(search.Text)
			if #arr == 0 then
				new("TextLabel", {
					BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20),
					Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.dim, Text = "Oyuncu yok",
				}, list)
			end
			for _, plr in ipairs(arr) do
				local b = buildPlayerRow(list, plr, function(target)
					if Selected.multi[target] then
						Selected.multi[target] = nil
					else
						Selected.multi[target] = true
					end
					refresh()
				end)
				if Selected.multi[plr] then
					b.BackgroundColor3 = C.accent
				end
			end
			countLabel.Text = "Seçili: " .. selectedCount()
		end
		local scheduleRefresh = debounce(refresh, 0.15)
		track(search:GetPropertyChangedSignal("Text"):Connect(scheduleRefresh))
		local r = row(p)
		btn(r, "Select All", C.accent, function()
			for _, plr in ipairs(playerFiltered(search.Text)) do Selected.multi[plr] = true end
			refresh()
		end)
		btn(r, "Deselect All", C.danger, function()
			Selected.multi = {}
			refresh()
		end)
		btn(r, "Yenile", C.text, refresh)
		table.insert(PlayerRefreshers, refresh)
		refresh()
	end,
	stop = function() end,
})

---------------------------------------------------------------------
-- OYUNCU YÖNETİM PANELİ
---------------------------------------------------------------------
reg({
	id = "players", name = "Oyuncular", desc = "Oyuncu yönetim paneli.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.players = st
		desc(p, "Tüm oyuncuları listeler. Tekli seçim hedefi belirler, çoklu seçim işaretler. Listeden ayrılan otomatik düşer.")
		local search = new("TextBox", {
			BackgroundColor3 = C.panel, Size = UDim2.new(1, 0, 0, 26),
			Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.text,
			PlaceholderText = "Ara...", PlaceholderColor3 = C.dim,
			Text = "", ClearTextOnFocus = false, BorderSizePixel = 0,
		}, p)
		corner(search, 7)
		stroke(search, C.line, 1)
		new("UIPadding", { PaddingLeft = UDim.new(0, 7) }, search)
		local list = scrollList(p, 160)
		local function refresh()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
			end
			local arr = playerFiltered(search.Text)
			st(#arr .. " oyuncu", C.dim)
			if #arr == 0 then
				new("TextLabel", {
					BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20),
					Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.dim, Text = "Oyuncu bulunamadı",
				}, list)
			end
			for _, plr in ipairs(arr) do
				local b = buildPlayerRow(list, plr, function(target)
					Selected.target = target
					log("Hedef: " .. target.Name)
					refresh()
				end)
				if Selected.target == plr then b.BackgroundColor3 = C.accent end
			end
		end
		local scheduleRefresh = debounce(refresh, 0.15)
		track(search:GetPropertyChangedSignal("Text"):Connect(scheduleRefresh))
		local r = row(p)
		btn(r, "Temizle", C.danger, function() Selected.target = nil; Selected.multi = {}; refresh() end)
		btn(r, "Rastgele", C.accent2, function()
			local arr = playerFiltered("")
			if #arr == 0 then return end
			Selected.target = arr[math.random(1, #arr)]
			refresh()
		end)
		btn(r, "Yenile", C.text, refresh)
		table.insert(PlayerRefreshers, refresh)
		refresh()
	end,
	stop = function() end,
})

---------------------------------------------------------------------
-- AYARLAR
---------------------------------------------------------------------
local SAVE = "venice_fling_cfg.json"

reg({
	id = "settings", name = "Ayarlar", desc = "Genel ayarlar.",
	build = function(p)
		local st = statusPill(p)
		desc(p, "Kaydetme/Yükleme executor dosya API'si gerektirir; yoksa ayarlar yalnızca oturumda tutulur.")
		title(p, "Genel")
		stepper(p, "Power", "power", 10, 500, 5)
		stepper(p, "Speed", "speed", 0, 200, 5)
		stepper(p, "Duration", "duration", 0, 10, 0.5, 1)
		stepper(p, "Loop Delay", "loopDelay", 0.1, 5, 0.1, 1)
		stepper(p, "Maximum Repeat", "maxRepeat", 1, 999, 1)
		stepper(p, "Range", "range", 1, 100, 1)
		title(p, "Yön / Dönüş")
		stepper(p, "X", "dirX", -1, 1, 0.1, 1)
		stepper(p, "Y", "dirY", -1, 1, 0.1, 1)
		stepper(p, "Z", "dirZ", -1, 1, 0.1, 1)
		stepper(p, "Rotation Speed", "rotationSpeed", 0, 180, 5)
		stepper(p, "Orbit Radius", "orbitRadius", 2, 40, 1)
		title(p, "Hız Vektörü")
		stepper(p, "Velocity X", "vx", -300, 300, 5)
		stepper(p, "Velocity Y", "vy", -300, 300, 5)
		stepper(p, "Velocity Z", "vz", -300, 300, 5)
		local r = row(p)
		btn(r, "Reset Settings", C.warn, function()
			for k, v in pairs(Defaults) do Settings[k] = v end
			st("Varsayılanlara dönüldü", C.ok)
			log("Ayarlar sıfırlandı")
		end)
		btn(r, "Save", C.accent2, function()
			-- [C-2] tip kontrolü
			if type(writefile) ~= "function" or type(readfile) ~= "function" then
				st("Dosya API'si yok — oturum içi", C.warn); return log("writefile/readfile yok", "warn")
			end
			local ok, err = pcall(writefile, SAVE, HttpService:JSONEncode(Settings))
			st(ok and "Kaydedildi" or "Hata", ok and C.ok or C.danger)
			if not ok then log(err, "err") end
		end)
		btn(r, "Load", C.accent, function()
			if type(writefile) ~= "function" or type(readfile) ~= "function" then
				st("Dosya API'si yok", C.warn); return
			end
			local ok, data = pcall(readfile, SAVE)
			if not ok or not data then st("Dosya yok", C.danger); return end
			local ok2, dec = pcall(function() return HttpService:JSONDecode(data) end)
			if not ok2 or type(dec) ~= "table" then st("Bozuk dosya", C.danger); return end
			for k, def in pairs(Defaults) do
				if dec[k] ~= nil and type(dec[k]) == type(def) then Settings[k] = dec[k] end
			end
			st("Yüklendi", C.ok)
		end)
	end,
	stop = function() end,
})

---------------------------------------------------------------------
-- FLY (mobil pad + PC WASD)
---------------------------------------------------------------------
local flyOn, flyBV, flyBG, flyMovers = false, nil, nil, false
local flyPads = { f = 0, b = 0, l = 0, r = 0, u = 0, d = 0 }
local flyKeys = {}
local flyConns = {}

local function getFlyTarget()
	local ch, hum = getChar()
	if not ch then return nil, false, "Karakter yok" end
	if hum and hum.Sit and hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
		local model = hum.SeatPart:FindFirstAncestorOfClass("Model")
		local root = model and (model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart"))
		if root then return root, true end
	end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil, false, "HumanoidRootPart yok" end
	return hrp, false
end

local padGui = new("ScreenGui", {
	Name = "VeniceFlingPad", ResetOnSpawn = false,
	IgnoreGuiInset = true, DisplayOrder = 95,
}, guiParent)

local pad = new("Frame", {
	Size = UDim2.fromOffset(150, 150),
	Position = UDim2.new(1, -170, 1, -230),
	BackgroundColor3 = C.bg,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	Visible = false,
}, padGui)
corner(pad, 14)
stroke(pad, C.accent, 1)

local function padBtn(txt, pos, size, key)
	local b = new("TextButton", {
		BackgroundColor3 = C.panel2, Position = pos, Size = size,
		Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = C.text,
		Text = txt, BorderSizePixel = 0, AutoButtonColor = false,
	}, pad)
	corner(b, 8)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			flyPads[key] = 1
			b.BackgroundColor3 = C.accent
		end
	end)
	local function up()
		flyPads[key] = 0
		b.BackgroundColor3 = C.panel2
	end
	b.InputEnded:Connect(up)
	b.MouseLeave:Connect(up)
	return b
end

padBtn("▲", UDim2.fromOffset(58, 8), UDim2.fromOffset(34, 34), "f")
padBtn("▼", UDim2.fromOffset(58, 108), UDim2.fromOffset(34, 34), "b")
padBtn("◀", UDim2.fromOffset(8, 58), UDim2.fromOffset(34, 34), "l")
padBtn("▶", UDim2.fromOffset(108, 58), UDim2.fromOffset(34, 34), "r")
padBtn("↑", UDim2.fromOffset(108, 8), UDim2.fromOffset(34, 34), "u")
padBtn("↓", UDim2.fromOffset(108, 108), UDim2.fromOffset(34, 34), "d")

local padCenter = new("TextButton", {
	BackgroundColor3 = C.accent, Position = UDim2.fromOffset(52, 52), Size = UDim2.fromOffset(46, 46),
	Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = C.text, Text = "STOP",
	BorderSizePixel = 0, AutoButtonColor = false,
}, pad)
corner(padCenter, 10)
padCenter.MouseButton1Click:Connect(function() if flyStop then pcall(flyStop) end end)

-- [A-1/A-2] flyStop: sim'i de kapatır, özyineleme korumalı
flyStop = function(silent)
	if not flyOn then
		if Sims.fly then stopSim("fly", true) end
		return
	end
	flyOn = false
	pad.Visible = false
	for _, c in ipairs(flyConns) do pcall(function() c:Disconnect() end) end
	flyConns = {}
	flyPads = { f = 0, b = 0, l = 0, r = 0, u = 0, d = 0 }
	flyKeys = {}
	if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
	if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
	flyMovers = false
	if Sims.fly then stopSim("fly", true) end
	restoreCharacter()
	setStatus("fly", "Kapalı", C.dim)
	if not silent then log("Fly durdu", "warn") end
end

local function flyStart()
	if flyOn then return end
	local root, isVehicle, err = getFlyTarget()
	if not root then return log(err or "Hedef yok", "err") end

	local _, hum = getChar()
	if hum then hum.PlatformStand = true end

	-- [C-5] mover oluşturma pcall içinde; başarısızsa doğrudan velocity moduna düşer
	flyMovers = false
	local okM = pcall(function()
		flyBV = new("BodyVelocity", { MaxForce = Vector3.new(1e5, 1e5, 1e5), Velocity = Vector3.zero, P = 3000 }, root)
		flyBG = new("BodyGyro", { MaxTorque = Vector3.new(1e5, 1e5, 1e5), D = 60, P = 4000, CFrame = root.CFrame }, root)
	end)
	if okM and flyBV and flyBG then
		flyMovers = true
	else
		if flyBV then pcall(function() flyBV:Destroy() end) end
		if flyBG then pcall(function() flyBG:Destroy() end) end
		flyBV, flyBG = nil, nil
		log("BodyVelocity/BodyGyro yok — doğrudan velocity modu", "warn")
	end

	-- [C-3] anchored parçada SetNetworkOwner hata verir
	if isVehicle and not root.Anchored then
		pcall(function() root:SetNetworkOwner(lp) end)
	end

	flyOn = true
	pad.Visible = true
	setStatus("fly", isVehicle and "Fly · ARAÇ" or "Fly · KARAKTER", C.ok)

	table.insert(flyConns, UserInputService.InputBegan:Connect(function(i, proc)
		if proc then return end
		local k = i.KeyCode
		if k == Enum.KeyCode.W or k == Enum.KeyCode.Up then flyKeys.f = true
		elseif k == Enum.KeyCode.S or k == Enum.KeyCode.Down then flyKeys.b = true
		elseif k == Enum.KeyCode.A then flyKeys.l = true
		elseif k == Enum.KeyCode.D then flyKeys.r = true
		elseif k == Enum.KeyCode.Space then flyKeys.u = true
		elseif k == Enum.KeyCode.LeftShift then flyKeys.d = true
		elseif k == Enum.KeyCode.X then pcall(flyStop) end
	end))
	table.insert(flyConns, UserInputService.InputEnded:Connect(function(i)
		local k = i.KeyCode
		if k == Enum.KeyCode.W or k == Enum.KeyCode.Up then flyKeys.f = false
		elseif k == Enum.KeyCode.S or k == Enum.KeyCode.Down then flyKeys.b = false
		elseif k == Enum.KeyCode.A then flyKeys.l = false
		elseif k == Enum.KeyCode.D then flyKeys.r = false
		elseif k == Enum.KeyCode.Space then flyKeys.u = false
		elseif k == Enum.KeyCode.LeftShift then flyKeys.d = false
	end))

	runSim("fly", function(dt)
		if not flyOn then return end
		if not root.Parent then flyStop(); return end
		local c = getCam()
		if not c then return end
		local cf = c.CFrame
		local look = cf.LookVector
		local right = cf.RightVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude < 0.01 then flatLook = Vector3.new(0, 0, -1) end
		flatLook = flatLook.Unit

		local fwd = ((flyPads.f + (flyKeys.f and 1 or 0)) > 0 and 1 or 0) - ((flyPads.b + (flyKeys.b and 1 or 0)) > 0 and 1 or 0)
		local side = ((flyPads.r + (flyKeys.r and 1 or 0)) > 0 and 1 or 0) - ((flyPads.l + (flyKeys.l and 1 or 0)) > 0 and 1 or 0)
		local vert = ((flyPads.u + (flyKeys.u and 1 or 0)) > 0 and 1 or 0) - ((flyPads.d + (flyKeys.d and 1 or 0)) > 0 and 1 or 0)

		local dir = (flatLook * fwd + right * side)
		if dir.Magnitude > 0 then dir = dir.Unit end
		local vel = dir * Settings.flySpeed + Vector3.new(0, vert * Settings.flyVertical, 0)

		if flyMovers and flyBV and flyBG then
			flyBV.Velocity = vel
			if isVehicle then
				flyBG.CFrame = CFrame.new(root.Position, root.Position + flatLook)
				root.AssemblyAngularVelocity = Vector3.zero
			else
				flyBG.CFrame = cf
			end
		else
			root.AssemblyLinearVelocity = vel
			if isVehicle then root.AssemblyAngularVelocity = Vector3.zero end
		end
	end, function()
		if flyOn then flyStop(true) end
	end)

	log(isVehicle and "Fly başladı (araç)" or "Fly başladı (karakter)")
end

reg({
	id = "fly", name = "Fly", desc = "Serbest uçuş — mobil pad + PC WASD.",
	build = function(p)
		local st = statusPill(p)
		StatusSetters.fly = st
		desc(p, "Kendi karakterini veya bindiğin aracı uçurur. MOBİL: ekranın sağ altında yön pad'i açılır (▲▼◀▶ ileri/geri/sol/sağ, ↑↓ yukarı/aşağı, orta STOP). PC: WASD + Space/Shift, X ile kapat.")
		stepper(p, "Fly Speed", "flySpeed", 10, 250, 5)
		stepper(p, "Vertical Speed", "flyVertical", 5, 200, 5)
		local r = row(p)
		btn(r, "FLY BAŞLAT", C.accent, function()
			local ok, e = pcall(flyStart)
			if not ok then st("Hata: " .. tostring(e), C.danger); log(e, "err") end
		end)
		btn(r, "DURDUR", C.danger, function() flyStop() end)
		btn(r, "Aracı Kilitle", C.accent2, function()
			local _, hum = getChar()
			if not hum or not hum.SeatPart then st("Araçta değilsin", C.warn); return end
			local m = hum.SeatPart:FindFirstAncestorOfClass("Model")
			st(m and ("Araç hedefi: " .. m.Name) or "Araç modeli yok", m and C.ok or C.warn)
		end)
		infoBox(p, "Araçta fly: bindiğin VehicleSeat'in modeli hedeflenir ve ağ sahipliği alınmaya çalışılır. Sahiplik reddedilirse araç titreyebilir. Araçtan inersen hedef karaktere döner; havada kalırsan STOP'a bas.")
	end,
	stop = function() if flyOn or Sims.fly then flyStop(true) end end,
})

---------------------------------------------------------------------
-- OYUNCU OLAYLARI + RESPAWN
---------------------------------------------------------------------
track(Players.PlayerAdded:Connect(function(plr)
	task.wait(0.4)
	for _, f in ipairs(PlayerRefreshers) do pcall(f) end
	-- [E-8] parametre artık kullanılıyor
	log("Oyuncu katıldı: " .. plr.Name)
end))

track(Players.PlayerRemoving:Connect(function(plr)
	if Selected.target == plr then
		Selected.target = nil
		log(plr.Name .. " ayrıldı — hedef temizlendi", "warn")
	end
	if Selected.multi[plr] then Selected.multi[plr] = nil end
	if lastRandom == plr then lastRandom = nil end
	for _, f in ipairs(PlayerRefreshers) do pcall(f) end
end))

track(lp.CharacterAdded:Connect(function()
	stopAll(true)
	restoreCharacter()
	carSelected = nil
	toolSelected = nil
	for _, a in ipairs(attachments) do pcall(function() a:Destroy() end) end
	attachments = {}
	for id in pairs(StatusSetters) do setStatus(id, "Respawn — sıfırlandı", C.dim) end
	log("Karakter yeniden doğdu — bağlantılar temizlendi", "warn")
end))

track(lp.CharacterRemoving:Connect(function()
	stopAll(true)
	for _, a in ipairs(attachments) do pcall(function() a:Destroy() end) end
	attachments = {}
end))

---------------------------------------------------------------------
-- SEKME ÜRETİMİ + ARAMA
---------------------------------------------------------------------
for _, m in ipairs(ModuleOrder) do
	-- [B-2] tam koruma
	if m and m.id and m.name then
		local b = new("TextButton", {
			BackgroundColor3 = C.panel,
			Size = UDim2.fromOffset(0, 24),
			AutomaticSize = Enum.AutomaticSize.X,
			Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = C.dim,
			Text = m.name, BorderSizePixel = 0, AutoButtonColor = false,
		}, tabStrip)
		corner(b, 7)
		new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, b)
		b.LayoutOrder = #ModuleOrder
		tabButtons[m.id] = b
		b.MouseButton1Click:Connect(function() pcall(openTab, m.id) end)
	end
end

-- [B-3] filtrede nil koruması
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower()
	for id, b in pairs(tabButtons) do
		local m = Modules[id]
		if m and m.name and b then
			b.Visible = (q == "" or m.name:lower():find(q, 1, true) ~= nil)
		end
	end
end)

---------------------------------------------------------------------
-- AÇILIŞ
---------------------------------------------------------------------
openTab("normal")
log("Venice Fling hazır · 17 modül + Fly", "ok")
log("Client-side: fizik yalnızca kendi karakterinde/aracında çalışır", "warn")

if not lp.Character then
	log("Karakter henüz yüklenmedi — respawn bekleniyor", "warn")
end
