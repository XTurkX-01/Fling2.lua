--[[
	Admin Menü v2.1  |  by rip
	LocalScript -> StarterPlayer > StarterPlayerScripts  (veya executor)
	Sadece mobil (dokunmatik) kullanım için tasarlandı.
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

------------------------------------------------------------
-- AYAR KAYDI (executor: writefile, aksi halde Attribute)
------------------------------------------------------------
local SAVE_FILE = "AdminMenu_rip.json"
local themeIdx = 1

local function loadSaved()
	local raw
	if typeof(isfile) == "function" and typeof(readfile) == "function" then
		local ok, res = pcall(function() if isfile(SAVE_FILE) then return readfile(SAVE_FILE) end end)
		if ok then raw = res end
	end
	raw = raw or lp:GetAttribute("AM_Settings")
	if type(raw) ~= "string" then return nil end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return (ok and type(data) == "table") and data or nil
end

local function save()
	local flags = {}
	for _, k in ipairs(FLAGS) do if not NOSAVE[k] then flags[k] = S[k] end end
	local ok, json = pcall(HttpService.JSONEncode, HttpService, {S = flags, CFG = CFG, theme = themeIdx})
	if not ok then return false end
	if typeof(writefile) == "function" then return (pcall(writefile, SAVE_FILE, json)) end
	lp:SetAttribute("AM_Settings", json)
	return true
end

local saved = loadSaved()
if saved then
	if type(saved.CFG) == "table" then
		for k, v in pairs(saved.CFG) do if CFG[k] ~= nil and type(v) == "number" then CFG[k] = v end end
	end
	if type(saved.theme) == "number" then themeIdx = saved.theme end
end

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

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(startW, startH)
main.Position = UDim2.fromOffset(math.floor((vp.X - startW) / 2), math.floor((vp.Y - startH) / 2))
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
openB.Position = UDim2.new(0, 10, 0.45, 0)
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

bind(mini.Activated, function() main.Visible = false openB.Visible = true end)
makeDrag(openB, openB, function() main.Visible = true openB.Visible = false end)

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

local pages, tabs, pageOrder, items, cnt = {}, {}, {}, {}, {}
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
local function newPage(name, kind)
	local t = Instance.new("TextButton")
	t.Size = UDim2.new(0, 92, 1, 0)
	t.LayoutOrder = #pageOrder + 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextSize = 14
	t.Text = name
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
		g.CellSize = UDim2.new(0.5, -5, 0, 40)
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
	b.TextSize = 14
	b.TextWrapped = true
	b.Text = text
	b.LayoutOrder = nextOrder(page)
	b.Parent = page
	corner(b, 8)
	if not noPaint then paint(function() b.BackgroundColor3 = COL.off end) end
	if cb then bind(b.Activated, function() cb(b) end) end
	items[#items + 1] = {b = b, page = page, name = fold(searchName or text)}
	return b
end

local repaintQuick = function() end

local function tog(page, name, key, onChange)
	local b = btn(page, name .. ": KAPALI", function() T[key](not S[key]) end, name, true)
	T[key] = function(v)
		S[key] = v
		b.Text = name .. (v and ": AÇIK" or ": KAPALI")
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
	btn(page, name .. ": " .. CFG[key], function(b)
		CFG[key] += step
		if CFG[key] > hi + 1e-6 then CFG[key] = lo end
		b.Text = name .. ": " .. CFG[key]
		dirty = true
	end, name)
end

local function setAll(list, v)
	for _, k in ipairs(list) do if T[k] then T[k](v) end end
end

-- Arama filtresi: eşleşmeyen düğmeleri gizler, mevcut sayfada sonuç yoksa eşleşen ilk sayfaya geçer
local function filter()
	local q = fold(search.Text)
	local hits = {}
	for _, it in ipairs(items) do
		local show = q == "" or it.name:find(q, 1, true) ~= nil
		it.b.Visible = show
		if show then hits[it.page] = (hits[it.page] or 0) + 1 end
	end
	if q ~= "" and curTab and not hits[pages[curTab]] then
		for _, n in ipairs(pageOrder) do
			if hits[pages[n]] then showTab(n) break end
		end
	end
end
bind(search:GetPropertyChangedSignal("Text"), filter)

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
tog(PV, "Anti-Bang / Yakın Takip", "antibang")
btn(PV, "Void'e Kaç (süreli)", function() voidGo(true, "Manuel void") end)
tog(PV, "Void'de Kal (sürekli)", "voidhold", function(on)
	if on then
		if not voidGo(false, "Void'de kalma") then T.voidhold(false) end
	else
		voidBack()
	end
end)
btn(PV, "Void'den Geri Dön", function() voidBack() end)
btn(PV, "Counterattack (şimdi)", function() counterStart() end)
tog(PV, "Counterattack Butonu", "counterbtn")
stepBtn(PV, "Counter Süre (ms)", "cHold", 100, 1000, 100)
tog(PV, "Hızlı Bar (ekranda)", "quickbar", function(on) end)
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
btn(P5, "Tema: " .. THEMES[themeIdx].n, function(b)
	applyTheme(themeIdx + 1)
	b.Text = "Tema: " .. THEMES[themeIdx].n
end, "Tema renk")
btn(P5, "Profil: Hafif", function() setAll(ANTI, false) setAll({"antifling", "antivoid", "antiragdoll", "antiafk"}, true) end, "Profil hafif")
btn(P5, "Profil: Tam Koruma", function() setAll(ANTI, true) end, "Profil tam koruma")
btn(P5, "Profil: Test (hepsi kapalı)", function() setAll(ANTI, false) end, "Profil test")
tog(P5, "Bildirim (toast)", "toast")
btn(P5, "Ayarları Kaydet", function()
	toastHook(save() and "Ayarlar kaydedildi" or "Kaydedilemedi")
end, "Ayarlari kaydet")

------------------------------------------------------------
-- HIZLI BAR (menü kapalıyken de ekranda; sürüklenebilir)
------------------------------------------------------------
local qbar = Instance.new("Frame")
qbar.AnchorPoint = Vector2.new(1, 0.5)
qbar.Position = UDim2.new(1, -10, 0.5, 0)
qbar.Size = UDim2.new(0, 76, 0, 154)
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
local qHold = qBtn(2, "Void Kal", function() T.voidhold(not S.voidhold) end)
local qBack = qBtn(3, "Geri", function() voidBack() end)
paint(function() qVoid.BackgroundColor3 = COL.tabOn qBack.BackgroundColor3 = COL.off end)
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

local fpsN, fpsT = 0, 0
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
dirty = false
