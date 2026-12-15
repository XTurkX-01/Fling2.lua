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
		elseif k == Enum.KeyCode.LeftShift then flyKeys.d = false end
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

-- ===== Admin Menü v3.0 (Void v2, eklenti sistemi, kısayollar) - ayrı kapsamda =====
;(function()
--[[
	Admin Menü v3.0  |  by rip
	LocalScript -> StarterPlayer > StarterPlayerScripts  (veya executor)
	Mobil + PC. PC: RightShift menüyü açar/kapatır. "+" sekmesi: yapıştırılan kodu eklenti olarak ekler.
	Bölümler: AYAR > DURUM > FLY > ÖNBELLEK > TEMA/UI > SAYFALAR > VOID > MODÜLLER > DÖNGÜLER
]]

local Players         = game:GetService("Players")
local RS             = game:GetService("RunService")
local UIS            = game:GetService("UserInputService")
local TS             = game:GetService("TeleportService")
local Lighting       = game:GetService("Lighting")
local VU             = game:GetService("VirtualUser")
local HttpService    = game:GetService("HttpService")
local TextChatService = game:GetService("TextChatService")

local lp = Players.LocalPlayer

-- Eski kopya çalışıyorsa önce onu temizle
if _G.__AM_CLEAN then pcall(_G.__AM_CLEAN) end

local alive = true
local conns = {}
local function bind(sig, fn)
	local c = sig:Connect(fn)
	conns[#conns + 1] = c
	return c
end

------------------------------------------------------------
-- AYARLAR
------------------------------------------------------------
local CFG = {
	flySpeed  = 60,
	walkSpeed = 50,
	flingLin  = 120,
	flingUp   = 150,
	flingAng  = 50,
	tpDist    = 60,
	giantY    = 12,
	carRadius = 45,
	carSpeed  = 90,
	nearDist  = 60,   -- Stepped içinde sadece bu mesafedeki oyuncular işlenir
	fallSpeed = 100,  -- bu düşme hızından sonra inişte hız kırılır
	bangDist  = 5,    -- bu mesafedeki kişi "yakın takip" sayılır
	bangTime  = 1.0,  -- kaç sn yakın kalırsa tetiklenir
	voidStay  = 2.5,  -- void'de kalma süresi (sn)
	bangCool  = 3,    -- geri döndükten sonra yeniden tetiklenmeme süresi
	spamN     = 3,    -- aynı mesaj kaç kez tekrarlanırsa gizlenir
	spamWin   = 10,   -- spam süre penceresi (sn)
	cHold     = 200,  -- Counterattack: void'de kalma süresi (ms)
	cRetry    = 3,    -- Counterattack: dönüş başarısızsa deneme sayısı
}

local FLAGS = {
	"fly", "noclip", "speed", "infjump", "zoom", "voidhold", "quickbar", "toast", "counterbtn",
	"antifling", "anticar", "antivoid", "antiragdoll", "antisit", "antitp",
	"antiattach", "antifreeze", "antislow", "antidev", "antilag",
	"antisound", "antifx", "antiafk", "antibang", "antifall", "anticam", "antispam",
}
local ANTI = {
	"antifling", "anticar", "antivoid", "antiragdoll", "antisit", "antitp",
	"antiattach", "antifreeze", "antislow", "antidev", "antilag",
	"antisound", "antifx", "antiafk", "antibang", "antifall", "anticam", "antispam",
}
local NOSAVE = {fly = true, voidhold = true} -- kaydedilmeyen anahtarlar

local S = {}
for _, k in ipairs(FLAGS) do S[k] = false end
S.quickbar, S.toast, S.counterbtn = true, true, true

local flyUp, blocked = 0, 0
local lastSafe, prevCF
local tpGrace, fallGuard, voidCool = 0, 0, 0
local base = {}
local T = {}                 -- T[key](bool): anahtarı koddan aç/kapat
local counts, logs = {}, {}  -- koruma sayaçları / log satırları
local dirty = false
local H = {pkeys = {}, BIND = {mode = false}, keyOf = {}, relabel = {}, stepRef = {}} -- yardımcılar (local sayısını düşük tutar)
local origZoom = lp.CameraMaxZoomDistance

local function root() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum()  local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude

-- Tetiklenen korumayı say + logla + bildir (0.75 sn debounce: sayaç şişmez)
local logHook, toastHook
local lastLog = {}
local function flag(key, msg)
	local now = os.clock()
	if now - (lastLog[key] or -9) < 0.75 then return end
	lastLog[key] = now
	blocked += 1
	counts[key] = (counts[key] or 0) + 1
	local text = msg or key
	logs[#logs + 1] = ("[%s] %s"):format(os.date("%H:%M:%S"), text)
	if #logs > 80 then table.remove(logs, 1) end
	if logHook then logHook(logs[#logs]) end
	if toastHook then toastHook(text) end
end

local function pushLog(text)
	logs[#logs + 1] = ("[%s] %s"):format(os.date("%H:%M:%S"), text)
	if #logs > 80 then table.remove(logs, 1) end
	if logHook then logHook(logs[#logs]) end
end

------------------------------------------------------------
-- AYAR KAYDI (executor: writefile, aksi halde Attribute)
------------------------------------------------------------
local SAVE_FILE = "AdminMenu_rip_" .. tostring(game.PlaceId) .. ".json" -- OYUN BAŞINA ayrı ayar
H.OLD_FILE   = "AdminMenu_rip.json"
H.PLUG_FILE  = "AdminMenu_rip_plugins.json" -- eklentiler tüm oyunlarda ortak
H.PLACE_ATTR = "AM_Settings_" .. tostring(game.PlaceId)
H.RESERVED   = {W = true, A = true, S = true, D = true, Space = true, Unknown = true, Return = true, Tab = true, RightShift = true}
local themeIdx = 1
local UI = {op = 0, big = UIS.TouchEnabled and not UIS.KeyboardEnabled, collapsed = {}}
local KEYS = {} -- tuş adı -> anahtar adı

function H.read(file, attr)
	local raw
	if typeof(isfile) == "function" and typeof(readfile) == "function" then
		local ok, res = pcall(function() if isfile(file) then return readfile(file) end end)
		if ok then raw = res end
	end
	raw = raw or lp:GetAttribute(attr)
	if type(raw) ~= "string" then return nil end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return (ok and type(data) == "table") and data or nil
end

function H.write(file, attr, tbl)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, tbl)
	if not ok then return false end
	if typeof(writefile) == "function" then return (pcall(writefile, file, json)) end
	return (pcall(function() lp:SetAttribute(attr, json) end))
end

function H.collect()
	local flags = {}
	for _, k in ipairs(FLAGS) do if not NOSAVE[k] then flags[k] = S[k] end end
	return {S = flags, CFG = CFG, theme = themeIdx, ui = UI, keys = KEYS}
end

local function save()
	return H.write(SAVE_FILE, H.PLACE_ATTR, H.collect())
end

-- skipWin = true: pencere konumu/boyutu içe aktarılmaz
function H.merge(data, skipWin)
	local ALLOW = {op = "number", big = "boolean", x = "number", y = "number", w = "number", h = "number", ox = "number", oy = "number"}
	local WIN = {x = true, y = true, w = true, h = true, ox = true, oy = true}
	if type(data.CFG) == "table" then
		for k, v in pairs(data.CFG) do if CFG[k] ~= nil and type(v) == "number" then CFG[k] = v end end
	end
	if type(data.theme) == "number" then themeIdx = data.theme end
	if type(data.ui) == "table" then
		for k, v in pairs(data.ui) do
			if k == "collapsed" then
				if type(v) == "table" then UI.collapsed = v end
			elseif ALLOW[k] and type(v) == ALLOW[k] and not (skipWin and WIN[k]) then
				UI[k] = v
			end
		end
	end
	if type(data.keys) == "table" then
		for k in pairs(KEYS) do KEYS[k] = nil end
		for k, v in pairs(data.keys) do
			if type(k) == "string" and type(v) == "string" then KEYS[k] = v end
		end
	end
end

local saved = H.read(SAVE_FILE, H.PLACE_ATTR) or H.read(H.OLD_FILE, "AM_Settings")
if saved then H.merge(saved) end
for kn, f in pairs(KEYS) do H.keyOf[f] = kn end

------------------------------------------------------------
-- FLY (LinearVelocity + AlignOrientation)
------------------------------------------------------------
local flyLV, flyAO, flyAtt
local function flyOff()
	for _, o in ipairs({flyLV, flyAO, flyAtt}) do if o then o:Destroy() end end
	flyLV, flyAO, flyAtt = nil, nil, nil
	local h = hum()
	if h then h.PlatformStand = false end
end
local function flyOn()
	flyOff()
	local r, h = root(), hum()
	if not (r and h) then return end
	flyAtt = Instance.new("Attachment")
	flyAtt.Name = "_AM_FlyAtt"
	flyAtt.Parent = r
	flyLV = Instance.new("LinearVelocity")
	flyLV.Name = "_AM_FlyLV"
	flyLV.Attachment0 = flyAtt
	flyLV.RelativeTo = Enum.ActuatorRelativeTo.World
	flyLV.MaxForce = 1e9
	flyLV.VectorVelocity = Vector3.zero
	flyLV.Parent = r
	flyAO = Instance.new("AlignOrientation")
	flyAO.Name = "_AM_FlyAO"
	flyAO.Mode = Enum.OrientationAlignmentMode.OneAttachment
	flyAO.Attachment0 = flyAtt
	flyAO.RigidityEnabled = false
	flyAO.MaxTorque = 1e9
	flyAO.Responsiveness = 50
	flyAO.CFrame = r.CFrame
	flyAO.Parent = r
	h.PlatformStand = true
end

local function applyStates(h)
	pcall(function()
		h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, not S.antiragdoll)
		h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not S.antiragdoll)
	end)
end

------------------------------------------------------------
-- DİĞER OYUNCULAR: parça önbelleği
------------------------------------------------------------
local cache = {} -- [Player] = {parts, fx, snd, joints, char, root, giant}
local function isFx(d)
	return d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire")
		or d:IsA("Sparkles") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light")
end
local function scan(p)
	local parts, fx, snd, joints = {}, {}, {}, {}
	local c = p.Character
	if c then
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") then parts[#parts + 1] = d
			elseif d:IsA("Sound") then snd[#snd + 1] = d
			elseif d:IsA("Weld") or d:IsA("WeldConstraint") then joints[#joints + 1] = d
			elseif isFx(d) then fx[#fx + 1] = d end
		end
	end
	local old = cache[p]
	cache[p] = {
		parts = parts, fx = fx, snd = snd, joints = joints, char = c,
		root = c and c:FindFirstChild("HumanoidRootPart"),
		giant = old and old.giant or false,
	}
end

local rebuildPlayers -- UI bölümünde tanımlanır
local function watch(p)
	if p == lp then return end
	bind(p.CharacterAdded, function() task.wait(0.4) scan(p) end)
	scan(p)
end
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
bind(Players.PlayerAdded, function(p) watch(p) if rebuildPlayers then rebuildPlayers() end end)
bind(Players.PlayerRemoving, function(p)
	cache[p] = nil
	if rebuildPlayers then task.defer(rebuildPlayers) end
end)

-- geri yükleme tabloları
local colOrig, ncOrig, carOff, dimmed, fxOff, sndOff, scrOff = {}, {}, {}, {}, {}, {}, {}
local function restoreCol()    for p in pairs(colOrig) do if p.Parent then p.CanCollide = true end colOrig[p] = nil end end
local function restoreNoclip() for p in pairs(ncOrig)  do if p.Parent then p.CanCollide = true end ncOrig[p] = nil end end
local function restoreCars()   for p in pairs(carOff)  do if p.Parent then p.CanCollide = true end carOff[p] = nil end end
local function restoreDev()
	for p in pairs(dimmed) do if p.Parent then p.LocalTransparencyModifier = 0 end dimmed[p] = nil end
	for _, d in pairs(cache) do d.giant = false end
end
local function restoreFx()  for f in pairs(fxOff)  do if f.Parent then f.Enabled = true end fxOff[f] = nil end end
local function restoreSnd() for s, v in pairs(sndOff) do if s.Parent then s.Volume = v end sndOff[s] = nil end end
local function restoreScr() for e in pairs(scrOff)  do if e.Parent then e.Enabled = true end scrOff[e] = nil end end

local function isScreenFx(i)
	return i:IsA("BlurEffect") or i:IsA("DepthOfFieldEffect") or i:IsA("SunRaysEffect") or i:IsA("BloomEffect")
end
local function killScreenFx(holder)
	if not holder then return end
	for _, e in ipairs(holder:GetChildren()) do
		if isScreenFx(e) and e.Enabled then e.Enabled = false scrOff[e] = true end
	end
end

------------------------------------------------------------
-- TEMA
------------------------------------------------------------
local THEMES = {
	{n = "Mor",      bg = Color3.fromRGB(18, 18, 26), off = Color3.fromRGB(42, 42, 58), on = Color3.fromRGB(38, 130, 70),  tab = Color3.fromRGB(38, 38, 52), tabOn = Color3.fromRGB(95, 75, 210),  accent = Color3.fromRGB(150, 140, 255)},
	{n = "Kırmızı",  bg = Color3.fromRGB(24, 14, 16), off = Color3.fromRGB(56, 34, 38), on = Color3.fromRGB(170, 40, 50),  tab = Color3.fromRGB(48, 28, 32), tabOn = Color3.fromRGB(200, 50, 60),  accent = Color3.fromRGB(255, 120, 130)},
	{n = "Yeşil",    bg = Color3.fromRGB(14, 22, 18), off = Color3.fromRGB(32, 52, 42), on = Color3.fromRGB(30, 150, 80),  tab = Color3.fromRGB(28, 46, 38), tabOn = Color3.fromRGB(40, 160, 100), accent = Color3.fromRGB(120, 230, 170)},
	{n = "Okyanus",  bg = Color3.fromRGB(12, 20, 30), off = Color3.fromRGB(30, 48, 66), on = Color3.fromRGB(30, 140, 150), tab = Color3.fromRGB(26, 42, 58), tabOn = Color3.fromRGB(40, 110, 200), accent = Color3.fromRGB(120, 190, 255)},
	{n = "Siyah",    bg = Color3.fromRGB(8, 8, 8),    off = Color3.fromRGB(30, 30, 30), on = Color3.fromRGB(60, 150, 60),  tab = Color3.fromRGB(24, 24, 24), tabOn = Color3.fromRGB(90, 90, 90),   accent = Color3.fromRGB(200, 200, 200)},
}
local COL = {}
local paints = {}
local function paint(fn) paints[#paints + 1] = fn fn() return fn end
local function applyTheme(i)
	themeIdx = ((i - 1) % #THEMES) + 1
	for k, v in pairs(THEMES[themeIdx]) do if k ~= "n" then COL[k] = v end end
	for _, f in ipairs(paints) do pcall(f) end
	dirty = true
end
applyTheme(themeIdx)
dirty = false

------------------------------------------------------------
-- UI YARDIMCILARI
------------------------------------------------------------
local function corner(o, r)
	local u = Instance.new("UICorner")
	u.CornerRadius = UDim.new(0, r or 8)
	u.Parent = o
	return u
end
local function isTap(i)
	return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
end

local MAP = {["ç"]="c", ["ğ"]="g", ["ı"]="i", ["ö"]="o", ["ş"]="s", ["ü"]="u",
	["İ"]="i", ["Ç"]="c", ["Ğ"]="g", ["Ö"]="o", ["Ş"]="s", ["Ü"]="u"}
local function fold(s)
	local out = s:gsub(utf8.charpattern, function(ch) return MAP[ch] end)
	return out:lower()
end

local pg = lp:WaitForChild("PlayerGui")
local oldGui = pg:FindFirstChild("AdminMenu")
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "AdminMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg

-- Sürükleme: tutamaç (handle) hedefi (target) taşır; kısa dokunuş = onTap
local function makeDrag(handle, target, onTap)
	local dragging, startIn, startPos, moved, tok = false, nil, nil, 0, nil
	bind(handle.InputBegan, function(i)
		if not isTap(i) then return end
		dragging, moved, tok = true, 0, i
		startIn, startPos = i.Position, target.Position
		local ch
		ch = i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then
				dragging = false
				ch:Disconnect()
				if onTap and moved < 8 then onTap() end
			end
		end)
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i == tok or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - startIn
			moved = math.max(moved, d.Magnitude)
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- Çizilmiş "menü" simgesi (font/emoji bağımsız: bozuk karakter sorunu olmaz)
local function gripIcon(parent, gap, thick)
	for i = 0, 2 do
		local bar = Instance.new("Frame")
		bar.Active = false
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.new(0.5, 0, 0.5, (i - 1) * gap)
		bar.Size = UDim2.new(0.5, 0, 0, thick)
		bar.BorderSizePixel = 0
		bar.Parent = parent
		corner(bar, 2)
		paint(function() bar.BackgroundColor3 = COL.accent end)
	end
end

------------------------------------------------------------
-- ANA PENCERE
------------------------------------------------------------
local vp = workspace.CurrentCamera.ViewportSize
local startW, startH = math.floor(vp.X * 0.6), math.floor(vp.Y * 0.86)
H.sx, H.sy = math.floor((vp.X - startW) / 2), math.floor((vp.Y - startH) / 2)
if UI.w and UI.h and UI.x and UI.y and vp.X > 100 then -- kayıtlı pencere konumu/boyutu
	startW, startH = math.clamp(UI.w, 320, vp.X), math.clamp(UI.h, 240, vp.Y)
	H.sx = math.clamp(UI.x, 0, math.max(0, vp.X - startW))
	H.sy = math.clamp(UI.y, 0, math.max(0, vp.Y - startH))
end

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(startW, startH)
main.Position = UDim2.fromOffset(H.sx, H.sy)
main.BackgroundTransparency = UI.op
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui
corner(main, 14)
paint(function() main.BackgroundColor3 = COL.bg end)
local stroke = Instance.new("UIStroke")
stroke.Thickness = 1.5
stroke.Parent = main
paint(function() stroke.Color = COL.tabOn end)

local drag = Instance.new("Frame")
drag.Size = UDim2.new(1, -60, 0, 48)
drag.BackgroundTransparency = 1
drag.Active = true
drag.Parent = main
makeDrag(drag, main)

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0)
title.Position = UDim2.new(0.5, 0, 0, 6)
title.Size = UDim2.new(0.4, 0, 0, 26)
title.BackgroundTransparency = 1
title.Text = "Admin Menü"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 22
title.Parent = main

local byl = Instance.new("TextLabel")
byl.AnchorPoint = Vector2.new(0.5, 0)
byl.Position = UDim2.new(0.5, 0, 0, 32)
byl.Size = UDim2.new(0.4, 0, 0, 14)
byl.BackgroundTransparency = 1
byl.Text = "by rip"
byl.Font = Enum.Font.GothamMedium
byl.TextSize = 13
byl.Parent = main
paint(function() byl.TextColor3 = COL.accent end)

local stats = Instance.new("TextLabel")
stats.Position = UDim2.new(0, 12, 0, 4)
stats.Size = UDim2.new(0.3, 0, 0, 40)
stats.BackgroundTransparency = 1
stats.TextXAlignment = Enum.TextXAlignment.Left
stats.TextYAlignment = Enum.TextYAlignment.Top
stats.TextColor3 = Color3.fromRGB(170, 170, 190)
stats.Font = Enum.Font.Gotham
stats.TextSize = 11
stats.TextWrapped = true
stats.Text = ""
stats.Parent = main

local mini = Instance.new("TextButton")
mini.AnchorPoint = Vector2.new(1, 0)
mini.Position = UDim2.new(1, -8, 0, 6)
mini.Size = UDim2.new(0, 36, 0, 28)
mini.TextColor3 = Color3.new(1, 1, 1)
mini.Font = Enum.Font.GothamBold
mini.TextSize = 18
mini.Text = "-"
mini.Parent = main
corner(mini, 8)
paint(function() mini.BackgroundColor3 = COL.off end)

-- Açma butonu: çizilmiş simge + sürüklenebilir (kısa dokunuş = menüyü aç)
local openB = Instance.new("TextButton")
openB.Position = UI.ox and UDim2.fromOffset(math.clamp(UI.ox, 0, math.max(0, vp.X - 46)), math.clamp(UI.oy or 0, 0, math.max(0, vp.Y - 46))) or UDim2.new(0, 10, 0.45, 0)
openB.Size = UDim2.new(0, 46, 0, 46)
openB.Text = ""
openB.AutoButtonColor = false
openB.Visible = false
openB.Parent = gui
corner(openB, 12)
paint(function() openB.BackgroundColor3 = COL.bg end)
local openStroke = Instance.new("UIStroke")
openStroke.Thickness = 1.5
openStroke.Parent = openB
paint(function() openStroke.Color = COL.tabOn end)
gripIcon(openB, 8, 3)

function H.toggleMenu()
	local show = not main.Visible
	main.Visible = show
	openB.Visible = not show
end
bind(mini.Activated, H.toggleMenu)
makeDrag(openB, openB, H.toggleMenu)

-- pencere/buton konumu değişince kaydetmek için işaretle (yavaş döngüden çağrılır)
function H.track()
	if main.Visible then
		local ap, sz = main.AbsolutePosition, main.AbsoluteSize
		local x, y, w, h = math.floor(ap.X), math.floor(ap.Y), math.floor(sz.X), math.floor(sz.Y)
		if x ~= UI.x or y ~= UI.y or w ~= UI.w or h ~= UI.h then
			UI.x, UI.y, UI.w, UI.h = x, y, w, h
			dirty = true
		end
	end
	if openB.Visible then
		local ap = openB.AbsolutePosition
		local x, y = math.floor(ap.X), math.floor(ap.Y)
		if x ~= UI.ox or y ~= UI.oy then
			UI.ox, UI.oy = x, y
			dirty = true
		end
	end
end

-- Boyutlandırma tutamacı (sağ alt köşe)
local grip = Instance.new("Frame")
grip.AnchorPoint = Vector2.new(1, 1)
grip.Position = UDim2.new(1, -4, 1, -4)
grip.Size = UDim2.new(0, 26, 0, 26)
grip.BackgroundTransparency = 0.35
grip.Active = true
grip.ZIndex = 5
grip.Parent = main
corner(grip, 8)
paint(function() grip.BackgroundColor3 = COL.accent end)
do
	local sizing, startIn, startSize, tok = false, nil, nil, nil
	bind(grip.InputBegan, function(i)
		if not isTap(i) then return end
		sizing, tok = true, i
		startIn, startSize = i.Position, main.AbsoluteSize
		local ch
		ch = i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then sizing = false ch:Disconnect() end
		end)
	end)
	bind(UIS.InputChanged, function(i)
		if sizing and (i == tok or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - startIn
			local v = workspace.CurrentCamera.ViewportSize
			local w = math.clamp(startSize.X + d.X, 320, v.X - main.AbsolutePosition.X)
			local h = math.clamp(startSize.Y + d.Y, 240, v.Y - main.AbsolutePosition.Y)
			main.Size = UDim2.fromOffset(w, h)
		end
	end)
end

-- Sekme çubuğu (yatay kaydırılabilir)
local tabBar = Instance.new("ScrollingFrame")
tabBar.BackgroundTransparency = 1
tabBar.BorderSizePixel = 0
tabBar.Position = UDim2.new(0, 8, 0, 52)
tabBar.Size = UDim2.new(1, -16, 0, 32)
tabBar.CanvasSize = UDim2.new()
tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
tabBar.ScrollingDirection = Enum.ScrollingDirection.X
tabBar.ScrollBarThickness = 2
tabBar.Parent = main
local tl = Instance.new("UIListLayout")
tl.FillDirection = Enum.FillDirection.Horizontal
tl.Padding = UDim.new(0, 6)
tl.SortOrder = Enum.SortOrder.LayoutOrder
tl.Parent = tabBar

-- Arama kutusu
local search = Instance.new("TextBox")
search.Position = UDim2.new(0, 8, 0, 88)
search.Size = UDim2.new(1, -16, 0, 26)
search.ClearTextOnFocus = false
search.PlaceholderText = "Ara (düğme adı)…"
search.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
search.TextColor3 = Color3.new(1, 1, 1)
search.Font = Enum.Font.Gotham
search.TextSize = 13
search.Text = ""
search.Parent = main
corner(search, 8)
paint(function() search.BackgroundColor3 = COL.off end)

local pages, tabs, pageOrder, items, cnt, grids, curSec = {}, {}, {}, {}, {}, {}, {}
local curTab
local function paintTabs()
	for k, t in pairs(tabs) do t.BackgroundColor3 = (k == curTab) and COL.tabOn or COL.tab end
end
paint(paintTabs)
local function showTab(n)
	curTab = n
	for k, p in pairs(pages) do p.Visible = (k == n) end
	paintTabs()
end

-- kind: "grid" (2 sütun düğme) | "list" (tam genişlik satır)
local function newPage(name, kind, label)
	local t = Instance.new("TextButton")
	t.Size = UDim2.new(0, 92, 1, 0)
	t.LayoutOrder = #pageOrder + 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextSize = 14
	t.Text = label or name
	t.BackgroundTransparency = UI.op * 0.8
	t.Parent = tabBar
	corner(t, 8)
	tabs[name] = t
	pageOrder[#pageOrder + 1] = name

	local p = Instance.new("ScrollingFrame")
	p.Position = UDim2.new(0, 8, 0, 120)
	p.Size = UDim2.new(1, -16, 1, -128)
	p.BackgroundTransparency = 1
	p.BorderSizePixel = 0
	p.ScrollBarThickness = 3
	p.CanvasSize = UDim2.new()
	p.AutomaticCanvasSize = Enum.AutomaticSize.Y
	p.Visible = false
	p.Parent = main
	if kind == "grid" then
		local g = Instance.new("UIGridLayout")
		g.CellSize = UDim2.new(0.5, -5, 0, UI.big and 56 or 40)
		grids[#grids + 1] = g
		g.CellPadding = UDim2.new(0, 6, 0, 6)
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.Parent = p
	else
		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 6)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = p
	end
	pages[name] = p
	bind(t.Activated, function() showTab(name) end)
	return p
end

local function nextOrder(page) cnt[page] = (cnt[page] or 0) + 1 return cnt[page] end

local function btn(page, text, cb, searchName, noPaint)
	local b = Instance.new("TextButton")
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamMedium
	b.TextSize = UI.big and 16 or 14
	b.TextWrapped = true
	b.Text = text
	b.BackgroundTransparency = UI.op * 0.8
	b.LayoutOrder = nextOrder(page)
	b.Parent = page
	corner(b, 8)
	local pf
	if not noPaint then pf = paint(function() b.BackgroundColor3 = COL.off end) end
	if cb then bind(b.Activated, function() cb(b) end) end
	items[#items + 1] = {b = b, page = page, name = fold(searchName or text), sec = curSec[page], pf = pf}
	return b
end

local repaintQuick = function() end

local function tog(page, name, key, onChange)
	local b
	local function label(v)
		local kn = H.keyOf[key]
		return name .. (kn and (" [" .. kn .. "]") or "") .. (v and ": AÇIK" or ": KAPALI")
	end
	b = btn(page, label(false), function()
		if H.BIND.mode then
			H.BIND.pending = key
			toastHook("Şimdi klavyede bir tuşa bas (Esc = tuşu kaldır)")
			return
		end
		T[key](not S[key])
	end, name, true)
	H.relabel[key] = function() b.Text = label(S[key]) end
	T[key] = function(v)
		S[key] = v
		b.Text = label(v)
		b.BackgroundColor3 = v and COL.on or COL.off
		if onChange then onChange(v) end
		repaintQuick()
		dirty = true
	end
	paint(function() b.BackgroundColor3 = S[key] and COL.on or COL.off end)
	return b
end

local function hold(page, text, onDown, onUp)
	local b = btn(page, text)
	bind(b.InputBegan, function(i) if isTap(i) then onDown() end end)
	bind(b.InputEnded, function(i) if isTap(i) then onUp() end end)
	return b
end

local function stepBtn(page, name, key, lo, hi, step)
	local sb = btn(page, name .. ": " .. CFG[key], function(b)
		CFG[key] += step
		if CFG[key] > hi + 1e-6 then CFG[key] = lo end
		b.Text = name .. ": " .. CFG[key]
		dirty = true
	end, name)
	H.stepRef[#H.stepRef + 1] = function() sb.Text = name .. ": " .. CFG[key] end
end

local function setAll(list, v)
	for _, k in ipairs(list) do if T[k] then T[k](v) end end
end

-- Arama filtresi + bölüm (açılıp kapanan) mantığı.
-- Izgara 2 sütunlu olduğu için bölüm başlığı hep 1. sütuna gelsin diye gerekirse boşluk (pad) eklenir.
local function filter()
	local q = fold(search.Text)
	local hits, n = {}, {}
	for _, it in ipairs(items) do
		local pg = it.page
		if it.header then
			local on = q == ""
			it.b.Visible = on
			it.spacer.Visible = on
			local c = n[pg] or 0
			if on then
				local needPad = c % 2 == 1
				it.pad.Visible = needPad
				c = c + (needPad and 1 or 0) + 2
			else
				it.pad.Visible = false
			end
			n[pg] = c
		else
			local show
			if q == "" then
				show = not (it.sec and it.sec.collapsed)
			else
				show = it.name:find(q, 1, true) ~= nil
			end
			it.b.Visible = show
			if show then
				hits[pg] = (hits[pg] or 0) + 1
				n[pg] = (n[pg] or 0) + 1
			end
		end
	end
	if q ~= "" and curTab and not hits[pages[curTab]] then
		for _, nm in ipairs(pageOrder) do
			if hits[pages[nm]] then showTab(nm) break end
		end
	end
end
bind(search:GetPropertyChangedSignal("Text"), filter)

-- Açılıp kapanan bölüm başlığı (sadece 2 sütunlu "grid" sayfalarda)
local function section(page, title)
	local sec = {collapsed = UI.collapsed[title] == true}
	curSec[page] = nil
	local pad = Instance.new("Frame")
	pad.BackgroundTransparency = 1
	pad.LayoutOrder = nextOrder(page)
	pad.Visible = false
	pad.Parent = page
	local hb
	hb = btn(page, "", function()
		sec.collapsed = not sec.collapsed
		UI.collapsed[title] = sec.collapsed or nil
		hb.Text = (sec.collapsed and "[+] " or "[-] ") .. title
		filter()
		dirty = true
	end, title, true)
	hb.Font = Enum.Font.GothamBold
	hb.Text = (sec.collapsed and "[+] " or "[-] ") .. title
	paint(function() hb.BackgroundColor3 = COL.tab end)
	local sp = Instance.new("Frame")
	sp.BackgroundTransparency = 1
	sp.LayoutOrder = nextOrder(page)
	sp.Parent = page
	local it = items[#items]
	it.header, it.pad, it.spacer = true, pad, sp
	curSec[page] = sec
end

------------------------------------------------------------
-- BİLDİRİM (toast) + BİLGİ PANELİ
------------------------------------------------------------
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 10)
toast.Size = UDim2.new(0, 280, 0, 30)
toast.BackgroundTransparency = 0.15
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.GothamMedium
toast.TextSize = 13
toast.TextWrapped = true
toast.Visible = false
toast.ZIndex = 20
toast.Parent = gui
corner(toast, 8)
paint(function() toast.BackgroundColor3 = COL.bg end)

local toastTok = 0
toastHook = function(msg)
	if not S.toast then return end
	toastTok += 1
	local my = toastTok
	toast.Text = msg
	toast.Visible = true
	task.delay(1.8, function() if toastTok == my then toast.Visible = false end end)
end

local info = Instance.new("Frame")
info.AnchorPoint = Vector2.new(0.5, 1)
info.Position = UDim2.new(0.5, 0, 1, -10)
info.Size = UDim2.new(0, 320, 0, 110)
info.Visible = false
info.ZIndex = 20
info.Parent = gui
corner(info, 10)
paint(function() info.BackgroundColor3 = COL.bg end)
local infoStroke = Instance.new("UIStroke")
infoStroke.Thickness = 1.5
infoStroke.Parent = info
paint(function() infoStroke.Color = COL.accent end)

local infoTxt = Instance.new("TextLabel")
infoTxt.BackgroundTransparency = 1
infoTxt.Position = UDim2.new(0, 8, 0, 4)
infoTxt.Size = UDim2.new(1, -16, 1, -40)
infoTxt.TextColor3 = Color3.new(1, 1, 1)
infoTxt.Font = Enum.Font.Gotham
infoTxt.TextSize = 12
infoTxt.TextWrapped = true
infoTxt.TextXAlignment = Enum.TextXAlignment.Left
infoTxt.TextYAlignment = Enum.TextYAlignment.Top
infoTxt.ZIndex = 21
infoTxt.Parent = info

local infoCopy = ""
local function infoButton(text, x, cb)
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(x, 8, 1, -32)
	b.Size = UDim2.new(0.5, -12, 0, 26)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 13
	b.Text = text
	b.ZIndex = 21
	b.Parent = info
	corner(b, 6)
	paint(function() b.BackgroundColor3 = COL.off end)
	bind(b.Activated, cb)
end
infoButton("Kopyala", 0, function()
	if typeof(setclipboard) == "function" and infoCopy ~= "" then
		pcall(setclipboard, infoCopy)
		toastHook("Kopyalandı")
	else
		toastHook("Bu ortamda panoya kopyalama yok")
	end
end)
infoButton("Kapat", 0.5, function() info.Visible = false end)

local function showInfo(text, copyText)
	infoTxt.Text = text
	infoCopy = copyText or text
	info.Visible = true
end

------------------------------------------------------------
-- VOID SİSTEMİ (Anti-Bang)
-- Kendi karakterini, SADECE SENİN ekranında var olan bir platforma ışınlar.
-- Platform başkalarının istemcisinde olmadığı için seni takip eden kişi
-- onun içinden geçip void'e düşer. Geri dönüşte zemin kontrolü + iniş koruması vardır.
------------------------------------------------------------
local inVoid, voidOrigin, voidPlat, voidTok = false, nil, nil, 0
local counter = {} -- Counterattack durumu (phase: nil | "away" | "check")

local function platY()
	local fd = workspace.FallenPartsDestroyHeight
	return (fd > -1e5) and (fd + 250) or -400
end

local function groundBelow(cf)
	rp.FilterDescendantsInstances = {lp.Character}
	return workspace:Raycast(cf.Position, Vector3.new(0, -600, 0), rp)
end

local function voidCleanup()
	counter.phase = nil
	inVoid = false
	voidTok += 1
	if voidPlat then voidPlat:Destroy() voidPlat = nil end
end

local function voidBack()
	if not inVoid then return end
	local r = root()
	inVoid = false
	voidTok += 1
	voidCool = CFG.bangCool
	if r and voidOrigin then
		tpGrace = 1.5
		fallGuard = 2
		r.AssemblyLinearVelocity = Vector3.zero
		r.AssemblyAngularVelocity = Vector3.zero
		r.CFrame = voidOrigin + Vector3.new(0, 3, 0)
	end
	local plat = voidPlat
	voidPlat = nil
	if plat then task.delay(0.4, function() plat:Destroy() end) end
	if S.voidhold and T.voidhold then T.voidhold(false) end
end

local function voidGo(timed, reason)
	local r = root()
	if not r or inVoid then return false end
	local origin = r.CFrame
	if not groundBelow(origin) and lastSafe then origin = lastSafe end -- zemin yoksa son güvenli nokta
	voidOrigin = origin
	local plat = Instance.new("Part")
	plat.Name = "_AM_VoidPlat"
	plat.Anchored = true
	plat.CanCollide = true
	plat.Transparency = 0.6
	plat.Material = Enum.Material.Neon
	plat.Color = COL.accent
	plat.Size = Vector3.new(80, 2, 80)
	plat.CFrame = CFrame.new(origin.Position.X, platY(), origin.Position.Z)
	plat.Parent = workspace
	voidPlat = plat
	inVoid = true
	tpGrace = 1
	r.AssemblyLinearVelocity = Vector3.zero
	r.AssemblyAngularVelocity = Vector3.zero
	r.CFrame = CFrame.new(plat.Position + Vector3.new(0, 4, 0)) * r.CFrame.Rotation
	flag("void", reason or "Void'e geçildi")
	if timed then
		voidTok += 1
		local my = voidTok
		task.delay(CFG.voidStay, function()
			if inVoid and voidTok == my and not S.voidhold then voidBack() end
		end)
	end
	return true
end

-- VOID V2: 0.7 sn çok aşağıya (0, -500, 0) ışınlan, sonra eski yere dön.
-- Düşen parça sınırı geçici olarak -1000'e alınır, 0.9 sn sonra eski değerine döner.
function H.voidV2()
	local r = root()
	if H.v2busy or inVoid or not r then return end
	H.v2busy = true

	local oldHeight = workspace.FallenPartsDestroyHeight
	local ok = pcall(function() workspace.FallenPartsDestroyHeight = -1000 end)
	-- sınır değiştirilemezse ölmemek için sınırın üstünde kal
	local y = ok and -500 or (oldHeight + 60)

	voidOrigin = r.CFrame
	if not groundBelow(voidOrigin) and lastSafe then voidOrigin = lastSafe end
	inVoid = true -- anti-TP / anti-void geri çekmesin
	voidTok += 1
	local my = voidTok
	tpGrace = 1
	r.AssemblyLinearVelocity = Vector3.zero
	r.AssemblyAngularVelocity = Vector3.zero
	r.CFrame = CFrame.new(0, y, 0) * r.CFrame.Rotation

	task.delay(0.7, function()
		if inVoid and voidTok == my then voidBack() end
		task.delay(0.2, function()
			if ok then pcall(function() workspace.FallenPartsDestroyHeight = oldHeight end) end
			H.v2busy = false
		end)
	end)
end

------------------------------------------------------------
-- SAYFALAR
------------------------------------------------------------
-- COUNTERATTACK: tek basış -> konum/dönüş/hareket kaydı -> void'e ışınla -> cHold ms sonra geri dön
-- Bekleme task.wait ile değil Heartbeat içinde os.clock ile ölçülür (modül: "counter").
local function counterStart()
	local c, r, h = lp.Character, root(), hum()
	if counter.phase or inVoid then return end
	if not (c and r and h) or h.Health <= 0 then return end
	if h.SeatPart then toastHook("Oturuyorken Counterattack çalışmaz") return end
	counter.char = c
	counter.vel = r.AssemblyLinearVelocity
	counter.ps = h.PlatformStand
	if voidGo(false, "Counterattack: void'e ışınlandın") then
		counter.origin = voidOrigin
		counter.t0 = os.clock()
		counter.phase = "away"
		counter.tries, counter.fb = 0, false
	end
end

local P1 = newPage("Hareket", "grid")
local P2 = newPage("Koruma", "grid")
local PV = newPage("Void", "grid")
local P3 = newPage("Gelişmiş", "grid")
local P4 = newPage("Araçlar", "grid")
local PK = newPage("Konum", "list")
local PP = newPage("Oyuncu", "list")
local PL = newPage("Log", "list")
local P5 = newPage("Ayar", "grid")
newPage("Eklenti", "list", "+") -- sekme çubuğunun sonundaki "+" : yeni özellik/menü ekle
tabs["Eklenti"].LayoutOrder = 1000
tabs["Eklenti"].Size = UDim2.new(0, 46, 1, 0)

-- HAREKET
tog(P1, "Fly", "fly", function(on) if on then flyOn() elseif flyLV then flyOff() end end)
tog(P1, "Noclip", "noclip", function(on) if not on then restoreNoclip() end end)
tog(P1, "Hız", "speed", function(on)
	local h = hum()
	if h and not on and base.ws then h.WalkSpeed = base.ws end
end)
tog(P1, "Sonsuz Zıplama", "infjump")
tog(P1, "Sınırsız Zoom", "zoom", function(on) lp.CameraMaxZoomDistance = on and 3000 or origZoom end)
hold(P1, "Fly Yukarı ▲ (basılı tut)", function() flyUp = 1 end, function() flyUp = 0 end)
hold(P1, "Fly Aşağı ▼ (basılı tut)", function() flyUp = -1 end, function() flyUp = 0 end)
stepBtn(P1, "Fly Hızı", "flySpeed", 20, 200, 20)
stepBtn(P1, "Yürüme Hızı", "walkSpeed", 30, 150, 20)

-- KORUMA
tog(P2, "Anti-Fling", "antifling", function(on) if not on and not S.antidev then restoreCol() end end)
tog(P2, "Anti-CarFling", "anticar", function(on) if not on then restoreCars() end end)
tog(P2, "Anti-Void", "antivoid")
tog(P2, "Anti-Ragdoll/Trip", "antiragdoll", function() local h = hum() if h then applyStates(h) end end)
tog(P2, "Anti-Sit (zorla oturma)", "antisit")
tog(P2, "Anti-Çekme/TP", "antitp")
tog(P2, "Anti-Attach/Weld/Güç", "antiattach")
tog(P2, "Anti-Freeze/Anchor", "antifreeze")
tog(P2, "Anti-Yavaşlatma", "antislow")
tog(P2, "Anti-Fall Damage", "antifall")
tog(P2, "Anti-Camera Lock", "anticam")

-- VOID / ANTI-BANG
section(PV, "Void")
tog(PV, "Anti-Bang / Yakın Takip", "antibang")
btn(PV, "Void'e Kaç (süreli)", function() voidGo(true, "Manuel void") end)
btn(PV, "Void v2", function() H.voidV2() end)
tog(PV, "Void'de Kal (sürekli)", "voidhold", function(on)
	if on then
		if not voidGo(false, "Void'de kalma") then T.voidhold(false) end
	else
		voidBack()
	end
end)
btn(PV, "Void'den Geri Dön", function() voidBack() end)
tog(PV, "Hızlı Bar (ekranda)", "quickbar", function(on) end)
section(PV, "Counterattack")
btn(PV, "Counterattack (şimdi)", function() counterStart() end)
tog(PV, "Counterattack Butonu", "counterbtn")
stepBtn(PV, "Counter Süre (ms)", "cHold", 100, 1000, 100)
section(PV, "Void Ayarları")
stepBtn(PV, "Bang Mesafe", "bangDist", 3, 10, 1)
stepBtn(PV, "Bang Süre (sn)", "bangTime", 0.5, 3, 0.5)
stepBtn(PV, "Void Süre (sn)", "voidStay", 1.5, 8, 0.5)
stepBtn(PV, "Bang Bekleme (sn)", "bangCool", 2, 10, 1)

-- GELİŞMİŞ
tog(P3, "Anti-Dev Boy (dev avatar)", "antidev", function(on)
	if not on then restoreDev() if not S.antifling then restoreCol() end end
end)
tog(P3, "Anti-Lag (parçacık/ışık)", "antilag", function(on) if not on then restoreFx() end end)
tog(P3, "Anti-Ses Spam", "antisound", function(on) if not on then restoreSnd() end end)
tog(P3, "Anti-Blur/Flash", "antifx", function(on) if not on then restoreScr() end end)
tog(P3, "Anti-AFK", "antiafk")
tog(P3, "Anti-Chat Spam", "antispam")

-- ARAÇLAR
local clickMode, CLICK_NAMES = 0, {"Yok", "Tıkla-Işınlan", "Nesne Denetle"}
btn(P4, "Dokunma Modu: Yok", function(b)
	clickMode = (clickMode + 1) % 3
	b.Text = "Dokunma Modu: " .. CLICK_NAMES[clickMode + 1]
end, "Dokunma Modu tikla isinlan denetle")
btn(P4, "Konumu Göster/Kopyala", function()
	local r = root()
	if not r then return end
	local p = r.Position
	local s = ("Vector3.new(%.2f, %.2f, %.2f)"):format(p.X, p.Y, p.Z)
	showInfo("Konum:\n" .. s, s)
end, "Koordinat konum kopyala")
btn(P4, "Son Güvenli Noktaya Dön", function()
	local r = root()
	if r and lastSafe then
		tpGrace = 0.5
		r.AssemblyLinearVelocity = Vector3.zero
		r.CFrame = lastSafe + Vector3.new(0, 3, 0)
	end
end)
btn(P4, "Koruma Sayaçları", function()
	local lines = {}
	for k, n in pairs(counts) do lines[#lines + 1] = ("%s: %d"):format(k, n) end
	table.sort(lines)
	showInfo(#lines > 0 and table.concat(lines, "\n") or "Henüz tetiklenen koruma yok.")
end)
btn(P4, "Rejoin (aynı sunucu)", function()
	if not pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) then warn("Rejoin başarısız") end
end)
btn(P4, "Server Hop", function()
	if not pcall(function() TS:Teleport(game.PlaceId, lp) end) then warn("Server Hop başarısız") end
end)
btn(P4, "Karakteri Sıfırla", function() local h = hum() if h then h.Health = 0 end end)
btn(P4, "Tüm Anti: AÇ", function() setAll(ANTI, true) end)
btn(P4, "Tüm Anti: KAPAT", function() setAll(ANTI, false) end)

-- KONUM (isimli, çoklu)
local positions = {}
local posName = Instance.new("TextBox")
posName.LayoutOrder = 0
posName.Size = UDim2.new(1, 0, 0, 34)
posName.ClearTextOnFocus = false
posName.PlaceholderText = "Konum adı (boşsa otomatik)"
posName.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
posName.TextColor3 = Color3.new(1, 1, 1)
posName.Font = Enum.Font.Gotham
posName.TextSize = 13
posName.Text = ""
posName.Parent = PK
corner(posName, 8)
paint(function() posName.BackgroundColor3 = COL.off end)

local function newRow(page)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 40)
	f.LayoutOrder = nextOrder(page)
	f.Parent = page
	corner(f, 8)
	paint(function() f.BackgroundColor3 = COL.off end)
	return f
end
local function rowLabel(row, w)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0, 8, 0, 0)
	l.Size = UDim2.new(w, -8, 1, 0)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.GothamMedium
	l.TextSize = 13
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = row
	return l
end
local function rowBtn(row, text, x, w, cb)
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(x, 2, 0.5, -15)
	b.Size = UDim2.new(w, -4, 0, 30)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Text = text
	b.Parent = row
	corner(b, 6)
	paint(function() b.BackgroundColor3 = COL.tab end)
	bind(b.Activated, function() cb(b) end)
	return b
end

local posRows = {}
local rebuildPos
rebuildPos = function()
	for _, f in ipairs(posRows) do f:Destroy() end
	posRows = {}
	for idx, e in ipairs(positions) do
		local row = newRow(PK)
		posRows[#posRows + 1] = row
		rowLabel(row, 0.5).Text = e.name
		rowBtn(row, "Git", 0.5, 0.25, function()
			local r = root()
			if r then tpGrace = 0.5 r.AssemblyLinearVelocity = Vector3.zero r.CFrame = e.cf end
		end)
		rowBtn(row, "Sil", 0.75, 0.25, function() table.remove(positions, idx) rebuildPos() end)
	end
end
local addPos = btn(PK, "＋ Bu Konumu Kaydet", function(b)
	local r = root()
	if not r then return end
	local name = posName.Text ~= "" and posName.Text or ("Konum " .. (#positions + 1))
	positions[#positions + 1] = {name = name, cf = r.CFrame}
	posName.Text = ""
	rebuildPos()
end, "Konum kaydet")
addPos.LayoutOrder = 1
addPos.Size = UDim2.new(1, 0, 0, 36)
cnt[PK] = 1000 -- konum satırları kayıt düğmesinin altına gelir (aşağıda sıralanır)

-- OYUNCU
local plRows = {}
local specTarget
local muted, spam = {}, {}

local function spectate(p)
	local cam = workspace.CurrentCamera
	if specTarget == p or not p then
		specTarget = nil
		local h = hum()
		if cam and h then cam.CameraSubject = h end
		return
	end
	local th = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if th and cam then specTarget = p cam.CameraSubject = th end
end

rebuildPlayers = function()
	for _, e in pairs(plRows) do e.row:Destroy() end
	plRows = {}
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then list[#list + 1] = p end end
	table.sort(list, function(a, b) return a.Name < b.Name end)
	for _, p in ipairs(list) do
		local row = newRow(PP)
		local lbl = rowLabel(row, 0.4)
		lbl.Text = p.Name
		rowBtn(row, "Git", 0.4, 0.2, function()
			local r = root()
			local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r and tr then tpGrace = 0.5 r.AssemblyLinearVelocity = Vector3.zero r.CFrame = tr.CFrame * CFrame.new(0, 0, 4) end
		end)
		rowBtn(row, "İzle", 0.6, 0.2, function(b)
			spectate(p)
			b.Text = (specTarget == p) and "Bırak" or "İzle"
		end)
		rowBtn(row, "Sustur", 0.8, 0.2, function(b)
			muted[p.UserId] = not muted[p.UserId] or nil
			b.Text = muted[p.UserId] and "Aç" or "Sustur"
		end)
		plRows[p] = {row = row, lbl = lbl}
	end
	if #list == 0 then
		local row = newRow(PP)
		rowLabel(row, 1).Text = "Başka oyuncu yok"
		plRows[lp] = {row = row, lbl = nil}
	end
end

-- Sohbet: susturulan oyuncular + tekrar eden mesaj (spam) gizleme (sadece TextChatService)
pcall(function()
	TextChatService.OnIncomingMessage = function(m)
		local src = m.TextSource
		if not src or src.UserId == lp.UserId then return end
		local hide = muted[src.UserId] ~= nil
		if not hide and S.antispam then
			local e = spam[src.UserId]
			local now = os.clock()
			if e and e.txt == m.Text and now - e.t < CFG.spamWin then
				e.n += 1
			else
				e = {txt = m.Text, n = 1, t = now}
				spam[src.UserId] = e
			end
			hide = e.n > CFG.spamN
		end
		if hide then
			local props = Instance.new("TextChatMessageProperties")
			props.Text = "[gizlendi]"
			return props
		end
	end
end)

-- LOG
local logLabels = {}
local clearLog = btn(PL, "Logu Temizle", function()
	logs = {}
	for _, l in ipairs(logLabels) do l:Destroy() end
	logLabels = {}
end)
clearLog.Size = UDim2.new(1, 0, 0, 34)
clearLog.LayoutOrder = 0
local logN = 0
logHook = function(line)
	logN += 1
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, -6, 0, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.TextColor3 = Color3.fromRGB(215, 215, 230)
	l.Font = Enum.Font.Gotham
	l.TextSize = 12
	l.Text = line
	l.LayoutOrder = logN
	l.Parent = PL
	logLabels[#logLabels + 1] = l
	if #logLabels > 80 then table.remove(logLabels, 1):Destroy() end
	PL.CanvasPosition = Vector2.new(0, 1e6)
end

-- AYAR
do
	local themeBtn, opBtn, bigBtn, bindBtn, ioBox
	local OPS = {0, 0.15, 0.3, 0.45}
	local function opText() return "Saydamlık: %" .. math.floor(UI.op * 100 + 0.5) end
	local function bigText() return "Büyük Buton: " .. (UI.big and "AÇIK" or "KAPALI") end
	local function bindText() return "Tuş Atama: " .. (H.BIND.mode and "AÇIK" or "KAPALI") end

	function H.applyOp()
		main.BackgroundTransparency = UI.op
		for _, it in ipairs(items) do
			if it.b:IsA("GuiButton") then it.b.BackgroundTransparency = UI.op * 0.8 end
		end
		for _, t in pairs(tabs) do t.BackgroundTransparency = UI.op * 0.8 end
	end

	function H.applyBig()
		for i = #grids, 1, -1 do
			local g = grids[i]
			if g.Parent then
				g.CellSize = UDim2.new(0.5, -5, 0, UI.big and 56 or 40)
			else
				table.remove(grids, i)
			end
		end
		for _, it in ipairs(items) do
			if it.b:IsA("GuiButton") then it.b.TextSize = UI.big and 16 or 14 end
		end
	end

	function H.refreshUI()
		themeBtn.Text = "Tema: " .. THEMES[themeIdx].n
		opBtn.Text = opText()
		bigBtn.Text = bigText()
		bindBtn.Text = bindText()
		for _, f in ipairs(H.stepRef) do f() end
	end

	section(P5, "Görünüm")
	themeBtn = btn(P5, "Tema: " .. THEMES[themeIdx].n, function()
		applyTheme(themeIdx + 1)
		themeBtn.Text = "Tema: " .. THEMES[themeIdx].n
	end, "Tema renk")
	opBtn = btn(P5, opText(), function()
		local idx = 1
		for i, v in ipairs(OPS) do if math.abs(v - UI.op) < 0.01 then idx = i end end
		UI.op = OPS[idx % #OPS + 1]
		H.applyOp()
		opBtn.Text = opText()
		dirty = true
	end, "Saydamlik seffaflik")
	bigBtn = btn(P5, bigText(), function()
		UI.big = not UI.big
		H.applyBig()
		bigBtn.Text = bigText()
		dirty = true
	end, "Buyuk buton mobil")
	btn(P5, "Pencereyi Sıfırla", function()
		local v = workspace.CurrentCamera.ViewportSize
		local w, h = math.floor(v.X * 0.6), math.floor(v.Y * 0.86)
		main.Size = UDim2.fromOffset(w, h)
		main.Position = UDim2.fromOffset(math.floor((v.X - w) / 2), math.floor((v.Y - h) / 2))
		openB.Position = UDim2.new(0, 10, 0.45, 0)
		dirty = true
	end, "Pencere konum sifirla ortala")
	tog(P5, "Bildirim (toast)", "toast")

	section(P5, "Tuşlar")
	bindBtn = btn(P5, bindText(), function()
		H.BIND.mode = not H.BIND.mode
		H.BIND.pending = nil
		bindBtn.Text = bindText()
		if H.BIND.mode then toastHook("Bir anahtara dokun, sonra klavyede tuşa bas") end
	end, "Tus atama klavye kisayol")
	btn(P5, "Tüm Tuşları Sıfırla", function()
		for k in pairs(KEYS) do KEYS[k] = nil end
		for k in pairs(H.keyOf) do H.keyOf[k] = nil end
		for _, f in pairs(H.relabel) do f() end
		dirty = true
		toastHook("Tuş atamaları silindi")
	end, "Tuslari sifirla")
	btn(P5, "Kısayollar (bilgi)", function()
		showInfo("RightShift: menüyü aç/kapat\nTuş Atama'yı aç > bir anahtara dokun > klavyede tuşa bas.\nEsc: tuşu kaldır.")
	end, "Kisayollar bilgi")

	section(P5, "Veri")
	btn(P5, "Ayarları Kaydet", function()
		toastHook(save() and "Ayarlar kaydedildi" or "Kaydedilemedi")
	end, "Ayarlari kaydet")
	btn(P5, "Ayarı Dışa Aktar", function()
		local json = H.exportJson()
		ioBox.Text = json
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, json)
			toastHook("Panoya kopyalandı")
		else
			toastHook("Kutuya yazıldı, elle kopyala")
		end
	end, "Disa aktar kopyala export")
	ioBox = Instance.new("TextBox")
	ioBox.LayoutOrder = nextOrder(P5)
	ioBox.ClearTextOnFocus = false
	ioBox.PlaceholderText = "İçe aktarılacak ayarı yapıştır"
	ioBox.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
	ioBox.TextColor3 = Color3.new(1, 1, 1)
	ioBox.Font = Enum.Font.Gotham
	ioBox.TextSize = 11
	ioBox.TextWrapped = false
	ioBox.ClipsDescendants = true
	ioBox.Text = ""
	ioBox.Parent = P5
	corner(ioBox, 8)
	paint(function() ioBox.BackgroundColor3 = COL.off end)
	items[#items + 1] = {b = ioBox, page = P5, name = "ice aktar yapistir kutu", sec = curSec[P5]}
	btn(P5, "İçe Aktar (kutudan)", function() H.importJson(ioBox.Text) end, "Ice aktar import")

	function H.exportJson()
		local d = H.collect()
		d.plugins = H.pluginList and H.pluginList() or {}
		local ok, json = pcall(HttpService.JSONEncode, HttpService, d)
		return ok and json or ""
	end

	function H.importJson(text)
		local ok, data = pcall(HttpService.JSONDecode, HttpService, text)
		if not ok or type(data) ~= "table" then toastHook("Geçersiz ayar metni") return end
		H.merge(data, true)
		for k in pairs(H.keyOf) do H.keyOf[k] = nil end
		for kn, f in pairs(KEYS) do H.keyOf[f] = kn end
		if type(data.S) == "table" then
			for _, k in ipairs(FLAGS) do
				if not NOSAVE[k] and type(data.S[k]) == "boolean" and T[k] then T[k](data.S[k]) end
			end
		end
		applyTheme(themeIdx)
		for _, f in pairs(H.relabel) do f() end
		H.applyOp()
		H.applyBig()
		filter()
		H.refreshUI()
		local added = H.importPlugins and H.importPlugins(data.plugins) or 0
		dirty = true
		toastHook("İçe aktarıldı" .. (added > 0 and (" · " .. added .. " eklenti (kapalı)") or ""))
	end

	section(P5, "Profil")
	btn(P5, "Profil: Hafif", function() setAll(ANTI, false) setAll({"antifling", "antivoid", "antiragdoll", "antiafk"}, true) end, "Profil hafif")
	btn(P5, "Profil: Tam Koruma", function() setAll(ANTI, true) end, "Profil tam koruma")
	btn(P5, "Profil: Test (hepsi kapalı)", function() setAll(ANTI, false) end, "Profil test")

	section(P5, "Menü")
end

------------------------------------------------------------
-- EKLENTİLER ("+" sekmesi): yapıştırılan kod menüye otomatik özellik ekler.
-- Kayıt tüm oyunlarda ortaktır (AdminMenu_rip_plugins.json): bir kere ekle, hep gelsin.
------------------------------------------------------------
H.AI_PROMPT = [==[Roblox Luau için, "Admin Menü" adlı menüye yapıştırılacak bir EKLENTİ kodu yaz. Kod executor / LocalScript ortamında (client-side) çalışır. Şu kurallara uy:

KURALLAR
1. Kodun ilk satırı tam olarak şu olmalı: local AM = ...
2. Tek parça kod yaz, return gerekmez. Açıklamayı kod bloğunun dışına yaz.
3. Menüye özellik eklemek için SADECE aşağıdaki AM fonksiyonlarını kullan. Kendi ScreenGui'ni yapma.
4. Sonsuz döngü için while true veya task.spawn kullanma. AM.loop(function(dt) ... end) kullan.
5. Olay bağlamak için AM.on(signal, fn) kullan. Eklenti kapanınca bağlantılar otomatik temizlenir.
6. Eklenti kapanınca değiştirdiğin şeyleri geri almak için AM.cleanup(function() ... end) kullan.
7. Buton ve yazılar Türkçe olsun. Mobil ve PC'de çalışsın.
8. Karakter yoksa AM.root() ve AM.hum() nil döner, mutlaka kontrol et.

AM FONKSİYONLARI
AM.page(ad)                              sayfa (sekme) oluşturur. Yeni ad = yeni sekme. Hazır sekmeler: "Hareket", "Koruma", "Void", "Gelişmiş", "Araçlar", "Ayar"
AM.button(sayfa, yazı, fn)               buton ekler. Basınca fn(buton) çalışır.
AM.toggle(sayfa, yazı, fn, varsayılan)   aç/kapat anahtarı. fn(açıkMı) çağrılır. (buton, ayarla) döner; ayarla(true/false) ile koddan değiştirilir.
AM.stepper(sayfa, yazı, başlangıç, min, maks, adım, fn)   her basışta değer artar, sona gelince başa döner. fn(değer) çağrılır.
AM.loop(fn)                              her karede fn(dt) çalışır (Heartbeat).
AM.on(signal, fn)                        olay bağlar. Örn: AM.on(workspace.ChildAdded, function(c) end)
AM.keybind("F", fn)                      PC klavye tuşu (Enum.KeyCode adı).
AM.cleanup(fn)                           eklenti kapatılırken çalışır.
AM.toast(yazı)                           ekranda kısa bildirim.
AM.log(yazı)                             Log sekmesine satır ekler.
AM.root()  AM.hum()  AM.player           HumanoidRootPart, Humanoid (nil olabilir), LocalPlayer
AM.flag("fly")  AM.setFlag("fly", true)  menünün kendi anahtarlarını okur / değiştirir (fly, noclip, speed, infjump, antifling, antivoid, antibang ...)
AM.CFG                                   menü sayıları (flySpeed, walkSpeed ...). Sadece oku.
AM.save(anahtar, değer)  AM.load(anahtar, varsayılan)   eklentiye özel kalıcı kayıt (sayı, yazı, boolean, tablo).

ÖRNEK
local AM = ...
local sayfa = AM.page("Örnek")

local eskiZiplama
AM.toggle(sayfa, "Yüksek Zıplama", function(acik)
	local h = AM.hum()
	if not h then return end
	h.UseJumpPower = true
	if acik then
		eskiZiplama = h.JumpPower
		h.JumpPower = 120
	elseif eskiZiplama then
		h.JumpPower = eskiZiplama
	end
end)

AM.stepper(sayfa, "Hız", 16, 16, 100, 12, function(deger)
	local h = AM.hum()
	if h then h.WalkSpeed = deger end
end)

AM.button(sayfa, "Konumu Göster", function()
	local r = AM.root()
	if r then AM.toast(tostring(r.Position)) end
end)

ŞİMDİ ŞU ÖZELLİĞİ YAZ:
]==]

do
	local PLG = pages["Eklenti"]
	local plugins, rows, editing = {}, {}, nil
	local nameBox, codeBox, addBtn
	local rebuild
	local ADD_TEXT = "＋ Ekle ve Çalıştır"

	local function trim(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end

	function H.savePlugins()
		local list = {}
		for _, pl in ipairs(plugins) do
			list[#list + 1] = {name = pl.name, code = pl.code, on = pl.on, data = pl.data}
		end
		return H.write(H.PLUG_FILE, "AM_Plugins", {plugins = list})
	end

	local function dropItem(b)
		for i = #items, 1, -1 do
			local it = items[i]
			if it.b == b then
				if it.pf then
					for j = #paints, 1, -1 do
						if paints[j] == it.pf then table.remove(paints, j) break end
					end
				end
				table.remove(items, i)
			end
		end
	end

	local function removePage(name)
		local p, t = pages[name], tabs[name]
		pages[name], tabs[name] = nil, nil
		for i, n in ipairs(pageOrder) do
			if n == name then table.remove(pageOrder, i) break end
		end
		for i = #items, 1, -1 do
			if items[i].page == p then table.remove(items, i) end
		end
		if p then p:Destroy() end
		if t then t:Destroy() end
		if curTab == name then showTab("Hareket") end
	end

	local function perr(pl, where, e)
		pushLog(("Eklenti hatası [%s] %s: %s"):format(pl.name, where, tostring(e)))
		toastHook("Eklenti hatası: " .. pl.name .. " (Log'a bak)")
	end

	-- Eklentinin oluşturduğu her şey (buton, sekme, bağlantı, tuş) kapanınca temizlenir
	local function stopPlugin(pl)
		local rt = pl.rt
		if not rt then return end
		pl.rt = nil
		for i = #rt.cleanups, 1, -1 do pcall(rt.cleanups[i]) end
		for _, c in ipairs(rt.conns) do pcall(function() c:Disconnect() end) end
		for _, k in ipairs(rt.keys) do
			local list = H.pkeys[k[1]]
			if list then
				for i = #list, 1, -1 do
					if list[i] == k[2] then table.remove(list, i) end
				end
			end
		end
		for _, o in ipairs(rt.objs) do
			dropItem(o)
			pcall(function() o:Destroy() end)
		end
		for _, n in ipairs(rt.pages) do removePage(n) end
	end

	local function makeAPI(pl, rt)
		local api = {player = lp, CFG = CFG, S = S, name = pl.name}
		api.root, api.hum = root, hum

		local function pageOf(p)
			if typeof(p) == "Instance" then return p end
			local name = tostring(p)
			if pages[name] then return pages[name] end
			local pg = newPage(name, "grid")
			rt.pages[#rt.pages + 1] = name
			return pg
		end

		function api.page(name) return pageOf(name) end

		function api.button(p, text, fn)
			local b = btn(pageOf(p), tostring(text), function(bb)
				local ok, e = pcall(fn, bb)
				if not ok then perr(pl, "buton", e) end
			end)
			rt.objs[#rt.objs + 1] = b
			return b
		end

		function api.toggle(p, text, fn, default)
			text = tostring(text)
			local on = default == true
			local b
			local function setOn(v)
				on = v
				b.Text = text .. (on and ": AÇIK" or ": KAPALI")
				b.BackgroundColor3 = on and COL.on or COL.off
				local ok, e = pcall(fn, on)
				if not ok then perr(pl, "anahtar", e) end
			end
			b = btn(pageOf(p), text .. (on and ": AÇIK" or ": KAPALI"), function() setOn(not on) end, text, true)
			items[#items].pf = paint(function() b.BackgroundColor3 = on and COL.on or COL.off end)
			rt.objs[#rt.objs + 1] = b
			rt.cleanups[#rt.cleanups + 1] = function()
				if on then
					on = false
					pcall(fn, false)
				end
			end
			if on then pcall(fn, true) end
			return b, setOn
		end

		function api.stepper(p, text, start, lo, hi, step, fn)
			text = tostring(text)
			local v = start or lo
			local b
			b = btn(pageOf(p), text .. ": " .. v, function()
				v += step
				if v > hi + 1e-6 then v = lo end
				b.Text = text .. ": " .. v
				local ok, e = pcall(fn, v)
				if not ok then perr(pl, "ayar", e) end
			end, text)
			rt.objs[#rt.objs + 1] = b
			return b
		end

		function api.loop(fn)
			local c
			c = RS.Heartbeat:Connect(function(dt)
				local ok, e = pcall(fn, dt)
				if not ok then
					c:Disconnect()
					perr(pl, "döngü", e)
				end
			end)
			rt.conns[#rt.conns + 1] = c
			return c
		end

		function api.on(signal, fn)
			local c = signal:Connect(function(...)
				local ok, e = pcall(fn, ...)
				if not ok then perr(pl, "olay", e) end
			end)
			rt.conns[#rt.conns + 1] = c
			return c
		end

		function api.keybind(keyName, fn)
			keyName = tostring(keyName)
			local list = H.pkeys[keyName]
			if not list then
				list = {}
				H.pkeys[keyName] = list
			end
			local entry = {fn = fn, pl = pl}
			list[#list + 1] = entry
			rt.keys[#rt.keys + 1] = {keyName, entry}
		end

		function api.cleanup(fn) rt.cleanups[#rt.cleanups + 1] = fn end
		function api.toast(msg) toastHook(tostring(msg)) end
		function api.log(msg) pushLog("[" .. pl.name .. "] " .. tostring(msg)) end
		function api.flag(key) return S[key] end
		function api.setFlag(key, v) if T[key] then T[key](v == true) end end

		function api.save(k, v)
			if type(k) ~= "string" then return false end
			if v ~= nil and not pcall(HttpService.JSONEncode, HttpService, v) then return false end
			pl.data[k] = v
			H.savePlugins()
			return true
		end
		function api.load(k, default)
			local v = pl.data[k]
			if v == nil then return default end
			return v
		end
		return api
	end

	local function runPlugin(pl)
		if pl.rt then return true end
		local fn, err
		if typeof(loadstring) ~= "function" then
			err = "loadstring yok (executor gerekli)"
		else
			fn, err = loadstring(pl.code, "=" .. pl.name)
		end
		if not fn then
			pushLog(("Eklenti derlenemedi [%s]: %s"):format(pl.name, tostring(err)))
			toastHook("Eklenti çalışmadı (Log'a bak)")
			return false
		end
		local rt = {conns = {}, objs = {}, cleanups = {}, pages = {}, keys = {}}
		pl.rt = rt
		local api = makeAPI(pl, rt)
		-- kod "AM" yazarsa da çalışsın (local AM = ... unutulursa)
		if typeof(setfenv) == "function" and typeof(getfenv) == "function" then
			pcall(function() setfenv(fn, setmetatable({AM = api}, {__index = getfenv(fn)})) end)
		end
		task.spawn(function()
			local ok, e = pcall(fn, api)
			if not ok then
				perr(pl, "başlatma", e)
				if pl.rt == rt then stopPlugin(pl) end
				if rebuild then rebuild() end
			end
		end)
		return true
	end
	H.runPlugin = runPlugin

	function H.stopAll()
		for _, pl in ipairs(plugins) do stopPlugin(pl) end
	end

	function H.pluginList()
		local list = {}
		for _, pl in ipairs(plugins) do
			list[#list + 1] = {name = pl.name, code = pl.code, on = pl.on, data = pl.data}
		end
		return list
	end

	-- içe aktarılan eklentiler GÜVENLİK için kapalı gelir; "Aç" ile sen çalıştırırsın
	function H.importPlugins(list)
		if type(list) ~= "table" then return 0 end
		local n = 0
		for _, e in ipairs(list) do
			if type(e) == "table" and type(e.name) == "string" and type(e.code) == "string" then
				local dup = false
				for _, pl in ipairs(plugins) do
					if pl.name == e.name and pl.code == e.code then dup = true break end
				end
				if not dup then
					plugins[#plugins + 1] = {name = e.name, code = e.code, on = false, data = type(e.data) == "table" and e.data or {}}
					n += 1
				end
			end
		end
		if n > 0 then
			H.savePlugins()
			rebuild()
		end
		return n
	end

	-- arayüz: ad kutusu, kod kutusu, ekle düğmesi, talimat düğmesi, liste
	local function mkBox(order, h, placeholder, multi)
		local t = Instance.new("TextBox")
		t.LayoutOrder = order
		t.Size = UDim2.new(1, 0, 0, h)
		t.ClearTextOnFocus = false
		t.PlaceholderText = placeholder
		t.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Font = multi and Enum.Font.Code or Enum.Font.Gotham
		t.TextSize = 12
		t.Text = ""
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextYAlignment = multi and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
		t.MultiLine = multi
		t.TextWrapped = false
		t.ClipsDescendants = true
		t.Parent = PLG
		corner(t, 8)
		paint(function() t.BackgroundColor3 = COL.off end)
		return t
	end

	nameBox = mkBox(1, 34, "Eklenti adı (boşsa otomatik)", false)
	codeBox = mkBox(2, 130, "Yapay zekadan aldığın kodu buraya yapıştır", true)

	addBtn = btn(PLG, ADD_TEXT, function()
		local code = codeBox.Text
		if not code:find("%S") then toastHook("Önce kodu yapıştır") return end
		local name = trim(nameBox.Text)
		if name == "" then name = "Eklenti " .. (#plugins + 1) end
		if typeof(loadstring) ~= "function" then
			toastHook("Bu ortamda loadstring yok (executor gerekli)")
			return
		end
		local fn, err = loadstring(code, "=" .. name)
		if not fn then
			pushLog(("Eklenti derlenemedi [%s]: %s"):format(name, tostring(err)))
			toastHook("Kodda sözdizimi hatası var (Log'a bak)")
			return
		end
		local pl
		if editing then
			pl = editing
			stopPlugin(pl)
			pl.name, pl.code = name, code
			editing = nil
		else
			pl = {name = name, code = code, on = true, data = {}}
			plugins[#plugins + 1] = pl
		end
		pl.on = true
		runPlugin(pl)
		H.savePlugins()
		nameBox.Text, codeBox.Text = "", ""
		addBtn.Text = ADD_TEXT
		rebuild()
		toastHook("Eklendi ve kaydedildi: " .. name)
	end, "Eklenti ekle kod yapistir")
	addBtn.LayoutOrder = 3
	addBtn.Size = UDim2.new(1, 0, 0, 38)

	local aiBtn = btn(PLG, "Yapay Zeka Talimatını Kopyala", function()
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, H.AI_PROMPT)
			toastHook("Talimat kopyalandı: yapay zekaya yapıştır")
		else
			codeBox.Text = H.AI_PROMPT
			toastHook("Talimat kutuya yazıldı: kopyala, sonra kutuyu temizle")
		end
	end, "Yapay zeka talimat prompt")
	aiBtn.LayoutOrder = 4
	aiBtn.Size = UDim2.new(1, 0, 0, 34)
	cnt[PLG] = 100 -- liste satırları bu elemanların altına gelir

	rebuild = function()
		for _, r in ipairs(rows) do r:Destroy() end
		rows = {}
		for _, pl in ipairs(plugins) do
			local row = newRow(PLG)
			rows[#rows + 1] = row
			rowLabel(row, 0.4).Text = pl.name .. " · " .. (not pl.on and "kapalı" or (pl.rt and "çalışıyor" or "hata"))
			rowBtn(row, pl.on and "Kapat" or "Aç", 0.4, 0.2, function()
				if pl.on then
					pl.on = false
					stopPlugin(pl)
				else
					pl.on = true
					if not runPlugin(pl) then pl.on = false end
				end
				H.savePlugins()
				rebuild()
			end)
			rowBtn(row, "Düzenle", 0.6, 0.2, function()
				editing = pl
				nameBox.Text = pl.name
				codeBox.Text = pl.code
				addBtn.Text = "Kaydet (güncelle)"
				toastHook("Kodu değiştirip Kaydet'e bas")
			end)
			rowBtn(row, "Sil", 0.8, 0.2, function()
				stopPlugin(pl)
				for i, p in ipairs(plugins) do
					if p == pl then table.remove(plugins, i) break end
				end
				if editing == pl then
					editing = nil
					nameBox.Text, codeBox.Text = "", ""
					addBtn.Text = ADD_TEXT
				end
				H.savePlugins()
				rebuild()
			end)
		end
		if #plugins == 0 then
			local row = newRow(PLG)
			rows[1] = row
			rowLabel(row, 1).Text = "Eklenti yok. Kodu yapıştırıp Ekle'ye bas."
		end
	end

	-- kayıtlı eklentileri oku
	local store = H.read(H.PLUG_FILE, "AM_Plugins")
	if store and type(store.plugins) == "table" then
		for _, e in ipairs(store.plugins) do
			if type(e) == "table" and type(e.name) == "string" and type(e.code) == "string" then
				plugins[#plugins + 1] = {
					name = e.name, code = e.code, on = e.on ~= false,
					data = type(e.data) == "table" and e.data or {},
				}
			end
		end
	end

	function H.startPlugins()
		for _, pl in ipairs(plugins) do
			if pl.on then runPlugin(pl) end
		end
		rebuild()
	end
end

------------------------------------------------------------
-- HIZLI BAR (menü kapalıyken de ekranda; sürüklenebilir)
------------------------------------------------------------
local qbar = Instance.new("Frame")
qbar.AnchorPoint = Vector2.new(1, 0.5)
qbar.Position = UDim2.new(1, -10, 0.5, 0)
qbar.Size = UDim2.new(0, 76, 0, 192)
qbar.Active = true
qbar.Parent = gui
corner(qbar, 10)
paint(function() qbar.BackgroundColor3 = COL.bg end)
local qStroke = Instance.new("UIStroke")
qStroke.Thickness = 1.5
qStroke.Parent = qbar
paint(function() qStroke.Color = COL.tabOn end)
local ql = Instance.new("UIListLayout")
ql.Padding = UDim.new(0, 4)
ql.HorizontalAlignment = Enum.HorizontalAlignment.Center
ql.SortOrder = Enum.SortOrder.LayoutOrder
ql.Parent = qbar
local qpad = Instance.new("UIPadding")
qpad.PaddingTop, qpad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
qpad.Parent = qbar

local qgrip = Instance.new("TextButton")
qgrip.LayoutOrder = 0
qgrip.Size = UDim2.new(1, -8, 0, 20)
qgrip.Text = ""
qgrip.AutoButtonColor = false
qgrip.BackgroundTransparency = 1
qgrip.Parent = qbar
gripIcon(qgrip, 5, 2)
makeDrag(qgrip, qbar)

local function qBtn(order, text, cb)
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.Size = UDim2.new(1, -8, 0, 34)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Text = text
	b.Parent = qbar
	corner(b, 8)
	bind(b.Activated, cb)
	return b
end
local qVoid = qBtn(1, "Void", function() voidGo(true, "Hızlı bar: void") end)
H.qV2 = qBtn(2, "Void v2", function() H.voidV2() end)
local qHold = qBtn(3, "Void Kal", function() T.voidhold(not S.voidhold) end)
local qBack = qBtn(4, "Geri", function() voidBack() end)
paint(function() qVoid.BackgroundColor3 = COL.tabOn H.qV2.BackgroundColor3 = COL.tabOn qBack.BackgroundColor3 = COL.off end)
-- Counterattack butonu (sürüklenebilir; X ile kaldırılır, Void sekmesinden geri açılır)
local cframe = Instance.new("Frame")
cframe.AnchorPoint = Vector2.new(1, 0.5)
cframe.Position = UDim2.new(1, -104, 0.5, 0)
cframe.Size = UDim2.new(0, 74, 0, 40)
cframe.BackgroundTransparency = 1
cframe.Parent = gui
local cbtn = Instance.new("TextButton")
cbtn.Size = UDim2.new(1, 0, 1, 0)
cbtn.TextColor3 = Color3.new(1, 1, 1)
cbtn.Font = Enum.Font.GothamBold
cbtn.TextSize = 12
cbtn.Text = "Counter"
cbtn.AutoButtonColor = false
cbtn.Parent = cframe
corner(cbtn, 10)
paint(function() cbtn.BackgroundColor3 = COL.tabOn end)
makeDrag(cbtn, cframe, counterStart)
local cx = Instance.new("TextButton")
cx.AnchorPoint = Vector2.new(1, 0)
cx.Position = UDim2.new(1, 6, 0, -6)
cx.Size = UDim2.new(0, 20, 0, 20)
cx.BackgroundColor3 = Color3.fromRGB(200, 50, 60)
cx.TextColor3 = Color3.new(1, 1, 1)
cx.Font = Enum.Font.GothamBold
cx.TextSize = 12
cx.Text = "X"
cx.ZIndex = 3
cx.Parent = cframe
corner(cx, 10)
bind(cx.Activated, function() T.counterbtn(false) end)

repaintQuick = function()
	cframe.Visible = S.counterbtn
	qbar.Visible = S.quickbar
	qHold.BackgroundColor3 = S.voidhold and COL.on or COL.off
end
paint(repaintQuick)

------------------------------------------------------------
-- KARAKTER OLAYLARI
------------------------------------------------------------
local function onChar(c)
	local h = c:WaitForChild("Humanoid", 10)
	if not h then return end
	task.wait(0.2)
	base.ws, base.jp, base.jh = h.WalkSpeed, h.JumpPower, h.JumpHeight
	tpGrace = 1.5
	prevCF = nil
	specTarget = nil
	voidCleanup()
	if S.voidhold and T.voidhold then T.voidhold(false) end
	applyStates(h)
	if S.fly then flyOn() end
end
bind(lp.CharacterAdded, onChar)
if lp.Character then task.spawn(onChar, lp.Character) end

bind(UIS.JumpRequest, function()
	if S.infjump then
		local h = hum()
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

-- Klavye: RightShift = menü aç/kapat, atanan tuşlar = anahtarlar, eklenti tuşları
bind(UIS.InputBegan, function(i, gp)
	if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if UIS:GetFocusedTextBox() then return end
	local kn = i.KeyCode.Name
	local B = H.BIND
	if B.pending then
		local f = B.pending
		B.pending, B.mode = nil, false
		if kn == "Escape" then
			for k, v in pairs(KEYS) do if v == f then KEYS[k] = nil end end
			toastHook("Tuş kaldırıldı")
		elseif H.RESERVED[kn] then
			toastHook("Bu tuş atanamaz: " .. kn)
		else
			for k, v in pairs(KEYS) do if v == f then KEYS[k] = nil end end
			KEYS[kn] = f
			toastHook(kn .. " tuşu atandı")
		end
		for k in pairs(H.keyOf) do H.keyOf[k] = nil end
		for k2, f2 in pairs(KEYS) do H.keyOf[f2] = k2 end
		for _, fn in pairs(H.relabel) do fn() end
		if H.refreshUI then H.refreshUI() end
		dirty = true
		return
	end
	if kn == "RightShift" then
		H.toggleMenu()
		return
	end
	if gp then return end
	local f = KEYS[kn]
	if f and T[f] then T[f](not S[f]) end
	local list = H.pkeys[kn]
	if list then
		for _, e in ipairs(list) do
			local ok, err = pcall(e.fn)
			if not ok then pushLog(("Eklenti tuş hatası [%s]: %s"):format(e.pl.name, tostring(err))) end
		end
	end
end)

bind(lp.Idled, function()
	if S.antiafk then
		pcall(function() VU:CaptureController() VU:ClickButton2(Vector2.new()) end)
	end
end)

-- Dokunma: Tıkla-Işınlan / Nesne Denetle
bind(UIS.TouchTap, function(positions2, processed)
	if processed or clickMode == 0 then return end
	local cam = workspace.CurrentCamera
	local pos = positions2[1]
	if not (cam and pos) then return end
	local ray = cam:ScreenPointToRay(pos.X, pos.Y)
	rp.FilterDescendantsInstances = {lp.Character}
	local res = workspace:Raycast(ray.Origin, ray.Direction * 2000, rp)
	if not res then return end
	if clickMode == 1 then
		local r = root()
		if r then
			tpGrace = 0.5
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.new(res.Position + Vector3.new(0, 3, 0))
		end
	else
		local p = res.Instance
		local sz, ps = p.Size, p.Position
		showInfo(("%s (%s)\nBoyut: %.1f, %.1f, %.1f\nAnchored: %s | CanCollide: %s\nKonum: Vector3.new(%.1f, %.1f, %.1f)")
			:format(p.Name, p.ClassName, sz.X, sz.Y, sz.Z, tostring(p.Anchored), tostring(p.CanCollide), ps.X, ps.Y, ps.Z),
			("Vector3.new(%.2f, %.2f, %.2f)"):format(ps.X, ps.Y, ps.Z))
	end
end)

------------------------------------------------------------
-- STEPPED: çarpışma işleri (sadece yakındaki oyuncular)
------------------------------------------------------------
bind(RS.Stepped, function()
	local c, myr = lp.Character, root()
	if S.noclip and c then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then ncOrig[p] = true p.CanCollide = false end
		end
	end
	if myr and (S.antifling or S.antidev) then
		local mp = myr.Position
		for _, d in pairs(cache) do
			local pr = d.root
			if pr and (S.antifling or d.giant) and (pr.Position - mp).Magnitude <= CFG.nearDist then
				for _, part in ipairs(d.parts) do
					if part.Parent and part.CanCollide then colOrig[part] = true part.CanCollide = false end
				end
			end
		end
	end
end)

local fpsN, fpsT = 0, 0
do
------------------------------------------------------------
-- HEARTBEAT MODÜLLERİ (her biri ayrı pcall: biri çökerse diğerleri sürer)
------------------------------------------------------------
local mods = {}
local function addMod(name, fn) mods[#mods + 1] = {name, fn} end
local ctx = {}
local errSeen = {}
local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Exclude
local lastMove, carAcc, slowAcc, bangAcc = 0, 0, 0, 0
local bangT = {}

addMod("fly", function(x)
	if S.fly and flyLV and flyLV.Parent and flyAO and x.cam then
		local md = x.h.MoveDirection
		local look = x.cam.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		local vy = flyUp * CFG.flySpeed
		if md.Magnitude > 0 and flatLook.Magnitude > 0.01 then
			vy += look.Y * md:Dot(flatLook.Unit) * CFG.flySpeed
		end
		flyLV.VectorVelocity = md * CFG.flySpeed + Vector3.new(0, vy, 0)
		flyAO.CFrame = x.cam.CFrame
	end
end)

addMod("speed", function(x)
	local h = x.h
	if S.speed then
		h.WalkSpeed = CFG.walkSpeed
	elseif S.antislow then
		if base.ws and h.WalkSpeed < base.ws then h.WalkSpeed = base.ws end
		if h.UseJumpPower then
			if base.jp and h.JumpPower < base.jp then h.JumpPower = base.jp end
		elseif base.jh and h.JumpHeight < base.jh then
			h.JumpHeight = base.jh
		end
	end
end)

addMod("antitp", function(x)
	if S.antitp and prevCF and tpGrace <= 0 and not inVoid then
		local allowed = CFG.tpDist + x.v.Magnitude * x.dt * 2
		if (x.r.Position - prevCF.Position).Magnitude > allowed then
			x.r.CFrame = prevCF
			x.r.AssemblyLinearVelocity = Vector3.zero
			x.hit = true
			flag("antitp", "Zorla ışınlanma engellendi")
		end
	end
end)

addMod("antifling", function(x)
	if S.antifling and not x.hit and not S.fly and not x.seated and not inVoid then
		local v, w = x.v, x.w
		if x.flat > CFG.flingLin or v.Y > CFG.flingUp or w.Magnitude > CFG.flingAng then
			x.r.AssemblyLinearVelocity = Vector3.zero
			x.r.AssemblyAngularVelocity = Vector3.zero
			if lastSafe then x.r.CFrame = lastSafe tpGrace = 0.3 end
			x.hit = true
			flag("antifling", "Fling engellendi")
		end
	end
end)

addMod("antivoid", function(x)
	if S.antivoid and not x.hit and not inVoid and lastSafe and x.r.Position.Y < x.voidY then
		x.r.AssemblyLinearVelocity = Vector3.zero
		x.r.AssemblyAngularVelocity = Vector3.zero
		x.r.CFrame = lastSafe + Vector3.new(0, 3, 0)
		tpGrace = 0.3
		x.hit = true
		flag("antivoid", "Void'e düşme engellendi")
	end
end)

-- void platformundan aşağı kayma emniyeti
addMod("voidstate", function(x)
	if inVoid and voidPlat and x.r.Position.Y < voidPlat.Position.Y - 15 then
		x.r.AssemblyLinearVelocity = Vector3.zero
		x.r.CFrame = voidPlat.CFrame * CFrame.new(0, 4, 0)
	end
end)

-- Counterattack: süre dolunca geri dön, konumu doğrula, başarısızsa yeniden dene
addMod("counter", function(x)
	local ph = counter.phase
	if not ph then return end
	if lp.Character ~= counter.char or x.h.Health <= 0 then counter.phase = nil return end
	if ph == "away" then
		if not inVoid then counter.phase = nil return end -- başka yerden geri dönüldü
		if os.clock() - counter.t0 >= CFG.cHold / 1000 then
			voidBack()
			counter.phase = "check"
			counter.tries = 0
		end
	elseif ph == "check" then
		local target = counter.origin.Position
		if (x.r.Position - target).Magnitude <= 12 then
			-- hareket durumunu geri yükle
			x.r.AssemblyLinearVelocity = counter.vel.Magnitude < 80 and counter.vel or Vector3.zero
			if not S.fly then x.h.PlatformStand = counter.ps end
			counter.phase = nil
			return
		end
		counter.tries += 1
		if counter.tries > CFG.cRetry then
			if not counter.fb and lastSafe then
				counter.fb = true -- son çare: son güvenli nokta
				counter.origin = lastSafe
				counter.tries = 0
			else
				counter.phase = nil
				flag("counter", "Counterattack dönüşü başarısız")
				return
			end
		end
		tpGrace = 1
		x.r.AssemblyLinearVelocity = Vector3.zero
		x.r.CFrame = counter.origin + Vector3.new(0, 3, 0)
	end
end)

-- Anti-Sit: başkasının karakterine/aksesuarına oturtma veya hareket etmezken zorla oturtma
addMod("antisit", function(x)
	if x.h.MoveDirection.Magnitude > 0.1 then lastMove = os.clock() end
	if S.antisit and x.h.Sit then
		local seat, foreign = x.h.SeatPart, false
		if seat then
			for _, d in pairs(cache) do
				if d.char and seat:IsDescendantOf(d.char) then foreign = true break end
			end
		end
		if foreign or os.clock() - lastMove > 0.8 then
			x.h.Sit = false
			flag("antisit", "Zorla oturma engellendi")
		end
	end
end)

addMod("antiragdoll", function(x)
	if S.antiragdoll and not S.fly then
		local st = x.h:GetState()
		if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown
			or st == Enum.HumanoidStateType.PlatformStanding then
			x.h:ChangeState(Enum.HumanoidStateType.GettingUp)
			flag("antiragdoll", "Ragdoll engellendi")
		end
		if x.h.PlatformStand then x.h.PlatformStand = false end
	end
end)

-- Anti-Fall: yere çok hızlı inerken (veya void dönüşünde) hızı kır
addMod("antifall", function(x)
	if (S.antifall or fallGuard > 0) and not S.fly and not inVoid then
		local lim = fallGuard > 0 and 40 or CFG.fallSpeed
		if x.v.Y < -lim then
			rp.FilterDescendantsInstances = {x.c}
			if workspace:Raycast(x.r.Position, Vector3.new(0, -16, 0), rp) then
				x.r.AssemblyLinearVelocity = Vector3.new(x.v.X, -20, x.v.Z)
				if S.antifall then flag("antifall", "Düşme hızı kırıldı") end
			end
		end
	end
end)

addMod("anticam", function(x)
	local cam = x.cam
	if S.anticam and cam and not specTarget then
		if cam.CameraType ~= Enum.CameraType.Custom then
			cam.CameraType = Enum.CameraType.Custom
			flag("anticam", "Kamera kilidi kırıldı")
		end
		if cam.CameraSubject ~= x.h then cam.CameraSubject = x.h end
	end
end)

addMod("anticar", function(x)
	if not S.anticar then return end
	carAcc += x.dt
	if carAcc < 0.05 then return end
	carAcc = 0
	op.FilterDescendantsInstances = {x.c}
	local mine = x.h.SeatPart and x.h.SeatPart.AssemblyRootPart
	local any = false
	for _, p in ipairs(workspace:GetPartBoundsInRadius(x.r.Position, CFG.carRadius, op)) do
		if not p.Anchored and p.CanCollide and p.AssemblyRootPart ~= mine
			and p.AssemblyLinearVelocity.Magnitude > CFG.carSpeed then
			p.CanCollide = false
			carOff[p] = true
			any = true
		end
	end
	if any then flag("anticar", "Hızlı araç/cisim etkisiz bırakıldı") end
end)

-- attach / freeze taraması (10 Hz)
addMod("slowscan", function(x)
	slowAcc += x.dt
	if slowAcc < 0.1 then return end
	slowAcc = 0
	local c = x.c
	if S.antiattach then
		for _, d in ipairs(c:GetDescendants()) do
			if d.Name:sub(1, 4) ~= "_AM_" then
				if d:IsA("BodyMover") or d:IsA("AlignPosition") or d:IsA("AlignOrientation")
					or d:IsA("LinearVelocity") or d:IsA("AngularVelocity") or d:IsA("VectorForce")
					or d:IsA("Torque") or d:IsA("LineForce") then
					d:Destroy()
					flag("antiattach", "Üstündeki güç/hareket nesnesi silindi")
				elseif d:IsA("Weld") or d:IsA("WeldConstraint") then
					local a, b = d.Part0, d.Part1
					if (a and not a:IsDescendantOf(c)) or (b and not b:IsDescendantOf(c)) then
						d:Destroy()
						flag("antiattach", "Dışarıdan kaynak (weld) silindi")
					end
				elseif d:IsA("RopeConstraint") or d:IsA("RodConstraint") or d:IsA("SpringConstraint") then
					local a, b = d.Attachment0, d.Attachment1
					if (a and not a:IsDescendantOf(c)) or (b and not b:IsDescendantOf(c)) then
						d:Destroy()
						flag("antiattach", "Dışarıdan bağlantı silindi")
					end
				end
			end
		end
	end
	if S.antifreeze then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") and p.Anchored then
				p.Anchored = false
				flag("antifreeze", "Anchor/Freeze çözüldü")
			end
		end
	end
end)

-- ANTI-BANG: arkada/yanda sürekli yapışık duran oyuncuyu algıla -> void'e geç
addMod("antibang", function(x)
	if not S.antibang or inVoid or x.seated then return end
	bangAcc += x.dt
	if bangAcc < 0.1 then return end
	local dt = bangAcc
	bangAcc = 0
	local rpos, look = x.r.Position, x.r.CFrame.LookVector
	for p, d in pairs(cache) do
		local pr = d.root
		if pr and pr.Parent then
			local off = pr.Position - rpos
			local dist = off.Magnitude
			local near = dist <= CFG.bangDist and math.abs(off.Y) < 4
			if near and dist > 2.5 then
				local flatOff = Vector3.new(off.X, 0, off.Z)
				-- tam önümdeyse (sohbet/yüzleşme) sayma; arka/yan ya da çok yakınsa say
				if flatOff.Magnitude > 0.01 and look:Dot(flatOff.Unit) > 0.5 then near = false end
			end
			bangT[p] = near and ((bangT[p] or 0) + dt) or math.max(0, (bangT[p] or 0) - dt * 2)
			if bangT[p] >= CFG.bangTime and voidCool <= 0 then
				bangT[p] = 0
				flag("antibang", "Yakın takip/bang şüphesi: " .. p.Name)
				voidGo(true, "Anti-Bang: void'e geçildi (" .. p.Name .. ")")
				return
			end
		end
	end
end)

-- güvenli nokta kaydı
addMod("safe", function(x)
	if not x.hit and not inVoid and x.flat < 80 and math.abs(x.v.Y) < 120
		and x.w.Magnitude < 30 and x.r.Position.Y > x.voidY then
		lastSafe = x.r.CFrame
	end
end)

bind(RS.Heartbeat, function(dt)
	fpsN += 1
	fpsT += dt
	tpGrace = math.max(0, tpGrace - dt)
	fallGuard = math.max(0, fallGuard - dt)
	voidCool = math.max(0, voidCool - dt)

	local c, r, h = lp.Character, root(), hum()
	if not (c and r and h) or h.Health <= 0 then prevCF = nil counter.phase = nil return end

	local v = r.AssemblyLinearVelocity
	local fd = workspace.FallenPartsDestroyHeight
	ctx.dt, ctx.c, ctx.r, ctx.h = dt, c, r, h
	ctx.v, ctx.w = v, r.AssemblyAngularVelocity
	ctx.flat = Vector3.new(v.X, 0, v.Z).Magnitude
	ctx.seated = h.SeatPart ~= nil
	ctx.cam = workspace.CurrentCamera
	ctx.voidY = (fd > -1e5) and (fd + 80) or -450
	ctx.hit = false

	for _, m in ipairs(mods) do
		local ok, err = pcall(m[2], ctx)
		if not ok and not errSeen[m[1]] then
			errSeen[m[1]] = true
			warn("[AdminMenu] modül hatası (" .. m[1] .. "): " .. tostring(err))
			flag("hata_" .. m[1], "Modül hatası: " .. m[1])
		end
	end
	prevCF = r.CFrame
end)
end -- modül bölgesi sonu

------------------------------------------------------------
-- YAVAŞ DÖNGÜ (0.5 sn): diğer oyuncular + efektler + arayüz sayaçları
------------------------------------------------------------
task.spawn(function()
	local n = 0
	while alive do
		n += 1
		local ok, err = pcall(function()
			if n % 2 == 0 then
				for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then scan(p) end end
			end

			local myc, myr = lp.Character, root()

			for _, d in pairs(cache) do
				if d.char then
					if S.antidev then
						local okS, size = pcall(function() return d.char:GetExtentsSize() end)
						d.giant = okS and size.Y > CFG.giantY
						if d.giant then
							for _, part in ipairs(d.parts) do
								if part.Parent then part.LocalTransparencyModifier = 0.85 dimmed[part] = true end
							end
						end
					end
					if S.antilag then
						for _, f in ipairs(d.fx) do
							if f.Parent and f.Enabled then f.Enabled = false fxOff[f] = true end
						end
					end
					if S.antisound then
						for _, s in ipairs(d.snd) do
							if s.Parent and s.Volume > 0 then
								if not sndOff[s] then sndOff[s] = s.Volume end
								s.Volume = 0
							end
						end
					end
					if S.antiattach and myc then
						for _, j in ipairs(d.joints) do
							if j.Parent then
								local a, b = j.Part0, j.Part1
								if (a and a:IsDescendantOf(myc)) or (b and b:IsDescendantOf(myc)) then
									j:Destroy()
									flag("antiattach", "Üstüne yapılan weld silindi")
								end
							end
						end
					end
				end
			end

			if S.antifx then
				killScreenFx(Lighting)
				killScreenFx(workspace.CurrentCamera)
			end

			for p in pairs(carOff) do
				if not p.Parent then
					carOff[p] = nil
				elseif not myr or p.AssemblyLinearVelocity.Magnitude < CFG.carSpeed * 0.5
					or (p.Position - myr.Position).Magnitude > CFG.carRadius + 15 then
					p.CanCollide = true
					carOff[p] = nil
				end
			end

			-- oyuncu listesi mesafeleri
			for p, e in pairs(plRows) do
				if e.lbl then
					local pr = cache[p] and cache[p].root
					local dist = (pr and myr) and math.floor((pr.Position - myr.Position).Magnitude) or -1
					e.lbl.Text = dist >= 0 and ("%s · %dm"):format(p.Name, dist) or p.Name
				end
			end

			-- FPS / ping / hız / sayaç
			local fps = fpsT > 0 and math.floor(fpsN / fpsT + 0.5) or 0
			fpsN, fpsT = 0, 0
			local ping = math.floor(lp:GetNetworkPing() * 1000)
			local spd = myr and math.floor(myr.AssemblyLinearVelocity.Magnitude) or 0
			stats.Text = ("FPS %d · Ping %dms\nHız %d · Engellenen: %d"):format(fps, ping, spd, blocked)

			H.track()
				if dirty then dirty = false save() end
		end)
		if not ok then warn("[AdminMenu] yavaş döngü hatası: " .. tostring(err)) end
		task.wait(0.5)
	end
end)

------------------------------------------------------------
-- TEMİZLİK (tüm bağlantılar + değişiklikler geri alınır)
------------------------------------------------------------
local function cleanup()
	if not alive then return end
	alive = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	if H.stopAll then pcall(H.stopAll) end
	flyOff()
	voidCleanup()
	restoreCol() restoreNoclip() restoreCars() restoreDev()
	restoreFx() restoreSnd() restoreScr()
	pcall(function() TextChatService.OnIncomingMessage = nil end)
	lp.CameraMaxZoomDistance = origZoom
	local h = hum()
	if h and base.ws then h.WalkSpeed = base.ws end
	if specTarget then specTarget = nil if h and workspace.CurrentCamera then workspace.CurrentCamera.CameraSubject = h end end
	if gui then gui:Destroy() end
	if _G.__AM_CLEAN == cleanup then _G.__AM_CLEAN = nil end
end
_G.__AM_CLEAN = cleanup

btn(P5, "Menüyü Tamamen Kapat", function() save() cleanup() end, "Kapat cikis temizle")

------------------------------------------------------------
-- BAŞLANGIÇ: kayıtlı ayarları uygula, arayüzü eşitle
------------------------------------------------------------
if saved and type(saved.S) == "table" then
	for _, k in ipairs(FLAGS) do
		if not NOSAVE[k] and type(saved.S[k]) == "boolean" then S[k] = saved.S[k] end
	end
end
for k, fn in pairs(T) do pcall(fn, S[k]) end
rebuildPlayers()
rebuildPos()
showTab("Hareket")
filter()
for k in pairs(curSec) do curSec[k] = nil end -- eklenti düğmeleri son bölüme karışmasın
if H.startPlugins then H.startPlugins() end
filter()
dirty = false
end)()
