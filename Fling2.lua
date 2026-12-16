--[[
	Admin Menü v3.1  |  by rip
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
	carSpin   = 80,   -- bu dönme hızını aşan serbest nesne etkisiz bırakılır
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
	"fly", "noclip", "speed", "infjump", "zoom", "voidhold", "quickbar", "toast", "counterbtn", "v2btn", "hud",
	"antifling", "anticar", "antiseat", "antivoid", "antiragdoll", "antisit", "antitp",
	"antiattach", "antifreeze", "antislow", "antidev", "antilag",
	"antisound", "antifx", "antiafk", "antibang", "antifall", "anticam", "antispam",
}
local ANTI = {
	"antifling", "anticar", "antiseat", "antivoid", "antiragdoll", "antisit", "antitp",
	"antiattach", "antifreeze", "antislow", "antidev", "antilag",
	"antisound", "antifx", "antiafk", "antibang", "antifall", "anticam", "antispam",
}
local NOSAVE = {fly = true, voidhold = true} -- kaydedilmeyen anahtarlar

local S = {}
for _, k in ipairs(FLAGS) do S[k] = false end
S.quickbar, S.toast, S.counterbtn = true, true, true
S.v2btn, S.hud = true, true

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
info.Size = UDim2.new(0, 340, 0, 200)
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
tog(P2, "Anti-CarFling (nesne/dönme dahil)", "anticar", function(on) if not on then restoreCars() end end)
tog(P2, "Anti-Seat Fling", "antiseat", function(on) if not on then restoreCars() end end)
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
tog(PV, "Void v2 Butonu (ekranda)", "v2btn")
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
	tog(P5, "Ekran Bilgisi (HUD)", "hud")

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
AM.teleport(cf)                          karakteri güvenle ışınlar (Anti-TP engellemez). root.CFrame = ... yerine bunu kullan.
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
	local lib, libRows, rebuildLib = {}, {}, nil -- kendi kütüphanem
	local ADD_TEXT = "＋ Ekle ve Çalıştır"

	local function trim(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end

	function H.savePlugins()
		local list = {}
		for _, pl in ipairs(plugins) do
			list[#list + 1] = {name = pl.name, code = pl.code, on = pl.on, data = pl.data}
		end
		return H.write(H.PLUG_FILE, "AM_Plugins", {plugins = list, lib = lib})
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

		function api.teleport(cf)
			local r = root()
			if not r or typeof(cf) ~= "CFrame" then return false end
			tpGrace = 0.6 -- Anti-TP geri çekmesin
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = cf
			return true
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

	-- ---- izin taraması: kod çalışmadan önce neye eriştiğini listeler (metin taraması) ----
	local RISK = {
		{"loadstring", "Başka kod çalıştırır (loadstring)"},
		{"HttpGet", "İnternetten veri çeker"},
		{"HttpPost", "İnternete veri gönderir"},
		{"HttpService", "HttpService kullanır (internet)"},
		{"http_request", "İnternete istek atar"},
		{"syn%.request", "İnternete istek atar"},
		{"[^%w_]request%s*%(", "İnternete istek atar"},
		{"writefile", "Dosya yazar"},
		{"appendfile", "Dosya yazar"},
		{"delfile", "Dosya siler"},
		{"readfile", "Dosya okur"},
		{"listfiles", "Dosya listeler"},
		{"makefolder", "Klasör oluşturur"},
		{"getgenv", "Ortam değişkenlerine erişir"},
		{"getrenv", "Ortam değişkenlerine erişir"},
		{"hookfunction", "Fonksiyonları değiştirir (hook)"},
		{"hookmetamethod", "Fonksiyonları değiştirir (hook)"},
		{"getrawmetatable", "Metatable değiştirir"},
		{"setrawmetatable", "Metatable değiştirir"},
		{"debug%.", "debug kütüphanesi kullanır"},
		{"CoreGui", "CoreGui'ye erişir"},
		{"gethui", "Gizli arayüze erişir"},
		{"MarketplaceService", "Satın alma/marketplace erişimi"},
		{"PromptPurchase", "Satın alma penceresi açar"},
		{"Kick%s*%(", "Oyundan atar"},
		{"TeleportService", "Başka sunucuya/oyuna ışınlar"},
		{"string%.char", "Gizlenmiş kod olabilir (string.char)"},
		{"\\%d%d%d\\%d%d%d\\%d%d%d", "Gizlenmiş kod olabilir (kodlanmış metin)"},
	}
	local INFO = {
		{"FireServer", "Oyun sunucusuna istek gönderir (RemoteEvent)"},
		{"InvokeServer", "Oyun sunucusuna istek gönderir (RemoteFunction)"},
		{"setclipboard", "Panoya yazar"},
		{"toclipboard", "Panoya yazar"},
		{"GetPlayers", "Diğer oyuncuları okur"},
		{"PlayerAdded", "Oyuncu girişlerini izler"},
		{"SendAsync", "Sohbete mesaj yazar"},
		{"SayMessageRequest", "Sohbete mesaj yazar"},
		{"%.CFrame%s*=", "Konum değiştirir (ışınlanma)"},
		{"PivotTo", "Konum değiştirir (ışınlanma)"},
		{"AssemblyLinearVelocity%s*=", "Hız uygular"},
		{"%.Velocity%s*=", "Hız uygular"},
		{"ApplyImpulse", "İtme uygular"},
		{"WalkSpeed%s*=", "Yürüme hızını değiştirir"},
		{"JumpPower%s*=", "Zıplamayı değiştirir"},
		{"JumpHeight%s*=", "Zıplamayı değiştirir"},
		{"Health%s*=", "Canı değiştirir"},
		{":Destroy%s*%(", "Nesne siler"},
		{"firetouchinterest", "Dokunma olayı tetikler"},
		{"fireclickdetector", "Tıklama olayı tetikler"},
		{"fireproximityprompt", "Etkileşim tetikler"},
	}
	local AMDESC = {
		page = "Menüye sayfa/düğme ekler", button = "Menüye sayfa/düğme ekler",
		toggle = "Menüye sayfa/düğme ekler", stepper = "Menüye sayfa/düğme ekler",
		loop = "Her karede çalışan döngü kurar", on = "Oyun olaylarını dinler", keybind = "Klavye tuşunu dinler",
		root = "Karakterine erişir", hum = "Karakterine erişir", player = "Karakterine erişir",
		teleport = "Karakterini ışınlar", flag = "Menü korumalarını okur", setFlag = "Menü korumalarını değiştirir",
		save = "Kalıcı kayıt kullanır", load = "Kalıcı kayıt kullanır",
		toast = "Bildirim/log yazar", log = "Bildirim/log yazar",
	}

	-- döner: izin metni, riskli çağrı sayısı
	function H.permText(name, code)
		local risky, info, seen = {}, {}, {}
		local function add(list, text)
			if not seen[text] then
				seen[text] = true
				list[#list + 1] = text
			end
		end
		for _, e in ipairs(RISK) do
			if code:find(e[1]) then add(risky, e[2]) end
		end
		for w in code:gmatch("[%w%+/=]+") do
			if #w >= 150 then
				add(risky, "Gizlenmiş kod olabilir (uzun kodlanmış metin)")
				break
			end
		end
		for _, e in ipairs(INFO) do
			if code:find(e[1]) then add(info, e[2]) end
		end
		for k in code:gmatch("AM%.(%a+)") do
			if AMDESC[k] then add(info, AMDESC[k]) end
		end
		local lines = {}
		for _, t in ipairs(risky) do lines[#lines + 1] = "[!] " .. t end
		for _, t in ipairs(info) do lines[#lines + 1] = "[i] " .. t end
		if #lines == 0 then lines[1] = "Özel bir izin bulunamadı." end
		local head = (#risky > 0) and ("DİKKAT · " .. name .. ": riskli çağrılar var") or (name .. " · izinler:")
		local out = {head}
		for i = 1, math.min(#lines, 8) do out[#out + 1] = lines[i] end
		if #lines > 8 then out[#out + 1] = ("... +%d daha"):format(#lines - 8) end
		out[#out + 1] = "(Metin taraması: gizlenmiş kod görünmeyebilir)"
		return table.concat(out, "\n"), #risky
	end

	-- ---- hazır eklentiler (kütüphane) ----
	H.LIB = {
		{
			name = "Anti-Spin (dönmeyi durdur)",
			desc = "Karakterin dönme hızı eşiği aşarsa durdurur. Spin ile uçurulmaya karşı. 'Spin' sekmesi eklenir.",
			code = [==[
local AM = ...
local sayfa = AM.page("Spin")
local limit, son = 40, 0
local acik = true
AM.toggle(sayfa, "Anti-Spin", function(v) acik = v end, true)
AM.stepper(sayfa, "Eşik", limit, 20, 100, 20, function(v) limit = v end)
AM.loop(function()
	if not acik then return end
	local r = AM.root()
	if r and r.AssemblyAngularVelocity.Magnitude > limit then
		r.AssemblyAngularVelocity = Vector3.zero
		if os.clock() - son > 1 then
			son = os.clock()
			AM.log("Dönme durduruldu")
		end
	end
end)
]==],
		},
		{
			name = "Yüksek Zıplama",
			desc = "Zıplama gücünü artırır. Kapatınca eski değere döner. 'Zıplama' sekmesi eklenir.",
			code = [==[
local AM = ...
local sayfa = AM.page("Zıplama")
local eski
AM.toggle(sayfa, "Yüksek Zıplama", function(acik)
	local h = AM.hum()
	if not h then return end
	h.UseJumpPower = true
	if acik then
		eski = h.JumpPower
		h.JumpPower = 120
	elseif eski then
		h.JumpPower = eski
	end
end)
]==],
		},
		{
			name = "Konum Kaydet / Git",
			desc = "Konumunu kaydeder, tek tuşla geri ışınlar. Kayıt kalıcıdır. 'Konum+' sekmesi eklenir.",
			code = [==[
local AM = ...
local sayfa = AM.page("Konum+")
local kayit = AM.load("konum")
AM.button(sayfa, "Konumu Kaydet", function()
	local r = AM.root()
	if not r then return end
	local p = r.Position
	kayit = {x = p.X, y = p.Y, z = p.Z}
	AM.save("konum", kayit)
	AM.toast("Konum kaydedildi")
end)
AM.button(sayfa, "Kayıtlı Konuma Git", function()
	if not kayit then
		AM.toast("Önce konum kaydet")
		return
	end
	AM.teleport(CFrame.new(kayit.x, kayit.y + 3, kayit.z))
end)
]==],
		},
		{
			name = "Tıkla-Işınlan (T tuşu, PC)",
			desc = "PC: T tuşuna basınca fare imlecinin gösterdiği yere ışınlanır.",
			code = [==[
local AM = ...
AM.keybind("T", function()
	local mouse = AM.player:GetMouse()
	if mouse and mouse.Hit then
		AM.teleport(CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0)))
	end
end)
AM.toast("T tuşu: tıkla-ışınlan açık")
]==],
		},
		{
			name = "Fullbright (aydınlık)",
			desc = "Karanlığı ve sisi kaldırır. Kapatınca eski ışık ayarları geri gelir. 'Görüş' sekmesi eklenir.",
			code = [==[
local AM = ...
local Lighting = game:GetService("Lighting")
local eski = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient = Lighting.Ambient,
}
local sayfa = AM.page("Görüş")
AM.toggle(sayfa, "Fullbright", function(acik)
	if acik then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 1e6
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(180, 180, 180)
	else
		for k, v in pairs(eski) do Lighting[k] = v end
	end
end)
]==],
		},
		{
			name = "Savunma Modu (makro)",
			desc = "Tek anahtarla Anti-Fling, Void, Bang, Seat, Car ve Ragdoll korumalarını açar. Kapatınca eski hallerine döner. 'Makro' sekmesi eklenir.",
			code = [==[
local AM = ...
local sayfa = AM.page("Makro")
local liste = {"antifling", "antivoid", "antibang", "antiseat", "anticar", "antiragdoll"}
local eski = {}
AM.toggle(sayfa, "Savunma Modu", function(acik)
	if acik then
		for _, k in ipairs(liste) do
			eski[k] = AM.flag(k)
			AM.setFlag(k, true)
		end
	else
		for _, k in ipairs(liste) do AM.setFlag(k, eski[k] == true) end
	end
end)
]==],
		},
	}

	-- ---- arayüz ----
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
	codeBox = mkBox(2, 130, "Yapay zekadan aldığın kodu ya da paylaşım metnini (AMPLUG1:...) buraya yapıştır", true)

	-- paylaşım metni: "AMPLUG1:" + JSON {name, code}
	local function shareText(pl)
		local ok, json = pcall(HttpService.JSONEncode, HttpService, {name = pl.name, code = pl.code})
		return ok and ("AMPLUG1:" .. json) or nil
	end
	-- döner: paylaşım metni mi, ad, kod (geçersizse ad/kod nil)
	local function unwrap(text)
		local t = trim(text)
		if t:sub(1, 8) ~= "AMPLUG1:" then return false end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, t:sub(9))
		if ok and type(data) == "table" and type(data.name) == "string" and type(data.code) == "string" then
			return true, data.name, data.code
		end
		return true, nil, nil
	end

	local function install(name, code, run)
		local pl = {name = name, code = code, on = run, data = {}}
		plugins[#plugins + 1] = pl
		if run then runPlugin(pl) end
		H.savePlugins()
		rebuild()
		return pl
	end

	addBtn = btn(PLG, ADD_TEXT, function()
		local code = codeBox.Text
		if not code:find("%S") then toastHook("Önce kodu yapıştır") return end
		local name = trim(nameBox.Text)
		local shared, sname, scode = unwrap(code)
		if shared then
			if not scode then toastHook("Paylaşım metni geçersiz") return end
			code = scode
			if name == "" then name = sname end
		end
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
		-- riskli çağrı varsa ya da başkasından gelen paylaşım metniyse OTOMATİK ÇALIŞTIRMA
		local perms, riskCount = H.permText(name, code)
		local run = riskCount == 0 and not shared
		if editing then
			local pl = editing
			editing = nil
			stopPlugin(pl)
			pl.name, pl.code, pl.on = name, code, run
			if run then runPlugin(pl) end
			H.savePlugins()
			rebuild()
		else
			install(name, code, run)
		end
		nameBox.Text, codeBox.Text = "", ""
		addBtn.Text = ADD_TEXT
		if run then
			toastHook("Eklendi ve kaydedildi: " .. name)
		else
			showInfo(perms .. "\nÇalıştırılmadı: incele, sonra listeden Aç'a bas.")
			toastHook("Eklendi (kapalı): izinleri incele")
		end
	end, "Eklenti ekle kod yapistir")
	addBtn.LayoutOrder = 3
	addBtn.Size = UDim2.new(1, 0, 0, 38)

	local permBtn = btn(PLG, "İzinleri Göster (kutudaki kod)", function()
		local code = codeBox.Text
		if not code:find("%S") then toastHook("Kutu boş") return end
		local name = trim(nameBox.Text)
		if name == "" then name = "Kutudaki kod" end
		local shared, sname, scode = unwrap(code)
		if shared then
			if not scode then toastHook("Paylaşım metni geçersiz") return end
			code, name = scode, sname
		end
		showInfo((H.permText(name, code)))
	end, "Izinler goster tara")
	permBtn.LayoutOrder = 4
	permBtn.Size = UDim2.new(1, 0, 0, 34)

	local aiBtn = btn(PLG, "Yapay Zeka Talimatını Kopyala", function()
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, H.AI_PROMPT)
			toastHook("Talimat kopyalandı: yapay zekaya yapıştır")
		else
			codeBox.Text = H.AI_PROMPT
			toastHook("Talimat kutuya yazıldı: kopyala, sonra kutuyu temizle")
		end
	end, "Yapay zeka talimat prompt")
	aiBtn.LayoutOrder = 5
	aiBtn.Size = UDim2.new(1, 0, 0, 34)

	local saveLibBtn = btn(PLG, "Kütüphaneye Kaydet (kutudaki kod)", function()
		local code = codeBox.Text
		if not code:find("%S") then toastHook("Önce kodu yapıştır") return end
		local name = trim(nameBox.Text)
		if name == "" then name = "Kütüphane " .. (#lib + 1) end
		lib[#lib + 1] = {name = name, code = code}
		H.savePlugins()
		rebuildLib()
		toastHook("Kütüphaneye kaydedildi: " .. name)
	end, "Kutuphane kaydet")
	saveLibBtn.LayoutOrder = 6
	saveLibBtn.Size = UDim2.new(1, 0, 0, 34)
	cnt[PLG] = 1000 -- satırlar bu elemanların altına gelir (sıra açıkça verilir)

	local function libInstall(name, code)
		local shared, sname, scode = unwrap(code)
		if shared then
			if not scode then toastHook("Kayıt geçersiz") return end
			name, code = sname, scode
		end
		for _, p in ipairs(plugins) do
			if p.name == name then toastHook("Zaten ekli: " .. name) return end
		end
		if typeof(loadstring) ~= "function" then
			toastHook("Bu ortamda loadstring yok (executor gerekli)")
			return
		end
		local perms, riskCount = H.permText(name, code)
		local run = riskCount == 0 and not shared
		install(name, code, run)
		if run then
			toastHook("Eklendi: " .. name)
		else
			showInfo(perms .. "\nÇalıştırılmadı: incele, sonra listeden Aç'a bas.")
		end
	end

	local function heading(order, text)
		local row = newRow(PLG)
		row.LayoutOrder = order
		local l = rowLabel(row, 1)
		l.Text = text
		l.Font = Enum.Font.GothamBold
	end

	heading(500, "— Hazır Eklentiler —")
	for i, e in ipairs(H.LIB) do
		local row = newRow(PLG)
		row.LayoutOrder = 500 + i
		rowLabel(row, 0.62).Text = e.name
		rowBtn(row, "Bilgi", 0.62, 0.19, function() showInfo(e.name .. "\n" .. e.desc) end)
		rowBtn(row, "Ekle", 0.81, 0.19, function() libInstall(e.name, e.code) end)
	end
	heading(700, "— Kütüphanem —")

	rebuildLib = function()
		for _, r in ipairs(libRows) do r:Destroy() end
		libRows = {}
		for i, e in ipairs(lib) do
			local row = newRow(PLG)
			row.LayoutOrder = 700 + i
			libRows[#libRows + 1] = row
			rowLabel(row, 0.5).Text = e.name
			rowBtn(row, "İzin", 0.5, 0.17, function()
				local shared, sname, scode = unwrap(e.code)
				if shared then
					if scode then showInfo((H.permText(sname, scode))) else toastHook("Kayıt geçersiz") end
				else
					showInfo((H.permText(e.name, e.code)))
				end
			end)
			rowBtn(row, "Ekle", 0.67, 0.17, function() libInstall(e.name, e.code) end)
			rowBtn(row, "Sil", 0.84, 0.16, function()
				for j, x in ipairs(lib) do
					if x == e then table.remove(lib, j) break end
				end
				H.savePlugins()
				rebuildLib()
			end)
		end
		if #lib == 0 then
			local row = newRow(PLG)
			row.LayoutOrder = 701
			libRows[1] = row
			rowLabel(row, 1).Text = "Boş. Kutudaki kodu 'Kütüphaneye Kaydet' ile ekle."
		end
	end

	rebuild = function()
		for _, r in ipairs(rows) do r:Destroy() end
		rows = {}
		for i, pl in ipairs(plugins) do
			local row = newRow(PLG)
			row.LayoutOrder = 100 + i
			rows[#rows + 1] = row
			local lbl = rowLabel(row, 0.24)
			lbl.TextWrapped = true
			lbl.TextSize = 11
			lbl.Text = pl.name .. "\n" .. (not pl.on and "kapalı" or (pl.rt and "çalışıyor" or "hata"))
			rowBtn(row, pl.on and "Kapat" or "Aç", 0.24, 0.152, function()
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
			rowBtn(row, "Düz.", 0.392, 0.152, function()
				editing = pl
				nameBox.Text = pl.name
				codeBox.Text = pl.code
				addBtn.Text = "Kaydet (güncelle)"
				toastHook("Kodu değiştirip Kaydet'e bas")
			end)
			rowBtn(row, "İzin", 0.544, 0.152, function() showInfo((H.permText(pl.name, pl.code))) end)
			rowBtn(row, "Paylaş", 0.696, 0.152, function()
				local text = shareText(pl)
				if not text then toastHook("Paylaşım metni oluşturulamadı") return end
				if typeof(setclipboard) == "function" then
					pcall(setclipboard, text)
					toastHook("Paylaşım metni kopyalandı")
				else
					codeBox.Text = text
					toastHook("Metin kutuya yazıldı: kopyala")
				end
			end)
			rowBtn(row, "Sil", 0.848, 0.152, function()
				stopPlugin(pl)
				for j, p in ipairs(plugins) do
					if p == pl then table.remove(plugins, j) break end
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
			row.LayoutOrder = 100
			rows[1] = row
			rowLabel(row, 1).Text = "Eklenti yok. Kodu yapıştırıp Ekle'ye bas ya da aşağıdan hazır olanı seç."
		end
	end

	-- kayıtlı eklentileri ve kütüphaneyi oku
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
	if store and type(store.lib) == "table" then
		for _, e in ipairs(store.lib) do
			if type(e) == "table" and type(e.name) == "string" and type(e.code) == "string" then
				lib[#lib + 1] = {name = e.name, code = e.code}
			end
		end
	end

	function H.startPlugins()
		for _, pl in ipairs(plugins) do
			if pl.on then runPlugin(pl) end
		end
		rebuild()
		rebuildLib()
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

-- Void v2 ekran butonu (sürüklenebilir, X ile kaldırılır; Void sekmesinden geri açılır) + HUD
do
	local vf = Instance.new("Frame")
	vf.AnchorPoint = Vector2.new(1, 0.5)
	vf.Position = UDim2.new(1, -104, 0.5, 56)
	vf.Size = UDim2.new(0, 74, 0, 40)
	vf.BackgroundTransparency = 1
	vf.Parent = gui
	local vb = Instance.new("TextButton")
	vb.Size = UDim2.new(1, 0, 1, 0)
	vb.TextColor3 = Color3.new(1, 1, 1)
	vb.Font = Enum.Font.GothamBold
	vb.TextSize = 12
	vb.Text = "Void v2"
	vb.AutoButtonColor = false
	vb.Parent = vf
	corner(vb, 10)
	paint(function() vb.BackgroundColor3 = COL.tabOn end)
	makeDrag(vb, vf, function() H.voidV2() end)
	local vx = Instance.new("TextButton")
	vx.AnchorPoint = Vector2.new(1, 0)
	vx.Position = UDim2.new(1, 6, 0, -6)
	vx.Size = UDim2.new(0, 20, 0, 20)
	vx.BackgroundColor3 = Color3.fromRGB(200, 50, 60)
	vx.TextColor3 = Color3.new(1, 1, 1)
	vx.Font = Enum.Font.GothamBold
	vx.TextSize = 12
	vx.Text = "X"
	vx.ZIndex = 3
	vx.Parent = vf
	corner(vx, 10)
	bind(vx.Activated, function() T.v2btn(false) end)
	H.vframe = vf

	-- HUD: açık koruma sayısı, ping, FPS (sürüklenebilir)
	local hf = Instance.new("Frame")
	hf.Position = UDim2.new(0, 110, 0, 6)
	hf.Size = UDim2.new(0, 236, 0, 22)
	hf.BackgroundTransparency = 0.35
	hf.BorderSizePixel = 0
	hf.Active = true
	hf.Parent = gui
	corner(hf, 8)
	paint(function() hf.BackgroundColor3 = COL.bg end)
	local hl = Instance.new("TextLabel")
	hl.BackgroundTransparency = 1
	hl.Position = UDim2.new(0, 6, 0, 0)
	hl.Size = UDim2.new(1, -12, 1, 0)
	hl.TextColor3 = Color3.new(1, 1, 1)
	hl.Font = Enum.Font.GothamMedium
	hl.TextSize = 11
	hl.Text = "FPS - · Ping - · Koruma -"
	hl.Parent = hf
	makeDrag(hf, hf)
	H.hudF, H.hudL = hf, hl
end

repaintQuick = function()
	cframe.Visible = S.counterbtn
	qbar.Visible = S.quickbar
	if H.vframe then H.vframe.Visible = S.v2btn end
	if H.hudF then H.hudF.Visible = S.hud end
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
			and (p.AssemblyLinearVelocity.Magnitude > CFG.carSpeed or p.AssemblyAngularVelocity.Magnitude > CFG.carSpin) then
			p.CanCollide = false
			carOff[p] = true
			any = true
		end
	end
	if any then flag("anticar", "Hızlı araç/cisim etkisiz bırakıldı") end
end)

-- Anti-Seat Fling: hızla gelen koltuk / araç koltuğu ve ona bağlı tüm parçalar (içindeki oyuncu dahil) etkisiz bırakılır
addMod("antiseat", function(x)
	if not S.antiseat then return end
	H.seatAcc = (H.seatAcc or 0) + x.dt
	if H.seatAcc < 0.1 then return end
	H.seatAcc = 0
	op.FilterDescendantsInstances = {x.c}
	local mine = x.h.SeatPart and x.h.SeatPart.AssemblyRootPart
	local any = false
	for _, p in ipairs(workspace:GetPartBoundsInRadius(x.r.Position, CFG.carRadius, op)) do
		if (p:IsA("Seat") or p:IsA("VehicleSeat")) and not p.Anchored and p.AssemblyRootPart ~= mine then
			local occ = p.Occupant
			local foreign = occ ~= nil and occ.Parent ~= x.c
			local lim = foreign and CFG.carSpeed * 0.5 or CFG.carSpeed
			if p.AssemblyLinearVelocity.Magnitude > lim or p.AssemblyAngularVelocity.Magnitude > CFG.carSpin then
				for _, q in ipairs(p:GetConnectedParts(true)) do
					if q.CanCollide and not q:IsDescendantOf(x.c) then
						q.CanCollide = false
						carOff[q] = true
						any = true
					end
				end
			end
		end
	end
	if any then flag("antiseat", "Hızlı koltuk/araç etkisiz bırakıldı") end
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
				elseif not myr or (p.AssemblyLinearVelocity.Magnitude < CFG.carSpeed * 0.5 and p.AssemblyAngularVelocity.Magnitude < CFG.carSpin * 0.5)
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
			local nOn = 0
			for _, k in ipairs(ANTI) do if S[k] then nOn += 1 end end
			H.hudL.Text = ("FPS %d · Ping %dms · Koruma %d/%d"):format(fps, ping, nOn, #ANTI)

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
