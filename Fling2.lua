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
	cRetry    = 3,
	flyAccel  = 0,    -- 0 = ivmelenme yok
	flyRamp   = 0,    -- 0 = tam hıza anında çık
	runSpeed  = 32,
	sprintSpeed = 80,
	glideFall = 20,   -- Süzül: bu düşme hızını geçmez
	susMin    = 3,    -- şüphe puanı eşiği (2 katı = yüksek)
	susSplit  = 12,   -- baş ile gövde arası bu kadar açılırsa "gövde ayrık"
	esyaR     = 20,   -- Eşya.anti: bu yarıçaptaki yeni parçalar izlenir
	esyaTrig  = 6,    -- Eşya.anti: 2 sn içinde bu kadar yeni parça = spam
	devParts  = 220,  -- Dev/Lag anti: bir karakterde bu kadar parçadan fazlası "ağır"
	devFps    = 20,   -- Dev/Lag anti: FPS bunun altına düşerse kalkan
	fireRate  = 12,   -- Ateş anti: 1 sn içinde bu kadar yeni efekt = spam
	tpTries   = 3,    -- doğrulamalı ışınlanma: deneme sayısı
	tpTimeout = 6,    -- doğrulamalı ışınlanma: zaman aşımı (sn)
	v2Flat    = 1,    -- Void v2: 1 = olduğun yerin altına git (oyuncular yüklü kalır), 0 = eski (0,y,0)
	cspinSpd = 10, orbR = 12, orbSpd = 2, jumpPow = 100, fallMax = 60, fov = 70, fcSpeed = 60, btnScale = 100,
	vflySpeed = 80,   -- Vehicle Fly hızı
	vspinPow  = 5000, -- Araç spin gücü (en çok 50000)
	vantiR    = 120,  -- Araç Anti (yerel) yarıçapı
	v2Depth   = 500,  -- Void v2: en fazla bu kadar aşağı (akış yarıçapına göre kısalır)
	tpSearch  = 45,   -- yüklü olmayan hedefi haritada arama süresi (sn)
	espMax    = 0,    -- ESP en fazla bu mesafede (0 = sınırsız)
	flingDv   = 100,  -- tek karede bu kadar ani hız değişimi = fling darbesi (+ yürüme hızı)
	clickJump = 30,   -- Click fling: tek karede bu kadar sıçrayıp yanıma gelen
	clickHold = 4,    -- Click fling / şüpheli oyuncunun çarpışması bu kadar sn kapalı
	parrotDelay = 2,  -- Parrot: taklit mesajından önce bekleme (sn)
	afkEvery  = 5,    -- AFK modu bildirim aralığı (dk)
	carMass   = 120,  -- Anti-Araç Maks: bu kütleden ağır hareketli nesne etkisiz bırakılır    -- Counterattack: dönüş başarısızsa deneme sayısı
}

local FLAGS = {
	"fly", "noclip", "speed", "infjump", "zoom", "voidhold", "quickbar", "toast", "counterbtn", "v2btn", "hud",
	"antifling", "anticar", "antiseat", "antivoid", "antiragdoll", "antisit", "antitp",
	"antiattach", "antifreeze", "antislow", "antidev", "antilag",
	"antisound", "antifx", "antiafk", "antibang", "antifall", "anticam", "antispam",
	"anticarmax", "esp", "avatarwatch", "clock",
	"glide", "afkmode", "inspect", "kwalert", "chatfilter", "friendnote", "sfx", "targetlog", "parrot", "antifling2", "anticlickfling", "susesp", "susalert",
	"esyaanti", "esyahide", "devlaganti", "atesanti", "esp2", "streamassist", "friendon", "saveall",
	"vfly", "vnoclip", "vspin", "vaim", "vhold", "vmulti", "vanti", "friendbell",
	"cspin", "orbit", "jpset", "antifall", "fovset", "freecam", "flypanel",
}
local ANTI = {
	"antifling", "anticar", "antiseat", "antivoid", "antiragdoll", "antisit", "antitp",
	"antiattach", "antifreeze", "antislow", "antidev", "antilag",
	"antisound", "antifx", "antiafk", "antibang", "antifall", "anticam", "antispam", "anticarmax", "antifling2", "anticlickfling",
	"esyaanti", "devlaganti", "atesanti",
}
local NOSAVE = {fly = true, voidhold = true, parrot = true} -- kaydedilmeyen anahtarlar

local S = {}
for _, k in ipairs(FLAGS) do S[k] = false end
S.quickbar, S.toast, S.counterbtn = true, true, true
S.v2btn, S.hud = true, true
S.avatarwatch, S.clock = true, true
S.kwalert, S.friendnote, S.targetlog, S.susalert = true, true, true, true
S.streamassist, S.esyahide, S.friendon, S.friendbell, S.flypanel = true, true, true, true, true

local flyUp, blocked = 0, 0
local lastSafe, prevCF
local tpGrace, fallGuard, voidCool = 0, 0, 0
local base = {}
local T = {}                 -- T[key](bool): anahtarı koddan aç/kapat
local counts, logs = {}, {}  -- koruma sayaçları / log satırları
local dirty = false
local H = {pkeys = {}, BIND = {mode = false}, keyOf = {}, relabel = {}, stepRef = {}} -- yardımcılar (local sayısını düşük tutar)
H.S0, H.CFG0 = table.clone(S), table.clone(CFG) -- "değiştirilen ayarlar" listesi için varsayılanlar
local origZoom = lp.CameraMaxZoomDistance

local function root() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum()  local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude

-- Tetiklenen korumayı say + logla + bildir (0.75 sn debounce: sayaç şişmez)
local logHook, toastHook
function H.vmine(p)
	local v = H.veh
	local c, a = v and v.cons, p.AssemblyRootPart
	return (c and a and c[a]) and true or false
end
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
	if H.danger then pcall(H.danger, key, text) end
	if toastHook then toastHook(text, "flag") end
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
H.VER = "5.2.1"
-- TEST MODU (sorun arama): 1 = tüm özellikler ve eklentiler kapalı, 2 = ayrıca arka plan bölümleri de çalışmaz
H.test = tonumber((typeof(getgenv) == "function" and getgenv().AM_TEST) or _G.AM_TEST)
if H.test ~= 1 and H.test ~= 2 and H.test ~= 3 and H.test ~= 4 then H.test = nil end
if H.test then H.VER = H.VER .. " TEST" .. H.test end
-- AM_TEST = 3: OTOMATİK ARAMA. Her aşamada seni uzağa ışınlayıp geri getirir ve
-- çevrendeki oyuncuların geri yüklenip yüklenmediğini sayar.
function H.step(label, detail)
	if H.test ~= 3 and not H.auto then return end
	local RunGui
	if not H.stepLbl then
		pcall(function()
			RunGui = Instance.new("ScreenGui")
			RunGui.Name = "_AM_Test"
			RunGui.ResetOnSpawn = false
			RunGui.DisplayOrder = 999
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(0.9, 0, 0, 150)
			t.Position = UDim2.new(0.05, 0, 0.08, 0)
			t.BackgroundColor3 = Color3.new(0, 0, 0)
			t.BackgroundTransparency = 0.25
			t.TextColor3 = Color3.new(1, 1, 1)
			t.Font = Enum.Font.GothamBold
			t.TextSize = 14
			t.TextWrapped = true
			t.Parent = RunGui
			if not pcall(function() RunGui.Parent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui") end) then
				RunGui.Parent = lp:WaitForChild("PlayerGui")
			end
			H.stepLbl = t
		end)
		H.stepLog = {}
	end
	local function show(s)
		if H.stepLbl then H.stepLbl.Text = "OTOMATİK TEST · " .. label .. "\n" .. s .. "\n" .. table.concat(H.stepLog, "  ") end
	end
	local function myRoot() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
	local function loaded(p)
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r and r:IsDescendantOf(workspace) then return r end
	end
	local function halt(msg)
		show(msg)
		pcall(function() if typeof(setclipboard) == "function" then setclipboard("AM TEST 3: " .. msg .. " | " .. table.concat(H.stepLog, "  ")) end end)
		while true do task.wait(60) end
	end
	H.halt = halt
	-- yürür gibi (kare kare) git: ani ışınlanma yerine gerçek uzaklaşmaya benzer
	local function glide(goal)
		local t0 = os.clock()
		while os.clock() - t0 < 30 do
			local dt = game:GetService("RunService").Heartbeat:Wait()
			local r = myRoot()
			if not r then return end
			local d = goal - r.Position
			local stepLen = 120 * math.min(dt, 0.1)
			r.AssemblyLinearVelocity = Vector3.zero
			if d.Magnitude <= stepLen then r.CFrame = CFrame.new(goal) * r.CFrame.Rotation return end
			r.CFrame = CFrame.new(r.Position + d.Unit * stepLen) * r.CFrame.Rotation
		end
	end
	if not workspace.StreamingEnabled then halt("Bu oyunda akış kapalı, test yapılamaz.") end
	-- yakında en az 3 oyuncu olana kadar bekle
	local set, home
	repeat
		set, home = {}, myRoot()
		if home then
			for _, p in ipairs(Players:GetPlayers()) do
				local r = p ~= lp and loaded(p)
				if r and (r.Position - home.Position).Magnitude < 100 then set[#set + 1] = p end
			end
		end
		if #set < 5 then show(("Kalabalık bir yere git ve bekle (yakında %d/5 oyuncu)"):format(#set)) task.wait(1) end
	until #set >= 5
	show("3 saniye sonra uzaklaşacaksın, dokunma") task.wait(3)
	local r = myRoot()
	local back = r.CFrame
	local plat = Instance.new("Part")
	plat.Name = "_AM_TestPlat"
	plat.Anchored = true
	plat.Size = Vector3.new(60, 2, 60)
	plat.CFrame = CFrame.new(back.Position + Vector3.new(700, 60, 0))
	plat.Parent = workspace
	show("Uzaklaşılıyor")
	local up = back.Position + Vector3.new(0, 65, 0)
	local far = plat.Position + Vector3.new(0, 5, 0)
	glide(up) glide(far)
	show("Uzakta bekleniyor (8 sn)") task.wait(8)
	local gone = 0
	for _, p in ipairs(set) do if not loaded(p) then gone += 1 end end
	r = myRoot()
	show("Geri yürünüyor")
	glide(up) glide(back.Position)
	plat:Destroy()
	show("Geri dönüldü, yüklenme bekleniyor (12 sn)") task.wait(12)
	local total, ok = 0, 0
	for _, p in ipairs(set) do
		if p.Parent then
			total += 1
			if loaded(p) then ok += 1 end
		end
	end
	if total < 4 then
		show("Çok az oyuncu kaldı, bu aşama tekrarlanacak") task.wait(3)
		return H.step(label, detail)
	end
	H.stepLog[#H.stepLog + 1] = ("[%s: %d/%d]"):format(label, ok, total)
	if gone == 0 then
		if label == "0-bos" or label == "hepsi-kapali" then halt("Uzaklaşınca kimse kaybolmadı; test bu yerde sonuç vermiyor.") end
		H.stepLog[#H.stepLog] = "[" .. label .. ": uzaklaşma engellendi]"
	end
	if total > 0 and ok / total < 0.34 then halt("BOZAN AŞAMA: " .. label .. (detail and (" {" .. detail .. "}") or "") .. " (" .. ok .. "/" .. total .. " geri geldi)") end
	if label == "F-son" then halt("Hiçbir aşamada bozulmadı.") end
	show("Bu aşama temiz, devam ediliyor") task.wait(2)
end
H.step("0-bos")
-- AM_SKIP = "bolum1,bolum2": yalnızca test modunda, adı yazılan bölümler çalışmaz
H.skip, H.skipped = {}, 0
if H.test then
	for n in tostring((typeof(getgenv) == "function" and getgenv().AM_SKIP) or _G.AM_SKIP or ""):gmatch("[%w_]+") do H.skip[n] = true end
	task.delay(8, function()
		pcall(function()
			game:GetService("StarterGui"):SetCore("SendNotification", {Title = "AM TEST " .. H.test, Text = ("atlanan bölüm: %d · hatalı bölüm: %d"):format(H.skipped, H.fails and #H.fails or 0), Duration = 15})
		end)
	end)
end
H.t0 = os.clock()
function H.partAdd() end
-- Vurgu/kutu nesneleri ASLA başka oyuncunun karakterinin içine konmaz: akıştan çıkıp geri
-- yüklenmesini bozuyor. Hepsi bu yerel klasörde durur, hedefe Adornee ile bağlanır.
function H.fx()
	local f = H.fxFolder
	if not f or f.Parent ~= workspace then
		f = Instance.new("Folder")
		f.Name = "_AM_FX"
		f.Parent = workspace
		H.fxFolder = f
	end
	return f
end
function H.backup() end
function H.restore() end
H.espSel, H.bus = {}, {}
H.TW = game:GetService("TweenService")
H.sw = {}
function H.isWL(p) return type(UI.wl) == "table" and UI.wl[tostring(p.UserId)] ~= nil end
function H.isIG(p) return type(UI.ig) == "table" and UI.ig[tostring(p.UserId)] ~= nil end
H.fails, H.mods = {}, 0
H.errtxt, H.errs, H.diagBoxes, H.TOOLS2 = {}, {}, {}, {}
H.cfBlack, H.ghostUntil = {}, 0
function H.blk(p) local t = H.cfBlack[p] return t ~= nil and os.clock() < t end
H.RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
	ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
	ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
	ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
	ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
	ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
})
function H.rgbText() return "RGB Efekt" end
function H.shadowText() return "Gölge" end
function H.rgbApply() end
-- konsol hatalarını topla (Teşhis sekmesi için)
pcall(function()
	bind(game:GetService("LogService").MessageOut, function(msg, typ)
		if typ == Enum.MessageType.MessageError or (typ == Enum.MessageType.MessageWarning and tostring(msg):find("AdminMenu", 1, true)) then
			H.errs[#H.errs + 1] = ("[%s] %s"):format(os.date("%H:%M:%S"), tostring(msg):sub(1, 300))
			if #H.errs > 80 then table.remove(H.errs, 1) end
		end
	end)
end)
H.safeFns = {}
function H.safe(name, fn)
	if H.skip[name] then H.skipped += 1 return true end
	if H.test == 2 and ({esp = 1, avatar = 1, hareketizi = 1, esp2 = 1, esyaanti = 1, devlag = 1, atesanti = 1, supheli = 1, kurtar = 1, anim = 1, parcacik = 1})[name] then return true end
	H.safeFns[name] = fn
	local ok, e = pcall(fn)
	if ok then H.mods += 1 end
	if not ok then
		H.fails[#H.fails + 1] = name
		H.errtxt[name] = tostring(e)
		warn("[AdminMenu] " .. name .. " yüklenemedi: " .. tostring(e))
		if pushLog then pcall(pushLog, name .. " hatası: " .. tostring(e)) end
	end
	return ok
end
function H.retryFailed()
	local list, n = {}, 0
	for _, nm in ipairs(H.fails) do list[#list + 1] = nm end
	H.fails = {}
	for _, nm in ipairs(list) do
		local fn = H.safeFns[nm]
		if fn and H.safe(nm, fn) then n += 1 H.errtxt[nm] = nil end
	end
	return n, #H.fails
end
function H.tpToPlayer(p)
	local r = root()
	local tr = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if r and tr then tpGrace = 1.5 r.AssemblyLinearVelocity = Vector3.zero r.CFrame = tr.CFrame * CFrame.new(0, 0, 4) end
end
-- Menü 2 / diğer bloklar çökerse çağrılar boşa düşsün diye yedek tanımlar
H.INFO, H.NOTES = {}, ""
function H.popIn() end
function H.bgText() return "Arka plan" end
function H.bgApply() end
function H.bgAdd() end
function H.toggleWL() end
function H.toggleIG() end
function H.clearIG() end
function H.profNames() return {} end
function H.profSave() end
function H.profLoad() end
function H.profDel() end
function H.flingTest() end
function H.sfx() end
function H.blockedWord() return false end
H.INFO2 = {}
H.STORE_URL = "https://raw.githubusercontent.com/XTurkX-01/Fling2.lua/main/plugins/index.json"
H.dyn, H.stats, H.boxRef, H.graphs = {}, {}, {}, {}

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
	if H.test then return true end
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
	if H.resetting then return true end
	return H.write(SAVE_FILE, H.PLACE_ATTR, H.collect())
end

-- skipWin = true: pencere konumu/boyutu içe aktarılmaz
function H.merge(data, skipWin)
	local ALLOW = {op = "number", big = "boolean", x = "number", y = "number", w = "number", h = "number", ox = "number", oy = "number",
		layout = "number", bgmode = "number", noanim = "boolean", espcol = "string", seen = "string", sseen = "string", splashmode = "number", rgb = "number", shadow = "boolean",
		rgbpal = "number", rgbspd = "number", frfilt = "number", frsort = "number", scansort = "number", scanfilt = "number", bdt = "number", tabsz = "number", npos = "number",
		routetp = "boolean", routeloop = "boolean", chatbell = "number", novp = "boolean", tpwatch = "boolean", flywatch = "boolean", nomark = "boolean", bodyanti = "boolean", reveal = "boolean", plfree = "boolean", meter = "boolean", qbshow = "boolean", nobar = "boolean", kw = "string", tkw = "string", bw = "string", store = "string", spkey = "string"}
	local TBL = {fav = true, wl = true, ig = true, ev = true, profiles = true, widgets = true, wpos = true, macros = true, route = true, places = true, alerts = true, notes = true, qb = true, hx = true}
	local WIN = {x = true, y = true, w = true, h = true, ox = true, oy = true}
	if type(data.CFG) == "table" then
		for k, v in pairs(data.CFG) do if CFG[k] ~= nil and type(v) == "number" then CFG[k] = v end end
	end
	if type(data.theme) == "number" then themeIdx = data.theme end
	if type(data.ui) == "table" then
		for k, v in pairs(data.ui) do
			if k == "collapsed" then
				if type(v) == "table" then UI.collapsed = v end
			elseif TBL[k] then
				if type(v) == "table" then UI[k] = v end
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
if H.test then
	-- kayıtlı ayarlar okunmaz ve üzerine yazılmaz
	for k in pairs(S) do S[k] = false end
	S.hud, S.toast = true, true
	H.resetting = true
	H.testSaved = saved and saved.S
elseif saved then H.merge(saved) end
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
local function release(p)
	local e = cache[p]
	if not e then return end
	if e.conn then e.conn:Disconnect() end
	cache[p] = nil
end
local function needCache(p)
	return S.antidev or S.antifling or S.antifling2 or S.anticlickfling or S.antilag or S.antisound
		or S.antiattach or S.devlaganti or H.blk(p)
end
local function scan(p)
	local parts, fx, snd, joints = {}, {}, {}, {}
	local c = p.Character
	-- akıştan çıkmış karakterin parçalarını elde tutma (yeniden yüklenmeyi engelleyebilir)
	if not c or not c:IsDescendantOf(workspace) or not needCache(p) then release(p) return end
	if c then
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") then parts[#parts + 1] = d
			elseif d:IsA("Sound") then snd[#snd + 1] = d
			elseif d:IsA("Weld") or d:IsA("WeldConstraint") then joints[#joints + 1] = d
			elseif isFx(d) then fx[#fx + 1] = d end
		end
	end
	local old = cache[p]
	local conn = old and old.conn
	if old and old.char ~= c and conn then conn:Disconnect() conn = nil end
	cache[p] = {
		conn = conn,
		parts = parts, fx = fx, snd = snd, joints = joints, char = c,
		root = c and c:FindFirstChild("HumanoidRootPart"),
		giant = old and old.giant or false,
		gn = old and old.gn or 0,
	}
	if not cache[p].conn then
		cache[p].conn = bind(c.DescendantAdded, function(x)
			if x:IsA("BasePart") then
				local e = cache[p]
				if e then e.parts[#e.parts + 1] = x end
				H.onNewPart(p, x)
			end
		end)
	end
end

local rebuildPlayers -- UI bölümünde tanımlanır
local function watch(p)
	if p == lp or H.test == 2 then return end
	bind(p.CharacterAdded, function() task.wait(0.4) scan(p) end)
	scan(p)
end
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
bind(Players.PlayerAdded, function(p) watch(p) if rebuildPlayers then rebuildPlayers() end end)
bind(Players.PlayerRemoving, function(p)
	release(p)
	if rebuildPlayers then task.defer(rebuildPlayers) end
end)

-- geri yükleme tabloları
local colOrig, ncOrig, carOff, dimmed, fxOff, sndOff, scrOff = {}, {}, {}, {}, {}, {}, {}
local function restoreCol()    for p in pairs(colOrig) do if p.Parent then p.CanCollide = true end colOrig[p] = nil end end
local function restoreNoclip() for p in pairs(ncOrig)  do if p.Parent then p.CanCollide = true end ncOrig[p] = nil end end
local function restoreCars()   for p in pairs(carOff)  do if p.Parent then p.CanCollide = true end carOff[p] = nil end end
function H.onNewPart(p, x)
	if (S.antifling or S.antifling2 or S.anticlickfling) and not H.isWL(p) and x.CanCollide then
		x.CanCollide = false
		colOrig[x] = true
	end
end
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
	{n = "Turuncu",  bg = Color3.fromRGB(26, 18, 12), off = Color3.fromRGB(62, 44, 32), on = Color3.fromRGB(190, 110, 30), tab = Color3.fromRGB(52, 38, 28), tabOn = Color3.fromRGB(220, 120, 40), accent = Color3.fromRGB(255, 170, 90)},
	{n = "Pembe",    bg = Color3.fromRGB(26, 14, 22), off = Color3.fromRGB(60, 36, 52), on = Color3.fromRGB(180, 60, 130), tab = Color3.fromRGB(50, 30, 44), tabOn = Color3.fromRGB(210, 70, 150), accent = Color3.fromRGB(255, 140, 200)},
	{n = "Gece",     bg = Color3.fromRGB(10, 12, 28), off = Color3.fromRGB(28, 32, 64), on = Color3.fromRGB(40, 100, 200), tab = Color3.fromRGB(22, 26, 56), tabOn = Color3.fromRGB(60, 80, 220), accent = Color3.fromRGB(130, 150, 255)},
	{n = "Gün Batımı", bg = Color3.fromRGB(28, 12, 20), off = Color3.fromRGB(64, 30, 44), on = Color3.fromRGB(200, 70, 60), tab = Color3.fromRGB(52, 26, 38), tabOn = Color3.fromRGB(230, 90, 70), accent = Color3.fromRGB(255, 160, 110)},
	{n = "Neon",     bg = Color3.fromRGB(6, 10, 10), off = Color3.fromRGB(20, 36, 36), on = Color3.fromRGB(0, 200, 140), tab = Color3.fromRGB(14, 28, 28), tabOn = Color3.fromRGB(0, 190, 160), accent = Color3.fromRGB(60, 255, 200)},
	{n = "Galaksi", bg = Color3.fromRGB(13, 11, 28), off = Color3.fromRGB(36, 32, 68), on = Color3.fromRGB(0, 170, 190), tab = Color3.fromRGB(30, 26, 58), tabOn = Color3.fromRGB(122, 82, 255), accent = Color3.fromRGB(96, 224, 255)},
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

-- Kaydırılabilir yazı görünümü (uzun raporlar için): ScrollingFrame + TextLabel
function H.makeView(parent, height, order, text)
	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -4, 0, height)
	sf.LayoutOrder = order or 0
	sf.BorderSizePixel = 0
	sf.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	sf.ScrollBarThickness = 4
	sf.CanvasSize = UDim2.new()
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.Parent = parent
	corner(sf, 8)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(5, 4)
	l.Size = UDim2.new(1, -12, 0, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Font = Enum.Font.Code
	l.TextSize = 11
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Text = text or ""
	l.Parent = sf
	return sf, l
end

-- Açılış ekranı: kale + yuvarlak logo, RGB çerçeve (Frame ile çizilir: font/emoji gerekmez)
H.SPLASH_NAMES = {"Her zaman", "Sadece yeni sürümde", "Kapalı"}
function H.splashText() return "Açılış: " .. H.SPLASH_NAMES[(UI.splashmode or 0) + 1] end
function H.splashWanted()
	local m = UI.splashmode or 0
	if m == 2 then return false end
	if m == 1 and UI.sseen == H.VER then return false end
	return true
end
function H.splashShow(preview)
	if H.splashOn then return end
	H.splashOn = true
	local TW = H.TW
	local sg = Instance.new("CanvasGroup")
	sg.Name = "_AM_Splash"
	sg.Size = UDim2.fromScale(1, 1)
	sg.BackgroundColor3 = Color3.new(0, 0, 0)
	sg.BorderSizePixel = 0
	sg.ZIndex = 100
	sg.Active = true
	sg.Parent = gui

	local function mkf(parent, size, pos, col, z)
		local f = Instance.new("Frame")
		f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = size, pos, col, 0, z or 101
		f.Parent = parent
		return f
	end
	local RAINBOW = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
		ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
		ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
		ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
		ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
		ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
	})

	local logo = Instance.new("Frame")
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.Position = UDim2.fromScale(0.5, 0.40)
	logo.Size = UDim2.fromOffset(150, 150)
	logo.BackgroundTransparency = 1
	logo.ZIndex = 101
	logo.Parent = sg
	local sc = Instance.new("UIScale")
	sc.Scale = 0.5
	sc.Parent = logo

	-- yuvarlak RGB çerçeve
	local ring = mkf(logo, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(0, 0, 0), 101)
	ring.BackgroundTransparency = 1
	corner(ring, 75)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 5
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Parent = ring
	local sgrad = Instance.new("UIGradient")
	sgrad.Color = RAINBOW
	sgrad.Parent = stroke

	-- kale (84x70 alan, ortalı)
	local castle = Instance.new("Frame")
	castle.AnchorPoint = Vector2.new(0.5, 0.5)
	castle.Position = UDim2.fromScale(0.5, 0.5)
	castle.Size = UDim2.fromOffset(84, 70)
	castle.BackgroundTransparency = 1
	castle.ZIndex = 102
	castle.Parent = logo
	local W, K = COL.accent, Color3.new(0, 0, 0)
	local function blk(x, y, w, h, col) return mkf(castle, UDim2.fromOffset(w, h), UDim2.fromOffset(x, y), col or W, 102) end
	blk(0, 8, 24, 62)   -- sol kule
	blk(60, 8, 24, 62)  -- sağ kule
	blk(24, 28, 36, 42) -- gövde
	for _, x in ipairs({0, 9, 18, 60, 69, 78}) do blk(x, 0, 6, 8) end -- kule mazgalları
	blk(28, 20, 8, 8)
	blk(48, 20, 8, 8)    -- gövde mazgalları
	blk(9, 26, 6, 10, K)
	blk(69, 26, 6, 10, K) -- pencereler
	local arch = blk(34, 46, 16, 16, K)
	corner(arch, 8)
	blk(34, 54, 16, 16, K) -- kapı

	local function txt(text, size, y, col, bold)
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, y)
		l.Size = UDim2.fromOffset(360, size + 8)
		l.BackgroundTransparency = 1
		l.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
		l.TextSize = size
		l.TextColor3 = col
		l.Text = text
		l.TextTransparency = 1
		l.ZIndex = 101
		l.Parent = sg
		return l
	end
	local title = txt((type(UI.hx) == "table" and type(UI.hx.sname) == "string" and UI.hx.sname ~= "") and UI.hx.sname or "ADMIN MENÜ", 30, 0.67, Color3.new(1, 1, 1), true)
	local sub = txt("v" .. H.VER .. " · by rip", 13, 0.72, COL.accent, false)
	local stat = txt("", 12, 0.85, Color3.fromRGB(170, 170, 185), false)
	local hint = txt("Geçmek için dokun / tuşa bas", 11, 0.94, Color3.fromRGB(110, 110, 125), false)

	local barBg = mkf(sg, UDim2.fromOffset(240, 6), UDim2.new(0.5, -120, 0.78, 0), Color3.fromRGB(30, 30, 36), 101)
	corner(barBg, 3)
	local fill = mkf(barBg, UDim2.fromScale(0, 1), UDim2.new(), Color3.new(1, 1, 1), 102)
	corner(fill, 3)
	local bgrad = Instance.new("UIGradient")
	bgrad.Color = RAINBOW
	bgrad.Parent = fill

	-- yükselen yıldızlar, yayılan halkalar, yüzde göstergesi
	local stars, rings = {}, {}
	for i = 1, 36 do
		local sz = math.random(2, 5)
		local d = mkf(sg, UDim2.fromOffset(sz, sz), UDim2.fromScale(math.random(), math.random()), Color3.fromHSV(math.random(), 0.35, 1), 100)
		d.BackgroundTransparency = 0.25
		corner(d, 3)
		stars[i] = {f = d, x = math.random(), y = math.random(), v = 0.06 + math.random() * 0.2}
	end
	for i = 1, 3 do
		local rg = mkf(sg, UDim2.fromOffset(150, 150), UDim2.fromScale(0.5, 0.40), Color3.new(0, 0, 0), 100)
		rg.AnchorPoint = Vector2.new(0.5, 0.5)
		rg.BackgroundTransparency = 1
		corner(rg, 400)
		local st = Instance.new("UIStroke")
		st.Thickness = 2
		st.Color = Color3.fromHSV(0.55 + i * 0.08, 0.6, 1)
		st.Transparency = 1
		st.Parent = rg
		rings[i] = {f = rg, s = st}
	end
	local pct = txt("0%", 12, 0.815, Color3.new(1, 1, 1), true)
	pct.TextTransparency = 0.2

	task.spawn(function()
		local t0 = os.clock()
		local DUR = 3.8
		local skip = false
		local c1 = UIS.InputBegan:Connect(function()
			if os.clock() - t0 > 0.35 then skip = true end
		end)
		local c2 = RS.RenderStepped:Connect(function()
			local t = os.clock() - t0
			sgrad.Rotation = (t * 200) % 360
			bgrad.Rotation = (-t * 120) % 360
			local k = math.clamp(t / DUR, 0, 1)
			fill.Size = UDim2.fromScale(k, 1)
			pct.Text = math.floor(k * 100) .. "%"
			for _, st in ipairs(stars) do
				st.f.Position = UDim2.fromScale(st.x, (st.y - t * st.v) % 1)
			end
			for i, r in ipairs(rings) do
				local q = (t * 0.6 + i / 3) % 1
				r.f.Size = UDim2.fromOffset(150 + q * 260, 150 + q * 260)
				r.s.Transparency = 0.25 + q * 0.75
			end
			title.Position = UDim2.fromScale(0.5, 0.67 + math.sin(t * 2.2) * 0.006)
			title.TextColor3 = Color3.fromHSV((t * 0.18) % 1, 0.25, 1)
			local nf = #H.fails
			if nf > 0 then
				stat.Text = "Yüklenemedi: " .. table.concat(H.fails, ", ")
				stat.TextColor3 = Color3.fromRGB(255, 120, 120)
			else
				stat.Text = "Modüller yüklendi: " .. (H.mods or 0)
			end
		end)
		TW:Create(sc, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		task.delay(0.35, function()
			local fi = TweenInfo.new(0.5)
			TW:Create(title, fi, {TextTransparency = 0}):Play()
			TW:Create(sub, fi, {TextTransparency = 0}):Play()
			TW:Create(stat, fi, {TextTransparency = 0}):Play()
			TW:Create(hint, fi, {TextTransparency = 0}):Play()
		end)
		task.delay(0.6, function() H.sfx("open") end)
		while os.clock() - t0 < DUR and not skip and alive do task.wait() end
		local tw = TW:Create(sg, TweenInfo.new(skip and 0.15 or 0.4), {GroupTransparency = 1})
		tw:Play()
		tw.Completed:Wait()
		c1:Disconnect()
		c2:Disconnect()
		sg:Destroy()
		H.splashOn = false
		if not preview then
			local f = {}
			for _, n in ipairs(H.fails) do f[#f + 1] = n end
			if H.m2ok == false then f[#f + 1] = "Menü 2" end
			if #f > 0 then
				task.wait(0.3)
				toastHook("Yüklenemeyen modül: " .. table.concat(f, ", "))
			end
		end
	end)
end
if H.splashWanted() then
	UI.sseen = H.VER
	H.splashShow()
end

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
		if H.noTap then H.noTap = false return end
		if H.BIND.mode then
			H.BIND.pending = key
			toastHook("Şimdi klavyede bir tuşa bas (Esc = tuşu kaldır)")
			return
		end
		T[key](not S[key])
	end, name, true)
	H.relabel[key] = function() b.Text = label(S[key]) end
	do
		local pd = Instance.new("UIPadding")
		pd.PaddingRight = UDim.new(0, 40)
		pd.Parent = b
		local track = Instance.new("Frame")
		track.AnchorPoint = Vector2.new(1, 0.5)
		track.Position = UDim2.new(1, 36, 0.5, 0)
		track.Size = UDim2.fromOffset(30, 14)
		track.BorderSizePixel = 0
		track.Active = false
		track.Parent = b
		corner(track, 7)
		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(10, 10)
		knob.Position = UDim2.fromOffset(2, 2)
		knob.BackgroundColor3 = Color3.new(1, 1, 1)
		knob.BorderSizePixel = 0
		knob.Active = false
		knob.Parent = track
		corner(knob, 5)
		H.sw[key] = function(v)
			track.BackgroundColor3 = v and COL.accent or Color3.fromRGB(70, 70, 82)
			local pos = UDim2.fromOffset(v and 18 or 2, 2)
			if UI.noanim then knob.Position = pos else H.TW:Create(knob, TweenInfo.new(0.12), {Position = pos}):Play() end
		end
		-- uzun basış: ne işe yaradığını göster (sonraki dokunuşu yutar)
		bind(b.InputBegan, function(i)
			if isTap(i) then
				H.noTap = false
				local my = os.clock()
				H.pressT = my
				task.delay(0.55, function()
					if H.pressT == my then
						H.noTap = true
						local d = H.INFO[key]
						toastHook(d and (d[1] .. ": " .. d[2]) or name)
					end
				end)
			end
		end)
		bind(b.InputEnded, function(i) if isTap(i) then H.pressT = nil end end)
	end
	T[key] = function(v)
		S[key] = v
		b.Text = label(v)
		b.BackgroundColor3 = v and COL.on or COL.off
		if H.sw[key] then H.sw[key](v) end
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
function H.showNotes()
	if H.viewer then H.viewer("Güncelleme geçmişi", H.NOTES) else showInfo(H.NOTES) end
end

------------------------------------------------------------
-- VOID SİSTEMİ (Anti-Bang)
-- Kendi karakterini, SADECE SENİN ekranında var olan bir platforma ışınlar.
-- Platform başkalarının istemcisinde olmadığı için seni takip eden kişi
-- onun içinden geçip void'e düşer. Geri dönüşte zemin kontrolü + iniş koruması vardır.
------------------------------------------------------------
local inVoid, voidOrigin, voidPlat, voidTok = false, nil, nil, 0
local counter = {} -- Counterattack durumu (phase: nil | "away" | "check")

function H.streamReq(pos, t)
	local ok, e = pcall(function() lp:RequestStreamAroundAsync(pos, t or 1.5) end)
	if not ok then H.streamErr = tostring(e) end
	return ok
end
-- void'dayken eski bölgeyi akışta tut: oyuncular/harita yükten çıkmasın
function H.keepStream(pos, secs)
	if not workspace.StreamingEnabled then return end
	task.spawn(function()
		local t0 = os.clock()
		while alive and os.clock() - t0 < secs and (inVoid or os.clock() - t0 < 0.9) do
			H.streamReq(pos, 0.5)
			task.wait(0.2)
		end
	end)
end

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
	H.keepStream(origin.Position, math.min(CFG.voidStay + 2, 20))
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
	local vx, vz = 0, 0

	voidOrigin = r.CFrame
	if not groundBelow(voidOrigin) and lastSafe then voidOrigin = lastSafe end
	H.keepStream(voidOrigin.Position, 3)
	if CFG.v2Flat == 1 then
		-- (0,y,0)'a gitmek, haritanın uzak yerinde olan herkesi akıştan çıkarıyordu: bulunduğun noktanın tam altına git
		local depth = CFG.v2Depth
		if workspace.StreamingEnabled then
			local rad = 1024
			pcall(function() rad = workspace.StreamingTargetRadius end)
			depth = math.max(30, math.min(depth, math.floor(math.min(rad, 1024) * 0.3)))
		end
		vx, vz = voidOrigin.Position.X, voidOrigin.Position.Z
		y = math.max(voidOrigin.Position.Y - depth, ok and -900 or (oldHeight + 60))
	end
	if H.vanishNote then
		local n = 0
		H.vanishPre = {}
		for _, pl in ipairs(Players:GetPlayers()) do
			local c = pl ~= lp and pl.Character
			if c and c:IsDescendantOf(workspace) then n += 1 H.vanishPre[pl] = true end
		end
		H.vanishNote(("void v2 başladı: %d oyuncu yüklüydü · hedef X=%d Y=%d Z=%d"):format(n, math.floor(vx), math.floor(y), math.floor(vz)))
	end
	inVoid = true -- anti-TP / anti-void geri çekmesin
	voidTok += 1
	local my = voidTok
	tpGrace = 1
	r.AssemblyLinearVelocity = Vector3.zero
	r.AssemblyAngularVelocity = Vector3.zero
	r.CFrame = CFrame.new(vx, y, vz) * r.CFrame.Rotation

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
			if r then tpGrace = 1.5 fallGuard = 2 r.AssemblyLinearVelocity = Vector3.zero r.CFrame = e.cf end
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
	H.specTok = (H.specTok or 0) + 1
	local my = H.specTok
	if specTarget == p or not p then
		specTarget = nil
		if H.specPart then H.specPart:Destroy() H.specPart = nil end
		local h = hum()
		if cam and h then cam.CameraSubject = h end
		return
	end
	specTarget = p
	local function attach()
		cam = workspace.CurrentCamera
		if not cam then return end
		local th = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if th then
			if cam.CameraSubject ~= th then cam.CameraSubject = th end
			return
		end
		local sn = H.seen and H.seen[p]
		if sn and sn.pos then
			if not H.specPart then
				local part = Instance.new("Part")
				part.Name = "_AM_SpecPart"
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
				part.Transparency = 1
				part.Size = Vector3.one
				part.Parent = workspace
				H.specPart = part
			end
			H.specPart.Position = sn.pos
			cam.CameraSubject = H.specPart
		end
	end
	attach()
	if not (p.Character and p.Character:FindFirstChildOfClass("Humanoid")) and not (H.seen and H.seen[p]) then
		toastHook("İzleme: hedefin konumu henüz bilinmiyor")
	end
	task.spawn(function()
		while alive and specTarget == p and H.specTok == my do
			task.wait(0.5)
			if not p.Parent then spectate(nil) break end
			pcall(attach)
		end
	end)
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
		rowBtn(row, "Git", 0.4, 0.15, function() H.tpToPlayer(p) end)
		rowBtn(row, "İzle", 0.55, 0.15, function(b)
			spectate(p)
			b.Text = (specTarget == p) and "Bırak" or "İzle"
		end)
		rowBtn(row, "Sustur", 0.7, 0.15, function(b)
			muted[p.UserId] = not muted[p.UserId] or nil
			b.Text = muted[p.UserId] and "Aç" or "Sustur"
		end)
		do
			local function st() return H.isWL(p) and "WL" or (H.isIG(p) and "YOK" or "–") end
			rowBtn(row, st(), 0.85, 0.15, function(b)
				-- döngü: normal -> whitelist -> yoksay -> normal
				if H.isWL(p) then H.toggleWL(p) H.toggleIG(p)
				elseif H.isIG(p) then H.toggleIG(p)
				else H.toggleWL(p) end
				b.Text = st()
			end)
		end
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
		if not hide and H.blockedWord(m.Text) then hide = true end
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
H.PERMHELP = "IZIN TARAMASI NEDIR?\n\nEklenti kodunu eklerken menü kodun içinde internet çağrısı (HttpGet, loadstring), gizlenmiş uzun metin gibi şeyleri arar ve listeler. Amaç: başkasından aldığın kodun ne yaptığını çalıştırmadan görmen.\n\n[!] riskli çağrı, [i] bilgi.\n\nVarsayılan: riskli kod eklenir ama KAPALI kalır, sen Aç'a basarsın.\nAyarı kapatırsan (Izin sorma: kapalı) senin eklediğin her kod, risk olsa da hemen çalışır. Tarama sonucu yine gösterilir. Karar tamamen senindir."
function H.aiCopy()
	if typeof(setclipboard) == "function" and pcall(setclipboard, H.AI_PROMPT) then toastHook("Yapay zeka talimatı kopyalandı")
	elseif H.viewer then H.viewer("Yapay zeka talimatı (kopyala)", H.AI_PROMPT) end
end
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
AM.slider(sayfa, yazı, başlangıç, min, maks, adım, fn)   düğme değeri artırır, yanındaki sayı kutusuna da yazılabilir. fn(değer) çağrılır. (buton, ayarla) döner.
AM.input(sayfa, yazı, varsayılan, fn)   yazı/sayı kutusu. Kutudan çıkınca fn(metin, sayı veya nil) çağrılır.
AM.dropdown(sayfa, yazı, {"a","b","c"}, fn, varsayılan)   her basışta sıradaki seçenek gelir. fn(seçenek, sıra) çağrılır.
AM.players()                             kendin hariç oyuncuların listesini verir.
AM.esp(oyuncu, açıkMı)                   o oyuncuyu menünün ESP sistemiyle işaretler (açıkMı boşsa ters çevirir).
AM.emit(ad, ...) / AM.listen(ad, fn)     eklentiler arası mesajlaşma. listen otomatik temizlenir.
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

		function api.slider(p, text, start, lo, hi, step, fn)
			text = tostring(text)
			local v = math.clamp(start or lo, lo, hi)
			local b, tb
			local function set(nv)
				v = math.clamp(math.floor(nv / step + 0.5) * step, lo, hi)
				v = math.floor(v * 1000 + 0.5) / 1000
				b.Text = text
				tb.Text = tostring(v)
				local ok, e = pcall(fn, v)
				if not ok then perr(pl, "slider", e) end
			end
			b = btn(pageOf(p), text, function()
				set(v + step > hi + 1e-6 and lo or v + step)
			end, text)
			b.TextXAlignment = Enum.TextXAlignment.Left
			tb = H.boxIn(b, v, 0.34)
			tb.FocusLost:Connect(function()
				local n = tonumber(tb.Text)
				if n then set(n) else tb.Text = tostring(v) end
			end)
			rt.objs[#rt.objs + 1] = b
			return b, set
		end

		function api.input(p, text, default, fn)
			text = tostring(text)
			local b = btn(pageOf(p), text, nil, text)
			b.TextXAlignment = Enum.TextXAlignment.Left
			local tb = H.boxIn(b, default or "", 0.5)
			tb.FocusLost:Connect(function()
				local ok, e = pcall(fn, tb.Text, tonumber(tb.Text))
				if not ok then perr(pl, "giriş", e) end
			end)
			rt.objs[#rt.objs + 1] = b
			return b, tb
		end

		function api.dropdown(p, text, options, fn, default)
			text = tostring(text)
			local idx = 1
			for i, o in ipairs(options) do if o == default then idx = i end end
			local b
			local function show() b.Text = text .. ": " .. tostring(options[idx]) end
			b = btn(pageOf(p), text, function()
				idx = (idx % #options) + 1
				show()
				local ok, e = pcall(fn, options[idx], idx)
				if not ok then perr(pl, "liste", e) end
			end, text)
			show()
			rt.objs[#rt.objs + 1] = b
			return b
		end

		function api.players()
			local list = {}
			for _, pp in ipairs(Players:GetPlayers()) do if pp ~= lp then list[#list + 1] = pp end end
			return list
		end

		function api.esp(target, on)
			if typeof(target) ~= "Instance" then return end
			if on == nil then on = not H.espSel[target] end
			H.espSel[target] = on and true or nil
			rt.cleanups[#rt.cleanups + 1] = function() H.espSel[target] = nil end
		end

		function api.emit(name, ...)
			local list = H.bus[tostring(name)]
			if not list then return end
			for _, e in ipairs({table.unpack(list)}) do
				local ok, err = pcall(e.fn, ...)
				if not ok then perr(e.pl, "olay", err) end
			end
		end

		function api.listen(name, fn)
			name = tostring(name)
			local list = H.bus[name]
			if not list then
				list = {}
				H.bus[name] = list
			end
			local entry = {fn = fn, pl = pl}
			list[#list + 1] = entry
			rt.cleanups[#rt.cleanups + 1] = function()
				for i, e in ipairs(list) do if e == entry then table.remove(list, i) break end end
			end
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
		slider = "Menüye sayfa/düğme ekler", input = "Menüye sayfa/düğme ekler", dropdown = "Menüye sayfa/düğme ekler",
		players = "Oyuncu listesine erişir", esp = "Oyuncuların üstüne işaret koyar (ESP)",
		emit = "Eklentiler arası mesaj gönderir", listen = "Eklentiler arası mesaj dinler",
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
		local run = UI.plfree or (riskCount == 0 and not shared)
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
		local run = UI.plfree or (riskCount == 0 and not shared)
		install(name, code, run)
		if run then
			toastHook("Eklendi: " .. name)
		else
			showInfo(perms .. "\nÇalıştırılmadı: incele, sonra listeden Aç'a bas.")
		end
	end

	H.libInstall = libInstall

	local function heading(order, text)
		local row = newRow(PLG)
		row.LayoutOrder = order
		local l = rowLabel(row, 1)
		l.Text = text
		l.Font = Enum.Font.GothamBold
	end

	H.LIB_V33 = {
		{
			name = "Koordinat Kaydı", ver = "1.1", note = "Çoklu kayıt, son konuma git, konumu göster.",
			desc = "Konumunu kaydeder, son kayda ışınlar. 'Koordinat' sekmesi eklenir.",
			code = [==[
local AM = ...
local sayfa = AM.page("Koordinat")
local kayit = {}
AM.button(sayfa, "Konumu Kaydet", function()
	local r = AM.root()
	if not r then AM.toast("Karakter yok") return end
	kayit[#kayit + 1] = r.CFrame
	AM.toast("Kaydedildi #" .. #kayit)
end)
AM.button(sayfa, "Son Kayda Git", function()
	local cf = kayit[#kayit]
	if cf then AM.teleport(cf) else AM.toast("Kayıt yok") end
end)
AM.button(sayfa, "Konumu Göster", function()
	local r = AM.root()
	if r then
		local p = r.Position
		AM.toast(("X %d  Y %d  Z %d"):format(p.X, p.Y, p.Z))
	end
end)
AM.button(sayfa, "Kayıtları Sil", function()
	kayit = {}
	AM.toast("Kayıtlar silindi")
end)
]==],
		},
		{
			name = "Hız Ölçer", ver = "1.0", note = "İlk sürüm: anlık hız ve zirve.",
			desc = "Anlık ve zirve hızını gösterir. 'Hız Ölçer' sekmesi eklenir.",
			code = [==[
local AM = ...
local sayfa = AM.page("Hız Ölçer")
local b = AM.button(sayfa, "Hız: -", function() end)
local acc, zirve = 0, 0
AM.loop(function(dt)
	acc += dt
	if acc < 0.25 then return end
	acc = 0
	local r = AM.root()
	if not r then return end
	local v = r.AssemblyLinearVelocity.Magnitude
	zirve = math.max(zirve, v)
	b.Text = ("Hız: %d · Zirve: %d"):format(v, zirve)
end)
AM.button(sayfa, "Zirveyi Sıfırla", function() zirve = 0 end)
]==],
		},
		{
			name = "Oyuncu Takibi", ver = "1.0", note = "İlk sürüm: hedef seç, ESP, yanına git.",
			desc = "Listeden hedef oyuncu seçer (her basışta sıradaki), ESP koyar, yanına ışınlar. 'Takip' sekmesi eklenir.",
			code = [==[
local AM = ...
local sayfa = AM.page("Takip")
local idx, hedef = 0, nil
local b
b = AM.button(sayfa, "Hedef: -", function()
	local l = AM.players()
	if #l == 0 then
		hedef = nil
		b.Text = "Hedef: yok"
		return
	end
	idx = (idx % #l) + 1
	hedef = l[idx]
	b.Text = "Hedef: " .. hedef.Name
end)
AM.toggle(sayfa, "Hedefe ESP", function(v)
	if hedef then AM.esp(hedef, v) end
end, false)
AM.button(sayfa, "Hedefin Yanına Git", function()
	local tr = hedef and hedef.Character and hedef.Character:FindFirstChild("HumanoidRootPart")
	if tr then AM.teleport(tr.CFrame * CFrame.new(0, 0, 4)) else AM.toast("Hedef yok") end
end)
]==],
		},
	}
	for _, e in ipairs(H.LIB_V33) do H.LIB[#H.LIB + 1] = e end
	for _, e in ipairs(H.LIB) do e.ver = e.ver or "1.0" end

	heading(500, "— Hazır Eklentiler —")
	for i, e in ipairs(H.LIB) do
		local row = newRow(PLG)
		row.LayoutOrder = 500 + i
		rowLabel(row, 0.62).Text = e.name
		rowBtn(row, "Bilgi", 0.62, 0.19, function() showInfo(e.name .. " v" .. tostring(e.ver) .. "\n" .. e.desc .. (e.note and ("\nSürüm notu: " .. e.note) or "")) end)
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

	function H.plugRows()
		local r = {}
		for _, pl in ipairs(plugins) do r[#r + 1] = {name = pl.name, on = pl.on, run = pl.rt ~= nil} end
		return r
	end
	function H.plugToggle(i)
		local pl = plugins[i]
		if not pl then return end
		if pl.on then
			pl.on = false
			stopPlugin(pl)
		else
			pl.on = true
			if not runPlugin(pl) then pl.on = false end
		end
		H.savePlugins()
		rebuild()
	end
	function H.plugDel(i)
		local pl = plugins[i]
		if not pl then return end
		stopPlugin(pl)
		table.remove(plugins, i)
		H.savePlugins()
		rebuild()
	end
	function H.plugPerm(i)
		local pl = plugins[i]
		if pl then showInfo((H.permText(pl.name, pl.code))) end
	end

	-- kayıtlı eklentileri ve kütüphaneyi oku
	local store = not H.test and H.read(H.PLUG_FILE, "AM_Plugins") or nil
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
	hf.Position = UDim2.new(0, 8, 1, -30)
	hf.Size = UDim2.new(0, 300, 0, 22)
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
	hl.Text = "v" .. H.VER .. " · FPS - · Ping - · Koruma -"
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
	if (S.noclip or H.ghostUntil > os.clock()) and c then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then ncOrig[p] = true p.CanCollide = false end
		end
	end
	if myr and (S.antifling or S.antifling2 or S.anticlickfling or S.antidev or next(H.cfBlack) ~= nil) then
		local mp = myr.Position
		for wp, d in pairs(cache) do
			local pr = d.root
			if pr and not H.isWL(wp) and (S.antifling or S.antifling2 or S.anticlickfling or d.giant or H.blk(wp)) and (pr.Position - mp).Magnitude <= CFG.nearDist then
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
H.modList = mods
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
		local tv = md * CFG.flySpeed + Vector3.new(0, vy, 0)
		if CFG.flyRamp > 0 then
			if tv.Magnitude > 0.1 then H.flyR = math.min(1, (H.flyR or 0) + x.dt / CFG.flyRamp) else H.flyR = 0 end
			tv = tv * (H.flyR * H.flyR)
		end
		if CFG.flyAccel > 0 then
			H.flyCur = (H.flyCur or Vector3.zero):Lerp(tv, 1 - math.exp(-x.dt * CFG.flyAccel))
			tv = H.flyCur
		else
			H.flyCur = tv
		end
		flyLV.VectorVelocity = tv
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
	if S.antifling and not x.hit and not S.fly and not x.seated and not inVoid and tpGrace <= 0 then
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
	if S.antivoid and not x.hit and not inVoid and tpGrace <= 0 and lastSafe and x.r.Position.Y < x.voidY then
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
		if not p.Anchored and p.CanCollide and p.AssemblyRootPart ~= mine and not H.vmine(p)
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
		if (p:IsA("Seat") or p:IsA("VehicleSeat")) and not p.Anchored and p.AssemblyRootPart ~= mine and not H.vmine(p) then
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

-- Anti-Araç Maks: ağır (araç gibi) hareketli kütleler yaklaşırken çarpışması kapatılır
addMod("anticarmax", function(x)
	if not S.anticarmax then return end
	H.cmAcc = (H.cmAcc or 0) + x.dt
	if H.cmAcc < 0.1 then return end
	H.cmAcc = 0
	op.FilterDescendantsInstances = {x.c}
	local mine = x.h.SeatPart and x.h.SeatPart.AssemblyRootPart
	local feet = x.r.Position.Y - 2.5
	local any = false
	for _, p in ipairs(workspace:GetPartBoundsInRadius(x.r.Position, math.min(CFG.carRadius, 40), op)) do
		if not p.Anchored and p.CanCollide and p.AssemblyRootPart ~= mine and not H.vmine(p) and not p:IsDescendantOf(x.c)
			and (p.Position.Y + p.Size.Y / 2) > feet then
			local ar = p.AssemblyRootPart
			if ar and ar.AssemblyMass > CFG.carMass
				and (p.AssemblyLinearVelocity.Magnitude > 18 or p.AssemblyAngularVelocity.Magnitude > 6) then
				p.CanCollide = false
				carOff[p] = true
				any = true
			end
		end
	end
	if any then flag("anticarmax", "Ağır araç/kütle etkisiz bırakıldı") end
end)

-- Fling koruması: tek karede ani hız değişimi = darbe. Hızı/konumu geri al, kısa süre çarpışmasız (hayalet) ol.
addMod("flingguard", function(x)
	if not (S.antifling or S.antifling2 or S.anticlickfling) or x.seated or inVoid or S.fly or tpGrace > 0 then
		H.pv, H.ph = nil, nil
		return
	end
	local now = os.clock()
	local v = x.v
	local ph = H.ph
	if not ph then ph = {} H.ph = ph end
	local pv = H.pv
	H.pv = v
	ph[#ph + 1] = {now, x.r.Position}
	while #ph > 0 and now - ph[1][1] > 0.4 do table.remove(ph, 1) end
	local air = x.h.FloorMaterial == Enum.Material.Air
	if pv then
		local d = Vector3.new(v.X - pv.X, air and (v.Y - pv.Y) or 0, v.Z - pv.Z)
		if d.Magnitude > CFG.flingDv + x.h.WalkSpeed and not x.hit then
			local target
			for i = #ph, 1, -1 do
				if now - ph[i][1] >= 0.1 then target = ph[i][2] break end
			end
			x.r.AssemblyLinearVelocity = (pv.Magnitude < CFG.flingLin) and pv or Vector3.zero
			x.r.AssemblyAngularVelocity = Vector3.zero
			if target and (x.r.Position - target).Magnitude > 3 then
				x.r.CFrame = CFrame.new(target) * x.r.CFrame.Rotation
				tpGrace = 0.2
			end
			H.ghostUntil = now + 1.0
			H.hotUntil = now + 0.35
			x.hit = true
			flag("antifling", "Fling darbesi geri alındı")
			return
		end
	end
	if H.hotUntil and now < H.hotUntil then
		x.r.AssemblyAngularVelocity = Vector3.zero
		if x.flat > CFG.flingLin * 0.6 then
			x.r.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, CFG.flingUp * 0.5), 0)
		end
	end
end)

-- Anti-Fling v2: kafaya çıkan / kıyafet-aksesuar ile fling. Yakındaki oyuncuların her parçası (aksesuar, alet dahil) çarpışmasız yapılır.
addMod("antifling2", function(x)
	local now = os.clock()
	if H.ghostOn and now > H.ghostUntil then
		H.ghostOn = false
		if not S.noclip then restoreNoclip() end
	end
	if H.ghostUntil > now then H.ghostOn = true end
	if not S.antifling2 then return end
	H.a2 = (H.a2 or 0) + x.dt
	if H.a2 < 0.05 then return end
	H.a2 = 0
	op.FilterDescendantsInstances = {x.c}
	local pos = x.r.Position
	local head = false
	for _, p in ipairs(workspace:GetPartBoundsInRadius(pos, 9, op)) do
		local m = p:FindFirstAncestorOfClass("Model")
		local pl = m and Players:GetPlayerFromCharacter(m)
		if pl and pl ~= lp and not H.isWL(pl) then
			if p.CanCollide then
				p.CanCollide = false
				colOrig[p] = true
			end
			if p.AssemblyAngularVelocity.Magnitude > CFG.flingAng * 2 or p.AssemblyLinearVelocity.Magnitude > CFG.flingLin then
				H.cfBlack[pl] = now + CFG.clickHold
			end
		end
	end
	-- gerçekten tepemde mi? (kök parçası kafamın üstünde ve neredeyse tam üstümde, 0.3 sn boyunca)
	local dtt = now - (H.a2last or now)
	H.a2last = now
	H.hs = H.hs or {}
	for pl, d in pairs(cache) do
		local pr = d.root
		if pr and pr.Parent and not H.isWL(pl) then
			local rel = pr.Position - pos
			local over = rel.Y > 3.2 and Vector3.new(rel.X, 0, rel.Z).Magnitude < 2.2
			H.hs[pl] = over and ((H.hs[pl] or 0) + dtt) or 0
			if H.hs[pl] > 0.3 then head = true end
		end
	end
	if head then
		H.ghostUntil = now + 0.8
		x.r.AssemblyAngularVelocity = Vector3.zero
		flag("antifling2", "Kafana çıkan oyuncu etkisiz bırakıldı")
	end
end)

-- Anti-Click Fling: yanıma tek karede ışınlanan ya da çok hızlı/dönen oyuncu bir süre çarpışmasız yapılır.
addMod("anticlickfling", function(x)
	if not S.anticlickfling then H.cpos = nil return end
	local now = os.clock()
	local cp = H.cpos
	if not cp then cp = {} H.cpos = cp end
	local mp = x.r.Position
	for p, d in pairs(cache) do
		local pr = d.root
		if pr and pr.Parent and not H.isWL(p) then
			local pos = pr.Position
			local last = cp[p]
			cp[p] = pos
			local dist = (pos - mp).Magnitude
			if dist < 25 and not H.blk(p) then
				local jumped = last and (pos - last).Magnitude > CFG.clickJump and (last - mp).Magnitude > dist + 15
				local fast = pr.AssemblyLinearVelocity.Magnitude > CFG.flingLin * 1.2 or pr.AssemblyAngularVelocity.Magnitude > CFG.flingAng * 2
				if jumped or fast then
					H.cfBlack[p] = now + CFG.clickHold
					H.ghostUntil = now + 0.8
					flag("anticlickfling", "Click fling engellendi: " .. p.Name)
				end
			end
		end
	end
	for p in pairs(cp) do if not p.Parent then cp[p] = nil end end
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
	if not S.antibang or inVoid or x.seated or os.clock() < (H.tpQuiet or 0) then return end
	bangAcc += x.dt
	if bangAcc < 0.1 then return end
	local dt = bangAcc
	bangAcc = 0
	local rpos, look = x.r.Position, x.r.CFrame.LookVector
	for p, d in pairs(cache) do
		local pr = d.root
		if pr and pr.Parent and not H.isWL(p) then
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
		if not (m.off and os.clock() < m.off) then
			local ok, err = pcall(m[2], ctx)
			if ok then
				m.bad = 0
			else
				m.bad = (m.bad or 0) + 1
				m.errs = (m.errs or 0) + 1
				m.last = tostring(err)
				if not errSeen[m[1]] then
					errSeen[m[1]] = true
					warn("[AdminMenu] modül hatası (" .. m[1] .. "): " .. tostring(err))
					flag("hata_" .. m[1], "Modül hatası: " .. m[1])
				end
				-- otomatik kurtarma: art arda 3 hata = 15 sn dinlendir, 4. kez de olursa tamamen kapat
				if m.bad >= 3 then
					m.bad = 0
					m.cut = (m.cut or 0) + 1
					m.off = (m.cut >= 4) and math.huge or (os.clock() + 15)
					flag("kurtarma_" .. m[1], "Modül geçici durduruldu: " .. m[1] .. " (diğerleri çalışıyor)")
				end
			end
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
						-- yükleniyor/dağılmış karakter tek ölçümde dev sayılmasın: yaklaşık 2 sn üst üste dev olmalı
						local big = okS and size.Y > CFG.giantY and d.root ~= nil and d.char:FindFirstChildOfClass("Humanoid") ~= nil
						d.gn = big and ((d.gn or 0) + 1) or 0
						local g = d.gn >= 4
						if g then
							for _, part in ipairs(d.parts) do
								if part.Parent then part.LocalTransparencyModifier = 0.85 dimmed[part] = true end
							end
						elseif d.giant or next(dimmed) then
							-- artık dev değil: bu oyuncunun saydamlaştırılmış parçalarını geri ver
							for part in pairs(dimmed) do
								if not part.Parent then dimmed[part] = nil
								elseif part:IsDescendantOf(d.char) then part.LocalTransparencyModifier = 0 dimmed[part] = nil end
							end
						end
						d.giant = g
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

			for _, t in ipairs({colOrig, dimmed, fxOff, sndOff}) do
				for inst in pairs(t) do
					if not inst:IsDescendantOf(workspace) then
						if t == colOrig then inst.CanCollide = true
						elseif t == dimmed then inst.LocalTransparencyModifier = 0
						elseif t == fxOff then inst.Enabled = true
						else inst.Volume = sndOff[inst] end
						t[inst] = nil
					end
				end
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
					local pr = p.Character and p.Character:IsDescendantOf(workspace) and p.Character:FindFirstChild("HumanoidRootPart")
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
			H.hudL.Text = ("v%s · FPS %d · Ping %dms · Koruma %d/%d"):format(H.VER, fps, ping, nOn, #ANTI)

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
-- v3.2 ÖZELLİKLERİ (her blok ayrı pcall: biri çökerse menü çalışmaya devam eder)
------------------------------------------------------------
H.safe("veri", function()
	if type(UI.wl) ~= "table" then UI.wl = {} end
	if type(UI.ig) ~= "table" then UI.ig = {} end
	if type(UI.ev) ~= "table" then
		UI.ev = {name = true, dist = true, hp = true, hl = true, box = false, tr = false, team = false}
	end
	if UI.ev.sus == nil then UI.ev.sus = true end
	if type(UI.espcol) ~= "string" then UI.espcol = "" end
	if type(UI.bgmode) ~= "number" then UI.bgmode = 0 end
	if type(UI.profiles) ~= "table" or next(UI.profiles) == nil then
		local def = {antiafk = true, antiragdoll = true, antivoid = true, antifling = true}
		local all = {}
		for _, k in ipairs(ANTI) do all[k] = true end
		UI.profiles = {
			["Hafif"] = def,
			["Savunma"] = all,
			["Oyun"] = {antiafk = true, antiragdoll = true, antivoid = true, antifling = true, anticar = true, antiseat = true, antisit = true, antitp = true},
		}
	end
end)

H.CHANGES = {
	{"5.2.1", "2026-12-25", {
		"Spin oyuncu yakınken durmaz, yavaş döner",
	}},
	{"5.2.0", "2026-12-25", {
		"Vehicle Fly ile normal Fly artık çakışmaz; uzaktan kumanda, yavaşça indirme, bana getir",
		"Yeni araç paneli, yerinde dönen spin, daha detaylı görünüm",
	}},
	{"5.1.0", "2026-12-25", {
		"6 kategori (eski sekmelere Ayar'dan dönülebilir), Favoriler, son kullanılanlar",
		"Kaydırarak sekme, yarım/tam ekran, boyutlandırma, açık özellik sayacı",
	}},
	{"5.0.0", "2026-12-25", {
		"Yeni sekmeler: Arkadaş+, Sohbet+, Sunucu+, Kamera+, Dünya, Gezinme, Araç Kutusu, Eğlence, Kişisel",
		"Bildirim süzgeçleri, arkadaşa katıl, mini harita, pusula, not defteri, oyunlar ve daha fazlası",
	}},
	{"4.1.0", "2026-12-25", {
		"Arkadaşın girdiği oyunun adı boş kalmıyor",
		"Yeni bildirim kartları: avatar, süre çubuğu, konum seçimi",
	}},
	{"4.0.0", "2026-12-24", {
		"Yeni sekmeler: Hareketler, Oyuncular+, Büyük Arşiv (1 milyona kadar mesaj), Menü",
		"Görünmeyen, Tehlike, Teşhis, Arşiv sekmeleri kaldırıldı/birleştirildi",
		"Yeni açılış animasyonu, süzülen ışıklar, Galaksi teması",
	}},
	{"3.18.0", "2026-12-24", {
		"KÖK NEDEN BULUNDU: ESP bir işareti kaldırırken oyuncunun karakterini de siliyordu. Oyuncular bu yüzden geri yüklenmiyordu. Düzeltildi",
	}},
	{"3.17.1", "2026-12-24", {
		"Otomatik test ESP seçeneklerini tek tek deniyor",
	}},
	{"3.17.0", "2026-12-24", {
		"KÖK NEDEN: ESP vurgu/kutu nesneleri oyuncuların karakterinin içine konuyordu; uzaklaşıp dönünce yüklenmiyorlardı. Artık ayrı yerel klasörde",
	}},
	{"3.16.2", "2026-12-24", {
		"Test modunda kayıtlı ayarlar artık uygulanmıyor; otomatik test ayarları tek tek açıyor",
	}},
	{"3.16.1", "2026-12-24", {
		"Otomatik test en az 5 oyuncu olmadan karar vermez",
	}},
	{"3.16.0", "2026-12-24", {
		"Otomatik test artık açılış bölümünü parça parça deniyor",
	}},
	{"3.15.0", "2026-12-24", {
		"AM_TEST = 4: yürüyerek uzaklaşma testi, kayıtlı ayarlar tek tek",
	}},
	{"3.14.0", "2026-12-24", {
		"AM_TEST = 3: yüklenmeyi bozan aşamayı otomatik arayan test",
	}},
	{"3.13.1", "2026-12-24", {
		"Test modunda AM_SKIP ile tek tek bölüm kapatma ve test bildirimi",
	}},
	{"3.13.0", "2026-12-24", {
		"Oyuncu yüklenmeme: menü artık akıştan çıkan oyuncuların parçalarını elde tutmuyor; oyuncu taraması yalnızca ilgili korumalar açıkken çalışıyor",
	}},
	{"3.12.3", "2026-12-24", {
		"Test modu (AM_TEST = 1 veya 2): oyuncuların yüklenmemesini hangi kısmın yaptığını bulmak için",
	}},
	{"3.12.2", "2026-12-24", {
		"ESP'deki 'akış dışı / son konum' yazıları ve işaretleri kaldırıldı",
		"Akış Yardımcısı artık yalnızca yakınındaki son konumlar için yükleme ister (rastgele uzak noktalar yok)",
	}},
	{"3.12.1", "2026-12-23", {
		"Tam tarama: Hatalar durumundaki çalışma süresi hep 0 görünüyordu, düzeldi",
	}},
	{"3.12.0", "2026-12-23", {
		"Yeni 'Görünmeyen' sekmesi: kim neden yüklü değil, Yüklemeyi Zorla, son konuma git/dön, temiz test, Rejoin",
		"'attempt to call a nil value' hataları düzeldi (Hatalar, Harita Raporu, Yakın Oyuncular, Eklentiler)",
		"Riskli 'Kayıp Karakteri Bağla' özelliği kaldırıldı; akış istekleri seyreltildi",
	}},
	{"3.11.9", "2026-12-23", {
		"ESP sekmesi: Yakın Oyuncular - canlı yüklü/yüklenmemiş/görünmez sayacı ve otomatik teşhis kaydı (kim neden kayboldu, hangi özellikler açıktı); kopyalanabilir",
		"Anti-Teleport ve Uçan Oyuncu Uyarısı (tahmin) - isteğe bağlı",
		"Vehicle Fly panelinde araç ağ sahipliği göstergesi (executor destekliyorsa)",
		"Ayarları Sıfırla, Komut Geçmişi, Örnek Eklentiler",
	}},
	{"3.11.8", "2026-12-23", {
		"Araç Bakış Yönü artık Vehicle Fly kapalıyken de çalışır (sadece yönü hizalar, sürüşe karışmaz)",
		"Eklentiler: oyun içi çok satırlı Kod Editörü (yapıştır, ekle, dene). Eski tek satırlı kutu satır sonlarını siliyordu",
		"Araç Tanılama, Oyuncu Hızlı İşlem (Tarama sekmesi), Notları dışa/içe aktar",
	}},
	{"3.11.7", "2026-12-23", {
		"Hatalar sekmesi: Harita Bilgisi - bulunduğun haritanın özet raporu (doğma noktaları, parça sayıları, sınırlar, ana öğeler); kopyala ve dosyaya yaz",
	}},
	{"3.11.6", "2026-12-23", {
		"Akış Yardımcısı: geri dönen ama yüklenmeyen oyuncular için sadece eski konuma değil, etrafına ve 200 stud halkaya da yükleme istiyor; 6 denemeden sonra pes etmiyor",
		"Acil Onarım: kendi çevrene 5 noktada yükleme isteği gönderiyor",
	}},
	{"3.11.5", "2026-12-23", {
		"Anti-Dev Boy hatası: yüklenirken/dağılmışken bir an 'dev' ölçülen oyuncu saydam kalıyor ve geri dönmüyordu. Artık ~2 sn üst üste dev olmalı ve dev olmaktan çıkınca anında geri görünür",
	}},
	{"3.11.4", "2026-12-22", {
		"Dev/Lag avatar gizleme ve Yoksay saydamlığı kaldırıldı (Anti-Dev Boy saydamlaştırması geri duruyor)",
		"Yeni Hatalar sekmesi: canlı hata kaydı (menü/oyun), durum özeti, kopyala, dosyaya yaz, yeniden dene",
		"Yeni ESP sekmesi: tek dokunuşla ESP aç/kapa, kayıp/akış işaretini kapatma, ESP v2",
		"Vücut Anti: yakındaki oyuncular içinden geçer; Görünmezleri Göster: Transparency ile gizlenen oyuncuları sende görünür kılar",
	}},
	{"3.11.3", "2026-12-22", {
		"Eşya.anti: yakında akışla yüklenen oyuncuların parçalarını 'yeni eşya' sanıp görünmez/çarpışmasız yapıyordu - düzeltildi (oyuncu yakınındaki parçalara dokunmaz, yanlışlıkla etkisiz kalanları 1 sn içinde geri verir)",
		"Tehlike sekmesi: Acil Onarım - gizlemeleri geri alır, eksik oyuncular için yükleme ister",
	}},
	{"3.11.2", "2026-12-22", {
		"Kaybolan oyuncular: Lag kalkanı grafik kalitesini en düşüğe çekiyordu (uzaktaki oyuncuları yok ediyordu) - kaldırıldı; gizleme eşikleri yükseltildi",
		"Tehlike sekmesi: Kayıp Oyuncu Teşhisi (kim neden görünmüyor) ve Gizlemeleri Kaldır düğmesi",
		"Vehicle Fly: arabaya binmeden de yakındaki aracı otomatik hedefler; kumanda panelinde hedef adı ve En Yakın Aracı Seç düğmesi",
		"Açılış çubuğu sadeleştirildi; Menü 2 başlık/dock vurguları",
	}},
	{"3.11.1", "2026-12-21", {
		"Açılış çubuğu yenilendi: gerçek aşamalar (modül, arayüz, eklenti, güncelleme), parlayan ilerleme çizgisi, kayarak giriş/çıkış, sürüm ve durum rengi",
		"Araç Kumanda Paneli: Vehicle Fly açıkken ileri/geri/sol/sağ/yukarı/aşağı/dur ve hız düğmeleri (Vehicle sayfasından kapatılır)",
		"Anti-Araç korumaları ve Araç Anti artık Vehicle Fly ile kullandığın aracı etkisiz bırakmaz",
		"Eklentiler: Yapay Zeka Talimatını Kopyala, İzin sorma açma/kapama, İzin Taraması açıklaması",
	}},
	{"3.11.0", "2026-12-21", {
		"Açılış çubuğu: menü, ekranın üstündeki çubuğa dokunana ya da sohbete !open yazana kadar kapalı bekler (Ayar'dan kapatılır)",
		"Sohbet komutları: !open !close !fly 80 !tp ad !hop low !fov 90 ... ve komut çubuğu (!help ile liste)",
		"Güvenli mod: Safe.lua yedek menüsü; Loader.lua ana menü açılmazsa onu otomatik açar (!safe ile elle)",
		"Yeni sekmeler: Sistem (güncelleme denetimi, hata paneli, yedekle/geri yükle), Profiller (profil, şablon, hızlı çubuk), Uyarılar (ses/renk/süre, ölçüm paneli, sohbet zili), Tehlike (saldırı geçmişi, notlar)",
		"Tarama ve Arşiv: oyuncu notu/etiketi (dost, dikkat, şüpheli) ve risk geçmişi grafiği",
		"Yer imleri sunucu bağlantısı ile kaydedilir (SUNUCU düğmesi)",
	}},
	{"3.10.0", "2026-12-21", {
		"Vehicle Fly baştan yazıldı (kuvvet tabanlı, havada sabit durur, yönüne döner); Araç Noclip artık aracın bağlı tüm parçalarını kapsar",
		"Yeni 'Kontrol' sekmesi: yer imleri, FOV, Freecam, Orbit, Karakter Spin, Zıplama Gücü, Anti-Fall, uçuş paneli (düğme boyutu ayarlı), sunucu araçları",
		"Vehicle: en yakın aracı bul / boş araca bin / aracı 180° çevir / düzelt",
		"Yeni 'Eklentiler' sekmesi (Menü 2): listele, aç-kapat, izin, sil, ekle, mağaza",
		"Yeni 'Arşiv' sekmesi: oyuncu > günler > mesajlar; arama ve sadece izlenenler süzgeci",
		"Arkadaşlar: çevrimdışı arkadaşlar da listelenir (aktifler üstte), arama kutusu, Sadece çevrimdışı süzgeci",
		"Kartlar ve sekmeler tema renginde daha belirgin",
	}},
	{"3.9.9", "2026-12-20", {
		"Yeni 'Tarama' sekmesi: sunucudaki herkesi tarar; profil resmi, hesap yaşı, mesafe, yüklü mü, risk tahmini ve ayrıntılı özet; sıralama ve süzgeç",
		"Arkadaş sekmesi: süzgeç, sıralama, takip listesi, hepsini takibe al, zil testi, listeyi kopyala",
		"Kaydedilenler: arama, etiket süzgeci, 'kim ne kadar yazdı', dosyaya aktarma",
		"RGB: 5 renk paleti (gökkuşağı, tema, okyanus, ateş, neon) ve 5 kademe hız",
		"Ayar: menü şeffaflığı ve sekme yazı boyutu",
	}},
	{"3.9.8", "2026-12-20", {
		"Menü 2 artık tek ana menü; Menü 1 sadece Eklenti ve Tuş Atama paneli olarak gizli kaldı (Ayar > Eklenti ve Tuş Atama paneli)",
		"Düzeltme: 3.9.6'da Türkçe harfli tablo anahtarı yüzünden menü hiç açılmıyordu",
		"Vehicle Fly: koltukta otururken yön girişi okunamıyorsa oyunun kontrol modülünden okunur",
		"Araç Anti: VehicleSeat'siz ağır araçlar da algılanır; Çoklu Kayıt penceresindeki bağlantı sızıntısı giderildi",
		"Arkadaş listesi daha yüksek, degrade arka plan daha açık",
	}},
	{"3.9.6", "2026-12-20", {
		"Void v2: akış yarıçapı küçükse çok daha az derine iner; yarıçap dışındaki oyuncular kayıp raporunda 'uzakta, normal' sayılır (mesafe yazılır)",
		"Arkadaşlar: profil resmi, görünen ad + altında @kullanıcı adı, daha sık yenileme, kaydırma düzeltildi, aynı sunucudakiler her zaman 'oyunda'",
		"Takip (Target): arkadaşı TAKİP ET'e al; çevrimiçi/oyuna girdi/sunucuna girdi olunca zil çalar (Takip Zili)",
		"Kaydedilenler: Çoklu Kayıt - 40 oyuncuya kadar seçilen kişilerin sohbeti kaydedilir",
		"Yeni 'Vehicle' sekmesi: Vehicle Fly, Araç Noclip, Araç Spin (max 50000), Bakış Yönü, Düşmesin, Çoklu Araç, Araç Anti (yerel)",
		"Görünüm: degrade arka plan, hareketli kenar ışığı, yaylı açılış animasyonu, Menü 2 alt sekmeleri gruplandı ve seçilen sekmeye kayıyor",
	}},
	{"3.9.5", "2026-12-20", {
		"Void v2 düzeldi: kayıp raporunda void öncesi de yüklü olmayan (uzaktaki) oyuncular artık sorun sayılmaz",
		"Arkadaş paneli yenilendi: kartlar, durum noktası, oyun adı, süre, 'SENİN SUNUCUNDA' rozeti, açılış animasyonu",
		"Düğmelere basma animasyonu (küçülüp geri yaylanır)",
	}},
	{"3.9.4", "2026-12-20", {
		"KÖK HATA bulundu: akış isteği yanlış yerden çağrılıyordu (Workspace yerine Player:RequestStreamAroundAsync olmalıydı), bu yüzden akış yardımcısı hiç çalışmamıştı",
		"Akıştan çıkan oyuncular artık 'şüpheli/hayalet' sayılmaz; ESP v2 ve ışınlanma, yüklü olmayan oyuncunun son konumunu kullanır",
		"Yerel görünmezlik özelliği kaldırıldı",
	}},
	{"3.9.3", "2026-12-20", {
		"Void v2: dünya merkezine (0,y,0) değil, bulunduğun noktanın altına gider; derinlik akış yarıçapına göre ayarlanır (oyuncular yüklü kalır). Eski davranış: Merkez > Void v2 konum = 0",
		"Kayıp oyuncu raporu ayrıntılandı (akış yarıçapı, karakterin Parent durumu, akış isteği hatası) + deneysel yeniden bağlama seçeneği",
		"Kaydedilenler sekmesi: hedef/anahtar kelime (ve istenirse tüm sohbet) mesajları güne göre ayrılır, dosyada saklanır, kopyalanır",
	}},
	{"3.9.2", "2026-12-19", {
		"Işınlanma: bu istemcide yüklü olmayan oyuncuya da gidilir; harita doğma noktaları ve ızgara üzerinden akış taraması yapılır (tekrar basmak iptal eder)",
	}},
	{"3.9.1", "2026-12-19", {
		"Void v2 sonrası herkesin kaybolması: eski bölge void sırasında akışta tutulur, dönüşte kayıp oyuncu teşhisi + otomatik kurtarma",
		"Eşya.anti / Dev-Lag anti: akışla yeniden yüklenen oyuncu parçalarını eşya/ağır sanma hatası düzeltildi",
		"Merkez: Kayıp Oyuncuları Kurtar + Void Sonrası Kayıp Raporu (ayrıntılı rapora da eklenir)",
	}},
	{"3.9", "2026-12-19", {
		"Eşya.anti: yere konan eşya spamı (etrafı kapatma, üstüne koyma) etkisiz + gizli",
		"Dev/Lag Anti ve Ateş Anti: ağır/dev avatar, FPS çökerse otomatik kalkan, ateş/patlama spamı",
		"ESP v2 (Avcı): görünmez ve karakteri olmayanları son konumuyla gösterir; void v2 sonrası kaybolma düzeltildi (Akış Yardımcısı)",
		"Işınlanma doğrulaması: karakter/HRP kontrolü, akış isteği, deneme/zaman aşımı, geri alma tespiti, günlük; ışınlanırken anti'ler susar",
		"Anti-Fling v2: yanında duranı 'kafaya çıktı' sanma hatası düzeltildi",
		"İzleme: karakteri yüklenmeyen oyuncuyu son konumundan izler",
		"Yeni bildirim sistemi: renkli, tekrar sayaçlı, dokununca kapanır, koruma bildirimleri sınırlı",
		"Koruma Merkezi (Merkez sekmesi), otomatik modül kurtarma, ayrıntılı rapor dışa aktarma",
		"Arkadaş sekmesi: çevrimiçi arkadaşlar, hangi oyunda, ne zamandır",
		"Yerel görünmezlik (sadece senin ekranında), RGB 'Her Yer' modu, güncelleme geçmişi",
	}},
	{"3.8", "2026-12-19", {"Şüpheli sekmesi (tahmini exploit tespiti)", "Target sohbeti 150 mesaj + dosyaya kayıt", "ESP: şüpheli nedeni, maks mesafe"}},
	{"3.7", "2026-12-18", {"Anti-Click Fling, Anti-Fling v2, güçlendirilmiş Anti-Fling", "RGB çerçeve/yazı + gölge", "Teşhis sekmesi"}},
	{"3.6", "2026-12-18", {"Açılış ekranı (kale logo, RGB çerçeve)", "Yüklenemeyen modül uyarısı"}},
	{"3.5", "2026-12-18", {"Target (sohbet kaydı + anahtar kelime) ve Parrot sekmeleri"}},
	{"3.4", "2026-12-18", {"Araçlar + Oyun sekmeleri: widget, makro, rota, emote, sunucu atlama, AFK, Remote listesi, eklenti mağazası, ses", "Fly ivmelenme, Menü 2 güzelleştirme"}},
	{"3.3", "2026-12-17", {"5 yeni tema (toplam 10), parçacıklı arka plan", "Yedek yuvaları, 3 yeni hazır eklenti"}},
	{"3.2", "2026-12-17", {"Menü 2 ve Menü 1/2 geçişi", "ESP sistemi, whitelist/yoksay, profiller, bildirim yığını", "Anti-Araç Maks, avatar kopya uyarısı, eklenti API genişlemesi"}},
	{"3.1", "2026-12-17", {"Void v2 ekran butonu, HUD, Anti-Seat Fling", "Eklenti kütüphanesi, paylaşım, izinler"}},
	{"3.0", "2026-12-16", {"Eklenti (+) sekmesi, tuş atama, oyun başına ayar", "İçe/dışa aktarma, mobil arayüz"}},
	{"2.2", "2026-12-14", {"Void v2 eklendi"}},
}
do
	local nl = {"Admin Menü · güncelleme geçmişi (şimdiki sürüm " .. H.VER .. ")", ""}
	for i, c in ipairs(H.CHANGES) do
		local prev = H.CHANGES[i + 1]
		nl[#nl + 1] = ("GÜNCELLEME %s → %s  (%s)"):format(prev and prev[1] or "ilk", c[1], c[2])
		for _, l in ipairs(c[3]) do nl[#nl + 1] = "  • " .. l end
		nl[#nl + 1] = ""
	end
	H.NOTES = table.concat(nl, "\n")
end

-- sayı/yazı kutusu içeren düğme (eklenti API ve Menü 1 için)
function H.boxIn(b, default, width)
	local tb = Instance.new("TextBox")
	tb.AnchorPoint = Vector2.new(1, 0.5)
	tb.Position = UDim2.new(1, -4, 0.5, 0)
	tb.Size = UDim2.new(width or 0.38, 0, 0.78, 0)
	tb.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
	tb.BackgroundTransparency = 0.3
	tb.BorderSizePixel = 0
	tb.ClearTextOnFocus = false
	tb.Text = tostring(default or "")
	tb.TextColor3 = Color3.new(1, 1, 1)
	tb.Font = Enum.Font.GothamBold
	tb.TextSize = 12
	tb.Parent = b
	corner(tb, 6)
	return tb
end

-- Whitelist / Yoksay
function H.toggleWL(p)
	local k = tostring(p.UserId)
	if UI.wl[k] then
		UI.wl[k] = nil
		toastHook(p.Name .. " whitelist'ten çıkarıldı")
	else
		UI.wl[k] = p.Name
		UI.ig[k] = nil
		muted[p.UserId] = nil
		toastHook(p.Name .. " whitelist'e alındı")
	end
	dirty = true
end

function H.applyIgnore(p, on)
	local ch = p.Character
	if not ch then return end
	local h = ch:FindFirstChildOfClass("Humanoid")
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("BasePart") then
			if on and d.CanCollide then
				colOrig[d] = true
				d.CanCollide = false
			end
		end
	end
end

function H.toggleIG(p)
	local k = tostring(p.UserId)
	if UI.ig[k] then
		UI.ig[k] = nil
		muted[p.UserId] = nil
		H.applyIgnore(p, false)
		toastHook(p.Name .. " artık yoksayılmıyor")
	else
		UI.ig[k] = p.Name
		UI.wl[k] = nil
		muted[p.UserId] = true
		toastHook(p.Name .. " yoksayılıyor (gizli, çarpışmasız, sessiz)")
	end
	dirty = true
end

function H.clearIG()
	for _, p in ipairs(Players:GetPlayers()) do
		if H.isIG(p) then muted[p.UserId] = nil H.applyIgnore(p, false) end
	end
	UI.ig = {}
	dirty = true
end

task.spawn(function()
	while alive do
		pcall(function()
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp and H.isIG(p) then
					muted[p.UserId] = true
					H.applyIgnore(p, true)
				end
			end
		end)
		task.wait(0.4)
	end
end)

-- ESP
H.safe("esp", function()
	local ent = {}
	local lines = Instance.new("Frame")
	lines.Name = "_AM_Lines"
	lines.BackgroundTransparency = 1
	lines.Size = UDim2.fromScale(1, 1)
	lines.Parent = gui

	local function color(p)
		if H.isWL(p) then return Color3.fromRGB(80, 220, 120) end
		if H.susHigh and H.susHigh(p) then return Color3.fromRGB(255, 70, 70) end
		local r, g, b = tostring(UI.espcol):match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
		if r then
			return Color3.fromRGB(math.min(255, tonumber(r)), math.min(255, tonumber(g)), math.min(255, tonumber(b)))
		end
		return COL.accent
	end

	local function drop(e, k)
		if e[k] then
			pcall(function() e[k]:Destroy() end)
			e[k] = nil
		end
	end

	local function kill(p)
		local e = ent[p]
		if not e then return end
		-- YALNIZCA ESP'nin kendi oluşturdukları silinir. e.ch oyuncunun karakteridir, ASLA silinmez.
		for _, k in ipairs({"bb", "hl", "box", "line"}) do drop(e, k) end
		ent[p] = nil
	end
	function H.espKill() for p in pairs(ent) do kill(p) end end

	local function step()
		local cam = workspace.CurrentCamera
		local ev = UI.ev
		local mr = root()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then
				local ch = p.Character
				if ch and not ch:IsDescendantOf(workspace) then ch = nil end
				local head = ch and ch:FindFirstChild("Head")
				local pr = ch and ch:FindFirstChild("HumanoidRootPart")
				local picked = H.espSel[p]
				local sus = H.susHigh and H.susHigh(p)
				local want = (S.esp or picked or (S.susesp and sus)) and head and pr and not H.isIG(p)
				if want and CFG.espMax > 0 and mr and not picked and not (S.susesp and sus) and (pr.Position - mr.Position).Magnitude > CFG.espMax then want = false end
				if want and ev.team and not picked and p.Team ~= nil and p.Team == lp.Team then want = false end
				local e = ent[p]
				if not want then
					if e then kill(p) end
				else
					if e and e.ch ~= ch then kill(p) e = nil end
					if not e then
						e = {ch = ch}
						ent[p] = e
					end
					local col = color(p)
					local hu = ch:FindFirstChildOfClass("Humanoid")
					if ev.name or ev.dist or ev.hp then
						if not e.bb then
							local bb = Instance.new("BillboardGui")
							bb.Name = "_AM_ESP_BB"
							bb.AlwaysOnTop = true
							bb.Size = UDim2.fromOffset(200, 22)
							bb.StudsOffset = Vector3.new(0, 3, 0)
							bb.Adornee = head
							bb.Parent = gui
							local t = Instance.new("TextLabel")
							t.BackgroundTransparency = 1
							t.Size = UDim2.fromScale(1, 1)
							t.Font = Enum.Font.GothamBold
							t.TextSize = 12
							t.TextStrokeTransparency = 0.4
							t.Parent = bb
							e.bb, e.txt = bb, t
						end
						local parts = {}
						if ev.name then parts[#parts + 1] = p.DisplayName end
						if ev.sus and H.susTag then
							local tg = H.susTag(p)
							if tg then parts[#parts + 1] = tg end
						end
						if ev.dist and mr then parts[#parts + 1] = math.floor((pr.Position - mr.Position).Magnitude) .. "m" end
						if ev.hp and hu then parts[#parts + 1] = "HP " .. math.floor(hu.Health) end
						e.txt.Text = table.concat(parts, " · ")
						e.txt.TextColor3 = col
					elseif e.bb then
						drop(e, "bb")
						e.txt = nil
					end
					if ev.hl then
						if not e.hl then
							local hl = Instance.new("Highlight")
							hl.Name = "_AM_ESP"
							hl.FillTransparency = 0.75
							hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							hl.Adornee = ch
							hl.Parent = H.fx()
							e.hl = hl
						end
						e.hl.FillColor = col
						e.hl.OutlineColor = col
					else
						drop(e, "hl")
					end
					if ev.box then
						if not e.box then
							local sb = Instance.new("SelectionBox")
							sb.Name = "_AM_ESP_BOX"
							sb.LineThickness = 0.04
							sb.Adornee = ch
							sb.Parent = H.fx()
							e.box = sb
						end
						e.box.Color3 = col
					else
						drop(e, "box")
					end
					if ev.tr and cam then
						if not e.line then
							local ln = Instance.new("Frame")
							ln.AnchorPoint = Vector2.new(0.5, 0.5)
							ln.BorderSizePixel = 0
							ln.Parent = lines
							e.line = ln
						end
						local v, onScreen = cam:WorldToViewportPoint(pr.Position)
						if onScreen and v.Z > 0 then
							local vs = cam.ViewportSize
							local off = lines.AbsolutePosition
							local a = Vector2.new(vs.X / 2, vs.Y) - off
							local b = Vector2.new(v.X, v.Y) - off
							local d = b - a
							e.line.Visible = true
							e.line.BackgroundColor3 = col
							e.line.Size = UDim2.fromOffset(d.Magnitude, 1)
							e.line.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
							e.line.Rotation = math.deg(math.atan2(d.Y, d.X))
						else
							e.line.Visible = false
						end
					else
						drop(e, "line")
					end
				end
			end
		end
		for p in pairs(ent) do
			if not p.Parent then kill(p) end
		end
	end

	bind(RS.RenderStepped, function()
		if S.esp or next(H.espSel) ~= nil then
			local ok, e = pcall(step)
			if not ok and not H.espErr then
				H.espErr = true
				warn("[AdminMenu] ESP hatası: " .. tostring(e))
			end
		elseif next(ent) ~= nil then
			H.espKill()
		end
	end)
	gui.Destroying:Connect(function() pcall(H.espKill) end)
end)

-- Avatar kopya uyarısı
H.safe("avatar", function()
	local notified, scanned = {}, {}
	local function ids(p)
		local ch = p.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not h then return nil, 0 end
		local ok, d = pcall(function() return h:GetAppliedDescription() end)
		if not ok or not d then return nil, 0 end
		local set, n = {}, 0
		local function add(v)
			if type(v) == "number" and v ~= 0 and not set[v] then
				set[v] = true
				n += 1
			end
		end
		pcall(function() for _, a in ipairs(d:GetAccessories(true)) do add(a.AssetId) end end)
		for _, k in ipairs({"Shirt", "Pants", "GraphicTShirt"}) do
			pcall(function() add(d[k]) end)
		end
		return set, n
	end
	local function check(p)
		if p == lp or notified[p.UserId] then return end
		local first = not scanned[p.UserId]
		local mine, mn = ids(lp)
		local theirs = ids(p)
		if not mine or not theirs or mn < 3 then return end
		scanned[p.UserId] = true
		local same = 0
		for k in pairs(mine) do if theirs[k] then same += 1 end end
		local pct = math.floor(same / mn * 100)
		if pct >= 70 then
			notified[p.UserId] = true
			local msg
			if first then
				msg = ("Avatarın benzer bulundu: %s (%%%d)"):format(p.Name, pct)
			else
				msg = ("Avatarını kopyalamış olabilir: %s (%%%d benzer)"):format(p.Name, pct)
			end
			pushLog(msg)
			toastHook(msg)
		end
	end
	task.spawn(function()
		task.wait(6)
		while alive do
			if S.avatarwatch then
				for _, p in ipairs(Players:GetPlayers()) do
					if not alive then break end
					pcall(check, p)
					task.wait(0.3)
				end
			end
			task.wait(20)
		end
	end)
end)

-- Profil yöneticisi
H.PROFKEYS = {"noclip", "speed", "infjump", "zoom", "esp"}
for _, k in ipairs(ANTI) do H.PROFKEYS[#H.PROFKEYS + 1] = k end

function H.profNames()
	local n = {}
	for k, v in pairs(UI.profiles) do if type(v) == "table" then n[#n + 1] = k end end
	table.sort(n)
	return n
end
function H.profSave(name)
	name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then
		local i = 1
		while UI.profiles["Profil " .. i] do i += 1 end
		name = "Profil " .. i
	end
	local t = {}
	for _, k in ipairs(H.PROFKEYS) do if S[k] then t[k] = true end end
	UI.profiles[name] = t
	dirty = true
	toastHook("Profil kaydedildi: " .. name)
	return name
end
function H.profLoad(name)
	local t = UI.profiles[name]
	if type(t) ~= "table" then toastHook("Profil bulunamadı") return end
	for _, k in ipairs(H.PROFKEYS) do
		if T[k] then T[k](t[k] == true) end
	end
	toastHook("Profil yüklendi: " .. name)
end
function H.profDel(name)
	if UI.profiles[name] then
		UI.profiles[name] = nil
		dirty = true
		toastHook("Profil silindi: " .. name)
	end
end

-- Anti-Fling Testi (sadece kendi hızına bakar; Anti-Fling açıkken çalışır)
function H.flingTest()
	local r = root()
	if not r then toastHook("Karakter yok") return end
	if not S.antifling then toastHook("Önce Anti-Fling'i aç") return end
	local before = counts.antifling or 0
	r.AssemblyLinearVelocity = Vector3.new(CFG.flingLin + 60, 0, 0)
	task.delay(0.8, function()
		if (counts.antifling or 0) > before then
			toastHook("Test geçti: Anti-Fling tetiklendi")
		else
			toastHook("Anti-Fling bu testte tetiklenmedi")
		end
	end)
end

-- Saat (sağ üst, sürüklenebilir)
H.safe("saat", function()
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(1, 0)
	f.Position = UDim2.new(1, -8, 0, 6)
	f.Size = UDim2.fromOffset(128, 22)
	f.BackgroundTransparency = 0.35
	f.BorderSizePixel = 0
	f.Active = true
	f.Parent = gui
	corner(f, 8)
	paint(function() f.BackgroundColor3 = COL.bg end)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.GothamMedium
	l.TextSize = 11
	l.Text = ""
	l.Parent = f
	makeDrag(f, f)
	H.clockF = f
	task.spawn(function()
		while alive do
			f.Visible = S.clock
			if S.clock then l.Text = os.date("%m/%d %H:%M:%S") end
			task.wait(0.5)
		end
	end)
end)

-- Hareketli arka plan + açılış animasyonu
H.safe("anim", function()
	H.bgT = {}
	function H.bgColor(g)
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1):Lerp(COL.accent, 0.55))
	end
	function H.bgText()
		return "Arka plan: " .. ({[0] = "Yok", "Düz", "Hareketli", "Hareketli+Parçacık"})[UI.bgmode or 0]
	end
	function H.bgApply()
		local m = UI.bgmode or 0
		for _, t in ipairs(H.bgT) do
			t.g.Enabled = (m >= 2)
			if t.hz then t.f.Visible = m > 0 end
		end
	end
	function H.bgAdd(frame, hideAtZero)
		local g = Instance.new("UIGradient")
		g.Name = "_AM_BG"
		g.Parent = frame
		H.bgColor(g)
		H.bgT[#H.bgT + 1] = {f = frame, g = g, hz = hideAtZero}
		H.bgApply()
	end
	paint(function() for _, t in ipairs(H.bgT) do H.bgColor(t.g) end end)
	bind(RS.Heartbeat, function()
		if (UI.bgmode or 0) >= 2 then
			local a = (os.clock() * 25) % 360
			for _, t in ipairs(H.bgT) do t.g.Rotation = a end
		end
	end)
	H.bgAdd(main, false)

	function H.popIn(f)
		H.sfx("open")
		if UI.noanim then return end
		local sc = f:FindFirstChild("_AM_SC")
		if not sc then
			sc = Instance.new("UIScale")
			sc.Name = "_AM_SC"
			sc.Parent = f
		end
		local goal = f:GetAttribute("AMScale") or 1
		sc.Scale = goal * 0.7
		H.TW:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = goal}):Play()
	end
end)

-- Parçacıklar (arka plan modu 3)
H.safe("parcacik", function()
	H.partT = {}
	function H.partAdd(frame)
		local c = Instance.new("Frame")
		c.Name = "_AM_P"
		c.BackgroundTransparency = 1
		c.Size = UDim2.fromScale(1, 1)
		c.ClipsDescendants = true
		c.ZIndex = 0
		c.Active = false
		c.Visible = false
		c.Parent = frame
		local dots = {}
		for i = 1, 16 do
			local d = Instance.new("Frame")
			local s = math.random(3, 7)
			d.Size = UDim2.fromOffset(s, s)
			d.BorderSizePixel = 0
			d.BackgroundTransparency = 0.6
			d.BackgroundColor3 = COL.accent
			d.ZIndex = 0
			d.Parent = c
			corner(d, 4)
			dots[#dots + 1] = {f = d, x = math.random(), y = math.random(), v = 0.02 + math.random() * 0.04, w = math.random() * 6}
		end
		H.partT[#H.partT + 1] = {c = c, dots = dots}
	end
	paint(function()
		for _, t in ipairs(H.partT) do
			for _, d in ipairs(t.dots) do d.f.BackgroundColor3 = COL.accent end
		end
	end)
	bind(RS.Heartbeat, function(dt)
		local on = UI.bgmode == 3
		for _, t in ipairs(H.partT) do
			t.c.Visible = on
			if on then
				for _, d in ipairs(t.dots) do
					d.y = d.y - d.v * dt
					if d.y < -0.05 then
						d.y = 1.05
						d.x = math.random()
					end
					d.w = d.w + dt
					d.f.Position = UDim2.fromScale(d.x + math.sin(d.w) * 0.01, d.y)
				end
			end
		end
	end)
	H.partAdd(main)
end)

-- Bildirim yığını
H.safe("bildirim", function()
	local st = Instance.new("Frame")
	st.Name = "_AM_Toasts"
	st.BackgroundTransparency = 1
	st.AnchorPoint = Vector2.new(0.5, 0)
	st.Position = UDim2.new(0.5, 0, 0, 36)
	st.Size = UDim2.fromOffset(300, 160)
	st.ZIndex = 20
	st.Parent = gui
	local ll = Instance.new("UIListLayout")
	ll.Padding = UDim.new(0, 4)
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ll.Parent = st
	local n = 0
	local live, order, lastFlagT = {}, {}, 0
	local KC = {
		info = Color3.fromRGB(90, 160, 255), ok = Color3.fromRGB(80, 220, 120),
		warn = Color3.fromRGB(255, 190, 60), bad = Color3.fromRGB(255, 80, 80),
	}
	local function classify(m)
		local l = tostring(m):lower()
		if l:find("başarısız") or l:find("hata") or l:find("yüklenemedi") or l:find("bulunamadı") or l:find("reddet") then return "bad" end
		if l:find("engellendi") or l:find("şüphe") or l:find("uyarı") or l:find("muhtemel") or l:find("geri alındı") or l:find("lag") or l:find("durduruldu") then return "warn" end
		if l:find("kopyalandı") or l:find("ışınlandı") or l:find("kaydedildi") or l:find("geri getirildi") or l:find("çevrimiçi") then return "ok" end
		return "info"
	end
	H.classify = classify
	local TITLE = {info = "Bilgi", ok = "Tamam", warn = "Uyarı", bad = "Hata"}
	local MARK = {info = "i", ok = "+", warn = "!", bad = "x"}
	function H.toastPlace()
		local m = UI.npos or 1
		local ax, x, ay, y = 0.5, UDim.new(0.5, 0), 0, UDim.new(0, 36)
		if m == 2 then ax, x = 1, UDim.new(1, -8)
		elseif m == 3 then ax, x, ay, y = 1, UDim.new(1, -8), 1, UDim.new(1, -90) end
		st.AnchorPoint = Vector2.new(ax, ay)
		st.Position = UDim2.new(x, y)
		ll.VerticalAlignment = m == 3 and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top
	end
	st.Size = UDim2.fromOffset(290, 300)
	H.toastPlace()
	local function tween(obj, time, goal, style)
		H.TW:Create(obj, TweenInfo.new(UI.noanim and 0 or time, style or Enum.EasingStyle.Quad), goal):Play()
	end
	local function dropToast(e)
		if e.dead then return end
		e.dead = true
		if live[e.msg] == e then live[e.msg] = nil end
		for i, o in ipairs(order) do if o == e then table.remove(order, i) break end end
		if e.wrap.Parent then
			tween(e.card, 0.22, {Position = UDim2.new(1.4, 0, 0, 0)})
			task.delay(UI.noanim and 0 or 0.24, function() if e.wrap.Parent then e.wrap:Destroy() end end)
		end
	end
	local function arm(e, dur)
		e.tok += 1
		local my = e.tok
		e.bar.Size = UDim2.new(1, 0, 0, 3)
		H.TW:Create(e.bar, TweenInfo.new(dur, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 0, 3)}):Play()
		task.delay(dur, function() if e.tok == my then dropToast(e) end end)
	end
	local function lab(parent, order_, size, bold, color)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.LayoutOrder = order_
		l.Size = UDim2.new(1, 0, 0, size + 3)
		l.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
		l.TextSize = size
		l.TextColor3 = color
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.ZIndex = 21
		l.Parent = parent
		return l
	end
	toastHook = function(msg, src)
		local icon, action = H.nextIcon, H.nextAction
		H.nextIcon, H.nextAction = nil, nil
		if not S.toast then return end
		msg = tostring(msg)
		local now = os.clock()
		if src == "flag" then
			if now - lastFlagT < 1 then return end -- koruma bildirimleri en fazla saniyede 1
			lastFlagT = now
		end
		local dur = math.clamp(1.8 + #msg * 0.035, 2.4, 6)
		if icon then dur = math.max(dur, 5) end
		do local od = H.alertDur and H.alertDur(classify(msg)) if od then dur = od end end
		local ex = live[msg]
		if ex and not ex.dead then -- aynı bildirim: sayaç artır, süreyi yenile
			ex.cnt += 1
			ex.text.Text = msg .. "  x" .. ex.cnt
			arm(ex, dur)
			return
		end
		n += 1
		while #order >= 4 do dropToast(order[1]) end
		local kind = classify(msg)
		local col = (H.alertColor and H.alertColor(kind)) or KC[kind]
		local wrap = Instance.new("Frame")
		wrap.BackgroundTransparency = 1
		wrap.LayoutOrder = n
		wrap.Size = UDim2.new(1, 0, 0, 0)
		wrap.AutomaticSize = Enum.AutomaticSize.Y
		wrap.Parent = st
		local card = Instance.new("TextButton")
		card.Text = ""
		card.AutoButtonColor = false
		card.BackgroundColor3 = COL.bg
		card.BackgroundTransparency = 0.06
		card.Size = UDim2.new(1, 0, 0, 0)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.Position = UDim2.new(1.4, 0, 0, 0)
		card.ZIndex = 20
		card.Parent = wrap
		corner(card, 12)
		local stroke = Instance.new("UIStroke")
		stroke.Color = col
		stroke.Thickness = 1.4
		stroke.Transparency = 0.25
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = card
		local pic = Instance.new("ImageLabel")
		pic.Position = UDim2.fromOffset(8, 9)
		pic.Size = UDim2.fromOffset(34, 34)
		pic.BackgroundColor3 = col
		pic.BorderSizePixel = 0
		pic.ZIndex = 21
		pic.Parent = card
		corner(pic, 17)
		if icon then
			pic.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(icon) .. "&w=48&h=48"
		else
			local m = lab(pic, 0, 17, true, Color3.new(1, 1, 1))
			m.Size = UDim2.fromScale(1, 1)
			m.TextXAlignment = Enum.TextXAlignment.Center
			m.Text = MARK[kind]
		end
		local body = Instance.new("Frame")
		body.BackgroundTransparency = 1
		body.Position = UDim2.fromOffset(50, 0)
		body.Size = UDim2.new(1, -60, 0, 0)
		body.AutomaticSize = Enum.AutomaticSize.Y
		body.ZIndex = 21
		body.Parent = card
		local bl = Instance.new("UIListLayout")
		bl.SortOrder = Enum.SortOrder.LayoutOrder
		bl.Padding = UDim.new(0, 2)
		bl.Parent = body
		local pd = Instance.new("UIPadding")
		pd.PaddingTop, pd.PaddingBottom = UDim.new(0, 7), UDim.new(0, 8)
		pd.Parent = body
		lab(body, 1, 11, true, col).Text = (icon and "Arkadaş" or TITLE[kind]) .. "  ·  " .. os.date("%H:%M")
		local text = lab(body, 2, 13, false, Color3.new(1, 1, 1))
		text.Size = UDim2.new(1, 0, 0, 0)
		text.AutomaticSize = Enum.AutomaticSize.Y
		text.TextWrapped = true
		text.Text = msg
		local bar = Instance.new("Frame")
		bar.LayoutOrder = 3
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = col
		bar.ZIndex = 21
		bar.Parent = body
		corner(bar, 2)
		local e = {wrap = wrap, card = card, text = text, bar = bar, msg = msg, cnt = 1, tok = 0}
		live[msg] = e
		order[#order + 1] = e
		bind(card.Activated, function() if action then pcall(action) end dropToast(e) end)
		tween(card, 0.3, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Back)
		arm(e, dur)
	end
end)

-- Oyuncu satırlarında mesafe + durum (WL / yoksay)
task.spawn(function()
	while alive do
		pcall(function()
			local r = root()
			for p, e in pairs(plRows) do
				if e.lbl and p.Parent then
					local pr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					local d = (pr and r) and (" · " .. math.floor((pr.Position - r.Position).Magnitude) .. "m") or ""
					local tag = H.isWL(p) and " [WL]" or (H.isIG(p) and " [YOK]" or "")
					e.lbl.Text = p.Name .. d .. tag
				end
			end
		end)
		task.wait(0.6)
	end
end)

-- Anahtarlar (Menü 1)
tog(P2, "Anti-Araç Maks (ağır araç)", "anticarmax", function(on) if not on then restoreCars() end end)
tog(P3, "ESP (tüm oyuncular)", "esp")
tog(P3, "Avatar Kopya Uyarısı", "avatarwatch")
tog(P3, "Saat (sağ üst)", "clock")

-- Yedek yuvaları (tüm oyunlarda ortak dosya: bir oyunda al, başka oyunda geri yükle)
H.bslot = 1
function H.backup(slot)
	local d = H.collect()
	d.plugins = H.pluginList and H.pluginList() or {}
	local ok = H.write("AdminMenu_rip_backup_" .. slot .. ".json", "AM_Backup_" .. slot, d)
	toastHook(ok and ("Yedek " .. slot .. " alındı") or "Yedek alınamadı")
end
function H.restore(slot)
	local d = H.read("AdminMenu_rip_backup_" .. slot .. ".json", "AM_Backup_" .. slot)
	if not d then toastHook("Yedek " .. slot .. " bulunamadı") return end
	local ok, json = pcall(HttpService.JSONEncode, HttpService, d)
	if ok then H.importJson(json) end
end

-- Menü 1 · Ayar sayfasına yeni düğmeler
section(P5, "v3.2")
do
	local profCur
	local profBtn, nameBtn, nameBox
	local function profText() return "Profil: " .. tostring(profCur or "-") end
	local function pickFirst()
		local n = H.profNames()
		if not profCur or not UI.profiles[profCur] then profCur = n[1] end
	end
	pickFirst()
	profBtn = btn(P5, profText(), function(b)
		local n = H.profNames()
		if #n == 0 then profCur = nil else
			local idx = 0
			for i, v in ipairs(n) do if v == profCur then idx = i end end
			profCur = n[(idx % #n) + 1]
		end
		b.Text = profText()
	end, "profil sec")
	nameBtn = btn(P5, "Profil adı:", nil, "profil adi")
	nameBox = H.boxIn(nameBtn, "", 0.5)
	nameBox.PlaceholderText = "isim yaz"
	btn(P5, "Profili Yükle", function() if profCur then H.profLoad(profCur) end end, "profil yukle")
	btn(P5, "Mevcut Ayarı Kaydet", function()
		profCur = H.profSave(nameBox.Text ~= "" and nameBox.Text or profCur)
		profBtn.Text = profText()
	end, "profil kaydet")
	btn(P5, "Profili Sil", function()
		if profCur then H.profDel(profCur) end
		profCur = nil
		pickFirst()
		profBtn.Text = profText()
	end, "profil sil")
end
btn(P5, "Yedek Yuvası: 1", function(b)
	H.bslot = (H.bslot % 3) + 1
	b.Text = "Yedek Yuvası: " .. H.bslot
end, "yedek yuva")
btn(P5, "Yedeğe Kaydet", function() H.backup(H.bslot) end, "yedek kaydet")
btn(P5, "Yedekten Geri Yükle", function() H.restore(H.bslot) end, "yedek geri yukle")
btn(P5, H.bgText(), function(b)
	UI.bgmode = ((UI.bgmode or 0) + 1) % 4
	H.bgApply()
	b.Text = H.bgText()
	dirty = true
end, "arka plan hareketli")
btn(P5, "Animasyonlar: " .. (UI.noanim and "KAPALI" or "AÇIK"), function(b)
	UI.noanim = (not UI.noanim) or nil
	b.Text = "Animasyonlar: " .. (UI.noanim and "KAPALI" or "AÇIK")
	dirty = true
end, "animasyon")
btn(P5, "Yenilikler", function() H.showNotes() end, "yenilikler surum notlari")
btn(P5, H.splashText(), function(b)
	UI.splashmode = ((UI.splashmode or 0) + 1) % 3
	b.Text = H.splashText()
	dirty = true
end, "acilis ekrani")
btn(P5, "Açılışı Önizle", function() H.splashShow(true) end, "acilis onizle")
btn(P5, "Anti-Fling Testi", function() H.flingTest() end, "anti fling test")
for _, m in ipairs({{"name", "ESP İsim"}, {"dist", "ESP Mesafe"}, {"hp", "ESP Can"}, {"hl", "ESP Vurgu"},
	{"box", "ESP Kutu"}, {"tr", "ESP Çizgi"}, {"team", "ESP Takım Kontrolü"}, {"sus", "ESP Şüphe Nedeni"}}) do
	local function t() return m[2] .. ": " .. (UI.ev[m[1]] and "AÇIK" or "KAPALI") end
	btn(P5, t(), function(b)
		UI.ev[m[1]] = not UI.ev[m[1]]
		b.Text = t()
		dirty = true
	end, m[2])
end
do
	local PRE = {{"Tema", ""}, {"Kırmızı", "255,60,60"}, {"Mavi", "60,140,255"}, {"Sarı", "255,210,60"}, {"Beyaz", "255,255,255"}}
	local ci = 1
	for i, c in ipairs(PRE) do if c[2] == UI.espcol then ci = i end end
	btn(P5, "ESP Rengi: " .. PRE[ci][1], function(b)
		ci = (ci % #PRE) + 1
		UI.espcol = PRE[ci][2]
		b.Text = "ESP Rengi: " .. PRE[ci][1]
		dirty = true
	end, "esp renk")
end
btn(P5, "Whitelist'i Temizle", function() UI.wl = {} dirty = true toastHook("Whitelist temizlendi") end, "whitelist temizle")
btn(P5, "Yoksayılanları Temizle", function() H.clearIG() toastHook("Yoksay listesi temizlendi") end, "yoksay ignore temizle")

-- Oyuncu sayfası (Menü 1): kısa bilgi

------------------------------------------------------------
-- v3.4 ARAÇLAR: widget, makro, rota, emote, sunucu, denetleyici, sohbet, mağaza, ses
------------------------------------------------------------
H.dyn, H.stats, H.boxRef, H.graphs = {}, {}, {}, {}
H.INFO2 = {
	glide = {"Süzül", "Düşerken yavaş in"},
	afkmode = {"AFK Modu", "Yürüyüp zıplayarak atılmayı önler"},
	inspect = {"Canlı Denetleyici", "Baktığın parçanın bilgisi"},
	kwalert = {"Anahtar Kelime Uyarısı", "Adın yazılınca bildir"},
	chatfilter = {"Sohbet Filtresi", "Yasaklı kelimeleri gizle"},
	friendnote = {"Arkadaş Bildirimi", "Arkadaş girince/çıkınca haber ver"},
	sfx = {"Ses Efektleri", "Açılış, kapanış ve bildirim sesi"},
	susesp = {"Şüpheli ESP", "Şüphelileri kırmızı ve nedenle işaretle"},
	susalert = {"Şüpheli Uyarısı", "Biri yüksek şüpheye çıkınca bildir"},
	esyaanti = {"Eşya.anti", "Yere konan eşya spamını etkisiz bırak"},
	esyahide = {"Eşyaları Gizle", "Eşya.anti engellediklerini ekranından da sil"},
	devlaganti = {"Dev/Lag Anti", "Ağır ve dev avatarları gizle, FPS düşerse kalkan aç"},
	atesanti = {"Ateş Anti", "Ateş, duman ve patlama spamını kapat"},
	esp2 = {"ESP v2 (Avcı)", "Görünmez ve karakteri olmayanları avla"},
	streamassist = {"Akış Yardımcısı", "Kaybolan oyuncuları son konumdan yeniden yükle"},
	friendon = {"Arkadaş Bildirimi", "Arkadaşın çevrimiçi olunca veya oyuna girince haber ver"},
	saveall = {"Tüm Sohbeti Kaydet", "Sohbetteki bütün mesajları Kaydedilenler'e yaz"},
	vfly = {"Vehicle Fly", "Aracı (içinde ya da dışında) uçurarak kontrol et"},
	vnoclip = {"Araç Noclip", "Sürdüğün araç duvarlardan geçsin"},
	vspin = {"Araç Spin", "Aracı döndür (yakında oyuncu varsa durur)"},
	vaim = {"Araç Bakış Yönü", "Araç baktığın yöne baksın"},
	vhold = {"Araç Düşmesin", "Araç havada aşağı düşmesin"},
	vmulti = {"Çoklu Araç", "Sürdüğün birden fazla aracı birlikte kontrol et"},
	vanti = {"Araç Anti (yerel)", "Yakındaki gemi/arabaların içinden sadece sen geçersin"},
	cspin = {"Karakter Spin", "Karakterini döndür (yakında oyuncu varsa durur)"},
	orbit = {"Orbit", "Seçili oyuncunun etrafında dön"},
	jpset = {"Zıplama Gücü Ayarı", "Zıplama gücünü ayarladığın değere sabitle"},
	antifall = {"Anti-Fall", "Düşüş hızını sınırla, ağır düşmeyi engelle"},
	fovset = {"FOV Ayarı", "Görüş alanını ayarladığın değere sabitle"},
	freecam = {"Freecam", "Karakter sabit, kamera serbest uçar"},
	flypanel = {"Uçuş Paneli", "Fly/Vehicle Fly/Freecam sırasında ekranda yukarı-aşağı düğmeleri"},
	friendbell = {"Takip Zili", "Takip ettiğin arkadaş aktif olunca zil çal"},
	antifling2 = {"Anti-Fling v2", "Kafaya çıkan / kıyafetle fling yapanı durdur"},
	anticlickfling = {"Anti-Click Fling", "Yanıma ışınlanıp fling yapanı durdur"},
}
H.ONCH = {}

H.safe("araclar", function()
	local function toast(m) toastHook(m) end
	local function trim(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end
	if type(UI.widgets) ~= "table" then UI.widgets = {} end
	if type(UI.wpos) ~= "table" then UI.wpos = {} end
	if type(UI.macros) ~= "table" then UI.macros = {} end
	if type(UI.route) ~= "table" then UI.route = {} end
	if type(UI.kw) ~= "string" then UI.kw = "" end
	if type(UI.bw) ~= "string" then UI.bw = "" end
	if type(UI.tkw) ~= "string" then UI.tkw = "" end
	if type(UI.store) ~= "string" or UI.store == "" then UI.store = H.STORE_URL end
	if type(UI.spkey) ~= "string" then UI.spkey = "G" end

	function H.fmtTime(s)
		s = math.floor(s)
		return ("%d sa %02d dk %02d sn"):format(s // 3600, s % 3600 // 60, s % 60)
	end

	--------------------------------------------------------
	-- Ses efektleri
	--------------------------------------------------------
	do
		local SS = game:GetService("SoundService")
		local IDS = {open = "rbxasset://sounds/snap.mp3", close = "rbxasset://sounds/snap.mp3", note = "rbxasset://sounds/electronicpingshort.wav"}
		function H.sfx(kind)
			if not S.sfx then return end
			pcall(function()
				local s = Instance.new("Sound")
				s.SoundId = IDS[kind] or IDS.note
				s.Volume = 0.35
				s.PlaybackSpeed = (kind == "close") and 0.8 or 1
				s.Parent = SS
				s:Play()
				task.delay(3, function() if s.Parent then s:Destroy() end end)
			end)
		end
	end

	--------------------------------------------------------
	-- Hız modları, süzülme
	--------------------------------------------------------
	H.smode = 1
	function H.speedText() return "Hız Modu: " .. ({"Yürü", "Koş", "Hızlı"})[H.smode] end
	function H.cycleSpeed()
		H.smode = (H.smode % 3) + 1
		if H.smode == 1 then
			T.speed(false)
		else
			CFG.walkSpeed = (H.smode == 2) and CFG.runSpeed or CFG.sprintSpeed
			T.speed(true)
		end
		for _, fn in ipairs(H.stepRef) do pcall(fn) end
		dirty = true
		toast(H.speedText())
		return H.speedText()
	end
	bind(UIS.InputBegan, function(i, gp)
		if gp then return end
		if i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode.Name == UI.spkey then H.cycleSpeed() end
	end)
	bind(RS.Heartbeat, function()
		if not S.glide then return end
		local r, h = root(), hum()
		if r and h and h.FloorMaterial == Enum.Material.Air then
			local v = r.AssemblyLinearVelocity
			if v.Y < -CFG.glideFall then r.AssemblyLinearVelocity = Vector3.new(v.X, -CFG.glideFall, v.Z) end
		end
	end)

	--------------------------------------------------------
	-- Rota
	--------------------------------------------------------
	H.routeRun = false
	function H.routeAdd()
		local r = root()
		if not r then toast("Karakter yok") return end
		local p = r.Position
		UI.route[#UI.route + 1] = {math.floor(p.X * 10) / 10, math.floor(p.Y * 10) / 10, math.floor(p.Z * 10) / 10}
		dirty = true
		toast("Rota noktası #" .. #UI.route)
	end
	function H.routeUndo() table.remove(UI.route) dirty = true toast("Son nokta silindi") end
	function H.routeClear() UI.route = {} dirty = true toast("Rota temizlendi") end
	function H.routeToggle()
		if H.routeRun then
			H.routeRun = false
			H.routeTok = (H.routeTok or 0) + 1
			toast("Rota durduruldu")
			return
		end
		if #UI.route == 0 then toast("Rota boş: önce nokta ekle") return end
		H.routeRun = true
		H.routeTok = (H.routeTok or 0) + 1
		local my = H.routeTok
		task.spawn(function()
			repeat
				for _, p in ipairs(UI.route) do
					if H.routeTok ~= my or not alive then break end
					local r, h = root(), hum()
					if not r or not h then break end
					local v = Vector3.new(p[1], p[2], p[3])
					if UI.routetp then
						tpGrace = 1
						r.AssemblyLinearVelocity = Vector3.zero
						r.CFrame = CFrame.new(v + Vector3.new(0, 3, 0))
						task.wait(0.6)
					else
						h:MoveTo(v)
						local t0 = os.clock()
						while H.routeTok == my and alive and (r.Position - v).Magnitude > 4 and os.clock() - t0 < 10 do
							task.wait(0.1)
						end
					end
				end
				task.wait(0.2)
			until H.routeTok ~= my or not UI.routeloop or not alive
			if H.routeTok == my then
				H.routeRun = false
				toast("Rota bitti")
			end
		end)
	end

	--------------------------------------------------------
	-- Emote / animasyon
	--------------------------------------------------------
	H.EMOTES = {"wave", "point", "dance", "dance2", "dance3", "laugh", "cheer"}
	H.emi = 1
	function H.emoteText() return "Emote: " .. H.EMOTES[H.emi] end
	function H.playEmote(name)
		local h = hum()
		if not h then toast("Karakter yok") return end
		local ok, res = pcall(function() return h:PlayEmote(name or H.EMOTES[H.emi]) end)
		if not ok or res == false then toast("Emote oynatılamadı (bu avatarda olmayabilir)") end
	end
	function H.stopAnims()
		local h = hum()
		local an = h and h:FindFirstChildOfClass("Animator")
		if an then
			for _, t in ipairs(an:GetPlayingAnimationTracks()) do pcall(function() t:Stop() end) end
		end
	end
	function H.playAnim(id)
		local n = tonumber(tostring(id):match("%d+"))
		if not n then toast("Geçerli bir animasyon ID'si yaz") return end
		local h = hum()
		local an = h and h:FindFirstChildOfClass("Animator")
		if not an then toast("Karakter yok") return end
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. n
		local ok, tr = pcall(function() return an:LoadAnimation(a) end)
		if ok and tr then
			tr.Looped = true
			tr:Play()
		else
			toast("Animasyon yüklenemedi")
		end
	end

	--------------------------------------------------------
	-- Sunucu atlama, AFK, oyun bilgisi
	--------------------------------------------------------
	function H.hop(mode)
		if H.hopping then return end
		H.hopping = true
		toast("Sunucu aranıyor…")
		task.spawn(function()
			local ok, res = pcall(function()
				local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100"):format(game.PlaceId, mode == "high" and "Desc" or "Asc")
				local data = HttpService:JSONDecode(game:HttpGet(url))
				local pick
				for _, s in ipairs(data.data or {}) do
					if s.id ~= game.JobId and s.playing and s.maxPlayers and s.playing < s.maxPlayers - 1 and (mode == "high" or s.playing >= 1) then
						pick = s
						break
					end
				end
				if not pick then error("uygun sunucu yok") end
				TS:TeleportToPlaceInstance(game.PlaceId, pick.id, lp)
				return pick.playing
			end)
			H.hopping = false
			if ok then toast("Sunucuya geçiliyor (" .. tostring(res) .. " oyuncu)") else toast("Sunucu atlama başarısız: " .. tostring(res)) end
		end)
	end

	H.afkStart = 0
	function H.afkText()
		if H.afkStart == 0 then return "kapalı" end
		local s = math.floor(os.clock() - H.afkStart)
		return ("%d dk %02d sn"):format(s // 60, s % 60)
	end
	H.ONCH.afkmode = function(on) H.afkStart = on and os.clock() or 0 H.afkNote = nil end
	task.spawn(function()
		local nextMove = 0
		while alive do
			if S.afkmode then
				local now = os.clock()
				if H.afkStart == 0 then H.afkStart = now end
				H.afkNote = H.afkNote or (now + math.max(1, CFG.afkEvery) * 60)
				local h, r = hum(), root()
				if h and r and now >= nextMove then
					nextMove = now + 18 + math.random() * 8
					pcall(function()
						h:MoveTo(r.Position + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit * 5)
						h.Jump = true
					end)
				end
				if now >= H.afkNote then
					H.afkNote = now + math.max(1, CFG.afkEvery) * 60
					toast("AFK süresi: " .. H.afkText())
				end
			end
			task.wait(1)
		end
	end)

	H.pingH = {}
	task.spawn(function()
		while alive do
			H.pingH[#H.pingH + 1] = math.floor(lp:GetNetworkPing() * 1000)
			if #H.pingH > 40 then table.remove(H.pingH, 1) end
			task.wait(1)
		end
	end)
	function H.spark()
		local lv = " .:-=+*#%@"
		local mx = 1
		for _, v in ipairs(H.pingH) do mx = math.max(mx, v) end
		local t = {}
		for _, v in ipairs(H.pingH) do
			local i = math.clamp(math.ceil(v / mx * 10), 1, 10)
			t[#t + 1] = lv:sub(i, i)
		end
		return table.concat(t)
	end
	function H.gameInfo()
		return ("PlaceId: %d\nJobId: %s\nSunucu yaşı: %s\nOyuncu: %d/%d\nPing: %d ms\nPing geçmişi: [%s]"):format(
			game.PlaceId, game.JobId ~= "" and game.JobId or "(yerel)", H.fmtTime(workspace.DistributedGameTime),
			#Players:GetPlayers(), Players.MaxPlayers, H.pingH[#H.pingH] or 0, H.spark())
	end

	--------------------------------------------------------
	-- Nesne denetleyici + Remote listesi
	--------------------------------------------------------
	function H.aimPart()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local pos = UIS.MouseEnabled and UIS:GetMouseLocation() or (cam.ViewportSize / 2)
		local ray = cam:ViewportPointToRay(pos.X, pos.Y)
		local ps = RaycastParams.new()
		ps.FilterType = Enum.RaycastFilterType.Exclude
		ps.FilterDescendantsInstances = lp.Character and {lp.Character, gui} or {gui}
		local res = workspace:Raycast(ray.Origin, ray.Direction * 1000, ps)
		return res and res.Instance
	end
	function H.inspectText(p)
		local owner = "-"
		pcall(function()
			local o = p:GetNetworkOwner()
			owner = o and o.Name or "sunucu"
		end)
		return ("%s (%s)\nYol: %s\nBoyut: %.1f x %.1f x %.1f\nKütle: %.1f (grup %.1f)\nHız: %d\nAnchored: %s · CanCollide: %s\nMalzeme: %s · Ağ sahibi: %s"):format(
			p.Name, p.ClassName, p:GetFullName(), p.Size.X, p.Size.Y, p.Size.Z, p.Mass, p.AssemblyMass,
			math.floor(p.AssemblyLinearVelocity.Magnitude), tostring(p.Anchored), tostring(p.CanCollide), p.Material.Name, owner)
	end
	function H.inspectAim()
		local p = H.aimPart()
		if not p then toast("Nişanda parça yok") return end
		showInfo(H.inspectText(p), p:GetFullName())
	end
	do
		local f = Instance.new("Frame")
		f.Position = UDim2.new(0, 8, 0, 40)
		f.Size = UDim2.fromOffset(280, 92)
		f.BackgroundTransparency = 0.3
		f.BorderSizePixel = 0
		f.Visible = false
		f.Active = true
		f.Parent = gui
		corner(f, 8)
		paint(function() f.BackgroundColor3 = COL.bg end)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(6, 2)
		l.Size = UDim2.new(1, -12, 1, -4)
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Font = Enum.Font.Gotham
		l.TextSize = 11
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextYAlignment = Enum.TextYAlignment.Top
		l.TextWrapped = true
		l.Text = ""
		l.Parent = f
		makeDrag(f, f)
		task.spawn(function()
			while alive do
				f.Visible = S.inspect
				if S.inspect then
					local p = H.aimPart()
					l.Text = p and H.inspectText(p) or "Nişanda parça yok"
				end
				task.wait(0.15)
			end
		end)
	end
	function H.listRemotes()
		local out, ne, nf = {}, 0, 0
		for _, root0 in ipairs({game:GetService("ReplicatedStorage"), workspace, game:GetService("ReplicatedFirst")}) do
			for _, d in ipairs(root0:GetDescendants()) do
				local c = d.ClassName
				if c == "RemoteEvent" or c == "UnreliableRemoteEvent" then
					ne += 1
					out[#out + 1] = "[E] " .. d:GetFullName()
				elseif c == "RemoteFunction" then
					nf += 1
					out[#out + 1] = "[F] " .. d:GetFullName()
				end
			end
		end
		local head = ("RemoteEvent: %d · RemoteFunction: %d"):format(ne, nf)
		local full = head .. "\n" .. table.concat(out, "\n")
		local short = {head}
		for i = 1, math.min(#out, 9) do short[#short + 1] = out[i] end
		if #out > 9 then short[#short + 1] = ("... +%d daha (Kopyala ile hepsi)"):format(#out - 9) end
		showInfo(table.concat(short, "\n"), full)
	end

	--------------------------------------------------------
	-- Sohbet: anahtar kelime + filtre, arkadaş bildirimi
	--------------------------------------------------------
	local function words(str)
		local list = {}
		for w in tostring(str):gmatch("[^,]+") do
			w = trim(w)
			if w ~= "" then list[#list + 1] = w:lower() end
		end
		return list
	end
	function H.blockedWord(text)
		if not S.chatfilter then return false end
		local low = tostring(text):lower()
		for _, w in ipairs(words(UI.bw)) do
			if low:find(w, 1, true) then return true end
		end
		return false
	end
	do
		local lastMsg = {}
		local function check(name, text, uid)
			if H.onChat then pcall(H.onChat, name, text, uid) end
			if S.saveall and uid ~= lp.UserId and H.keep then pcall(H.keep, name, text, "sohbet", uid) end
			if not S.kwalert or uid == lp.UserId then return end
			local key = tostring(uid) .. text
			if lastMsg[key] and os.clock() - lastMsg[key] < 1 then return end
			local list = words(UI.kw)
			if #list == 0 then list = {lp.Name:lower(), lp.DisplayName:lower()} end
			local low = text:lower()
			for _, w in ipairs(list) do
				if low:find(w, 1, true) then
					lastMsg[key] = os.clock()
					if H.keep then pcall(H.keep, name, text, "anahtar: " .. w, uid) end
					local msg = name .. ": " .. text:sub(1, 80)
					pushLog("Anahtar kelime [" .. w .. "] " .. msg)
					toast("[" .. w .. "] " .. msg)
					return
				end
			end
		end
		pcall(function()
			bind(TextChatService.MessageReceived, function(m)
				local src = m.TextSource
				if src then check(src.Name, m.Text, src.UserId) end
			end)
		end)
		local function hook(p)
			if p ~= lp then bind(p.Chatted, function(msg) check(p.Name, msg, p.UserId) end) end
		end
		for _, p in ipairs(Players:GetPlayers()) do hook(p) end
		bind(Players.PlayerAdded, hook)
	end
	do
		local function fr(p, joined)
			if not S.friendnote or p == lp then return end
			local ok, is = pcall(function() return lp:IsFriendsWith(p.UserId) end)
			if ok and is then
				local msg = (joined and "Arkadaşın geldi: " or "Arkadaşın ayrıldı: ") .. p.Name
				pushLog(msg)
				toast(msg)
			end
		end
		bind(Players.PlayerAdded, function(p) task.spawn(fr, p, true) end)
		bind(Players.PlayerRemoving, function(p) task.spawn(fr, p, false) end)
	end

	--------------------------------------------------------
	-- Eklenti mağazası (GitHub'daki index.json)
	--------------------------------------------------------
	H.storeList, H.storeIdx = {}, 0
	function H.storeText()
		local e = H.storeList[H.storeIdx]
		return e and ("Seçili: " .. e.name .. (e.ver and (" v" .. e.ver) or "")) or "Mağaza: önce yenile"
	end
	function H.storeRefresh()
		toast("Mağaza yenileniyor…")
		task.spawn(function()
			local ok, res = pcall(function() return HttpService:JSONDecode(game:HttpGet(UI.store)) end)
			if not ok or type(res) ~= "table" then toast("Mağaza açılamadı") return end
			H.storeList = {}
			for _, e in ipairs(res) do
				if type(e) == "table" and type(e.name) == "string" and type(e.url) == "string" then H.storeList[#H.storeList + 1] = e end
			end
			H.storeIdx = (#H.storeList > 0) and 1 or 0
			toast(#H.storeList .. " eklenti bulundu")
		end)
	end
	function H.storeCycle()
		if #H.storeList == 0 then return "Mağaza: önce yenile" end
		H.storeIdx = (H.storeIdx % #H.storeList) + 1
		return H.storeText()
	end
	function H.storeInfo()
		local e = H.storeList[H.storeIdx]
		if not e then toast("Önce mağazayı yenile") return end
		showInfo(e.name .. (e.ver and (" v" .. e.ver) or "") .. "\n" .. tostring(e.desc or "") .. (e.note and ("\nSürüm notu: " .. e.note) or "") .. "\nKaynak: " .. e.url)
	end
	function H.storeInstall()
		local e = H.storeList[H.storeIdx]
		if not e then toast("Önce mağazayı yenile") return end
		if e.url:sub(1, 34) ~= "https://raw.githubusercontent.com/" then toast("Güvenlik: sadece raw.githubusercontent.com adresleri") return end
		task.spawn(function()
			local ok, code = pcall(game.HttpGet, game, e.url)
			if not ok or type(code) ~= "string" then toast("İndirilemedi") return end
			if H.libInstall then H.libInstall(e.name, code) else toast("Eklenti sistemi hazır değil") end
		end)
	end

	--------------------------------------------------------
	-- Eylemler, widget'lar, makrolar
	--------------------------------------------------------
	H.ACT, H.ACTL = {}, {}
	local function addAct(id, name, fn) H.ACT[id] = {name, fn} H.ACTL[#H.ACTL + 1] = id end
	addAct("void", "Void", function() voidGo(true, "Kısayol: void") end)
	addAct("void2", "Void v2", function() H.voidV2() end)
	addAct("counter", "Counter", function() counterStart() end)
	addAct("back", "Geri Dön", function() voidBack() end)
	addAct("rejoin", "Rejoin", function() pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) end)
	addAct("hoplow", "Boş Sunucu", function() H.hop("low") end)
	addAct("hophigh", "Dolu Sunucu", function() H.hop("high") end)
	addAct("speedmode", "Hız Modu", function() H.cycleSpeed() end)
	addAct("route", "Rota", function() H.routeToggle() end)
	addAct("emote", "Emote", function() H.playEmote() end)
	addAct("inspect", "Denetle", function() H.inspectAim() end)
	for k, nm in pairs({fly = "Fly", noclip = "Noclip", speed = "Hız", infjump = "Zıplama", glide = "Süzül", antifling = "Anti-Fling", antivoid = "Anti-Void", antibang = "Anti-Bang", esp = "ESP", afkmode = "AFK"}) do
		addAct("t:" .. k, nm, function() if T[k] then T[k](not S[k]) end end)
	end
	table.sort(H.ACTL)

	function H.actName(id)
		if id:sub(1, 2) == "m:" then return "▶ " .. id:sub(3) end
		return H.ACT[id] and H.ACT[id][1] or id
	end
	function H.actList()
		local l = {}
		for _, id in ipairs(H.ACTL) do l[#l + 1] = id end
		local m = {}
		for n in pairs(UI.macros) do m[#m + 1] = "m:" .. n end
		table.sort(m)
		for _, id in ipairs(m) do l[#l + 1] = id end
		return l
	end
	function H.runAct(id)
		if id:sub(1, 2) == "m:" then H.runMacro(id:sub(3))
		elseif H.ACT[id] then pcall(H.ACT[id][2])
		else toast("Eylem yok: " .. id) end
	end

	H.wsel = "void"
	function H.widgetText() return "Eylem: " .. H.actName(H.wsel) end
	function H.widgetCycle()
		local l = H.actList()
		local idx = 0
		for i, id in ipairs(l) do if id == H.wsel then idx = i end end
		H.wsel = l[(idx % #l) + 1]
		return H.widgetText()
	end
	H.wframes = {}
	function H.widgetsRebuild()
		for _, f in pairs(H.wframes) do f:Destroy() end
		H.wframes = {}
		for i, id in ipairs(UI.widgets) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(84, 36)
			local p = UI.wpos[id]
			b.Position = (type(p) == "table" and #p == 4) and UDim2.new(p[1], p[2], p[3], p[4]) or UDim2.new(0, 12, 0.3, (i - 1) * 42)
			b.Text = H.actName(id)
			b.Font = Enum.Font.GothamBold
			b.TextSize = 11
			b.TextWrapped = true
			b.TextColor3 = Color3.new(1, 1, 1)
			b.AutoButtonColor = false
			b.BorderSizePixel = 0
			b.ZIndex = 5
			b.Parent = gui
			corner(b, 10)
			paint(function() if b.Parent then b.BackgroundColor3 = COL.tabOn end end)
			makeDrag(b, b, function() H.runAct(id) end)
			H.wframes[id] = b
		end
	end
	function H.widgetToggle()
		local id = H.wsel
		for i, v in ipairs(UI.widgets) do
			if v == id then
				table.remove(UI.widgets, i)
				UI.wpos[id] = nil
				H.widgetsRebuild()
				dirty = true
				toast("Widget kaldırıldı: " .. H.actName(id))
				return
			end
		end
		UI.widgets[#UI.widgets + 1] = id
		H.widgetsRebuild()
		dirty = true
		toast("Widget eklendi: " .. H.actName(id))
	end
	function H.widgetClear()
		UI.widgets, UI.wpos = {}, {}
		H.widgetsRebuild()
		dirty = true
	end
	task.spawn(function()
		while alive do
			for id, b in pairs(H.wframes) do
				local p = b.Position
				local old = UI.wpos[id]
				if type(old) ~= "table" or old[1] ~= p.X.Scale or old[2] ~= p.X.Offset or old[3] ~= p.Y.Scale or old[4] ~= p.Y.Offset then
					UI.wpos[id] = {p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset}
					dirty = true
				end
			end
			task.wait(1)
		end
	end)

	H.mname, H.msteps = "", ""
	function H.macroText() return "Makro seç: " .. (H.mname ~= "" and H.mname or "-") end
	function H.macroCycle()
		local n = {}
		for k in pairs(UI.macros) do n[#n + 1] = k end
		table.sort(n)
		if #n == 0 then return H.macroText() end
		local idx = 0
		for i, v in ipairs(n) do if v == H.mname then idx = i end end
		H.mname = n[(idx % #n) + 1]
		H.msteps = UI.macros[H.mname]
		H.refreshBoxes()
		return H.macroText()
	end
	function H.macroSave()
		local nm = trim(H.mname)
		if nm == "" or trim(H.msteps) == "" then toast("Makro adı ve adımları yaz") return end
		UI.macros[nm] = trim(H.msteps)
		H.mname = nm
		dirty = true
		toast("Makro kaydedildi: " .. nm)
	end
	function H.macroDelete()
		if UI.macros[H.mname] then
			UI.macros[H.mname] = nil
			toast("Makro silindi: " .. H.mname)
			H.mname, H.msteps = "", ""
			H.refreshBoxes()
			dirty = true
		end
	end
	function H.runMacro(name)
		local text = UI.macros[name]
		if not text then toast("Makro yok: " .. tostring(name)) return end
		H.macroTok = (H.macroTok or 0) + 1
		local my = H.macroTok
		task.spawn(function()
			toast("Makro: " .. name)
			for tok in text:gmatch("[^,%s;]+") do
				if H.macroTok ~= my or not alive then return end
				local l = tok:lower()
				local w = l:match("^w([%d%.]+)$") or l:match("^bekle([%d%.]+)$")
				if w then
					task.wait(math.clamp(tonumber(w) or 0, 0, 30))
				elseif l:sub(1, 1) == "+" and T[l:sub(2)] then
					T[l:sub(2)](true)
				elseif l:sub(1, 1) == "-" and T[l:sub(2)] then
					T[l:sub(2)](false)
				elseif H.ACT[l] then
					pcall(H.ACT[l][2])
				elseif T[l] then
					T[l](not S[l])
				else
					toast("Makro adım hatası: " .. tok)
					return
				end
				task.wait(0.05)
			end
			if H.macroTok == my then toast("Makro bitti: " .. name) end
		end)
	end
	function H.macroStop() H.macroTok = (H.macroTok or 0) + 1 toast("Makro durduruldu") end

	function H.refreshBoxes() for _, f in ipairs(H.boxRef) do pcall(f) end end

	-- ortak yenileme döngüsü (canlı yazılar, düğme metinleri, ping grafiği)
	task.spawn(function()
		while alive do
			for _, e in ipairs(H.dyn) do
				if e[1].Parent then pcall(function() e[1].Text = e[2]() end) end
			end
			for _, e in ipairs(H.stats) do
				if e[1].Parent then
					pcall(function()
						local v = tostring(e[3]())
						e[1].Text = e[2] and (e[2] .. ": " .. v) or v
					end)
				end
			end
			for _, f in ipairs(H.graphs) do pcall(f) end
			task.wait(0.5)
		end
	end)

	--------------------------------------------------------
	-- Menü verisi (iki menü de buradan üretilir)
	--------------------------------------------------------
	H.TOOLS = {
		{page = "Araçlar", cards = {
			{title = "Hareket", rows = {
				{"step", "Fly İvmelenme (0 = kapalı)", "flyAccel", 0, 20, 2},
				{"step", "Fly Açılış Süresi (sn)", "flyRamp", 0, 3, 0.25},
				{"btn", H.speedText, function() return H.cycleSpeed() end},
				{"step", "Koş Hızı", "runSpeed", 20, 120, 4},
				{"step", "Hızlı Hız", "sprintSpeed", 40, 200, 10},
				{"tog", "glide"},
				{"step", "Süzülme Düşüş Hızı", "glideFall", 5, 60, 5},
				{"box", "Hız tuşu (örn G)", function() return UI.spkey end, function(t)
					t = trim(t)
					if t ~= "" and pcall(function() return Enum.KeyCode[t] end) and Enum.KeyCode[t] then
						UI.spkey = t
						dirty = true
					else
						toast("Geçersiz tuş adı")
						H.refreshBoxes()
					end
				end},
			}},
			{title = "Rota", rows = {
				{"stat", "Nokta sayısı", function() return #UI.route end},
				{"btn", "Nokta Ekle (buraya)", function() H.routeAdd() end},
				{"btn", "Son Noktayı Sil", function() H.routeUndo() end},
				{"btn", "Rotayı Temizle", function() H.routeClear() end},
				{"btn", function() return H.routeRun and "Rotayı Durdur" or "Rotayı Oynat" end, function() H.routeToggle() end},
				{"btn", function() return "Mod: " .. (UI.routetp and "Işınlan" or "Yürü") end, function(b) UI.routetp = (not UI.routetp) or nil dirty = true end},
				{"btn", function() return "Döngü: " .. (UI.routeloop and "açık" or "kapalı") end, function(b) UI.routeloop = (not UI.routeloop) or nil dirty = true end},
			}},
			{title = "Emote ve Animasyon", rows = {
				{"btn", H.emoteText, function() H.emi = (H.emi % #H.EMOTES) + 1 return H.emoteText() end},
				{"btn", "Emote Oynat", function() H.playEmote() end},
				{"btn", "Animasyonu Durdur", function() H.stopAnims() end},
				{"box", "Animasyon ID", function() return H.animId or "" end, function(t) H.animId = t end},
				{"btn", "ID'li Animasyonu Oynat", function() H.playAnim(H.animId) end},
			}},
		}},
		{page = "Oyun", cards = {
			{title = "Widget ve Makro", rows = {
				{"btn", H.widgetText, function() return H.widgetCycle() end},
				{"btn", "Widget Ekle / Kaldır", function() H.widgetToggle() end},
				{"btn", "Tüm Widget'ları Sil", function() H.widgetClear() end},
				{"box", "Makro adı", function() return H.mname end, function(t) H.mname = t end},
				{"box", "Adımlar: void, w0.5, +fly, back", function() return H.msteps end, function(t) H.msteps = t end},
				{"btn", H.macroText, function() return H.macroCycle() end},
				{"btn", "Makroyu Kaydet", function() H.macroSave() end},
				{"btn", "Makroyu Çalıştır", function() H.runMacro(H.mname) end},
				{"btn", "Durdur", function() H.macroStop() end},
				{"btn", "Makroyu Sil", function() H.macroDelete() end},
			}},
			{title = "Sunucu ve Bilgi", rows = {
				{"stat", "PlaceId", function() return game.PlaceId end},
				{"stat", "Sunucu yaşı", function() return H.fmtTime(workspace.DistributedGameTime) end},
				{"stat", "Oyuncu", function() return #Players:GetPlayers() .. "/" .. Players.MaxPlayers end},
				{"stat", "Ping", function() return (H.pingH[#H.pingH] or 0) .. " ms" end},
				{"graph"},
				{"btn", "Bilgi Paneli", function() showInfo(H.gameInfo(), H.gameInfo()) end},
				{"btn", "En Boş Sunucuya Geç", function() H.hop("low") end},
				{"btn", "En Dolu Sunucuya Geç", function() H.hop("high") end},
				{"tog", "afkmode"},
				{"stat", "AFK süresi", function() return H.afkText() end},
				{"step", "AFK bildirim aralığı (dk)", "afkEvery", 1, 30, 1},
			}},
			{title = "İzleme ve Mağaza", rows = {
				{"tog", "inspect"},
				{"btn", "Nişandakini Denetle", function() H.inspectAim() end},
				{"btn", "Remote'ları Listele", function() H.listRemotes() end},
				{"tog", "kwalert"},
				{"box", "Anahtar kelimeler (virgülle)", function() return UI.kw end, function(t) UI.kw = t dirty = true end},
				{"tog", "chatfilter"},
				{"box", "Yasaklı kelimeler (virgülle)", function() return UI.bw end, function(t) UI.bw = t dirty = true end},
				{"tog", "friendnote"},
				{"tog", "sfx"},
				{"btn", "Mağazayı Yenile", function() H.storeRefresh() end},
				{"btn", H.storeText, function() return H.storeCycle() end},
				{"btn", "Eklenti Bilgisi", function() H.storeInfo() end},
				{"btn", "Eklentiyi Yükle", function() H.storeInstall() end},
				{"box", "Mağaza adresi (index.json)", function() return UI.store end, function(t) UI.store = trim(t) dirty = true end},
			}},
		}},
	}

	--------------------------------------------------------
	-- TARGET (seçilen kişinin sohbetini kaydet) + PARROT (yazdığını sen de yaz)
	--------------------------------------------------------
	H.safe("target", function()
		H.INFO2.targetlog = {"Target Sohbet Kaydı", "Hedefin yazdıklarını kaydet"}
		H.INFO2.parrot = {"Parrot Modu", "Seçilen kişinin yazdığını sen de yaz"}
		H.tlog, H.kcount, H.tmsgs, H.psent = {}, {}, 0, 0

		function H.others()
			local l = {}
			for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then l[#l + 1] = p end end
			table.sort(l, function(a, b) return a.Name < b.Name end)
			return l
		end
		function H.selOf(which)
			local id = (which == "t") and H.tgtId or H.ptgtId
			return id and Players:GetPlayerByUserId(id) or nil
		end
		function H.selName(which)
			return (which == "t") and H.tgtName or H.ptgtName
		end
		function H.selSet(which, p)
			if which == "t" then
				H.tgtId, H.tgtName = p.UserId, p.Name
				if H.chatSwitch then H.chatSwitch(p) else H.tlog, H.tmsgs = {}, 0 end
			else
				H.ptgtId, H.ptgtName = p.UserId, p.Name
			end
			toast((which == "t" and "Target: " or "Parrot hedefi: ") .. p.Name)
		end
		function H.selText(which)
			return (which == "t" and "Target: " or "Parrot: ") .. (H.selName(which) or "seç")
		end
		function H.selCycle(which)
			local l = H.others()
			if #l == 0 then toast("Başka oyuncu yok") return H.selText(which) end
			local cur = (which == "t") and H.tgtId or H.ptgtId
			local idx = 0
			for i, p in ipairs(l) do if p.UserId == cur then idx = i end end
			H.selSet(which, l[(idx % #l) + 1])
			return H.selText(which)
		end

		-- hedef sohbeti
		local function addLog(text)
			H.tlog[#H.tlog + 1] = {os.date("%m/%d %H:%M:%S"), text}
			H.chatDirty = true
			if #H.tlog > 1000 then table.remove(H.tlog, 1) end
		end
		function H.kwCounts()
			local out, parts = {}, {}
			for _, w in ipairs(words(UI.tkw)) do
				local n = 0
				for _, e in ipairs(H.tlog) do
					local low, i = e[2]:lower(), 1
					while true do
						local a, b = low:find(w, i, true)
						if not a then break end
						n += 1
						i = b + 1
					end
				end
				out[w] = n
				parts[#parts + 1] = w .. ":" .. n
			end
			return out, table.concat(parts, ", ")
		end
		function H.tlogShow()
			if #H.tlog == 0 then toast("Kayıt boş") return end
			local lines = {("Target: %s · toplam %d mesaj (son 150 gösteriliyor, hepsi dosyada)"):format(tostring(H.tgtName), #H.tlog)}
			for i = math.max(1, #H.tlog - 149), #H.tlog do lines[#lines + 1] = "[" .. H.tlog[i][1] .. "] " .. H.tlog[i][2] end
			local full = {}
			for _, e in ipairs(H.tlog) do full[#full + 1] = "[" .. e[1] .. "] " .. e[2] end
			H.viewer("Target sohbeti", table.concat(lines, "\n"), table.concat(full, "\n"))
		end

		local seen, seenN = {}, 0
		function H.onChat(name, text, uid)
			local key = uid .. "|" .. text
			local now = os.clock()
			if seen[key] and now - seen[key] < 1.2 then return end
			seen[key] = now
			seenN += 1
			if seenN > 300 then seen, seenN = {}, 0 end
			if S.targetlog and H.tgtId == uid then
				H.tmsgs += 1
				addLog(text)
				if H.keep then pcall(H.keep, name, text, "hedef", uid) end
			end
			if S.parrot and H.ptgtId == uid and uid ~= lp.UserId then H.parrotSay(text) end
		end

		-- sohbete yaz
		function H.say(text)
			local ok = pcall(function()
				local ch = TextChatService.TextChannels:FindFirstChild("RBXGeneral")
				if not ch then error("klasik sohbet") end
				ch:SendAsync(text)
			end)
			if ok then return true end
			return (pcall(function()
				game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(text, "All")
			end))
		end
		function H.parrotSay(text)
			text = tostring(text)
			if #text == 0 or #text > 200 then return end
			local c = text:sub(1, 1)
			if c == "/" or c == ":" or c == ";" then return end -- komutları taklit etme
			if H.blockedWord(text) then return end
			H.pq = text -- bekleyen en yeni mesaj
			H.plast = text
			if H.pbusy then return end
			H.pbusy = true
			task.spawn(function()
				while H.pq and alive and S.parrot do
					local t = H.pq
					H.pq = nil
					task.wait(math.max(1, CFG.parrotDelay))
					if not S.parrot then break end
					if H.say(t) then H.psent += 1 end
				end
				H.pbusy = false
			end)
		end
		H.ONCH.parrot = function(on)
			if on and not H.ptgtId then
				toast("Önce Parrot için bir oyuncu seç")
				task.defer(function() if T.parrot then T.parrot(false) end end)
			end
			if not on then H.pq = nil end
		end
		bind(Players.PlayerRemoving, function(p)
			if S.parrot and p.UserId == H.ptgtId then
				T.parrot(false)
				toast("Parrot kapandı: " .. p.Name .. " ayrıldı")
			end
			if p.UserId == H.tgtId and S.targetlog then addLog("(oyundan çıktı)") end
		end)
		bind(Players.PlayerAdded, function(p)
			if p.UserId == H.tgtId and S.targetlog then addLog("(oyuna girdi)") end
		end)

		local function trunc(s, n) s = tostring(s) return #s > n and (s:sub(1, n) .. "…") or s end
		table.insert(H.TOOLS, {page = "Target", cards = {
			{title = "Hedef", rows = {
				{"plist", "t"},
				{"stat", "Hedef", function() return H.tgtName or "-" end},
				{"stat", "Yazılan mesaj", function() return H.tmsgs end},
				{"tog", "targetlog"},
				{"btn", "Hedefe Git", function()
					local p = H.selOf("t")
					if p then H.tpToPlayer(p) else toast("Hedef bulunamadı") end
				end},
				{"btn", "Hedefe ESP Aç/Kapat", function()
					local p = H.selOf("t")
					if p then H.espSel[p] = (not H.espSel[p]) or nil toast("ESP: " .. (H.espSel[p] and "açık" or "kapalı")) else toast("Hedef yok") end
				end},
			}},
			{title = "Anahtar Kelime", rows = {
				{"box", "Kelimeler (virgülle)", function() return UI.tkw end, function(t) UI.tkw = t dirty = true end},
				{"stat", "Sayımlar", function() local _, s = H.kwCounts() return trunc(s ~= "" and s or "-", 22) end},
				{"btn", "Sayımları Göster", function()
					local _, s = H.kwCounts()
					showInfo("Target: " .. tostring(H.tgtName) .. "\nAnahtar kelime sayıları:\n" .. (s ~= "" and s:gsub(", ", "\n") or "kelime girilmedi"))
				end},
				{"btn", "Sayaçları ve Kaydı Sıfırla", function() H.tlog, H.tmsgs = {}, 0 toast("Kayıt temizlendi") end},
			}},
			{title = "Sohbet Kaydı", rows = {
				{"stat", "Kayıt sayısı", function() return #H.tlog end},
				{"btn", "Son 150 Mesajı Göster", function() H.tlogShow() end},
				{"btn", "Kaydı Dosyadan Sil", function() if H.chatWipe then H.chatWipe() end end},
				{"btn", "Tüm Kaydı Kopyala", function()
					if #H.tlog == 0 then toast("Kayıt boş") return end
					local full = {}
					for _, e in ipairs(H.tlog) do full[#full + 1] = "[" .. e[1] .. "] " .. e[2] end
					if typeof(setclipboard) == "function" then pcall(setclipboard, table.concat(full, "\n")) toast("Kopyalandı") else toast("Bu ortamda panoya kopyalama yok") end
				end},
			}},
		}})
		table.insert(H.TOOLS, {page = "Parrot", cards = {
			{title = "Parrot Modu", rows = {
				{"tog", "parrot"},
				{"plist", "p"},
				{"stat", "Taklit edilen", function() return H.ptgtName or "-" end},
				{"stat", "Gönderilen", function() return H.psent end},
				{"stat", "Son duyulan", function() return trunc(H.plast or "-", 20) end},
				{"step", "Gecikme (sn)", "parrotDelay", 1, 10, 1},
				{"btn", "Target'ı Parrot Hedefi Yap", function()
					local p = H.selOf("t")
					if p then H.selSet("p", p) else toast("Önce Target seç") end
				end},
				{"btn", "Parrot'u Durdur", function() if T.parrot then T.parrot(false) end end},
			}},
			{title = "Nasıl Çalışır", rows = {
				{"btn", "Bilgi", function()
					showInfo("Parrot: seçtiğin kişi sohbete bir şey yazınca, gecikme süresi sonra aynısı senin adınla yazılır.\nKomutlar (/ : ;) ve yasaklı kelimeler taklit edilmez. Hedef çıkarsa kapanır.")
				end},
			}},
		}})
	end)

	--------------------------------------------------------
	-- v3.7: yeni korumalar (Menü 1 anahtarları), RGB/gölge, Teşhis sekmesi
	--------------------------------------------------------
	tog(P2, "Anti-Click Fling", "anticlickfling", function(on)
		if not on then H.cpos = nil if not S.antifling and not S.antifling2 and not S.antidev then restoreCol() end end
	end)
	tog(P2, "Anti-Fling v2 (kafaya çıkan/kıyafet)", "antifling2", function(on)
		if not on and not S.antifling and not S.anticlickfling and not S.antidev then restoreCol() end
	end)

	H.safe("rgb", function()
		H.RGBN = {"Kapalı", "Çerçeve", "Çerçeve + Yazı", "Her Yer"}
		function H.rgbText() return "RGB Efekt: " .. H.RGBN[(UI.rgb or 0) + 1] end
		function H.shadowText() return "Gölge: " .. (UI.shadow and "açık" or "kapalı") end
		H.rgbT = {}
		local ms = Instance.new("UIStroke")
		ms.Name = "_AM_MS"
		ms.Thickness = 2
		ms.Color = Color3.new(1, 1, 1)
		ms.Enabled = false
		ms.Parent = main
		local sh = Instance.new("Frame")
		sh.Name = "_AM_SH"
		sh.BackgroundColor3 = Color3.new(0, 0, 0)
		sh.BackgroundTransparency = 0.55
		sh.BorderSizePixel = 0
		sh.ZIndex = 0
		sh.Visible = false
		sh.Parent = gui
		corner(sh, 16)
		function H.shadowSync()
			sh.Visible = (UI.shadow == true) and main.Visible
			if sh.Visible then
				sh.AnchorPoint = main.AnchorPoint
				sh.Size = main.Size + UDim2.fromOffset(8, 8)
				sh.Position = main.Position + UDim2.fromOffset(4, 8)
			end
		end
		local function roots()
			local r = {main}
			local r2 = gui:FindFirstChild("Menu2")
			if r2 then r[#r + 1] = r2 end
			return r
		end
		local function clear()
			for _, e in ipairs(H.rgbT) do
				if e.s and e.s.Parent then
					e.s.Color = e.c
					e.s.Transparency = e.t
				end
				pcall(function() e.g:Destroy() end)
			end
			H.rgbT = {}
		end
		function H.rgbApply()
			clear()
			local mode = UI.rgb or 0
			ms.Enabled = mode > 0
			if mode > 0 then
				local function addStroke(s)
					local g = Instance.new("UIGradient")
					g.Name = "_AM_RGB"
					g.Color = H.rgbSeq and H.rgbSeq() or H.RAINBOW
					g.Parent = s
					H.rgbT[#H.rgbT + 1] = {s = s, g = g, c = s.Color, t = s.Transparency}
					s.Color = Color3.new(1, 1, 1)
					s.Transparency = math.min(s.Transparency, 0.1)
				end
				addStroke(ms)
				local r2 = gui:FindFirstChild("Menu2")
				if r2 then
					for _, d in ipairs(r2:GetDescendants()) do
						if d:IsA("UIStroke") then addStroke(d) end
					end
				end
				if mode >= 3 then
					for _, d in ipairs(main:GetDescendants()) do
						if d:IsA("UIStroke") and d ~= ms then addStroke(d) end
					end
				end
				if mode >= 2 then
					for _, r in ipairs(roots()) do
						for _, d in ipairs(r:GetDescendants()) do
							if d:IsA("TextLabel") and d.Font == Enum.Font.GothamBold and d.TextSize >= 13 then
								local g = Instance.new("UIGradient")
								g.Name = "_AM_RGBT"
								g.Color = H.rgbSeq and H.rgbSeq() or H.RAINBOW
								g.Parent = d
								H.rgbT[#H.rgbT + 1] = {g = g, text = true}
							end
						end
					end
				end
			end
			for _, r in ipairs(roots()) do
				for _, d in ipairs(r:GetDescendants()) do
					if d:IsA("TextLabel") or d:IsA("TextButton") then
						d.TextStrokeColor3 = Color3.new(0, 0, 0)
						d.TextStrokeTransparency = UI.shadow and 0.75 or 1
					end
				end
			end
			H.shadowSync()
		end
		bind(RS.Heartbeat, function()
			if UI.shadow or sh.Visible then H.shadowSync() end
			if (UI.rgb or 0) > 0 then
				local t = os.clock()
				local rot = (t * 90 * (UI.rgbspd or 3) / 3) % 360
				local off = Vector2.new(((t * 0.6 * (UI.rgbspd or 3) / 3) % 2) - 1, 0)
				for _, e in ipairs(H.rgbT) do
					if e.text then e.g.Offset = off else e.g.Rotation = rot end
				end
			end
		end)
	end)
	btn(P5, H.rgbText(), function(b)
		UI.rgb = ((UI.rgb or 0) + 1) % 4
		H.rgbApply()
		b.Text = H.rgbText()
		dirty = true
	end, "rgb efekt cerceve yazi")
	btn(P5, H.shadowText(), function(b)
		UI.shadow = (not UI.shadow) or nil
		H.rgbApply()
		b.Text = H.shadowText()
		dirty = true
	end, "golge")

	-- Teşhis: menüde hata arar, rapor yazar, kopyalatır
	H.safe("teshis", function()
		H.diagText = "Henüz tarama yapılmadı. 'Tara' düğmesine bas."
		H.diagAll = true
		function H.diagSet(text)
			H.diagText = text
			for _, b in ipairs(H.diagBoxes) do
				if b.Parent then b.Text = text end
			end
		end
		local function has(f) return typeof(f) == "function" and "var" or "YOK" end
		function H.diagRun(quiet)
			local L, issues = {}, 0
			local function add(s) L[#L + 1] = s end
			local function bad(s) issues += 1 add("[!] " .. s) end
			add(("Admin Menü v%s · %s"):format(H.VER, os.date("%Y-%m-%d %H:%M:%S")))
			add(("PlaceId %d · oyuncu %d · menü öğesi %d"):format(game.PlaceId, #Players:GetPlayers(), #gui:GetDescendants()))
			add(("Executor: writefile %s · readfile %s · setclipboard %s · loadstring %s"):format(has(writefile), has(readfile), has(setclipboard), has(loadstring)))
			local httpOk = pcall(function() return game.HttpGet ~= nil end)
			add("HttpGet: " .. (httpOk and "var" or "YOK") .. " (sunucu atlama/mağaza için gerekli)")
			if #H.fails > 0 then
				for _, n in ipairs(H.fails) do bad("Modül yüklenemedi: " .. n .. " -> " .. tostring(H.errtxt[n])) end
			else
				add("Modüller: " .. H.mods .. " yüklendi, hata yok")
			end
			if H.m2ok == false then bad("Menü 2 yüklenemedi: " .. tostring(H.m2err)) elseif H.m2ok then add("Menü 2: yüklü") end
			for _, k in ipairs(FLAGS) do
				if type(S[k]) ~= "boolean" then bad("S." .. k .. " boolean değil") end
				if type(T[k]) ~= "function" then bad("T." .. k .. " yok (anahtar bağlanmamış)") end
			end
			for k, v in pairs(CFG) do
				if type(v) ~= "number" or v ~= v then bad("CFG." .. k .. " sayı değil") end
			end
			local function checkTools(list)
				for _, pg in ipairs(list or {}) do
					for _, cd in ipairs(pg.cards) do
						for _, row in ipairs(cd.rows) do
							local k = row[1]
							if k == "step" and type(CFG[row[3]]) ~= "number" then bad(pg.page .. ": CFG." .. tostring(row[3]) .. " yok")
							elseif k == "tog" and type(T[row[2]]) ~= "function" then bad(pg.page .. ": anahtar " .. tostring(row[2]) .. " yok")
							elseif k == "btn" and type(row[2]) == "function" then
								local ok, e = pcall(row[2])
								if not ok then bad(pg.page .. ": düğme metni hatası: " .. tostring(e)) end
							elseif k == "stat" then
								local ok, e = pcall(row[3])
								if not ok then bad(pg.page .. ": '" .. tostring(row[2]) .. "' okunamadı: " .. tostring(e)) end
							end
						end
					end
				end
			end
			checkTools(H.TOOLS)
			checkTools(H.TOOLS2)
			local errs = {}
			for _, l in ipairs(H.errs) do
				if H.diagAll or l:find("AdminMenu", 1, true) or l:find("[string", 1, true) or l:find("Fling2", 1, true) then errs[#errs + 1] = l end
			end
			if #errs > 0 then
				add("")
				add("Konsol hataları (" .. #errs .. "), son 25:")
				for i = math.max(1, #errs - 24), #errs do add(errs[i]) end
				issues += #errs
			else
				add("Konsol: hata kaydı yok")
			end
			H.diagIssues = issues
			H.diagSet(("SONUÇ: %d sorun bulundu\n"):format(issues) .. table.concat(L, "\n"))
			if not quiet then toast("Teşhis bitti: " .. issues .. " sorun") end
		end
		function H.diagToggleTest()
			local L, n = {"", "Anahtar testi (korumalar aç/kapat):"}, 0
			for _, k in ipairs(ANTI) do
				local was = S[k]
				local ok1, e1 = pcall(T[k], not was)
				local ok2, e2 = pcall(T[k], was)
				if not ok1 or not ok2 then
					n += 1
					L[#L + 1] = "[!] " .. k .. ": " .. tostring(e1 or e2)
				end
			end
			if n == 0 then L[#L + 1] = "Hata yok (" .. #ANTI .. " koruma denendi)" end
			H.diagIssues = (H.diagIssues or 0) + n
			H.diagSet(H.diagText .. "\n" .. table.concat(L, "\n"))
		end
		function H.diagCopy()
			if typeof(setclipboard) == "function" then
				pcall(setclipboard, H.diagText)
				toast("Rapor kopyalandı: bana yapıştır")
			else
				showInfo(H.diagText:sub(1, 500), H.diagText)
			end
		end
		function H.diagClear()
			H.errs = {}
			H.diagSet("Temizlendi. Yeniden taramak için 'Tara'.")
		end

		-- Menü 1 sayfası
		local pg = newPage("Teşhis", "list")
		local r1 = newRow(pg)
		rowBtn(r1, "Tara", 0, 0.34, function() H.diagRun() end)
		rowBtn(r1, "Anahtar Testi", 0.34, 0.33, function() H.diagToggleTest() end)
		rowBtn(r1, "Kopyala", 0.67, 0.33, function() H.diagCopy() end)
		local r2 = newRow(pg)
		rowBtn(r2, "Konsol: Hepsi", 0, 0.5, function(b)
			H.diagAll = not H.diagAll
			b.Text = H.diagAll and "Konsol: Hepsi" or "Konsol: Sadece menü"
		end)
		rowBtn(r2, "Temizle", 0.5, 0.5, function() H.diagClear() end)
		local _, lbl = H.makeView(pg, 260, nextOrder(pg), H.diagText)
		H.diagBoxes[#H.diagBoxes + 1] = lbl

		table.insert(H.TOOLS2, {page = "Teşhis", cards = {
			{title = "Teşhis", w = 0.32, rows = {
				{"stat", "Bulunan sorun", function() return H.diagIssues or "-" end},
				{"btn", "Tara", function() H.diagRun() end},
				{"btn", "Anahtar Testi", function() H.diagToggleTest() end},
				{"btn", "Raporu Kopyala", function() H.diagCopy() end},
				{"btn", function() return H.diagAll and "Konsol: Hepsi" or "Konsol: Sadece menü" end, function() H.diagAll = not H.diagAll end},
				{"btn", "Temizle", function() H.diagClear() end},
			}},
			{title = "Rapor", w = 0.68, rows = {{"report"}}},
		}})
	end)

	--------------------------------------------------------
	-- v3.8: büyük görüntüleyici, sohbet kaydı (dosyaya), şüpheli oyuncu tespiti
	--------------------------------------------------------
	function H.viewer(title, text, copyText)
		local old = gui:FindFirstChild("_AM_Viewer")
		if old then old:Destroy() end
		text = tostring(text)
		if #text > 15000 then text = "...\n" .. text:sub(-15000) end
		local f = Instance.new("Frame")
		f.Name = "_AM_Viewer"
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromOffset(380, 330)
		f.ZIndex = 60
		f.Active = true
		f.Parent = gui
		corner(f, 12)
		paint(function() if f.Parent then f.BackgroundColor3 = COL.bg end end)
		local ttl = Instance.new("TextLabel")
		ttl.BackgroundTransparency = 1
		ttl.Position = UDim2.fromOffset(12, 6)
		ttl.Size = UDim2.new(1, -24, 0, 22)
		ttl.Font = Enum.Font.GothamBold
		ttl.TextSize = 14
		ttl.TextColor3 = Color3.new(1, 1, 1)
		ttl.TextXAlignment = Enum.TextXAlignment.Left
		ttl.Text = tostring(title)
		ttl.Active = true
		ttl.Parent = f
		makeDrag(ttl, f)
		local sf = H.makeView(f, 250, 0, text)
		sf.Position = UDim2.fromOffset(10, 32)
		sf.Size = UDim2.new(1, -20, 1, -80)
		local function b(txt, x, w, cb)
			local bb = Instance.new("TextButton")
			bb.Position = UDim2.new(x, 10, 1, -40)
			bb.Size = UDim2.new(w, -14, 0, 30)
			bb.Font = Enum.Font.GothamBold
			bb.TextSize = 13
			bb.TextColor3 = Color3.new(1, 1, 1)
			bb.Text = txt
			bb.Parent = f
			corner(bb, 8)
			paint(function() if bb.Parent then bb.BackgroundColor3 = COL.tab end end)
			bind(bb.Activated, cb)
		end
		b("Kopyala", 0, 0.5, function()
			if typeof(setclipboard) == "function" then
				pcall(setclipboard, copyText or text)
				toast("Kopyalandı")
			else
				toast("Bu ortamda panoya kopyalama yok")
			end
		end)
		b("Kapat", 0.5, 0.5, function() f:Destroy() end)
	end

	-- Sohbet kaydını dosyaya yaz (hedef başına en fazla 1000 mesaj, en fazla 20 hedef)
	H.safe("sohbetkayit", function()
		local FILE, ATTR = "AdminMenu_rip_chatlog.json", "AM_ChatLog"
		H.chatStore = H.read(FILE, ATTR) or {}
		H.chatDirty = false
		function H.chatSync()
			if H.chatCur and H.tlog and #H.tlog > 0 then
				H.chatStore[tostring(H.chatCur)] = {n = H.chatCurName, t = os.time(), m = H.tlog}
			end
		end
		function H.chatSwitch(p)
			H.chatSync()
			H.chatCur, H.chatCurName = p.UserId, p.Name
			H.tlog = {}
			local e = H.chatStore[tostring(p.UserId)]
			if e and type(e.m) == "table" then
				for _, m in ipairs(e.m) do
					if type(m) == "table" and type(m[1]) == "string" and type(m[2]) == "string" then H.tlog[#H.tlog + 1] = m end
				end
			end
			H.tmsgs = #H.tlog
			H.chatDirty = true
		end
		function H.chatFlush()
			H.chatSync()
			local keys = {}
			for k, v in pairs(H.chatStore) do keys[#keys + 1] = k end
			if #keys > 20 then
				table.sort(keys, function(a, b) return (H.chatStore[a].t or 0) < (H.chatStore[b].t or 0) end)
				for i = 1, #keys - 20 do H.chatStore[keys[i]] = nil end
			end
			if H.write(FILE, ATTR, H.chatStore) then H.chatDirty = false end
		end
		function H.chatWipe()
			if H.chatCur then H.chatStore[tostring(H.chatCur)] = nil end
			H.tlog, H.tmsgs = {}, 0
			H.chatFlush()
			toast("Hedefin kaydı dosyadan silindi")
		end
		task.spawn(function()
			while alive do
				task.wait(15)
				if H.chatDirty then pcall(H.chatFlush) end
			end
		end)
		gui.Destroying:Connect(function() pcall(H.chatFlush) end)
	end)

	-- Şüpheli oyuncu tespiti (TAHMİN: davranış sinyalleri; kanıt değildir)
	H.safe("supheli", function()
		H.INFO2.susesp = {"Şüpheli ESP", "Şüphelileri kırmızı ve nedenle işaretle"}
		H.INFO2.susalert = {"Şüpheli Uyarısı", "Biri yüksek şüpheye çıkınca bildir"}
		H.sus, H.susBoxes = {}, {}
		local rp2 = RaycastParams.new()
		rp2.FilterType = Enum.RaycastFilterType.Exclude
		local op2 = OverlapParams.new()
		op2.FilterType = Enum.RaycastFilterType.Exclude
		local function st(p)
			local e = H.sus[p]
			if not e then
				e = {score = 0, why = {}, born = os.clock()}
				H.sus[p] = e
			end
			return e
		end
		local function hit(e, reason, w)
			e.score = math.min(20, e.score + w)
			e.why[reason] = os.clock()
		end
		local function reasons(e)
			local l = {}
			for r, t in pairs(e.why) do
				if os.clock() - t < 60 then l[#l + 1] = r end
			end
			table.sort(l)
			return l
		end
		function H.susScore(p) local e = H.sus[p] return e and e.score or 0 end
		function H.susHigh(p) return not H.isWL(p) and H.susScore(p) >= CFG.susMin end
		function H.susTag(p)
			local e = H.sus[p]
			if not e or e.score < CFG.susMin then return nil end
			local l = reasons(e)
			return l[1] and ("[" .. l[1] .. "]") or nil
		end

		local function sample(p, e, now)
			local ch = p.Character
			if ch and not ch:IsDescendantOf(workspace) then ch = nil end
			local pr = ch and ch:FindFirstChild("HumanoidRootPart")
			local hu = ch and ch:FindFirstChildOfClass("Humanoid")
			local head = ch and ch:FindFirstChild("Head")
			if not pr or not hu then
				e.nochar = e.nochar or now
				e.last = nil
				if now - e.nochar > 12 and now - e.born > 15 and not workspace.StreamingEnabled then hit(e, "karakter yok", 0.3) end
				return
			end
			e.nochar = nil
			local pos = pr.Position
			e.lastPos = pos
			if hu.Health <= 0 then e.last = nil return end
			if head and (head.Position - pos).Magnitude > CFG.susSplit then hit(e, "gövde ayrık", 0.6) end
			local fd = workspace.FallenPartsDestroyHeight
			if pos.Y < fd + 30 or pos.Magnitude > 50000 then hit(e, "çok uzakta/yer altı", 0.6) end
			local vis, tot = 0, 0
			for _, d in ipairs(ch:GetChildren()) do
				if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
					tot += 1
					if d.Transparency < 0.95 then vis += 1 end
				end
			end
			if tot >= 4 and vis == 0 then hit(e, "görünmez", 0.4) end
			local last = e.last
			e.last = {now, pos}
			if last then
				local dt2 = math.max(0.05, now - last[1])
				local d = pos - last[2]
				local flat = Vector3.new(d.X, 0, d.Z).Magnitude / dt2
				local seated = hu.SeatPart ~= nil
				if not seated then
					if d.Magnitude > 120 then
						hit(e, "ışınlanma", 1.2)
					elseif flat > math.max(70, hu.WalkSpeed * 2.2) then
						hit(e, "hız", 0.5)
					end
					rp2.FilterDescendantsInstances = {ch, lp.Character}
					local below = workspace:Raycast(pos, Vector3.new(0, -10, 0), rp2)
					if not below and math.abs(pr.AssemblyLinearVelocity.Y) < 3 then
						e.air = (e.air or 0) + dt2
						if e.air > 2.5 then hit(e, "uçuş", 0.4) end
					else
						e.air = 0
					end
					if now - (e.ncT or 0) > 0.6 then
						e.ncT = now
						op2.FilterDescendantsInstances = {ch, lp.Character}
						local inside = false
						for _, q in ipairs(workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(0.4, 0.4, 0.4), op2)) do
							if q.CanCollide and q.Anchored and q.Size.Magnitude > 3 then inside = true break end
						end
						e.ncn = inside and ((e.ncn or 0) + 1) or 0
						if e.ncn >= 3 then hit(e, "duvardan geçiş", 0.8) end
					end
				end
				if pr.AssemblyAngularVelocity.Magnitude > 40 then hit(e, "dönme", 0.3) end
			end
		end

		function H.susText()
			local list = {}
			for p, e in pairs(H.sus) do
				if p.Parent and e.score >= 0.5 and not H.isWL(p) then list[#list + 1] = {p, e} end
			end
			table.sort(list, function(a, b) return a[2].score > b[2].score end)
			local L = {"TAHMİNİ EXPLOIT/EXECUTOR KULLANANLAR", "(kanıt değil: davranış sinyallerinden tahmin; lag, araç, ışınlanma pedi, admin komutu yanlış alarm verebilir)", ""}
			for _, it in ipairs(list) do
				local p, e = it[1], it[2]
				local lvl = e.score >= CFG.susMin * 2 and "YÜKSEK" or (e.score >= CFG.susMin and "ŞÜPHELİ" or "düşük")
				L[#L + 1] = ("%s (@%s) skor %.1f %s [%s]"):format(p.DisplayName, p.Name, e.score, lvl, table.concat(reasons(e), ", "))
			end
			if #list == 0 then L[#L + 1] = "Şüpheli oyuncu yok." end
			return table.concat(L, "\n")
		end
		function H.susTop()
			local best, bs = nil, 0
			for p, e in pairs(H.sus) do
				if p.Parent and not H.isWL(p) and e.score > bs then best, bs = p, e.score end
			end
			return best
		end

		-- karakteri olmayan/uzakta olanın son konumuna hayalet işaret
		local ghosts = {}
		local function dropGhost(p)
			local g = ghosts[p]
			if g then pcall(function() g.part:Destroy() g.bb:Destroy() end) ghosts[p] = nil end
		end
		gui.Destroying:Connect(function() for p in pairs(ghosts) do dropGhost(p) end end)

		task.spawn(function()
			local alerted = {}
			local tick = 0
			while alive do
				local now = os.clock()
				tick += 1
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= lp and not H.isWL(p) then
						local e = st(p)
						e.score = math.max(0, e.score - 0.05)
						pcall(sample, p, e, now)
						if e.score >= CFG.susMin * 2 then
							if not alerted[p] then
								alerted[p] = true
								if S.susalert then
									local msg = "Muhtemel exploit: " .. p.Name .. " [" .. table.concat(reasons(e), ", ") .. "]"
									pushLog(msg)
									toast(msg)
								end
							end
						elseif e.score < CFG.susMin then
							alerted[p] = nil
						end
						-- hayalet işaret
						local want = false
						if want then
							local g = ghosts[p]
							if not g then
								local part = Instance.new("Part")
								part.Name = "_AM_Ghost"
								part.Anchored = true
								part.CanCollide = false
								part.CanQuery = false
								part.CanTouch = false
								part.Transparency = 1
								part.Size = Vector3.one
								part.Position = e.lastPos
								part.Parent = workspace
								local bb = Instance.new("BillboardGui")
								bb.AlwaysOnTop = true
								bb.Size = UDim2.fromOffset(220, 22)
								bb.Adornee = part
								bb.Parent = gui
								local t = Instance.new("TextLabel")
								t.BackgroundTransparency = 1
								t.Size = UDim2.fromScale(1, 1)
								t.Font = Enum.Font.GothamBold
								t.TextSize = 12
								t.TextColor3 = Color3.fromRGB(255, 190, 60)
								t.TextStrokeTransparency = 0.4
								t.Text = p.DisplayName .. " (karakter yok · son konum)"
								t.Parent = bb
								ghosts[p] = {part = part, bb = bb}
							end
						else
							dropGhost(p)
						end
					end
				end
				for p in pairs(H.sus) do
					if not p.Parent then H.sus[p] = nil alerted[p] = nil dropGhost(p) end
				end
				if tick % 5 == 0 then
					local txt = H.susText()
					for _, b in ipairs(H.susBoxes) do
						if b.Parent then b.Text = txt end
					end
				end
				task.wait(0.2)
			end
		end)

		table.insert(H.TOOLS, {page = "Şüpheli", cards = {
			{title = "Tespit", rows = {
				{"tog", "susesp"},
				{"tog", "susalert"},
				{"step", "Şüphe Eşiği (yüksek = 2x)", "susMin", 1, 10, 1},
				{"step", "Gövde Ayrılık Mesafesi", "susSplit", 6, 40, 2},
				{"step", "ESP Maks Mesafe (0 = sınırsız)", "espMax", 0, 2000, 100},
				{"stat", "Şüpheli sayısı", function()
					local n = 0
					for p, e in pairs(H.sus) do if p.Parent and e.score >= CFG.susMin and not H.isWL(p) then n += 1 end end
					return n
				end},
				{"btn", "En Şüpheliyi Target Yap", function()
					local p = H.susTop()
					if p then H.selSet("t", p) else toast("Şüpheli oyuncu yok") end
				end},
				{"btn", "Listeyi Kopyala", function()
					if typeof(setclipboard) == "function" then pcall(setclipboard, H.susText()) toast("Kopyalandı") else toast("Bu ortamda panoya kopyalama yok") end
				end},
				{"btn", "Puanları Sıfırla", function() H.sus = {} toast("Şüphe puanları sıfırlandı") end},
				{"btn", "Nasıl Çalışır?", function()
					showInfo("Her oyuncunun davranışı izlenir: gövde ayrılması, yer altı, görünmezlik, ışınlanma, aşırı hız, havada asılı kalma, duvardan geçiş, dönme, karakter yokluğu. Puanlar zamanla azalır. Bu TAHMİNDİR; oyun mekanikleri yanlış alarm verebilir.")
				end},
			}},
			{title = "Tahmini Exploit Kullananlar", w = 2, rows = {
				{"report", "Şüpheli Listesi", function() return H.susText() end, H.susBoxes},
			}},
		}})
	end)

	--------------------------------------------------------
	-- v3.9: ESP v2, akış yardımcısı, doğrulamalı ışınlanma, Eşya.anti, Dev/Lag anti,
	--       Ateş anti, arkadaş paneli, koruma merkezi, ayrıntılı rapor
	--------------------------------------------------------
	H.centerBoxes, H.friendBoxes, H.savedBoxes = {}, {}, {}
	H.friends = {list = {}, t = -99, since = {}, names = {}, prev = nil}
	H.tpLog = {}

	-- hareket izleyici: yürürken akan (stream) haritayı "spam" sanmamak için
	H.safe("hareketizi", function()
		local hist = {}
		function H.calm()
			return not H.moved and os.clock() > (H.calmAfter or 0) and not inVoid and tpGrace <= 0
		end
		task.spawn(function()
			while alive do
				local r = root()
				local now = os.clock()
				if r then
					hist[#hist + 1] = {now, r.Position}
					while #hist > 0 and now - hist[1][1] > 2 do table.remove(hist, 1) end
					H.moved = #hist > 1 and (hist[#hist][2] - hist[1][2]).Magnitude > 12
				end
				task.wait(0.25)
			end
		end)
		bind(game:GetService("UserInputService").InputBegan, function(i, gp)
			if gp then return end
			local t = i.UserInputType
			local kc = i.KeyCode
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
				or (t == Enum.UserInputType.Keyboard and kc ~= Enum.KeyCode.W and kc ~= Enum.KeyCode.A and kc ~= Enum.KeyCode.S
					and kc ~= Enum.KeyCode.D and kc ~= Enum.KeyCode.Space) then
				H.inputT = os.clock()
			end
		end)
	end)

	-- ESP v2: akıştan çıkan / karakteri olmayan / görünmez oyuncuları son konumlarıyla göster
	H.safe("esp2", function()
		H.seen, H.e2 = {}, {}
		local prevVoid, retT, lastSelfReq = false, -99, 0
		local ORG, RED, PUR = Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 70, 70), Color3.fromRGB(200, 110, 255)
		local function kill(p)
			local e = H.e2[p]
			if e then
				pcall(function() e.bb:Destroy() end)
				pcall(function() if e.part then e.part:Destroy() end end)
				H.e2[p] = nil
			end
		end
		function H.e2kill() for p in pairs(H.e2) do kill(p) end end
		gui.Destroying:Connect(function()
			H.e2kill()
			if H.specPart then pcall(function() H.specPart:Destroy() end) end
		end)
		local function show(p, mode, adn, pos, text, col)
			local e = H.e2[p]
			if e and (e.mode ~= mode or (mode == "inv" and e.adn ~= adn)) then kill(p) e = nil end
			if not e then
				e = {mode = mode, adn = adn}
				local target = adn
				if mode == "ghost" then
					local part = Instance.new("Part")
					part.Name = "_AM_Ghost2"
					part.Anchored = true
					part.CanCollide = false
					part.CanQuery = false
					part.CanTouch = false
					part.Transparency = 1
					part.Size = Vector3.one
					part.Position = pos
					part.Parent = workspace
					e.part = part
					target = part
				end
				local bb = Instance.new("BillboardGui")
				bb.Name = "_AM_E2"
				bb.AlwaysOnTop = true
				bb.Size = UDim2.fromOffset(250, 34)
				bb.StudsOffset = Vector3.new(0, mode == "inv" and 4 or 0, 0)
				bb.Adornee = target
				bb.Parent = gui
				local t = Instance.new("TextLabel")
				t.BackgroundTransparency = 1
				t.Size = UDim2.fromScale(1, 1)
				t.Font = Enum.Font.GothamBold
				t.TextSize = 12
				t.TextWrapped = true
				t.TextStrokeTransparency = 0.4
				t.Parent = bb
				e.bb, e.txt = bb, t
				H.e2[p] = e
			end
			if e.part then e.part.Position = pos end
			e.txt.Text = text
			e.txt.TextColor3 = col
		end
		local function invisible(ch)
			local vis, tot = 0, 0
			for _, d in ipairs(ch:GetChildren()) do
				if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
					tot += 1
					if d.Transparency < 0.95 then vis += 1 end
				end
			end
			return tot >= 4 and vis == 0
		end

		task.spawn(function()
			while alive do
				local now = os.clock()
				local mr = root()
				if prevVoid and not inVoid then
					retT = now
					for _, sn in pairs(H.seen) do sn.reqT = 0 end
				end
				prevVoid = inVoid
				local streaming = workspace.StreamingEnabled
				-- void dönüşünde çevremi yeniden yükle
				if S.streamassist and streaming and mr and now - retT < 15 and now - lastSelfReq > 0.6 then
					lastSelfReq = now
					local pos = mr.Position
					task.spawn(function() H.streamReq(pos, 3) end)
				end
				local reqCount = now - (H.lastStream or 0) < 1 and 2 or 0
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= lp then
						local ch = p.Character
						local pr0 = ch and ch:FindFirstChild("HumanoidRootPart")
						local pr = (pr0 and pr0:IsDescendantOf(workspace)) and pr0 or nil
						local sn = H.seen[p]
						if pr then
							if not sn then sn = {} H.seen[p] = sn end
							sn.pos, sn.t, sn.ok, sn.miss, sn.reqN = pr.Position, now, true, nil, 0
						else
							if not sn and pr0 then sn = {} H.seen[p] = sn end
							if sn then
								sn.ok = false
								sn.miss = sn.miss or now
								if pr0 and not sn.pos then sn.pos = pr0.Position end
							end
						end
						local name = p.DisplayName
						local shown = false
						if sn and not sn.ok and sn.pos then
							if S.streamassist and streaming and now - (sn.reqT or 0) > 4 and reqCount < 1 and ((sn.reqN or 0) < 6 or now - (sn.reqT or 0) > 30) and mr and (mr.Position - sn.pos).Magnitude < 400 then
								sn.reqT, sn.reqN = now, (sn.reqN or 0) + 1
								reqCount += 1
								H.lastStream = now
								local pos = sn.pos
								task.spawn(function() H.streamReq(pos, 2) end)
							end
							local age = now - (sn.miss or now)
							if not streaming and age > 10 and S.esp2 then
								local e = H.sus and H.sus[p]
								if e then e.score = math.min(20, e.score + 0.05) e.why["hayalet"] = now end
							end
						elseif pr and S.esp2 and not H.isIG(p) then
							if now - (sn.invT or 0) > 0.6 then
								sn.invT = now
								sn.inv = ch and invisible(ch) or false
							end
							if sn.inv then
								local e = H.sus and H.sus[p]
								if e then e.score = math.min(20, e.score + 0.03) e.why["görünmez"] = now end
								local d = mr and math.floor((pr.Position - mr.Position).Magnitude) or 0
								show(p, "inv", pr, nil, ("%s · GÖRÜNMEZ · %dm"):format(name, d), PUR)
								shown = true
							end
						end
						if not shown and H.e2[p] then kill(p) end
					end
				end
				for p in pairs(H.e2) do if not p.Parent then kill(p) end end
				for p in pairs(H.seen) do if not p.Parent then H.seen[p] = nil end end
				task.wait(0.15)
			end
		end)
	end)

	-- Doğrulamalı ışınlanma (karakter/HRP kontrolü, akış isteği, tekrar deneme, geri alma tespiti, günlük)
	H.safe("tpdogrula", function()
		local function tlog(s)
			H.tpLog[#H.tpLog + 1] = ("[%s] %s"):format(os.date("%H:%M:%S"), s)
			if #H.tpLog > 60 then table.remove(H.tpLog, 1) end
		end
		function H.tpLogText()
			if #H.tpLog == 0 then return "Henüz ışınlanma yok." end
			return table.concat(H.tpLog, "\n")
		end
		-- Hedef bu istemcide yüklü değilse: haritada akış isteği göndererek bul (bilinen konumlar, doğma noktaları, ızgara)
		function H.locatePlayer(p)
			H.seen = H.seen or {}
			local function found()
				local ch = p.Character
				local pr = ch and ch:FindFirstChild("HumanoidRootPart")
				if pr and pr:IsDescendantOf(workspace) then
					local sn = H.seen[p]
					if not sn then sn = {} H.seen[p] = sn end
					sn.pos, sn.t, sn.ok, sn.miss = pr.Position, os.clock(), true, nil
					return true
				end
				return false
			end
			if found() then return true end
			local mr = root()
			local origin = mr and mr.Position or Vector3.zero
			local pts, keys = {}, {}
			local function add(v)
				local k = math.floor(v.X / 150) .. "," .. math.floor(v.Z / 150)
				if keys[k] then return end
				keys[k] = true
				pts[#pts + 1] = Vector3.new(v.X, origin.Y, v.Z)
			end
			-- 1) bilinen konumlar
			local mine = H.seen[p]
			if mine and mine.pos then add(mine.pos) end
			for _, s in pairs(H.seen) do if s.pos then add(s.pos) end end
			-- 2) doğma noktaları + harita sınırı
			local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
			local n, sp, cnt = 0, 0, 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("BasePart") then
					local v = d.Position
					if math.abs(v.X) < 20000 and math.abs(v.Z) < 20000 then
						minX, maxX = math.min(minX, v.X), math.max(maxX, v.X)
						minZ, maxZ = math.min(minZ, v.Z), math.max(maxZ, v.Z)
					end
					if d:IsA("SpawnLocation") and sp < 12 then add(d.Position) sp += 1 end
					cnt += 1
					if cnt >= 30000 then break end
				end
			end
			if minX == math.huge then minX, maxX, minZ, maxZ = origin.X - 2000, origin.X + 2000, origin.Z - 2000, origin.Z + 2000 end
			-- 3) ızgara (bana yakın olandan uzağa)
			local radius = 1024
			pcall(function() radius = workspace.StreamingTargetRadius end)
			local step = math.max(300, radius * 0.9)
			local grid = {}
			local x = minX
			while x <= maxX + step * 0.5 and #grid < 200 do
				local z = minZ
				while z <= maxZ + step * 0.5 and #grid < 200 do
					grid[#grid + 1] = Vector3.new(x, origin.Y, z)
					z += step
				end
				x += step
			end
			table.sort(grid, function(a, b) return (a - origin).Magnitude < (b - origin).Magnitude end)
			for _, g in ipairs(grid) do add(g) end
			local total = math.min(#pts, 60)
			local t0 = os.clock()
			for i = 1, total do
				if H.tpCancel or not p.Parent or os.clock() - t0 > CFG.tpSearch then break end
				local pt = pts[i]
				H.streamReq(pt, 1.5)
				for _ = 1, 3 do
					if found() then return true end
					task.wait(0.15)
				end
				if i % 10 == 0 then toast(("Aranıyor… %d/%d"):format(i, total)) end
			end
			return found()
		end
		function H.tpToPlayer(p)
			if H.tpBusy then H.tpCancel = true toast("İptal ediliyor…") return end
			if not p or not p.Parent then toast("Oyuncu bulunamadı") return end
			if not root() then toast("Işınlanma: karakterin yok") return end
			H.tpBusy = true
			H.tpCancel = false
			task.spawn(function()
				local name = p.Name
				local t0 = os.clock()
				local ok, err = pcall(function()
					local function dest()
						local ch = p.Character
						local pr = ch and ch:FindFirstChild("HumanoidRootPart")
						if pr and pr:IsDescendantOf(workspace) then return pr.CFrame * CFrame.new(0, 0, 4), "canlı" end
						local sn = H.seen and H.seen[p]
						if sn and sn.pos then return CFrame.new(sn.pos + Vector3.new(0, 3, 4)), "son konum" end
						if pr then return CFrame.new(pr.Position + Vector3.new(0, 3, 4)), "son konum" end
						return nil
					end
					local cf, src = dest()
					if not cf then
						if workspace.StreamingEnabled then
							toast("Hedef yüklü değil, haritada aranıyor… (tekrar bas = iptal)")
							tlog(name .. ": hedef yüklü değil, akış taraması başlıyor")
							if H.locatePlayer(p) then
								tlog(name .. ": tarama ile bulundu")
								cf, src = dest()
							end
						else
							for _ = 1, 20 do
								task.wait(0.25)
								cf, src = dest()
								if cf then break end
							end
						end
					end
					if not cf then
						local why = H.tpCancel and "iptal edildi" or (workspace.StreamingEnabled and "hedef haritada bulunamadı (çok uzak, ölü veya karakteri yok)" or "hedefin karakteri yok")
						tlog(name .. ": " .. why)
						toast("Işınlanma başarısız: " .. why)
						return
					end
					H.tpQuiet = os.clock() + 8
					H.calmAfter = os.clock() + 4
					tpGrace = math.max(tpGrace, 3)
					fallGuard = math.max(fallGuard, 3)
					local r0 = root()
					local dist = r0 and (r0.Position - cf.Position).Magnitude or 0
					if dist > 2500 then toast(("Uyarı: hedef çok uzak (%d stud)"):format(dist)) end
					if src == "son konum" then toast("Hedef yüklü değil, son bilinen konuma gidiliyor") end
					if workspace.StreamingEnabled then
						local pos = cf.Position
						H.streamReq(pos, 2)
						cf, src = dest()
						if not cf then tlog(name .. ": akış sonrası konum kayboldu") toast("Işınlanma başarısız") return end
					end
					local reason = "bilinmiyor"
					for attempt = 1, CFG.tpTries do
						local r = root()
						if not r then reason = "karakterin yok oldu" break end
						tpGrace = math.max(tpGrace, 2)
						fallGuard = math.max(fallGuard, 2)
						r.AssemblyLinearVelocity = Vector3.zero
						r.AssemblyAngularVelocity = Vector3.zero
						r.CFrame = cf
						task.wait(0.35)
						r = root()
						if r and (r.Position - cf.Position).Magnitude <= 12 then
							local reverted = false
							for _ = 1, 6 do
								task.wait(0.2)
								tpGrace = math.max(tpGrace, 0.8)
								r = root()
								if not r or (r.Position - cf.Position).Magnitude > 30 then reverted = true break end
							end
							if not reverted then
								tlog(("%s: ışınlandı (%s, deneme %d, %.1f sn)"):format(name, src, attempt, os.clock() - t0))
								toast("Işınlandı: " .. p.DisplayName .. (src == "son konum" and " (son konum)" or ""))
								tpGrace = math.max(tpGrace, 1)
								H.tpDoneT = os.clock()
								return
							end
							reason = "sunucu konumu geri aldı (reddetti)"
						else
							reason = "yeni konum onaylanmadı"
						end
						tlog(("%s: deneme %d başarısız — %s"):format(name, attempt, reason))
						if os.clock() - t0 > CFG.tpTimeout then reason = reason .. " (zaman aşımı)" break end
						local n2, s2 = dest()
						if n2 then cf, src = n2, s2 end
					end
					tlog(name .. ": BAŞARISIZ — " .. reason)
					toast("Işınlanma başarısız: " .. reason)
				end)
				if not ok then
					tlog(name .. ": hata — " .. tostring(err))
					toast("Işınlanma hatası: " .. tostring(err))
				end
				H.tpBusy = false
			end)
		end
	end)

	-- Eşya.anti: etrafa/üstüne yığılan yeni parçaları (spam) etkisiz bırak
	H.safe("esyaanti", function()
		local born = os.clock()
		H.esya = {orig = setmetatable({}, {__mode = "k"}), win = {}, hot = 0, n = 0, who = {}}
		local function owned(i)
			local m = i
			while m and m ~= workspace do
				if m:IsA("Accessory") then return true end
				if m:IsA("Model") and (Players:GetPlayerFromCharacter(m) or Players:FindFirstChild(m.Name) or m:FindFirstChildOfClass("Humanoid")) then return true end
				m = m.Parent
			end
			return false
		end
		-- akisla yeni gelen bir oyuncunun parcalari "yeni esya" sanilmasin
		local function nearPlayer(part)
			local pp = part.Position
			for _, p in ipairs(Players:GetPlayers()) do
				local c = p.Character
				local pr = c and c:FindFirstChild("HumanoidRootPart")
				if pr and (pr.Position - pp).Magnitude < 14 then return true end
			end
			return false
		end
		local function neutral(part)
			if H.esya.orig[part] or not part.Parent or os.clock() < (H.noHideUntil or 0) then return end
			if owned(part) or nearPlayer(part) then return end
			H.esya.orig[part] = {part.CanCollide, part.CanTouch}
			part.CanCollide = false
			part.CanTouch = false
			if S.esyahide then part.LocalTransparencyModifier = 1 H.esya.orig[part][3] = true end
			H.esya.n += 1
		end
		function H.esyaRestore()
			for part, o in pairs(H.esya.orig) do
				if part.Parent then
					part.CanCollide, part.CanTouch = o[1], o[2]
					if o[3] then part.LocalTransparencyModifier = 0 end
				end
				H.esya.orig[part] = nil
			end
			H.esya.hot, H.esya.win = 0, {}
			toast("Eşyalar geri getirildi")
		end
		-- onarim: yanlislikla etkisiz kalan oyuncu parcalarini geri ver
		task.spawn(function()
			while alive do
				task.wait(1)
				for part, o in pairs(H.esya.orig) do
					if part.Parent and (owned(part) or nearPlayer(part)) then
						part.CanCollide, part.CanTouch = o[1], o[2]
						if o[3] then part.LocalTransparencyModifier = 0 end
						H.esya.orig[part] = nil
					end
				end
			end
		end)
		bind(workspace.DescendantAdded, function(i)
			if not S.esyaanti or not i:IsA("BasePart") then return end
			local now = os.clock()
			if now - born < 8 or not (H.calm and H.calm()) or now - (H.inputT or -9) < 0.5 then return end
			local r = root()
			if not r or i.Size.Magnitude > 120 then return end
			if (i.Position - r.Position).Magnitude > CFG.esyaR or owned(i) or nearPlayer(i) then return end
			local w = H.esya.win
			w[#w + 1] = {now, i}
			while #w > 0 and now - w[1][1] > 2 do table.remove(w, 1) end
			if #w >= CFG.esyaTrig and H.esya.hot < now then
				H.esya.hot = now + 10
				local who, bd = nil, 80
				for p, d in pairs(cache) do
					local pr = d.root
					if pr and pr.Parent then
						local dd = (pr.Position - i.Position).Magnitude
						if dd < bd then who, bd = p, dd end
					end
				end
				local nm = who and who.Name or "?"
				H.esya.who[nm] = (H.esya.who[nm] or 0) + 1
				flag("esyaanti", "Eşya spamı engellendi (yakın: " .. nm .. ")")
				for _, it in ipairs(w) do neutral(it[2]) end
			end
			if H.esya.hot > now then neutral(i) end
		end)
	end)

	-- Dev/Lag anti: ağır/dev avatarları gizle, FPS çökerse otomatik kalkan
	H.safe("devlag", function()
		H.dev = {hid = setmetatable({}, {__mode = "k"}), heavy = {}, fps = 60, shield = false, list = {}}
		local acc, frames = 0, 0
		bind(RS.Heartbeat, function(dt)
			acc += dt
			frames += 1
			if acc >= 1 then H.dev.fps = (os.clock() < (H.calmAfter or 0)) and 60 or (frames / acc) acc, frames = 0, 0 end
		end)
		local function unhide(p)
			for inst, o in pairs(H.dev.hid) do
				if o[1] == p or p == nil then
					if inst.Parent then
						if o[2] == "fx" then inst.Enabled = true else inst.LocalTransparencyModifier = 0 end
					end
					H.dev.hid[inst] = nil
				end
			end
		end
		function H.devRestoreAll()
			unhide(nil)
			H.dev.heavy = {}
			if H.dev.q then pcall(function() settings().Rendering.QualityLevel = H.dev.q end) H.dev.q = nil end
			H.dev.shield = false
		end
		function H.devText()
			local L = {("Dev/Lag raporu · FPS %d · kalkan %s"):format(H.dev.fps, H.dev.shield and "AÇIK" or "kapalı"), ""}
			for i, it in ipairs(H.dev.list) do
				if i > 15 then break end
				L[#L + 1] = ("%s: %d parça, %d efekt%s"):format(it[1].Name, it[2], it[3], H.dev.heavy[it[1]] and "  [GİZLİ]" or "")
			end
			if #H.dev.list == 0 then L[#L + 1] = "Veri yok (koruma açık mı?)" end
			return table.concat(L, "\n")
		end
		task.spawn(function()
			local low, high = 0, 0
			while alive do
				task.wait(0.5)
				if not S.devlaganti then
					if next(H.dev.hid) or H.dev.shield then H.devRestoreAll() end
					low, high = 0, 0
				else
					if H.dev.fps < CFG.devFps then low += 0.5 high = 0 else low = 0 high += 0.5 end
					if low >= 3 and not H.dev.shield and #Players:GetPlayers() > 1 then
						H.dev.shield = true
						flag("devlaganti", "FPS düştü: lag kalkanı açıldı")
					elseif H.dev.shield and high >= 6 then
						H.dev.shield = false
						if H.dev.q then pcall(function() settings().Rendering.QualityLevel = H.dev.q end) H.dev.q = nil end
						toast("Lag kalkanı kapandı, FPS düzeldi")
					end
					local list = {}
					for p, d in pairs(cache) do
						if d.char and d.char.Parent and not H.isWL(p) then list[#list + 1] = {p, #d.parts, #d.fx} end
					end
					table.sort(list, function(a, b) return a[2] > b[2] end)
					H.dev.list = list
					local keep = {}
					for i, it in ipairs(list) do
						local p, n, nfx = it[1], it[2], it[3]
						local d = cache[p]
						local giant = false
						local okS, size = pcall(function() return d.char:GetExtentsSize() end)
						if okS and d.root and size.Y > CFG.giantY and os.clock() > (H.calmAfter or 0) then giant = true end
						local heavy = n > CFG.devParts or nfx > 40 or giant
						if not heavy and H.dev.shield and i <= 3 and n > 150 then heavy = true end
						if heavy then
							keep[p] = true
							if not H.dev.heavy[p] then
								H.dev.heavy[p] = true
								flag("devlaganti", ("Ağır/dev avatar tespit edildi (gizlenmez): %s (%d parça)"):format(p.Name, n))
							end
							for _, f in ipairs(d.fx) do
								if f.Parent and f.Enabled then
									H.dev.hid[f] = {p, "fx"}
									f.Enabled = false
								end
							end
						end
					end
					for p in pairs(H.dev.heavy) do
						if not keep[p] then H.dev.heavy[p] = nil unhide(p) end
					end
				end
			end
		end)
	end)

	-- Ateş anti: ateş/duman/patlama/parçacık yağmurunu (spam) kapat
	H.safe("atesanti", function()
		local born = os.clock()
		H.fire = {orig = setmetatable({}, {__mode = "k"}), win = {}, hot = 0, n = 0}
		local function isAtes(i)
			return i:IsA("ParticleEmitter") or i:IsA("Fire") or i:IsA("Smoke") or i:IsA("Sparkles") or i:IsA("Explosion")
		end
		local function fxPos(i)
			local p = i.Parent
			if p and p:IsA("BasePart") then return p.Position end
			if p and p:IsA("Attachment") then return p.WorldPosition end
			if i:IsA("Explosion") then return i.Position end
			return nil
		end
		local function mine(i)
			local c = lp.Character
			if c and i:IsDescendantOf(c) then return true end
			local m = i
			while m and m ~= workspace do
				if m:IsA("Model") then
					local pl = Players:GetPlayerFromCharacter(m)
					if pl and H.isWL(pl) then return true end
				end
				m = m.Parent
			end
			return false
		end
		local function kill(i)
			if H.fire.orig[i] ~= nil or not i.Parent or os.clock() < (H.noHideUntil or 0) then return end
			if i:IsA("Explosion") then
				H.fire.orig[i] = {i.Visible}
				i.Visible = false
			else
				H.fire.orig[i] = {i.Enabled}
				i.Enabled = false
			end
			H.fire.n += 1
		end
		function H.fireRestore()
			for i, o in pairs(H.fire.orig) do
				if i.Parent then
					if i:IsA("Explosion") then i.Visible = o[1] else i.Enabled = o[1] end
				end
				H.fire.orig[i] = nil
			end
			H.fire.hot, H.fire.win = 0, {}
			toast("Efektler geri getirildi")
		end
		bind(workspace.DescendantAdded, function(i)
			if not S.atesanti or not isAtes(i) then return end
			local now = os.clock()
			if now - born < 8 or not (H.calm and H.calm()) or mine(i) then return end
			local w = H.fire.win
			w[#w + 1] = {now, i}
			while #w > 0 and now - w[1][1] > 1 do table.remove(w, 1) end
			if #w >= CFG.fireRate and H.fire.hot < now then
				H.fire.hot = now + 8
				flag("atesanti", "Ateş/efekt spamı engellendi")
				for _, it in ipairs(w) do kill(it[2]) end
			end
			if H.fire.hot > now then kill(i) end
		end)
	end)

	-- Arkadaş paneli: çevrimiçi arkadaşlar, hangi oyunda, ne zamandır orada
	H.safe("arkadas", function()
		local MPS = game:GetService("MarketplaceService")
		local F = H.friends
		local function ago(s)
			s = math.max(0, math.floor(s))
			if s < 60 then return s .. " sn" end
			if s < 3600 then return math.floor(s / 60) .. " dk" end
			return math.floor(s / 3600) .. " sa " .. math.floor(s % 3600 / 60) .. " dk"
		end
		local function gameName(pid)
			if not pid or pid == 0 then return nil end
			local n = F.names[pid]
			if n == nil then
				F.names[pid] = false
				task.spawn(function()
					local ok, info = pcall(function() return MPS:GetProductInfo(pid) end)
					if ok and info and type(info.Name) == "string" and info.Name ~= "" then
						F.names[pid] = info.Name
					else
						F.names[pid] = "Place " .. pid
						task.delay(60, function() F.names[pid] = nil end) -- sonra yeniden dene
					end
				end)
			end
			return n or nil
		end
		-- Boş metin Lua'da "doğru" sayılır: LastLocation "" ise ad boş kalıyordu.
		local function filled(v) if type(v) == "string" and v ~= "" then return v end end
		function H.gameLabel(f)
			local pid = f.PlaceId
			return gameName(pid) or filled(f.LastLocation)
				or ((pid and pid ~= 0) and ("Place " .. pid)) or "oyun gizli (gizlilik ayarı)"
		end
		-- Oyun adı gelene kadar (en çok 6 sn) bekleyip bildirir.
		function H.friendAnnounce(f, make)
			task.spawn(function()
				gameName(f.PlaceId)
				local t0 = os.clock()
				while f.PlaceId and F.names[f.PlaceId] == false and os.clock() - t0 < 6 do task.wait(0.2) end
				if not alive then return end
				H.nextIcon = f.VisitorId
				H.nextAction = H.friendAction and H.friendAction(f)
				toastHook(make(H.gameLabel(f)))
			end)
		end
		local function ingame(f) return f.LocationType == 4 or f.LocationType == 1 or (f.PlaceId and f.PlaceId ~= 0) end
		function H.friendsRefresh(force)
			if F.busy then return end
			if not force and os.clock() - F.t < 12 then return end
			F.busy = true
			task.spawn(function()
				local ok, res = pcall(function() return lp:GetFriendsOnline(200) end)
				F.busy = false
				F.t = os.clock()
				if not ok or type(res) ~= "table" then
					F.err = tostring(res)
					return
				end
				F.err = nil
				local now, cur = os.time(), {}
				for _, f in ipairs(res) do
					local id = f.VisitorId
					local key = tostring(f.PlaceId or f.LastLocation or "")
					cur[id] = key
					local s = F.since[id]
					if not s or s.key ~= key then F.since[id] = {key = key, t = now} end
					gameName(f.PlaceId)
					if F.prev then
						if F.prev[id] == nil then pcall(H.followEvent, f, "online")
						elseif F.prev[id] ~= key and ingame(f) then pcall(H.followEvent, f, "game") end
					end
					if F.prev and S.friendon then
						if F.prev[id] == nil then
							H.nextIcon = id
							toast("Arkadaş çevrimiçi: " .. tostring(f.DisplayName or f.UserName))
						elseif F.prev[id] ~= key and ingame(f) then
							local who = tostring(f.DisplayName or f.UserName)
							H.friendAnnounce(f, function(g) return who .. " oyuna girdi: " .. g end)
						end
					end
				end
				for id in pairs(F.since) do if cur[id] == nil then F.since[id] = nil end end
				F.prev = cur
				F.list = res
				table.sort(F.list, function(a, b)
					local ia, ib = ingame(a) and 1 or 0, ingame(b) and 1 or 0
					if ia ~= ib then return ia > ib end
					return tostring(a.UserName) < tostring(b.UserName)
				end)
			end)
		end
		function H.friendRows()
			local out, now = {}, os.time()
			for _, f in ipairs(F.list) do
				local s = F.since[f.VisitorId]
				local ig = (ingame(f) or Players:GetPlayerByUserId(f.VisitorId) ~= nil) and true or false
				local where
				if ig then where = H.gameLabel(f) else where = filled(f.LastLocation) or "çevrimiçi" end
				out[#out + 1] = {
					name = tostring(f.DisplayName or f.UserName), user = tostring(f.UserName), where = where,
					dur = s and (now - s.t) or 0, here = ((f.GameId ~= nil and f.GameId == game.JobId) or Players:GetPlayerByUserId(f.VisitorId) ~= nil), ig = ig, id = f.VisitorId,
				}
			end
			return out
		end
		function H.friendSig()
			local t = {}
			for _, r in ipairs(H.friendRows()) do t[#t + 1] = ("%s|%s|%d|%s|%s"):format(tostring(r.id), r.where, math.floor(r.dur / 60), tostring(r.here), tostring(H.followed and H.followed[r.id] ~= nil)) end
			return math.floor((os.clock() - F.t) / 15) .. tostring(F.err or "") .. table.concat(t, ";")
		end
		function H.friendText()
			local L = {}
			if F.err then L[#L + 1] = "Arkadaş listesi alınamadı: " .. F.err L[#L + 1] = "(Bu executor GetFriendsOnline'ı desteklemiyor olabilir)" L[#L + 1] = "" end
			local n, g = #F.list, 0
			for _, f in ipairs(F.list) do if ingame(f) then g += 1 end end
			L[#L + 1] = ("ÇEVRİMİÇİ ARKADAŞLAR: %d · oyunda: %d"):format(n, g)
			L[#L + 1] = "(süre: menü bu durumu ilk gördüğünden beri, en az)"
			L[#L + 1] = ""
			local now = os.time()
			for _, f in ipairs(F.list) do
				local s = F.since[f.VisitorId]
				local dur = s and ago(now - s.t) or "?"
				local where
				if ingame(f) then
					where = H.gameLabel(f)
					if f.GameId and f.GameId == game.JobId then where = where .. "  (SENİN SUNUCUNDA)" end
				else
					where = filled(f.LastLocation) or "çevrimiçi"
				end
				L[#L + 1] = ("%s (@%s)\n   %s · %s"):format(tostring(f.DisplayName or f.UserName), tostring(f.UserName), where, dur)
			end
			if n == 0 and not F.err then L[#L + 1] = "Şu an çevrimiçi arkadaş görünmüyor (ya da liste yenilenmedi)." end
			return table.concat(L, "\n")
		end
		task.spawn(function()
			while alive do
				pcall(H.friendsRefresh)
				local txt = H.friendText()
				local sig = H.friendSig()
				for _, b in ipairs(H.friendBoxes) do
					if b.Parent then b.Text = b:GetAttribute("AMF") and sig or txt end
				end
				task.wait(5)
			end
		end)
	end)

	-- Arkadaş paneli arayüzü (kartlar, durum noktası, animasyon) + düğme basma animasyonu
	H.safe("arkadasui", function()
		local C_BG, C_ROW = Color3.fromRGB(20, 20, 26), Color3.fromRGB(34, 34, 43)
		local GREEN, BLUE, GRAY = Color3.fromRGB(80, 220, 120), Color3.fromRGB(90, 160, 255), Color3.fromRGB(150, 150, 165)
		local function lab(parent, txt, size, bold, col, pos, sz)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Position, l.Size = pos, sz
			l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
			l.TextSize = size
			l.TextColor3 = col
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.TextTruncate = Enum.TextTruncate.AtEnd
			l.Text = txt
			l.Parent = parent
			return l
		end
		local function ago(s)
			if s < 60 then return "az önce" end
			if s < 3600 then return math.floor(s / 60) .. " dk" end
			return math.floor(s / 3600) .. " sa " .. math.floor(s % 3600 / 60) .. " dk"
		end
		function H.friendView(parent, height, order)
			local maxH = math.max(230, gui.AbsoluteSize.Y - 190)
			local sf = Instance.new("ScrollingFrame")
			sf.Size = UDim2.new(1, -4, 0, math.min(height or 320, maxH))
			sf.LayoutOrder = order or 0
			sf.BackgroundColor3 = C_BG
			sf.BorderSizePixel = 0
			sf.ScrollBarThickness = 5
			sf.CanvasSize = UDim2.new()
			sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
			sf.ScrollingDirection = Enum.ScrollingDirection.Y
			sf.ElasticBehavior = Enum.ElasticBehavior.Never
			sf.Active = true
			sf.Parent = parent
			corner(sf, 10)
			local ll = Instance.new("UIListLayout")
			ll.Padding = UDim.new(0, 5)
			ll.SortOrder = Enum.SortOrder.LayoutOrder
			ll.Parent = sf
			local pd = Instance.new("UIPadding")
			pd.PaddingTop, pd.PaddingBottom = UDim.new(0, 6), UDim.new(0, 10)
			pd.PaddingLeft, pd.PaddingRight = UDim.new(0, 6), UDim.new(0, 8)
			pd.Parent = sf
			local sig = Instance.new("TextLabel") -- görünmez: metin değişince liste yenilenir
			sig.Name = "_sig"
			sig.Visible = false
			sig.Size = UDim2.new()
			sig.BackgroundTransparency = 1
			sig.Text = ""
			sig.LayoutOrder = -1
			sig.Parent = sf
			sig:SetAttribute("AMF", true)
			local qb = Instance.new("TextBox")
			qb.Name = "_AM_Q"
			qb.LayoutOrder = -2
			qb.Size = UDim2.new(1, 0, 0, 28)
			qb.BackgroundColor3 = C_ROW
			qb.BorderSizePixel = 0
			qb.Font, qb.TextSize, qb.TextColor3 = Enum.Font.Gotham, 12, Color3.new(1, 1, 1)
			qb.PlaceholderText = "Ara: ad veya @kullanıcı adı"
			qb.PlaceholderColor3 = GRAY
			qb.ClearTextOnFocus = false
			qb.Text = H.frQ or ""
			qb.Parent = sf
			corner(qb, 8)
			bind(qb:GetPropertyChangedSignal("Text"), function()
				H.frQ = qb.Text
				sig.Text = tostring(os.clock())
			end)
			local first = true
			local function rebuild()
				local keep = sf.CanvasPosition
				for _, c in ipairs(sf:GetChildren()) do
					if c.Name == "_AM_FR" then c:Destroy() end
				end
				local rows = H.friendRows and H.friendRows() or {}
				local g = 0
				for _, r in ipairs(rows) do if r.ig then g += 1 end end
				local age = math.max(0, math.floor(os.clock() - (H.friends.t or 0)))
				local onN = 0
				for _, r in ipairs(rows) do if not r.off then onN += 1 end end
				local hd = ("%d çevrimiçi · %d oyunda · %d çevrimdışı · takipte %d · güncelleme %s"):format(onN, g, #rows - onN, H.followCount and H.followCount() or 0, age > 600 and "?" or (age .. " sn önce"))
				if H.friends.err then hd = "Liste alınamadı: " .. tostring(H.friends.err):sub(1, 60) end
				local head = lab(sf, hd, 12, true, Color3.new(1, 1, 1), UDim2.new(), UDim2.new(1, 0, 0, 22))
				head.Name = "_AM_FR"
				head.LayoutOrder = 0
				if #rows == 0 then
					local e = lab(sf, H.friends.err and "Liste alınamadı (executor desteklemiyor olabilir)" or "Şu an çevrimiçi arkadaş görünmüyor", 12, false, GRAY, UDim2.new(), UDim2.new(1, 0, 0, 40))
					e.Name = "_AM_FR"
					e.LayoutOrder = 1
					e.TextWrapped = true
				end
				for i, r in ipairs(rows) do
					local fol = H.followed and H.followed[r.id] ~= nil
					local row = Instance.new("Frame")
					row.Name = "_AM_FR"
					row.LayoutOrder = i
					row.Size = UDim2.new(1, 0, 0, 64)
					row.BackgroundColor3 = C_ROW
					row.BackgroundTransparency = (UI.noanim or not first) and 0 or 1
					row.BorderSizePixel = 0
					row.Parent = sf
					corner(row, 10)
					if fol then
						local st0 = Instance.new("UIStroke")
						st0.Color = Color3.fromRGB(255, 200, 60)
						st0.Thickness = 1.2
						st0.Parent = row
					end
					local col = r.off and Color3.fromRGB(105, 105, 118) or (r.ig and GREEN or BLUE)
					local av = Instance.new("ImageLabel")
					av.Position = UDim2.fromOffset(8, 9)
					av.Size = UDim2.fromOffset(46, 46)
					av.BackgroundColor3 = col
					av.BorderSizePixel = 0
					av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(r.id) .. "&w=150&h=150"
					av.ImageTransparency = r.off and 0.5 or 0
					av.Parent = row
					corner(av, 23)
					local dot = Instance.new("Frame")
					dot.Position = UDim2.fromOffset(40, 41)
					dot.Size = UDim2.fromOffset(12, 12)
					dot.BackgroundColor3 = col
					dot.BorderSizePixel = 0
					dot.Parent = row
					corner(dot, 6)
					local st = Instance.new("UIStroke")
					st.Color = C_ROW
					st.Thickness = 2
					st.Parent = dot
					if r.ig and not UI.noanim then
						H.TW:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.65}):Play()
					end
					lab(row, r.name, 14, true, Color3.new(1, 1, 1), UDim2.fromOffset(64, 6), UDim2.new(1, -150, 0, 18))
					lab(row, "@" .. r.user, 11, false, Color3.fromRGB(190, 190, 205), UDim2.fromOffset(64, 24), UDim2.new(1, -150, 0, 14))
					lab(row, r.off and r.where or (r.where .. "  ·  " .. ago(r.dur)), 11, false, GRAY, UDim2.fromOffset(64, 40), UDim2.new(1, -72, 0, 16))
					local fb = Instance.new("TextButton")
					fb.AnchorPoint = Vector2.new(1, 0)
					fb.Position = UDim2.new(1, -8, 0, 6)
					fb.Size = UDim2.fromOffset(76, 22)
					fb.Font = Enum.Font.GothamBold
					fb.TextSize = 10
					fb.AutoButtonColor = false
					fb.Text = fol and "TAKİPTE" or "TAKİP ET"
					fb.TextColor3 = fol and Color3.fromRGB(20, 20, 24) or Color3.new(1, 1, 1)
					fb.BackgroundColor3 = fol and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(60, 60, 75)
					fb.Parent = row
					corner(fb, 8)
					bind(fb.Activated, function()
						if H.followToggle then H.followToggle(r.id, r.name) end
						rebuild()
					end)
					if r.here then
						local b = lab(row, "SENİN SUNUCUNDA", 9, true, Color3.fromRGB(20, 20, 24), UDim2.new(1, -124, 0, 30), UDim2.fromOffset(116, 14))
						b.TextXAlignment = Enum.TextXAlignment.Center
						b.BackgroundTransparency = 0
						b.BackgroundColor3 = GREEN
						corner(b, 7)
					end
					if first and not UI.noanim then
						task.delay(math.min(i, 12) * 0.035, function()
							if row.Parent then H.TW:Create(row, TweenInfo.new(0.25), {BackgroundTransparency = 0}):Play() end
						end)
					end
				end
				first = false
				task.defer(function()
					task.wait()
					if sf.Parent then sf.CanvasPosition = keep end
				end)
			end
			bind(sig:GetPropertyChangedSignal("Text"), rebuild)
			rebuild()
			return sf, sig
		end
		function H.friendPanel()
			local old = gui:FindFirstChild("_AM_Viewer")
			if old then old:Destroy() end
			local f = Instance.new("Frame")
			f.Name = "_AM_Viewer"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Size = UDim2.fromOffset(380, 340)
			f.ZIndex = 60
			f.Active = true
			f.Parent = gui
			corner(f, 12)
			paint(function() if f.Parent then f.BackgroundColor3 = COL.bg end end)
			local ttl = lab(f, "Arkadaşlar", 14, true, Color3.new(1, 1, 1), UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 22))
			ttl.Active = true
			makeDrag(ttl, f)
			local sf, sig = H.friendView(f, 250, 0)
			sf.Position = UDim2.fromOffset(10, 32)
			sf.Size = UDim2.new(1, -20, 1, -80)
			table.insert(H.friendBoxes, sig)
			local function b(txt, x, cb)
				local bb = Instance.new("TextButton")
				bb.Position = UDim2.new(x, 10, 1, -40)
				bb.Size = UDim2.new(0.5, -14, 0, 30)
				bb.Font = Enum.Font.GothamBold
				bb.TextSize = 13
				bb.TextColor3 = Color3.new(1, 1, 1)
				bb.Text = txt
				bb.Parent = f
				corner(bb, 8)
				paint(function() if bb.Parent then bb.BackgroundColor3 = COL.tab end end)
				bind(bb.Activated, cb)
			end
			b("Yenile", 0, function() if H.friendsRefresh then H.friendsRefresh(true) end end)
			b("Kapat", 0.5, function() f:Destroy() end)
		end
		-- küçük "canlılık": düğmeye basınca hafifçe küçülüp geri yaylanır
		function H.animateButtons(root)
			local function wire(b)
				if not b:IsA("TextButton") or b:FindFirstChild("_AM_PS") or b:FindFirstAncestor("_AM_Toasts") then return end
				local sc = Instance.new("UIScale")
				sc.Name = "_AM_PS"
				sc.Parent = b
				bind(b.InputBegan, function(i)
					if not UI.noanim and isTap(i) then H.TW:Create(sc, TweenInfo.new(0.08), {Scale = 0.95}):Play() end
				end)
				bind(b.InputEnded, function(i)
					if isTap(i) then H.TW:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back), {Scale = 1}):Play() end
				end)
			end
			for _, d in ipairs(root:GetDescendants()) do pcall(wire, d) end
			bind(root.DescendantAdded, function(d)
				if d:IsA("TextButton") then task.defer(pcall, wire, d) end
			end)
		end
	end)

	-- Koruma Merkezi metni + ayrıntılı rapor
	H.safe("merkez", function()
		local MAP = {esyaanti = "esyaanti", devlaganti = "devlag", atesanti = "atesanti"}
		local function modOf(k)
			for _, m in ipairs(H.modList or {}) do if m[1] == k then return m end end
		end
		function H.centerText()
			local on = 0
			for _, k in ipairs(ANTI) do if S[k] then on += 1 end end
			local L = {("KORUMA MERKEZİ · açık %d/%d"):format(on, #ANTI), ""}
			local now = os.clock()
			for _, k in ipairs(ANTI) do
				local nm = (H.INFO and H.INFO[k] and H.INFO[k][1]) or (H.INFO2 and H.INFO2[k] and H.INFO2[k][1]) or k
				local st
				if not S[k] then
					st = "KAPALI"
				else
					local m = modOf(k)
					local lf = MAP[k] and H.errtxt[MAP[k]]
					if lf then
						st = "YÜKLENEMEDİ: " .. lf:sub(1, 60)
					elseif m and m.off then
						st = "DURDURULDU (otomatik kurtarma): " .. tostring(m.last):sub(1, 60)
					elseif m and (m.errs or 0) > 0 then
						st = "ÇALIŞIYOR (" .. m.errs .. " hata kurtarıldı)"
					else
						st = "ÇALIŞIYOR"
					end
				end
				local c = counts[k] or 0
				local last = lastLog[k] and (" · son: " .. math.floor(now - lastLog[k]) .. " sn önce") or ""
				local why = ""
				if S[k] and c == 0 then why = " · henüz tetiklenmedi" end
				L[#L + 1] = ("%s — %s · %d engel%s%s"):format(nm, st, c, last, why)
			end
			L[#L + 1] = ""
			if #H.fails > 0 then
				L[#L + 1] = "YÜKLENEMEYEN MODÜLLER (Yeniden Dene düğmesi):"
				for _, n in ipairs(H.fails) do L[#L + 1] = "  " .. n .. ": " .. tostring(H.errtxt[n]):sub(1, 90) end
			else
				L[#L + 1] = "Tüm modüller yüklü."
			end
			local sick = {}
			for _, m in ipairs(H.modList or {}) do
				if (m.errs or 0) > 0 then sick[#sick + 1] = ("  %s: %d hata, %d kez durduruldu"):format(m[1], m.errs, m.cut or 0) end
			end
			if #sick > 0 then L[#L + 1] = "" L[#L + 1] = "KURTARILAN MODÜL HATALARI:" for _, s in ipairs(sick) do L[#L + 1] = s end end
			return table.concat(L, "\n")
		end
		function H.fullReport()
			local L = {}
			local function add(s) L[#L + 1] = tostring(s) end
			local function sec(t) add("") add("=== " .. t .. " ===") end
			add(("ADMIN MENÜ RAPORU · v%s · %s"):format(H.VER, os.date("%Y-%m-%d %H:%M:%S")))
			sec("ORTAM")
			local exe = "?"
			pcall(function()
				if identifyexecutor then
					local a, b = identifyexecutor()
					exe = tostring(a) .. (b and (" " .. tostring(b)) or "")
				end
			end)
			add("Executor: " .. exe)
			add(("PlaceId %s · JobId %s"):format(tostring(game.PlaceId), tostring(game.JobId)))
			add(("Oyuncu %d · StreamingEnabled %s · Dokunmatik %s"):format(#Players:GetPlayers(), tostring(workspace.StreamingEnabled), tostring(game:GetService("UserInputService").TouchEnabled)))
			add(("Ping %d ms · FPS %s"):format(math.floor(lp:GetNetworkPing() * 1000), H.dev and math.floor(H.dev.fps) or "?"))
			for _, fn in ipairs({"writefile", "readfile", "setclipboard", "loadstring", "identifyexecutor"}) do
				add(fn .. ": " .. ((getgenv and getgenv()[fn]) and "var" or (typeof(_G[fn]) == "function" and "var" or "?")))
			end
			sec("MODÜLLER")
			add(("Yüklenen: %d · yüklenemeyen: %d · Menü 2: %s"):format(H.mods, #H.fails, tostring(H.m2ok)))
			for _, n in ipairs(H.fails) do add("  [!] " .. n .. ": " .. tostring(H.errtxt[n])) end
			if H.m2ok == false then add("  [!] Menü 2: " .. tostring(H.m2err)) end
			sec("KORUMA DURUMU")
			add(H.centerText())
			sec("TEŞHİS")
			add(H.diagText or "(tarama yapılmadı)")
			sec("KONSOL HATALARI (son 40)")
			for i = math.max(1, #H.errs - 39), #H.errs do add(H.errs[i]) end
			if #H.errs == 0 then add("(yok)") end
			sec("LOG (son 30)")
			for i = math.max(1, #logs - 29), #logs do add(logs[i]) end
			sec("IŞINLANMA GÜNLÜĞÜ")
			add(H.tpLogText and H.tpLogText() or "-")
			sec("VOID/IŞINLANMA SONRASI KAYIP TEŞHİSİ")
			add(H.vanishText and H.vanishText() or "-")
			sec("ŞÜPHELİLER")
			add(H.susText and H.susText() or "-")
			sec("DEV/LAG")
			add(H.devText and H.devText() or "-")
			sec("AÇIK ANAHTARLAR")
			local on = {}
			for _, k in ipairs(FLAGS) do if S[k] then on[#on + 1] = k end end
			add(table.concat(on, ", "))
			sec("SAYISAL AYARLAR")
			local ks = {}
			for k in pairs(CFG) do ks[#ks + 1] = k end
			table.sort(ks)
			for _, k in ipairs(ks) do add(k .. " = " .. tostring(CFG[k])) end
			return table.concat(L, "\n")
		end
		function H.reportExport()
			local text = H.fullReport()
			local file = "AdminMenu_rip_rapor_" .. os.date("%m%d_%H%M%S") .. ".txt"
			local saved = false
			if typeof(writefile) == "function" then saved = pcall(writefile, file, text) end
			if typeof(setclipboard) == "function" then pcall(setclipboard, text) end
			toast(saved and ("Rapor kaydedildi: " .. file) or "Rapor panoya kopyalandı (dosya yazılamadı)")
			H.viewer("Ayrıntılı rapor", text)
		end
	end)

	-- Kayıp oyuncu kurtarma: void/ışınlanma sonrası oyuncular görünmezse nedenini bul, menü gizlediyse geri aç, akışı iste
	H.safe("kurtar", function()
		H.vanish = {log = {}}
		local function addLog(s)
			local t = H.vanish.log
			t[#t + 1] = ("[%s] %s"):format(os.date("%H:%M:%S"), s)
			if #t > 60 then table.remove(t, 1) end
		end
		function H.vanishText()
			if #H.vanish.log == 0 then return "Henüz void/ışınlanma sonrası kontrol yapılmadı." end
			return table.concat(H.vanish.log, "\n")
		end
		function H.vanishNote(s) addLog(s) end
		local function snap(tag, reattach)
			local streaming = workspace.StreamingEnabled
			local bad, total, reqs, details = {}, 0, 0, {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp then
					total += 1
					local ch = p.Character
					local pr = ch and ch:FindFirstChild("HumanoidRootPart")
					local inWs = ch and ch:IsDescendantOf(workspace)
					local parts, hidLTM, hidTr = 0, 0, 0
					local why
					if ch and inWs then
						for _, d in ipairs(ch:GetDescendants()) do
							if d:IsA("BasePart") then
								parts += 1
								if d.LocalTransparencyModifier >= 0.9 then hidLTM += 1 end
								if d.Transparency >= 0.95 then hidTr += 1 end
							end
						end
					end
					if not ch then
						why = "karakter yok (akış dışı / yüklenmedi)"
					elseif not inWs then
						why = "karakter workspace dışında"
						if #details < 4 then
							details[#details + 1] = ("   > %s: Parent=%s çocuk=%d HRP=%s"):format(p.Name, tostring(ch.Parent), #ch:GetChildren(), tostring(ch:FindFirstChild("HumanoidRootPart") ~= nil))
						end
					elseif not pr then
						why = "HumanoidRootPart yok (tam yüklenmedi)"
					elseif hidLTM > 0 then
						why = ("YEREL GİZLEME (%d/%d parça) -> geri açıldı"):format(hidLTM, parts)
						for _, d in ipairs(ch:GetDescendants()) do
							if d:IsA("BasePart") and d.LocalTransparencyModifier >= 0.9 then
								d.LocalTransparencyModifier = 0
								if H.dev then H.dev.hid[d] = nil end
								local o = H.esya and H.esya.orig[d]
								if o then d.CanCollide, d.CanTouch = o[1], o[2] H.esya.orig[d] = nil end
							end
						end
						if H.dev then H.dev.heavy[p] = nil end
					elseif parts > 1 and hidTr >= parts - 1 then
						why = "oyuncunun kendisi görünmez (Transparency) — oyun/hile"
					end
					if why and streaming and (not ch or not inWs) then
						local rad0 = 128
						pcall(function() rad0 = workspace.StreamingTargetRadius end)
						local me0 = root()
						local pp = (pr and pr.Position) or (H.seen and H.seen[p] and H.seen[p].pos)
						if pp and me0 and (pp - me0.Position).Magnitude > rad0 + 6 then
							details[#details + 1] = ("   ~ %s: %d stud uzakta (akış yarıçapı %d dışında, normal)"):format(p.Name, math.floor((pp - me0.Position).Magnitude), rad0)
							why = nil
						end
					end
					if why and H.vanishPre and not H.vanishPre[p] and (not ch or not inWs) then
						details[#details + 1] = "   ~ " .. p.Name .. ": void öncesi de yüklü değildi (uzakta, normal)"
						why = nil
					end
					if why then
						bad[#bad + 1] = p.Name .. ": " .. why
						local sn = H.seen and H.seen[p]
						if (not pr) and streaming and S.streamassist and sn and sn.pos and reqs < 3 then
							reqs += 1
							local pos = sn.pos
							task.spawn(function() H.streamReq(pos, 2) end)
						end
					end
				end
			end
			local on = {}
			for _, k in ipairs({"esyaanti", "devlaganti", "antidev", "antifling", "antifling2", "anticlickfling", "antilag"}) do
				if S[k] then on[#on + 1] = k end
			end
			local rad = "?"
			pcall(function() rad = tostring(workspace.StreamingTargetRadius) end)
			addLog(("%s · akış %s (yarıçap %s) · %d oyuncu, %d sorunlu · açık: %s · akış isteği hatası: %s"):format(tag, streaming and "AÇIK" or "kapalı", rad, total, #bad, #on > 0 and table.concat(on, ",") or "-", tostring(H.streamErr)))
			for _, b in ipairs(bad) do addLog("   " .. b) end
			for _, dline in ipairs(details) do addLog(dline) end
			return bad
		end
		function H.vanishFix(tag, reattach)
			H.noHideUntil = os.clock() + 20
			H.calmAfter = math.max(H.calmAfter or 0, os.clock() + 15)
			return snap(tag or "elle kontrol", reattach)
		end
		local prev, lastTp = false, 0
		task.spawn(function()
			while alive do
				task.wait(0.1)
				local trig
				if prev and not inVoid then trig = "void dönüşü" end
				prev = inVoid
				if H.tpDoneT and H.tpDoneT ~= lastTp then lastTp = H.tpDoneT trig = trig or "ışınlanma" end
				if trig then
					if not H.v2busy then H.vanishPre = nil end
					H.calmAfter = math.max(H.calmAfter or 0, os.clock() + 15)
					H.noHideUntil = os.clock() + 15
					task.spawn(function()
						local waited, bad = 0, {}
						for _, at in ipairs({0.5, 2, 5, 9}) do
							task.wait(at - waited)
							waited = at
							if not alive then return end
							bad = H.vanishFix(trig .. " +" .. at .. "sn", at == 5)
							if at == 5 and #bad > 0 then
								toast(("%s sonrası %d oyuncu görünmüyor, kurtarma deneniyor (Merkez > Kayıp Raporu)"):format(trig, #bad))
							end
						end
						if #bad > 0 then toast("Hâlâ görünmeyen oyuncu var: " .. #bad .. " (nedenleri Kayıp Raporu'nda)") end
					end)
				end
			end
		end)
	end)

	-- Kaydedilenler: sohbette yakalanan mesajlar (hedef, anahtar kelime, istenirse tüm sohbet), güne göre ayrılır, dosyada saklanır
	H.safe("kaydedilenler", function()
		local FILE, ATTR = "AdminMenu_rip_kayitlar.json", "AM_Kayitlar"
		local store = H.read(FILE, ATTR)
		if type(store) ~= "table" then store = {} end
		H.saved = {}
		for _, e in ipairs(store) do
			if type(e) == "table" and type(e.t) == "number" and type(e.n) == "string" and type(e.m) == "string" then
				H.saved[#H.saved + 1] = {t = e.t, n = e.n, m = e.m, g = type(e.g) == "string" and e.g or ""}
			end
		end
		H.savedDirty, H.savedDay = false, 0 -- 0 = en yeni gün
		local lastK, lastN = {}, 0
		function H.keep(name, text, tag, uid)
			text = tostring(text)
			local now = os.clock()
			local key = tostring(uid) .. "|" .. text
			local prev = lastK[key]
			if prev and now - prev[1] < 2 then
				if not prev[2].g:find(tag, 1, true) then prev[2].g = prev[2].g .. ", " .. tag H.savedDirty = true end
				return
			end
			local e = {t = os.time(), n = tostring(name), m = text:sub(1, 400), g = tag}
			lastK[key] = {now, e}
			lastN += 1
			if lastN > 300 then lastK, lastN = {}, 0 end
			H.saved[#H.saved + 1] = e
			if #H.saved > 3000 then table.remove(H.saved, 1) end
			H.savedDirty = true
		end
		local function days()
			local order, map = {}, {}
			for _, e in ipairs(H.saved) do
				if not H.savedPass or H.savedPass(e) then
					local d = os.date("%Y-%m-%d", e.t)
					if not map[d] then map[d] = {} order[#order + 1] = d end
					table.insert(map[d], e)
				end
			end
			table.sort(order, function(a, b) return a > b end)
			return order, map
		end
		local function lineOf(e)
			return ("[%s] %s%s: %s"):format(os.date("%H:%M:%S", e.t), e.n, e.g ~= "" and (" (" .. e.g .. ")") or "", e.m)
		end
		function H.savedText()
			local order, map = days()
			if #order == 0 then
				return "Henüz kaydedilmiş mesaj yok.\n(Target'ın yazdıkları, anahtar kelime eşleşmeleri ve açıksa tüm sohbet buraya düşer.)"
			end
			H.savedDay = math.max(0, math.min(H.savedDay, #order - 1))
			local d = order[H.savedDay + 1]
			local L = {("GÜN %d/%d: %s · %d mesaj"):format(H.savedDay + 1, #order, d, #map[d])}
			local ds = {}
			for i = 1, math.min(#order, 8) do ds[#ds + 1] = ("%s (%d)"):format(order[i], #map[order[i]]) end
			L[#L + 1] = "Günler: " .. table.concat(ds, " · ") .. (#order > 8 and " …" or "")
			L[#L + 1] = ""
			local lines, size = {}, 0
			for i = #map[d], 1, -1 do
				local s = lineOf(map[d][i])
				size += #s + 1
				if size > 13000 then lines[#lines + 1] = "(daha eski satırlar için 'Bu Günü Kopyala')" break end
				lines[#lines + 1] = s
			end
			for i = #lines, 1, -1 do L[#L + 1] = lines[i] end
			return table.concat(L, "\n")
		end
		function H.savedFull()
			local order, map = days()
			if #order == 0 then return "" end
			local d = order[math.max(0, math.min(H.savedDay, #order - 1)) + 1]
			local L = {"GÜN: " .. d}
			for _, e in ipairs(map[d]) do L[#L + 1] = lineOf(e) end
			return table.concat(L, "\n")
		end
		function H.savedRefresh()
			local txt = H.savedText()
			for _, b in ipairs(H.savedBoxes) do if b.Parent then b.Text = txt end end
		end
		function H.savedGo(delta)
			if delta == 0 then H.savedDay = 0 else H.savedDay = math.max(0, H.savedDay + delta) end
			H.savedRefresh()
		end
		function H.savedCopy()
			local t = H.savedFull()
			if t == "" then toast("Kayıt yok") return end
			if typeof(setclipboard) == "function" then pcall(setclipboard, t) toast("Kopyalandı") else H.viewer("Kaydedilenler", t) end
		end
		function H.savedDelDay()
			if os.clock() - (H.delArm or -9) > 4 then
				H.delArm = os.clock()
				toast("Bu günü silmek için 4 sn içinde tekrar bas")
				return
			end
			H.delArm = nil
			local order = days()
			local d = order[H.savedDay + 1]
			if not d then return end
			local keep = {}
			for _, e in ipairs(H.saved) do if os.date("%Y-%m-%d", e.t) ~= d then keep[#keep + 1] = e end end
			H.saved = keep
			H.savedDirty = true
			H.savedRefresh()
			toast(d .. " silindi")
		end
		function H.savedFlush()
			if not H.savedDirty then return end
			if H.write(FILE, ATTR, H.saved) then H.savedDirty = false end
		end
		task.spawn(function()
			while alive do
				task.wait(15)
				pcall(H.savedFlush)
			end
		end)
		task.spawn(function()
			while alive do
				task.wait(5)
				pcall(H.savedRefresh)
			end
		end)
		gui.Destroying:Connect(function() pcall(H.savedFlush) end)
	end)

	-- Sayfalar (Menü 1 ızgara + Menü 2 sekmeleri)
	H.safe("v39sayfalar", function()
		local function addRows(page, idx, rows)
			for _, pg in ipairs(H.TOOLS) do
				if pg.page == page and pg.cards[idx] then
					for _, r in ipairs(rows) do table.insert(pg.cards[idx].rows, r) end
				end
			end
		end
		addRows("Şüpheli", 1, {
			{"tog", "esp2"},
			{"tog", "streamassist"},
			{"btn", "Işınlanma Günlüğü", function() H.viewer("Işınlanma günlüğü", H.tpLogText and H.tpLogText() or "-") end},
		})
		table.insert(H.TOOLS, {page = "Merkez", cards = {
			{title = "Yeni Korumalar", rows = {
				{"tog", "esyaanti"},
				{"tog", "esyahide"},
				{"tog", "devlaganti"},
				{"tog", "atesanti"},
				{"step", "Void v2 konum (1=altım, 0=merkez)", "v2Flat", 0, 1, 1},
				{"step", "Void v2 derinlik", "v2Depth", 100, 900, 50},
				{"step", "Eşya Yarıçapı", "esyaR", 8, 60, 4},
				{"step", "Eşya Tetik (parça/2sn)", "esyaTrig", 3, 20, 1},
				{"step", "Dev Parça Sınırı", "devParts", 60, 400, 20},
				{"step", "Lag FPS Eşiği", "devFps", 8, 40, 2},
				{"step", "Ateş Tetik (efekt/sn)", "fireRate", 4, 40, 2},
				{"stat", "Eşya engellenen", function() return H.esya and H.esya.n or 0 end},
				{"stat", "Efekt kapatılan", function() return H.fire and H.fire.n or 0 end},
				{"stat", "FPS", function() return H.dev and math.floor(H.dev.fps) or 0 end},
				{"btn", "Eşyaları Geri Getir", function() if H.esyaRestore then H.esyaRestore() end end},
				{"btn", "Efektleri Geri Getir", function() if H.fireRestore then H.fireRestore() end end},
				{"btn", "Lag Raporu", function() H.viewer("Dev/Lag raporu", H.devText and H.devText() or "-") end},
			}},
			{title = "Koruma Merkezi", w = 2, rows = {
				{"report", "Koruma Durumu", function() return H.centerText and H.centerText() or "yok" end, H.centerBoxes},
				{"btn", "Hatalı Modülleri Yeniden Dene", function()
					local n, left = H.retryFailed()
					toast(("Yeniden denendi: %d düzeldi, %d hâlâ hatalı"):format(n, left))
				end},
				{"btn", "Ayrıntılı Rapor (Dışa Aktar)", function() if H.reportExport then H.reportExport() end end},
				{"btn", "Kayıp Oyuncuları Kurtar (şimdi)", function()
					if H.vanishFix then
						local bad = H.vanishFix("elle kurtarma")
						toast(#bad == 0 and "Herkes görünür durumda" or ("%d oyuncu sorunlu, rapora bak"):format(#bad))
					end
				end},
				{"btn", "Void Sonrası Kayıp Raporu", function() H.viewer("Kayıp oyuncu raporu", H.vanishText and H.vanishText() or "-") end},
			}},
		}})
		table.insert(H.TOOLS, {page = "Kaydedilenler", cards = {
			{title = "Kayıt", rows = {
				{"tog", "saveall"},
				{"stat", "Toplam mesaj", function() return H.saved and #H.saved or 0 end},
				{"btn", "< Önceki Gün", function() if H.savedGo then H.savedGo(1) end end},
				{"btn", "Sonraki Gün >", function() if H.savedGo then H.savedGo(-1) end end},
				{"btn", "En Yeni Gün", function() if H.savedGo then H.savedGo(0) end end},
				{"btn", "Bu Günü Kopyala", function() if H.savedCopy then H.savedCopy() end end},
				{"btn", "Bu Günü Büyük Aç", function() if H.savedFull then H.viewer("Kaydedilenler", H.savedFull()) end end},
				{"btn", "Bu Günü Sil", function() if H.savedDelDay then H.savedDelDay() end end},
			}},
			{title = "Kaydedilen Mesajlar", w = 2, rows = {
				{"report", "Kaydedilen Mesajlar", function() return H.savedText and H.savedText() or "yok" end, H.savedBoxes},
			}},
		}})
		table.insert(H.TOOLS, {page = "Arkadaş", cards = {
			{title = "Arkadaşlar", rows = {
				{"tog", "friendon"},
				{"stat", "Çevrimiçi", function() return #H.friends.list end},
				{"btn", "Yenile", function() if H.friendsRefresh then H.friendsRefresh(true) end end},
			}},
			{title = "Etkin Arkadaşlar", w = 2, rows = {
				{"report", "Arkadaş Listesi", function() return H.friendText and H.friendText() or "yok" end, H.friendBoxes, function(...) return H.friendView(...) end, function() H.friendPanel() end},
			}},
		}})
		for _, pg in ipairs(H.TOOLS2) do
			if pg.page == "Teşhis" and pg.cards[1] then
				table.insert(pg.cards[1].rows, {"btn", "Ayrıntılı Rapor", function() if H.reportExport then H.reportExport() end end})
			end
		end
	end)
	task.spawn(function()
		while alive do
			task.wait(3)
			if H.centerText then
				local txt = H.centerText()
				for _, b in ipairs(H.centerBoxes) do if b.Parent then b.Text = txt end end
			end
		end
	end)

	-- v3.9.6: takip (zil), çoklu sohbet kaydı, araç özellikleri, görünüm
	H.safe("v396", function()
		local SS = game:GetService("SoundService")
		local WHITE, GRAY, DARK = Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 165), Color3.fromRGB(20, 20, 24)
		local GOLD = Color3.fromRGB(255, 200, 60)

		------------------------------------------------------------
		-- Takip (Target): arkadaş aktif olunca zil
		------------------------------------------------------------
		local FFILE, FATTR = "AdminMenu_rip_takip.json", "AM_Takip"
		H.followed = {}
		do
			local d = H.read(FFILE, FATTR)
			if d and type(d.ids) == "table" then
				for k, v in pairs(d.ids) do
					local id = tonumber(k)
					if id then H.followed[id] = tostring(v) end
				end
			end
		end
		local function saveFollow()
			local ids = {}
			for id, n in pairs(H.followed) do ids[tostring(id)] = n end
			H.write(FFILE, FATTR, {ids = ids})
		end
		function H.bell()
			pcall(function()
				for i, sp in ipairs({1.25, 1.65, 2.1}) do
					task.delay((i - 1) * 0.17, function()
						local s = Instance.new("Sound")
						s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
						s.Volume = 0.9
						s.PlaybackSpeed = sp
						s.Parent = SS
						s:Play()
						task.delay(2, function() s:Destroy() end)
					end)
				end
			end)
		end
		function H.followCount()
			local n = 0
			for _ in pairs(H.followed) do n += 1 end
			return n
		end
		function H.followToggle(id, name)
			if H.followed[id] then
				H.followed[id] = nil
				toast("Takip bırakıldı: " .. tostring(name))
			else
				H.followed[id] = tostring(name)
				toast("Takibe alındı: " .. tostring(name))
			end
			saveFollow()
		end
		function H.followEvent(f, kind)
			local nm = H.followed[f.VisitorId]
			if not nm or not S.friendbell then return end
			H.bell()
			if kind == "online" then
				H.nextIcon = f.VisitorId
				toast("SEVDİĞİN AKTİF: " .. nm .. " çevrimiçi oldu")
			elseif H.friendAnnounce then
				H.friendAnnounce(f, function(g) return "SEVDİĞİN AKTİF: " .. nm .. " oyuna girdi (" .. g .. ")" end)
			end
		end
		bind(Players.PlayerAdded, function(p)
			if H.followed[p.UserId] and S.friendbell then
				H.bell()
				H.nextIcon = p.UserId
				toast("SEVDİĞİN SUNUCUNA GİRDİ: " .. H.followed[p.UserId])
			end
		end)

		------------------------------------------------------------
		-- Çoklu sohbet kaydı (izleme listesi)
		------------------------------------------------------------
		local WFILE, WATTR, WMAX = "AdminMenu_rip_izle.json", "AM_Izle", 40
		H.watch = {}
		do
			local d = H.read(WFILE, WATTR)
			if d and type(d.ids) == "table" then
				for k, v in pairs(d.ids) do
					local id = tonumber(k)
					if id then H.watch[id] = tostring(v) end
				end
			end
		end
		function H.watchCount()
			local n = 0
			for _ in pairs(H.watch) do n += 1 end
			return n
		end
		local wTok = 0
		local function watchSave()
			wTok += 1
			local my = wTok
			task.delay(1.5, function()
				if my ~= wTok then return end
				local ids = {}
				for id, n in pairs(H.watch) do ids[tostring(id)] = n end
				H.write(WFILE, WATTR, {ids = ids})
			end)
		end
		function H.watchSet(p, on)
			if on then
				if not H.watch[p.UserId] and H.watchCount() >= WMAX then toast("En fazla " .. WMAX .. " oyuncu izlenir") return false end
				H.watch[p.UserId] = p.Name
			else
				H.watch[p.UserId] = nil
			end
			watchSave()
			return true
		end
		function H.watchAll()
			local n = 0
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp and not H.watch[p.UserId] then
					if H.watchSet(p, true) then n += 1 else break end
				end
			end
			toast(n .. " oyuncu izlemeye eklendi (toplam " .. H.watchCount() .. ")")
		end
		function H.watchClear()
			H.watch = {}
			watchSave()
			toast("İzleme listesi temizlendi")
		end
		do
			local oc = H.onChat
			H.onChat = function(name, text, uid)
				if uid ~= lp.UserId and H.watch[uid] and H.keep then pcall(H.keep, name, text, "izleme", uid) end
				if oc then return oc(name, text, uid) end
			end
		end
		function H.watchPanel()
			local old = gui:FindFirstChild("_AM_Viewer")
			if old then old:Destroy() end
			local f = Instance.new("Frame")
			f.Name = "_AM_Viewer"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Size = UDim2.fromOffset(380, math.min(420, math.max(260, gui.AbsoluteSize.Y - 40)))
			f.ZIndex = 60
			f.Active = true
			f.Parent = gui
			corner(f, 12)
			paint(function() if f.Parent then f.BackgroundColor3 = COL.bg end end)
			local ttl = Instance.new("TextLabel")
			ttl.BackgroundTransparency = 1
			ttl.Position, ttl.Size = UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 22)
			ttl.Font, ttl.TextSize, ttl.TextColor3 = Enum.Font.GothamBold, 14, WHITE
			ttl.TextXAlignment = Enum.TextXAlignment.Left
			ttl.Active = true
			ttl.Parent = f
			makeDrag(ttl, f)
			local sf = Instance.new("ScrollingFrame")
			sf.Position, sf.Size = UDim2.fromOffset(10, 32), UDim2.new(1, -20, 1, -82)
			sf.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
			sf.BorderSizePixel = 0
			sf.ScrollBarThickness = 4
			sf.CanvasSize = UDim2.new()
			sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
			sf.ScrollingDirection = Enum.ScrollingDirection.Y
			sf.Parent = f
			corner(sf, 10)
			local ll = Instance.new("UIListLayout")
			ll.Padding = UDim.new(0, 4)
			ll.SortOrder = Enum.SortOrder.LayoutOrder
			ll.Parent = sf
			local pd = Instance.new("UIPadding")
			pd.PaddingTop, pd.PaddingBottom, pd.PaddingLeft, pd.PaddingRight = UDim.new(0, 5), UDim.new(0, 5), UDim.new(0, 5), UDim.new(0, 8)
			pd.Parent = sf
			local function rebuild()
				local keep = sf.CanvasPosition
				for _, c in ipairs(sf:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
				ttl.Text = ("Sohbeti kaydedilecek oyuncular: %d/%d"):format(H.watchCount(), WMAX)
				local list = {}
				for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then list[#list + 1] = p end end
				table.sort(list, function(a, b)
					local wa, wb = H.watch[a.UserId] and 0 or 1, H.watch[b.UserId] and 0 or 1
					if wa ~= wb then return wa < wb end
					return a.Name:lower() < b.Name:lower()
				end)
				for i, p in ipairs(list) do
					local row = Instance.new("Frame")
					row.LayoutOrder = i
					row.Size = UDim2.new(1, 0, 0, 38)
					row.BackgroundColor3 = Color3.fromRGB(34, 34, 43)
					row.BorderSizePixel = 0
					row.Parent = sf
					corner(row, 8)
					local l = Instance.new("TextLabel")
					l.BackgroundTransparency = 1
					l.Position, l.Size = UDim2.fromOffset(10, 0), UDim2.new(1, -110, 1, 0)
					l.Font, l.TextSize, l.TextColor3 = Enum.Font.GothamMedium, 12, WHITE
					l.TextXAlignment = Enum.TextXAlignment.Left
					l.TextTruncate = Enum.TextTruncate.AtEnd
					l.Text = p.DisplayName .. "  @" .. p.Name
					l.Parent = row
					local b = Instance.new("TextButton")
					b.AnchorPoint = Vector2.new(1, 0.5)
					b.Position, b.Size = UDim2.new(1, -6, 0.5, 0), UDim2.fromOffset(92, 26)
					b.Font, b.TextSize = Enum.Font.GothamBold, 11
					local on = H.watch[p.UserId] ~= nil
					b.Text = on and "KAYITTA" or "KAYDET"
					b.TextColor3 = on and DARK or WHITE
					b.BackgroundColor3 = on and Color3.fromRGB(80, 220, 120) or Color3.fromRGB(55, 55, 68)
					b.AutoButtonColor = false
					b.Parent = row
					corner(b, 8)
					bind(b.Activated, function()
						H.watchSet(p, H.watch[p.UserId] == nil)
						rebuild()
					end)
				end
				if #list == 0 then
					local e = Instance.new("Frame")
					e.Size = UDim2.new(1, 0, 0, 30)
					e.BackgroundTransparency = 1
					e.Parent = sf
					local t = Instance.new("TextLabel")
					t.BackgroundTransparency = 1
					t.Size = UDim2.fromScale(1, 1)
					t.Font, t.TextSize, t.TextColor3, t.Text = Enum.Font.Gotham, 12, GRAY, "Sunucuda başka oyuncu yok"
					t.Parent = e
				end
				task.defer(function() task.wait() if sf.Parent then sf.CanvasPosition = keep end end)
			end
			local function b(txt, x, w, cb)
				local bb = Instance.new("TextButton")
				bb.Position, bb.Size = UDim2.new(x, 10, 1, -40), UDim2.new(w, -14, 0, 30)
				bb.Font, bb.TextSize, bb.TextColor3, bb.Text = Enum.Font.GothamBold, 12, WHITE, txt
				bb.Parent = f
				corner(bb, 8)
				paint(function() if bb.Parent then bb.BackgroundColor3 = COL.tab end end)
				bind(bb.Activated, cb)
			end
			b("Hepsini Ekle", 0, 0.34, function() H.watchAll() rebuild() end)
			b("Temizle", 0.34, 0.33, function() H.watchClear() rebuild() end)
			b("Kapat", 0.67, 0.33, function() f:Destroy() end)
			rebuild()
			task.spawn(function()
				while f.Parent and alive do
					task.wait(4)
					if f.Parent then pcall(rebuild) end
				end
			end)
			local prc = Players.PlayerRemoving:Connect(function() task.delay(0.3, function() if f.Parent then pcall(rebuild) end end) end)
			f.Destroying:Connect(function() prc:Disconnect() end)
		end

		------------------------------------------------------------
		-- Araçlar: Vehicle Fly, noclip, spin, bakış yönü, düşmeme, çoklu araç, yerel araç anti
		------------------------------------------------------------
		local V = {list = {}, orig = {}, anti = {}, seats = {}, parts = {}, nAnti = 0}
		H.veh = V
		local function modelOf(seat)
			local m = seat:FindFirstAncestorOfClass("Model")
			if not m then return seat end
			while m.Parent and m.Parent:IsA("Model") do m = m.Parent end
			return m
		end
		local function remember(seat)
			if not (seat:IsA("VehicleSeat") or seat:IsA("Seat")) then return end
			local root0 = seat.AssemblyRootPart
			if not root0 or root0.Anchored then return end
			local m = modelOf(seat)
			if lp.Character and m == lp.Character then return end
			for i, e in ipairs(V.list) do
				if e.model == m then
					e.seat = seat
					if i ~= #V.list then table.remove(V.list, i) V.list[#V.list + 1] = e end
					return
				end
			end
			V.list[#V.list + 1] = {seat = seat, model = m}
			if #V.list > 6 then table.remove(V.list, 1) end
		end
		local function active()
			local here = {}
			for i = #V.list, 1, -1 do
				local e = V.list[i]
				if e.seat:IsDescendantOf(workspace) then
					e.lost, e.pos = nil, e.seat.Position
					table.insert(here, 1, e)
				else
					e.lost = e.lost or os.clock()
					if os.clock() - e.lost > 90 then table.remove(V.list, i) end
				end
			end
			if S.vmulti or #here == 0 then return here end
			return {here[#here]}
		end
		local function isMine(model)
			for _, e in ipairs(V.list) do if e.model == model then return true end end
			return false
		end
		function H.vehClear() V.list = {} toast("Araç listesi temizlendi") end
		function H.vehCount() return #V.list end

		local rpv = RaycastParams.new()
		rpv.FilterType = Enum.RaycastFilterType.Exclude
		V.cons, V.cache = {}, {}
		-- aracın gerçek parçaları: koltuğun bağlı olduğu tüm kaynaklı/eklemli parçalar (karakter hariç)
		local function aparts(seat)
			local c = V.cache[seat]
			if c and os.clock() - c.t < 1 then return c.list end
			local list = {}
			local r = seat.AssemblyRootPart
			if r then
				for _, p in ipairs(r:GetConnectedParts(true)) do
					local par = p.Parent
					if not (par and par:FindFirstChildOfClass("Humanoid")) then list[#list + 1] = p end
				end
			end
			V.cache[seat] = {t = os.clock(), list = list}
			return list
		end
		V.aparts = aparts
		local function dropCon(root0)
			local c = V.cons[root0]
			if not c then return end
			V.cons[root0] = nil
			pcall(function() c.lv:Destroy() end)
			pcall(function() c.ao:Destroy() end)
			pcall(function() c.att:Destroy() end)
		end
		local function conOf(root0, seat)
			local c = V.cons[root0]
			if c and c.lv.Parent then return c end
			local att = Instance.new("Attachment")
			att.Name = "_AM_VA"
			att.Parent = root0
			local lv = Instance.new("LinearVelocity")
			lv.Name = "_AM_LV"
			lv.Attachment0 = att
			lv.RelativeTo = Enum.ActuatorRelativeTo.World
			lv.MaxForce = math.huge
			lv.VectorVelocity = Vector3.zero
			lv.Parent = root0
			local ao = Instance.new("AlignOrientation")
			ao.Name = "_AM_AO"
			ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
			ao.Attachment0 = att
			ao.MaxTorque = math.huge
			ao.Responsiveness = 22
			ao.RigidityEnabled = false
			ao.CFrame = root0.CFrame.Rotation
			ao.Parent = root0
			local lk = seat.CFrame.LookVector
			local d = Vector3.new(lk.X, 0, lk.Z)
			c = {att = att, lv = lv, ao = ao, dir = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, 0, -1)}
			V.cons[root0] = c
			return c
		end
		local function dropAllCons() for r in pairs(V.cons) do dropCon(r) end end
		V.dropAll = dropAllCons
		local cur = Vector3.zero
		V.pickT = 0
		-- koltuğa oturmadan da uçmak için: yakındaki en uygun aracı hedef seç
		function H.vehPick(force)
			local r = root()
			if not r or (not force and os.clock() - V.pickT < 1) then return false end
			V.pickT = os.clock()
			local best, bd
			for seat in pairs(V.seats) do
				if seat.Parent and seat.AssemblyRootPart and not seat.AssemblyRootPart.Anchored then
					local occ = seat.Occupant
					local foreign = occ ~= nil and occ.Parent ~= lp.Character
					if not foreign then
						local d = (seat.Position - r.Position).Magnitude
						if not bd or d < bd then best, bd = seat, d end
					end
				end
			end
			if best then
				remember(best)
				toast(("Araç hedeflendi: %s (%d stud)"):format(modelOf(best).Name, bd))
				return true
			end
			return false
		end
		function H.vehTarget()
			local act = active()
			local e = act[#act]
			return e and e.model and e.model.Name or nil
		end
		local function step(dt)
			local h = hum()
			if h and h.SeatPart then remember(h.SeatPart) end
			if S.vfly and #V.list == 0 then H.vehPick(false) end
			if not (S.vfly or S.vhold or S.vspin or S.vaim) then
				cur = Vector3.zero
				if next(V.cons) then dropAllCons() end
				return
			end
			local cam = workspace.CurrentCamera
			local act = active()
			if #act == 0 or not cam then return end
			local look = cam.CFrame.LookVector
			local md = h and h.MoveDirection or Vector3.zero
			if md.Magnitude < 0.05 then
				-- koltukta otururken MoveDirection boş kalabilir: oyunun kontrol modülünden oku
				if V.pm == nil then
					V.pm = false
					pcall(function() V.pm = require(lp.PlayerScripts:WaitForChild("PlayerModule", 1)):GetControls() end)
				end
				if V.pm then
					local okc, mv = pcall(function() return V.pm:GetMoveVector() end)
					if okc and typeof(mv) == "Vector3" and mv.Magnitude > 0.05 then
						local cf = cam.CFrame
						local fw = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
						local rt = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
						if fw.Magnitude > 0.01 and rt.Magnitude > 0.01 then md = rt.Unit * mv.X + fw.Unit * (-mv.Z) end
					end
				end
			end
			local vi = H.vin
			if vi and (vi.f ~= 0 or vi.r ~= 0) then
				local cf = cam.CFrame
				local fw = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
				local rt = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
				if fw.Magnitude > 0.01 and rt.Magnitude > 0.01 then
					md = md + rt.Unit * vi.r + fw.Unit * vi.f
					if md.Magnitude > 1 then md = md.Unit end
				end
			end
			local up = flyUp
			if not UIS:GetFocusedTextBox() then
				if UIS:IsKeyDown(Enum.KeyCode.E) then up = 1 elseif UIS:IsKeyDown(Enum.KeyCode.Q) then up = -1 end
			end
			local spd = CFG.vflySpeed * (V.boost or 1)
			local tv = md * spd + Vector3.new(0, up * spd, 0)
			local flat = Vector3.new(look.X, 0, look.Z)
			if md.Magnitude > 0 and flat.Magnitude > 0.01 then tv += Vector3.new(0, look.Y * md:Dot(flat.Unit) * spd, 0) end
			local lead = act[#act] and act[#act].seat.AssemblyRootPart
			if md.Magnitude > 0.1 or up ~= 0 then V.goal, V.land = nil, false end
			if V.goal and lead then
				local d = V.goal - lead.Position
				if d.Magnitude < 4 then V.goal = nil toast("Araç hedefe vardı") else tv = d.Unit * math.min(spd, d.Magnitude * 2) end
			elseif V.land and lead then
				rpv.FilterDescendantsInstances = {act[#act].model, lp.Character}
				local hit = workspace:Raycast(lead.Position, Vector3.new(0, -2000, 0), rpv)
				local gap = hit and (lead.Position.Y - hit.Position.Y) or 1000
				if gap < 5 then
					V.land = false
					toast("Araç indirildi")
					task.defer(T.vfly, false)
				else
					tv = Vector3.new(0, -math.clamp(gap, 6, 40), 0)
				end
			end
			if V.stopNow then V.stopNow = false cur = Vector3.zero end
			cur = cur:Lerp(tv, 1 - math.exp(-dt * 8))
			local used = {}
			for _, e in ipairs(act) do
				local root0 = e.seat.AssemblyRootPart
				if root0 and not root0.Anchored then
					if S.vfly then
						used[root0] = true
						local c = conOf(root0, e.seat)
						c.lv.Enabled = true
						c.lv.VectorVelocity = cur
						local sc = e.seat.CFrame
						local dir
						if S.vaim then
							dir = look
						else
							local fm = Vector3.new(md.X, 0, md.Z)
							if fm.Magnitude > 0.1 then
								local nd = c.dir:Lerp(fm.Unit, math.min(1, dt * 6))
								if nd.Magnitude > 0.05 then c.dir = nd.Unit end
							end
							dir = c.dir
						end
						if S.vspin then
							c.ao.Enabled = false
						else
							c.ao.Enabled = true
							local rel = sc:ToObjectSpace(root0.CFrame)
							c.ao.CFrame = (CFrame.lookAt(sc.Position, sc.Position + dir) * rel).Rotation
						end
					elseif S.vspin then
						-- spin: araç olduğu yerde asılı kalır, sürtünmeye takılmadan döner
						used[root0] = true
						local c = conOf(root0, e.seat)
						c.lv.Enabled = true
						c.lv.VectorVelocity = Vector3.zero
						c.ao.Enabled = false
					elseif S.vaim then
						-- sadece bakış yönü: sürüşe karışma, yalnızca yön hizala (eğim yok)
						used[root0] = true
						local c = conOf(root0, e.seat)
						c.lv.Enabled = false
						local sc = e.seat.CFrame
						local fl = Vector3.new(look.X, 0, look.Z)
						if fl.Magnitude > 0.05 and not S.vspin then
							c.ao.Enabled = true
							local rel = sc:ToObjectSpace(root0.CFrame)
							c.ao.CFrame = (CFrame.lookAt(sc.Position, sc.Position + fl.Unit) * rel).Rotation
						else
							c.ao.Enabled = false
						end
					end
					if S.vhold and not S.vfly then
						local v = root0.AssemblyLinearVelocity
						if v.Y < -3 then
							rpv.FilterDescendantsInstances = {e.model, lp.Character}
							if not workspace:Raycast(root0.Position, Vector3.new(0, -14, 0), rpv) then
								root0.AssemblyLinearVelocity = Vector3.new(v.X, -3, v.Z)
							end
						end
					end
					if S.vspin then
						-- güvenlik: yakında başka oyuncu varsa dönme durur
						local near = false
						for _, p in ipairs(Players:GetPlayers()) do
							local pr = p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
							if pr and (pr.Position - root0.Position).Magnitude < 40 then near = true break end
						end
						V.spinPaused = near
						if near then
							-- durma: kimseyi fırlatmayacak hızda (dış kenar ~16 stud/sn) dönmeye devam et
							local rad = 4
							for _, pt in ipairs(aparts(e.seat)) do
								local d = pt.Position - root0.Position
								rad = math.max(rad, Vector2.new(d.X, d.Z).Magnitude + math.max(pt.Size.X, pt.Size.Z) / 2)
							end
							local c = V.cons[root0]
							if c then c.ao.Enabled = false end
							root0.AssemblyAngularVelocity = Vector3.new(0, math.min(3, 16 / rad, CFG.vspinPow), 0)
						else
							root0.AssemblyAngularVelocity = Vector3.new(0, math.clamp(CFG.vspinPow, 0, 50000), 0)
						end
					end
				end
			end
			for r in pairs(V.cons) do if not used[r] then dropCon(r) end end
		end
		local bad = 0
		bind(RS.Heartbeat, function(dt)
			if not alive or (V.off and os.clock() < V.off) then return end
			local ok, err = pcall(step, dt)
			if not ok then
				bad += 1
				V.err = tostring(err)
				if bad >= 5 then bad = 0 V.off = os.clock() + 10 dropAllCons() toast("Araç modülü hata verdi, 10 sn durdu") end
			else
				bad = 0
			end
		end)

		-- araç noclip: aracın bağlı olduğu bütün parçalar (yalnızca sürdüğün araçlar)
		bind(RS.Stepped, function()
			if S.vnoclip or S.vspin then
				for _, e in ipairs(active()) do
					for _, p in ipairs(aparts(e.seat)) do
						if p.CanCollide then V.orig[p] = true p.CanCollide = false end
					end
				end
			elseif next(V.orig) then
				for p in pairs(V.orig) do if p.Parent then p.CanCollide = true end end
				V.orig = {}
			end
		end)

		-- yerel araç anti: yakındaki başkalarının araç/gemileri sadece sende içinden geçilir olur
		task.spawn(function()
			for i, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("VehicleSeat") or (d:IsA("Seat") and not d.Anchored and d.AssemblyMass > 150) then V.seats[d] = true end
				if i % 4000 == 0 then task.wait() end
			end
		end)
		bind(workspace.DescendantAdded, function(d)
			if d:IsA("VehicleSeat") then
				V.seats[d] = true
			elseif d:IsA("Seat") then
				task.delay(1.5, function()
					if d.Parent and not d.Anchored and d.AssemblyMass > 150 then V.seats[d] = true end
				end)
			end
		end)
		local function restoreModel(m)
			local o = V.anti[m]
			if not o then return end
			for p, st in pairs(o) do
				if p.Parent then p.CanCollide, p.CanTouch = st[1], st[2] end
			end
			V.anti[m] = nil
		end
		task.spawn(function()
			while alive do
				task.wait(0.6)
				local ok = pcall(function()
					local me = root()
					if not S.vanti or not me then
						if next(V.anti) then for m in pairs(V.anti) do restoreModel(m) end end
						V.nAnti = 0
						return
					end
					local n, seen = 0, {}
					for seat in pairs(V.seats) do
						if not seat.Parent then
							V.seats[seat] = nil
						else
							local m = seat
							if not seen[m] and not isMine(modelOf(seat)) and not H.vmine(seat) and not (lp.Character and seat:IsDescendantOf(lp.Character)) then
								seen[m] = true
								if (seat.Position - me.Position).Magnitude < CFG.vantiR then
									n += 1
									if not V.anti[m] then
										local o = {}
										for _, d in ipairs(V.aparts(seat)) do
											if d.CanCollide or d.CanTouch then
												o[d] = {d.CanCollide, d.CanTouch}
												d.CanCollide, d.CanTouch = false, false
											end
										end
										V.anti[m] = o
									end
								else
									restoreModel(m)
								end
							end
						end
					end
					for m in pairs(V.anti) do if not seen[m] then restoreModel(m) end end
					V.nAnti = n
				end)
				if not ok then V.antiErr = true end
			end
		end)

		------------------------------------------------------------
		-- Sayfalar
		------------------------------------------------------------
		for _, pg in ipairs(H.TOOLS) do
			if pg.page == "Kaydedilenler" and pg.cards[1] then
				local rows = pg.cards[1].rows
				table.insert(rows, 2, {"btn", "Çoklu Kayıt: Oyuncu Seç", function() H.watchPanel() end})
				table.insert(rows, 3, {"stat", "Kaydedilen oyuncu", function() return H.watchCount() end})
				table.insert(rows, 4, {"btn", "Sunucudaki Herkesi Ekle", function() H.watchAll() end})
				table.insert(rows, 5, {"btn", "Kayıt Listesini Temizle", function() H.watchClear() end})
			end
			if pg.page == "Arkadaş" and pg.cards[1] then
				table.insert(pg.cards[1].rows, 2, {"tog", "friendbell"})
				table.insert(pg.cards[1].rows, 3, {"stat", "Takipte (Target)", function() return H.followCount() end})
			end
		end
		table.insert(H.TOOLS, {page = "Vehicle", cards = {
			{title = "Vehicle Fly", rows = {
				{"tog", "vfly"},
				{"step", "Uçuş Hızı", "vflySpeed", 20, 1000, 20},
				{"tog", "vaim"},
				{"tog", "vhold"},
				{"tog", "vnoclip"},
				{"tog", "vmulti"},
				{"stat", "Kayıtlı araç", function() return H.vehCount() end},
				{"btn", "Araç Listesini Temizle", function() H.vehClear() end},
			}},
			{title = "Spin (max 50000)", rows = {
				{"tog", "vspin"},
				{"step", "Spin Gücü", "vspinPow", 0, 50000, 2500},
				{"stat", "Spin durumu", function() return (V.spinPaused and S.vspin) and "oyuncu yakın: yavaş dönüyor" or (S.vspin and "dönüyor" or "kapalı") end},
			}},
			{title = "Araç Anti (yerel)", rows = {
				{"tog", "vanti"},
				{"btn", function() return "Kumanda Paneli: " .. (UI.novp and "kapalı" or "açık") end, function() UI.novp = (not UI.novp) or nil dirty = true return "Kumanda Paneli: " .. (UI.novp and "kapalı" or "açık") end},
				{"step", "Yarıçap", "vantiR", 30, 300, 10},
				{"stat", "Etkisiz araç/gemi", function() return V.nAnti end},
			}},
		}})

		------------------------------------------------------------
		-- Görünüm: derin degrade, kenar parlaması, tab
		------------------------------------------------------------
		H.deepG = {}
		function H.deepAdd(frame)
			local g = Instance.new("UIGradient")
			g.Name = "_AM_Deep"
			g.Rotation = 62
			g.Parent = frame
			H.deepG[#H.deepG + 1] = g
			paint(function()
				g.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
					ColorSequenceKeypoint.new(0.55, Color3.new(0.86, 0.86, 0.86)),
					ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1):Lerp(COL.accent, 0.4)),
				})
			end)
			g.Enabled = (UI.bgmode or 0) < 2
		end
		do
			local oba = H.bgApply
			H.bgApply = function(...)
				local r = oba(...)
				for _, g in ipairs(H.deepG) do g.Enabled = (UI.bgmode or 0) < 2 end
				return r
			end
		end
		pcall(H.deepAdd, main)
		pcall(function()
			local sg = Instance.new("UIGradient")
			sg.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 110, 120)),
				ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
			})
			sg.Parent = stroke
			bind(RS.Heartbeat, function()
				if not UI.noanim then sg.Rotation = (os.clock() * 40) % 360 end
			end)
		end)
	end)

	-- v3.9.9: oyuncu tarama, arkadaş/kayıt seçenekleri, RGB paletleri
	H.safe("v397", function()
		local WHITE, GRAY, DARK = Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 165), Color3.fromRGB(20, 20, 24)
		local C_BG, C_ROW = Color3.fromRGB(20, 20, 26), Color3.fromRGB(34, 34, 43)
		local GREEN, RED, AMBER, BLUE = Color3.fromRGB(80, 220, 120), Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 190, 60), Color3.fromRGB(90, 160, 255)

		------------------------------------------------------------
		-- RGB paletleri ve hız
		------------------------------------------------------------
		H.PALN = {"Gökkuşağı", "Tema Rengi", "Okyanus", "Ateş", "Neon"}
		local function seq(cols)
			local k, n = {}, #cols
			for i, c in ipairs(cols) do k[#k + 1] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c) end
			return ColorSequence.new(k)
		end
		function H.rgbSeq()
			local p = UI.rgbpal or 0
			if p == 1 then
				local a = COL.accent
				return seq({a, Color3.new(1, 1, 1), a:Lerp(Color3.new(0, 0, 0), 0.4), a})
			elseif p == 2 then
				return seq({Color3.fromRGB(0, 120, 255), Color3.fromRGB(0, 230, 230), Color3.fromRGB(130, 90, 255), Color3.fromRGB(0, 120, 255)})
			elseif p == 3 then
				return seq({Color3.fromRGB(255, 40, 0), Color3.fromRGB(255, 150, 0), Color3.fromRGB(255, 235, 80), Color3.fromRGB(255, 40, 0)})
			elseif p == 4 then
				return seq({Color3.fromRGB(255, 0, 200), Color3.fromRGB(60, 255, 120), Color3.fromRGB(0, 220, 255), Color3.fromRGB(255, 0, 200)})
			end
			return H.RAINBOW
		end
		function H.palText() return "RGB Renk: " .. H.PALN[(UI.rgbpal or 0) + 1] end
		function H.spdText() return "RGB Hız: " .. (UI.rgbspd or 3) .. "/5" end

		------------------------------------------------------------
		-- Oyuncu tarama
		------------------------------------------------------------
		H.joinT, H.scanFriend, H.scanBoxes = {}, {}, {}
		for _, p in ipairs(Players:GetPlayers()) do H.joinT[p] = os.clock() end
		bind(Players.PlayerAdded, function(p) H.joinT[p] = os.clock() end)
		H.SCSORT = {"Risk", "Mesafe", "Hesap yaşı (yeni önce)", "İsim"}
		H.SCFILT = {"Hepsi", "Sadece riskli", "Yeni hesap (<30 gün)", "Yüklü olmayan", "Arkadaşlarım"}
		local function isFriend(p)
			local v = H.scanFriend[p.UserId]
			if v == nil then
				H.scanFriend[p.UserId] = false
				task.spawn(function()
					local ok, r = pcall(function() return lp:IsFriendsWith(p.UserId) end)
					H.scanFriend[p.UserId] = ok and r == true
				end)
				return false
			end
			return v
		end
		local function why(p)
			local e = H.sus and H.sus[p]
			local l = {}
			if e then
				for r, t in pairs(e.why) do if os.clock() - t < 60 then l[#l + 1] = r end end
				table.sort(l)
			end
			return l, e and e.score or 0
		end
		function H.scanInfo(p)
			local ch = p.Character
			local inWs = ch and ch:IsDescendantOf(workspace)
			local pr = ch and ch:FindFirstChild("HumanoidRootPart")
			local hu = ch and ch:FindFirstChildOfClass("Humanoid")
			local me = root()
			local pos = (pr and pr.Position) or (H.seen and H.seen[p] and H.seen[p].pos)
			local reasons, score = why(p)
			local tool = ch and ch:FindFirstChildOfClass("Tool")
			local acc = 0
			if ch then for _, d in ipairs(ch:GetChildren()) do if d:IsA("Accessory") then acc += 1 end end end
			local msgs = 0
			if H.saved then for _, e in ipairs(H.saved) do if e.n == p.Name then msgs += 1 end end end
			local risk, rc = "normal", GREEN
			if H.isWL(p) then risk, rc = "güvenli liste", BLUE
			elseif score >= CFG.susMin * 2 then risk, rc = "YÜKSEK", RED
			elseif score >= CFG.susMin then risk, rc = "ŞÜPHELİ", AMBER
			elseif p.AccountAge < 30 then risk, rc = "yeni hesap", AMBER end
			return {
				p = p, name = p.Name, disp = p.DisplayName, id = p.UserId, age = p.AccountAge, mem = p.MembershipType.Name,
				friend = isFriend(p), loaded = (inWs and pr ~= nil) and true or false, dist = (pos and me) and (pos - me.Position).Magnitude or nil,
				hp = hu and math.floor(hu.Health) or nil, maxhp = hu and math.floor(hu.MaxHealth) or nil, ws = hu and math.floor(hu.WalkSpeed) or nil,
				jp = hu and math.floor(hu.JumpPower) or nil, rig = hu and hu.RigType.Name or nil, sit = hu and hu.SeatPart ~= nil,
				speed = pr and math.floor(pr.AssemblyLinearVelocity.Magnitude) or nil, tool = tool and tool.Name or nil, acc = acc,
				team = p.Team and p.Team.Name or nil, score = score, reasons = reasons, risk = risk, rc = rc, msgs = msgs,
				stay = os.clock() - (H.joinT[p] or os.clock()), watch = H.watch and H.watch[p.UserId] ~= nil,
				follow = H.followed and H.followed[p.UserId] ~= nil,
			}
		end
		local function ago(s)
			s = math.floor(s)
			if s < 60 then return s .. " sn" end
			if s < 3600 then return math.floor(s / 60) .. " dk" end
			return math.floor(s / 3600) .. " sa " .. math.floor(s % 3600 / 60) .. " dk"
		end
		function H.scanDetail(p)
			local i = H.scanInfo(p)
			local L = {
				("%s  (@%s)  ID %d"):format(i.disp, i.name, i.id),
				("RİSK: %s · skor %.1f (tahmin, kanıt değil)"):format(i.risk, i.score),
				"",
				("Hesap yaşı: %d gün (%s)"):format(i.age, i.age < 30 and "YENİ hesap" or (i.age < 180 and "genç" or "eski")),
				"Üyelik: " .. i.mem,
				"Arkadaşım mı: " .. (i.friend and "evet" or "hayır / bilinmiyor"),
				"Sunucuda: " .. ago(i.stay) .. " (menü gördüğünden beri)",
				"Takım: " .. tostring(i.team or "-"),
				"",
				"Karakter: " .. (i.loaded and "yüklü" or "yüklü değil (akış dışı / uzakta)"),
				"Mesafe: " .. (i.dist and (math.floor(i.dist) .. " stud" .. (i.loaded and "" or " (son bilinen konum)")) or "bilinmiyor"),
				"Can: " .. (i.hp and (i.hp .. "/" .. i.maxhp) or "-"),
				"Yürüme hızı: " .. tostring(i.ws or "-") .. " · zıplama: " .. tostring(i.jp or "-"),
				"Anlık hız: " .. tostring(i.speed or "-") .. " · oturuyor: " .. (i.sit and "evet" or "hayır"),
				"Elindeki eşya: " .. tostring(i.tool or "-"),
				"Aksesuar sayısı: " .. i.acc .. " · rig: " .. tostring(i.rig or "-"),
				"",
				"Kaydedilen mesaj: " .. i.msgs,
				"Çoklu kayıtta: " .. (i.watch and "evet" or "hayır") .. " · takipte: " .. (i.follow and "evet" or "hayır"),
				"Şüphe nedenleri: " .. (#i.reasons > 0 and table.concat(i.reasons, ", ") or "yok"),
			}
			if H.spark then
				L[#L + 1] = ""
				L[#L + 1] = "Risk geçmişi: " .. H.spark(i.name)
				local nt = H.noteOf and H.noteOf(i.name)
				L[#L + 1] = "Not: " .. (nt and ("[" .. tostring(nt.g) .. "] " .. tostring(nt.m)) or "yok")
			end
			return table.concat(L, "\n")
		end
		function H.scanList()
			local out = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp then
					local i = H.scanInfo(p)
					local f = UI.scanfilt or 0
					local keep = true
					if f == 1 then keep = i.risk == "YÜKSEK" or i.risk == "ŞÜPHELİ"
					elseif f == 2 then keep = i.age < 30
					elseif f == 3 then keep = not i.loaded
					elseif f == 4 then keep = i.friend end
					if keep then out[#out + 1] = i end
				end
			end
			local so = UI.scansort or 0
			table.sort(out, function(a, b)
				if so == 1 then return (a.dist or 1e9) < (b.dist or 1e9)
				elseif so == 2 then return a.age < b.age
				elseif so == 3 then return a.name:lower() < b.name:lower() end
				if a.score ~= b.score then return a.score > b.score end
				return a.age < b.age
			end)
			return out
		end
		function H.scanText()
			local list = H.scanList()
			local L = {("OYUNCU TARAMASI · %d oyuncu · sıralama: %s · süzgeç: %s"):format(#list, H.SCSORT[(UI.scansort or 0) + 1], H.SCFILT[(UI.scanfilt or 0) + 1]), "(risk tahmindir, kanıt değil)", ""}
			for _, i in ipairs(list) do
				L[#L + 1] = ("%s (@%s) [%s] hesap %dg · %s · %s"):format(i.disp, i.name, i.risk, i.age, i.dist and (math.floor(i.dist) .. " stud") or "?", i.loaded and "yüklü" or "uzakta")
			end
			if #list == 0 then L[#L + 1] = "Bu süzgeçle oyuncu yok." end
			return table.concat(L, "\n")
		end
		function H.scanSig()
			local t = {tostring(UI.scansort), tostring(UI.scanfilt)}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp then
					local i = H.scanInfo(p)
					t[#t + 1] = ("%d|%s|%s|%d|%s"):format(i.id, i.risk, tostring(i.loaded), i.dist and math.floor(i.dist / 25) or -1, tostring(i.friend))
				end
			end
			return table.concat(t, ";")
		end
		function H.scanKick()
			local s = H.scanSig()
			for _, b in ipairs(H.scanBoxes) do if b.Parent then b.Text = s end end
		end
		local function mkLabel(parent, txt, size, bold, col, pos, sz)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Position, l.Size = pos, sz
			l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
			l.TextSize, l.TextColor3, l.Text = size, col, txt
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.TextTruncate = Enum.TextTruncate.AtEnd
			l.Parent = parent
			return l
		end
		function H.scanView(parent, height, order)
			local sf = Instance.new("ScrollingFrame")
			sf.Size = UDim2.new(1, -4, 0, math.min(height or 320, math.max(230, gui.AbsoluteSize.Y - 190)))
			sf.LayoutOrder = order or 0
			sf.BackgroundColor3 = C_BG
			sf.BorderSizePixel = 0
			sf.ScrollBarThickness = 5
			sf.CanvasSize = UDim2.new()
			sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
			sf.ScrollingDirection = Enum.ScrollingDirection.Y
			sf.ElasticBehavior = Enum.ElasticBehavior.Never
			sf.Active = true
			sf.Parent = parent
			corner(sf, 10)
			local ll = Instance.new("UIListLayout")
			ll.Padding = UDim.new(0, 5)
			ll.SortOrder = Enum.SortOrder.LayoutOrder
			ll.Parent = sf
			local pd = Instance.new("UIPadding")
			pd.PaddingTop, pd.PaddingBottom, pd.PaddingLeft, pd.PaddingRight = UDim.new(0, 6), UDim.new(0, 10), UDim.new(0, 6), UDim.new(0, 8)
			pd.Parent = sf
			local sig = Instance.new("TextLabel")
			sig.Name = "_sig"
			sig.Visible = false
			sig.Size = UDim2.new()
			sig.BackgroundTransparency = 1
			sig.Text = ""
			sig.LayoutOrder = -1
			sig.Parent = sf
			local function rebuild()
				local keep = sf.CanvasPosition
				for _, c in ipairs(sf:GetChildren()) do if c.Name == "_AM_SC" then c:Destroy() end end
				local list = H.scanList()
				local risky = 0
				for _, i in ipairs(list) do if i.risk == "YÜKSEK" or i.risk == "ŞÜPHELİ" then risky += 1 end end
				local hd = mkLabel(sf, ("%d oyuncu · %d riskli · %s · %s"):format(#list, risky, H.SCSORT[(UI.scansort or 0) + 1], H.SCFILT[(UI.scanfilt or 0) + 1]), 12, true, WHITE, UDim2.new(), UDim2.new(1, 0, 0, 22))
				hd.Name = "_AM_SC"
				hd.LayoutOrder = 0
				for n, i in ipairs(list) do
					local row = Instance.new("Frame")
					row.Name = "_AM_SC"
					row.LayoutOrder = n
					row.Size = UDim2.new(1, 0, 0, 66)
					row.BackgroundColor3 = C_ROW
					row.BorderSizePixel = 0
					row.Parent = sf
					corner(row, 10)
					local bar = Instance.new("Frame")
					bar.Size = UDim2.new(0, 4, 1, -12)
					bar.Position = UDim2.fromOffset(3, 6)
					bar.BackgroundColor3 = i.rc
					bar.BorderSizePixel = 0
					bar.Parent = row
					corner(bar, 2)
					local av = Instance.new("ImageLabel")
					av.Position, av.Size = UDim2.fromOffset(12, 10), UDim2.fromOffset(46, 46)
					av.BackgroundColor3 = C_BG
					av.BorderSizePixel = 0
					av.ImageTransparency = i.loaded and 0 or 0.5
					av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. i.id .. "&w=150&h=150"
					av.Parent = row
					corner(av, 23)
					mkLabel(row, i.disp, 13, true, WHITE, UDim2.fromOffset(66, 5), UDim2.new(1, -186, 0, 17))
					local rb = mkLabel(row, i.risk, 9, true, DARK, UDim2.new(1, -110, 0, 6), UDim2.fromOffset(104, 14))
					rb.TextXAlignment = Enum.TextXAlignment.Center
					rb.BackgroundTransparency = 0
					rb.BackgroundColor3 = i.rc
					corner(rb, 7)
					mkLabel(row, ("@%s · hesap %d gün%s%s"):format(i.name, i.age, i.friend and " · arkadaş" or "", H.noteTag and H.noteTag(i.name) or ""), 11, false, Color3.fromRGB(190, 190, 205), UDim2.fromOffset(66, 22), UDim2.new(1, -76, 0, 14))
					mkLabel(row, ("%s · %s · can %s"):format(i.dist and (math.floor(i.dist) .. " stud") or "konum yok", i.loaded and "yüklü" or "uzakta", i.hp and tostring(i.hp) or "-"), 11, false, GRAY, UDim2.fromOffset(66, 37), UDim2.new(1, -170, 0, 14))
					local function sb(txt, x, cb)
						local b = Instance.new("TextButton")
						b.Position, b.Size = UDim2.new(1, x, 1, -22), UDim2.fromOffset(50, 18)
						b.Font, b.TextSize, b.Text, b.TextColor3 = Enum.Font.GothamBold, 10, txt, WHITE
						b.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
						b.AutoButtonColor = false
						b.Parent = row
						corner(b, 7)
						bind(b.Activated, cb)
					end
					sb("NOT", -224, function() if H.notePanel then H.notePanel(i.name) end end)
					sb("DETAY", -170, function() H.viewer(i.disp .. " özeti", H.scanDetail(i.p)) end)
					sb("GİT", -116, function() if H.tpToPlayer then H.tpToPlayer(i.p) end end)
					sb(i.watch and "KAYITTA" or "KAYDET", -62, function()
						if H.watchSet then H.watchSet(i.p, H.watch[i.id] == nil) end
						H.scanKick()
					end)
				end
				if #list == 0 then
					local e = mkLabel(sf, "Bu süzgeçle oyuncu yok", 12, false, GRAY, UDim2.new(), UDim2.new(1, 0, 0, 30))
					e.Name = "_AM_SC"
					e.LayoutOrder = 1
				end
				task.defer(function() task.wait() if sf.Parent then sf.CanvasPosition = keep end end)
			end
			bind(sig:GetPropertyChangedSignal("Text"), rebuild)
			rebuild()
			return sf, sig
		end
		task.spawn(function()
			while alive do
				task.wait(3)
				if #H.scanBoxes > 0 then pcall(H.scanKick) end
			end
		end)

		------------------------------------------------------------
		-- Arkadaş süzgeç / sıralama
		------------------------------------------------------------
		H.FRFILT = {"Hepsi", "Sadece oyundakiler", "Sadece takiptekiler", "Benim sunucumdakiler"}
		H.FRSORT = {"Oyundakiler önce", "İsim", "Süre (uzun önce)", "Takip edilenler önce"}
		function H.friendKick()
			local s = H.friendSig()
			for _, b in ipairs(H.friendBoxes) do if b.Parent and b:GetAttribute("AMF") then b.Text = s end end
		end
		function H.followText()
			local L = {"TAKİP EDİLENLER (" .. H.followCount() .. ")", ""}
			for id, n in pairs(H.followed) do L[#L + 1] = n .. "  (ID " .. id .. ")" end
			if H.followCount() == 0 then L[#L + 1] = "Kimse takipte değil. Arkadaş listesinde TAKİP ET'e bas." end
			return table.concat(L, "\n")
		end
		do
			local orig = H.friendRows
			H.friendRows = function(...)
				local rows = orig(...)
				local f, so = UI.frfilt or 0, UI.frsort or 0
				local out = {}
				for _, r in ipairs(rows) do
					local fol = H.followed[r.id] ~= nil
					if f == 0 or (f == 1 and r.ig) or (f == 2 and fol) or (f == 3 and r.here) then out[#out + 1] = r end
				end
				if so == 1 then table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
				elseif so == 2 then table.sort(out, function(a, b) return a.dur > b.dur end)
				elseif so == 3 then table.sort(out, function(a, b)
					local fa, fb = H.followed[a.id] and 1 or 0, H.followed[b.id] and 1 or 0
					if fa ~= fb then return fa > fb end
					return (a.ig and 1 or 0) > (b.ig and 1 or 0)
				end) end
				return out
			end
			local os0 = H.friendSig
			H.friendSig = function(...) return (UI.frfilt or 0) .. "/" .. (UI.frsort or 0) .. "/" .. os0(...) end
		end

		------------------------------------------------------------
		-- Kaydedilenler: arama, etiket süzgeci, dışa aktarma
		------------------------------------------------------------
		H.savedQ, H.savedTagI = "", 0
		H.SVTAGS = {"Hepsi", "hedef", "anahtar", "sohbet", "izleme"}
		function H.savedPass(e)
			local t = H.SVTAGS[H.savedTagI + 1]
			if t ~= "Hepsi" and not e.g:find(t, 1, true) then return false end
			local q = H.savedQ
			if q ~= "" then
				local low = q:lower()
				if not (e.n:lower():find(low, 1, true) or e.m:lower():find(low, 1, true)) then return false end
			end
			return true
		end
		function H.savedWho()
			local c, order = {}, {}
			for _, e in ipairs(H.saved) do
				if not c[e.n] then c[e.n] = 0 order[#order + 1] = e.n end
				c[e.n] += 1
			end
			table.sort(order, function(a, b) return c[a] > c[b] end)
			local L = {"KİM NE KADAR YAZDI (kayıtlı mesaj)", ""}
			for i = 1, math.min(#order, 40) do L[#L + 1] = ("%s: %d"):format(order[i], c[order[i]]) end
			if #order == 0 then L[#L + 1] = "Kayıt yok" end
			return table.concat(L, "\n")
		end
		function H.savedExport()
			local L = {}
			for _, e in ipairs(H.saved) do
				if H.savedPass(e) then L[#L + 1] = ("[%s] %s%s: %s"):format(os.date("%Y-%m-%d %H:%M:%S", e.t), e.n, e.g ~= "" and (" (" .. e.g .. ")") or "", e.m) end
			end
			if #L == 0 then toast("Dışa aktarılacak kayıt yok") return end
			local fn = "AdminMenu_rip_kayit_" .. os.date("%m%d_%H%M%S") .. ".txt"
			if typeof(writefile) == "function" and pcall(writefile, fn, table.concat(L, "\n")) then
				toast(#L .. " mesaj dosyaya yazıldı: " .. fn)
			elseif typeof(setclipboard) == "function" then
				pcall(setclipboard, table.concat(L, "\n"))
				toast(#L .. " mesaj panoya kopyalandı")
			else
				H.viewer("Dışa aktarma", table.concat(L, "\n"))
			end
		end

		------------------------------------------------------------
		-- Sayfalar
		------------------------------------------------------------
		for _, pg in ipairs(H.TOOLS) do
			if pg.page == "Arkadaş" and pg.cards[1] then
				local r = pg.cards[1].rows
				r[#r + 1] = {"btn", function() return "Süzgeç: " .. H.FRFILT[(UI.frfilt or 0) + 1] end, function(b)
					UI.frfilt = ((UI.frfilt or 0) + 1) % #H.FRFILT dirty = true H.friendKick()
					return "Süzgeç: " .. H.FRFILT[UI.frfilt + 1]
				end}
				r[#r + 1] = {"btn", function() return "Sıralama: " .. H.FRSORT[(UI.frsort or 0) + 1] end, function(b)
					UI.frsort = ((UI.frsort or 0) + 1) % #H.FRSORT dirty = true H.friendKick()
					return "Sıralama: " .. H.FRSORT[UI.frsort + 1]
				end}
				r[#r + 1] = {"stat", "Benim sunucumda", function()
					local n = 0
					for _, x in ipairs(H.friendRows()) do if x.here then n += 1 end end
					return n
				end}
				r[#r + 1] = {"btn", "Takip Listesini Göster", function() H.viewer("Takip", H.followText()) end}
				r[#r + 1] = {"btn", "Hepsini Takibe Al", function()
					for _, x in ipairs(H.friends.list) do H.followed[x.VisitorId] = tostring(x.DisplayName or x.UserName) end
					toast("Çevrimiçi arkadaşların hepsi takibe alındı")
					H.friendKick()
				end}
				r[#r + 1] = {"btn", "Takibi Temizle", function() H.followed = {} toast("Takip listesi temizlendi") H.friendKick() end}
				r[#r + 1] = {"btn", "Zili Dene", function() H.bell() end}
				r[#r + 1] = {"btn", "Listeyi Kopyala", function()
					local t = H.friendText()
					if typeof(setclipboard) == "function" then pcall(setclipboard, t) toast("Kopyalandı") else H.viewer("Arkadaşlar", t) end
				end}
			end
			if pg.page == "Kaydedilenler" and pg.cards[1] then
				local r = pg.cards[1].rows
				r[#r + 1] = {"box", "Ara (oyuncu / kelime)", function() return H.savedQ end, function(t) H.savedQ = t H.savedDay = 0 if H.savedRefresh then H.savedRefresh() end end}
				r[#r + 1] = {"btn", function() return "Etiket: " .. H.SVTAGS[H.savedTagI + 1] end, function(b)
					H.savedTagI = (H.savedTagI + 1) % #H.SVTAGS H.savedDay = 0
					if H.savedRefresh then H.savedRefresh() end
					return "Etiket: " .. H.SVTAGS[H.savedTagI + 1]
				end}
				r[#r + 1] = {"btn", "Kim Ne Kadar Yazdı", function() H.viewer("Kim ne kadar yazdı", H.savedWho()) end}
				r[#r + 1] = {"btn", "Süzülenleri Dosyaya Aktar", function() H.savedExport() end}
			end
		end
		table.insert(H.TOOLS, {page = "Tarama", cards = {
			{title = "Tarama", rows = {
				{"stat", "Oyuncu", function() return #Players:GetPlayers() - 1 end},
				{"stat", "Riskli", function()
					local n = 0
					for _, p in ipairs(Players:GetPlayers()) do if p ~= lp and H.susHigh and H.susHigh(p) then n += 1 end end
					return n
				end},
				{"stat", "Yüklü olmayan", function()
					local n = 0
					for _, p in ipairs(Players:GetPlayers()) do
						local c = p ~= lp and p.Character
						if p ~= lp and not (c and c:IsDescendantOf(workspace)) then n += 1 end
					end
					return n
				end},
				{"btn", function() return "Sıralama: " .. H.SCSORT[(UI.scansort or 0) + 1] end, function(b)
					UI.scansort = ((UI.scansort or 0) + 1) % #H.SCSORT dirty = true H.scanKick()
					return "Sıralama: " .. H.SCSORT[UI.scansort + 1]
				end},
				{"btn", function() return "Süzgeç: " .. H.SCFILT[(UI.scanfilt or 0) + 1] end, function(b)
					UI.scanfilt = ((UI.scanfilt or 0) + 1) % #H.SCFILT dirty = true H.scanKick()
					return "Süzgeç: " .. H.SCFILT[UI.scanfilt + 1]
				end},
				{"btn", "Şimdi Tara", function() H.scanKick() toast("Tarandı: " .. (#Players:GetPlayers() - 1) .. " oyuncu") end},
				{"btn", "Özeti Kopyala", function()
					local t = H.scanText()
					if typeof(setclipboard) == "function" then pcall(setclipboard, t) toast("Kopyalandı") else H.viewer("Tarama", t) end
				end},
				{"btn", "Özeti Büyük Aç", function() H.viewer("Oyuncu taraması", H.scanText()) end},
			}},
			{title = "Oyuncu Özetleri", w = 2, rows = {
				{"report", "Oyuncu Özetleri", function() return H.scanText() end, H.scanBoxes, function(...) return H.scanView(...) end},
			}},
		}})
	end)

	-- v3.10: Kontrol, Eklentiler, Arşiv, arkadaş listesi, uçuş paneli
	H.safe("v3910", function()
		local WHITE, GRAY, DARK = Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 165), Color3.fromRGB(20, 20, 24)
		local C_BG, C_ROW, C_BTN = Color3.fromRGB(20, 20, 26), Color3.fromRGB(34, 34, 43), Color3.fromRGB(60, 60, 75)
		local GREEN, RED, AMBER, BLUE = Color3.fromRGB(80, 220, 120), Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 190, 60), Color3.fromRGB(90, 160, 255)
		local function trim2(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end
		local function mkLab(parent, txt, size, bold, col, pos, sz)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Position, l.Size = pos, sz
			l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
			l.TextSize, l.TextColor3, l.Text = size, col, txt
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.TextTruncate = Enum.TextTruncate.AtEnd
			l.Parent = parent
			return l
		end
		local function sbtn(row, text, xr, w, cb, col)
			local b = Instance.new("TextButton")
			b.AnchorPoint = Vector2.new(1, 0.5)
			b.Position, b.Size = UDim2.new(1, -xr, 0.5, 0), UDim2.fromOffset(w, 24)
			b.Font, b.TextSize, b.Text = Enum.Font.GothamBold, 10, text
			b.TextColor3 = col and DARK or WHITE
			b.BackgroundColor3 = col or C_BTN
			b.AutoButtonColor = false
			b.Parent = row
			corner(b, 8)
			bind(b.Activated, function() cb(b) end)
			return b
		end
		-- genel liste görünümü: populate(row, sf) satırları ekler; sig metni değişince yenilenir
		local function mkList(parent, height, order, populate)
			local sf = Instance.new("ScrollingFrame")
			sf.Size = UDim2.new(1, -4, 0, math.min(height or 320, math.max(230, gui.AbsoluteSize.Y - 190)))
			sf.LayoutOrder = order or 0
			sf.BackgroundColor3 = C_BG
			sf.BorderSizePixel = 0
			sf.ScrollBarThickness = 5
			sf.CanvasSize = UDim2.new()
			sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
			sf.ScrollingDirection = Enum.ScrollingDirection.Y
			sf.ElasticBehavior = Enum.ElasticBehavior.Never
			sf.Active = true
			sf.Parent = parent
			corner(sf, 10)
			local ll = Instance.new("UIListLayout")
			ll.Padding = UDim.new(0, 5)
			ll.SortOrder = Enum.SortOrder.LayoutOrder
			ll.Parent = sf
			local pd = Instance.new("UIPadding")
			pd.PaddingTop, pd.PaddingBottom, pd.PaddingLeft, pd.PaddingRight = UDim.new(0, 6), UDim.new(0, 10), UDim.new(0, 6), UDim.new(0, 8)
			pd.Parent = sf
			local sig = Instance.new("TextLabel")
			sig.Name = "_sig"
			sig.Visible = false
			sig.Size = UDim2.new()
			sig.BackgroundTransparency = 1
			sig.Text = ""
			sig.LayoutOrder = -1
			sig.Parent = sf
			local n = 0
			local function row(h)
				n += 1
				local f = Instance.new("Frame")
				f.Name = "_AM_L"
				f.LayoutOrder = n
				f.Size = UDim2.new(1, 0, 0, h or 22)
				if not h then f.AutomaticSize = Enum.AutomaticSize.Y end
				f.BackgroundColor3 = C_ROW
				f.BorderSizePixel = 0
				f.Parent = sf
				corner(f, 10)
				return f
			end
			local function rebuild()
				local keep = sf.CanvasPosition
				for _, c in ipairs(sf:GetChildren()) do if c.Name == "_AM_L" then c:Destroy() end end
				n = 0
				local ok, e = pcall(populate, row, sf)
				if not ok then
					local r = row(30)
					mkLab(r, "Liste hatası: " .. tostring(e):sub(1, 80), 11, false, RED, UDim2.fromOffset(8, 0), UDim2.new(1, -16, 1, 0))
				end
				task.defer(function() task.wait() if sf.Parent then sf.CanvasPosition = keep end end)
			end
			bind(sig:GetPropertyChangedSignal("Text"), rebuild)
			rebuild()
			return sf, sig, rebuild
		end
		local function kick(boxes)
			local s = tostring(os.clock())
			for _, b in ipairs(boxes) do
				if b.Parent then
					local f = H.rfn and H.rfn[b] -- rapor kutusu: yeni metni yaz; diğerleri: yeniden çizim sinyali
					local ok, txt = false, nil
					if f then ok, txt = pcall(f) end
					b.Text = ok and tostring(txt) or s
				end
			end
		end
		local function note(row, txt)
			mkLab(row, txt, 12, false, GRAY, UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, 0)).TextWrapped = true
		end
		local function head(row, txt)
			return mkLab(row, txt, 12, true, WHITE, UDim2.fromOffset(10, 0), UDim2.new(1, -150, 1, 0))
		end
		local function getMove()
			if H.pmx == nil then
				H.pmx = false
				pcall(function() H.pmx = require(lp.PlayerScripts:WaitForChild("PlayerModule", 1)):GetControls() end)
			end
			if H.pmx then
				local ok, mv = pcall(function() return H.pmx:GetMoveVector() end)
				if ok and typeof(mv) == "Vector3" then return mv end
			end
			return Vector3.zero
		end

		------------------------------------------------------------
		-- Yer imleri
		------------------------------------------------------------
		H.mkList, H.mkLab, H.sbtn, H.kick, H.note = mkList, mkLab, sbtn, kick, note
		if type(UI.places) ~= "table" then UI.places = {} end
		H.plName, H.placeBoxes = "", {}
		function H.placeAdd()
			local r = root()
			if not r then toast("Karakter yok") return end
			local nm = trim2(H.plName)
			if nm == "" then nm = "Yer " .. (#UI.places + 1) end
			local p = r.Position
			UI.places[#UI.places + 1] = {n = nm:sub(1, 24), x = math.floor(p.X * 10) / 10, y = math.floor(p.Y * 10) / 10, z = math.floor(p.Z * 10) / 10}
			dirty = true
			toast("Kaydedildi: " .. nm)
			kick(H.placeBoxes)
		end
		function H.placeGo(pl)
			local r = root()
			if not r then toast("Karakter yok") return end
			tpGrace = 1.5
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.new(pl.x, pl.y + 3, pl.z)
			toast("Işınlandın: " .. pl.n)
		end
		function H.placeView(parent, height, order)
			local arm
			local sf, sig = mkList(parent, height, order, function(row)
				if #UI.places == 0 then
					note(row(40), "Henüz yer yok. İsim yazıp 'Buraya Kaydet'e bas.")
					return
				end
				for i, pl in ipairs(UI.places) do
					local r = row(46)
					mkLab(r, pl.n, 13, true, WHITE, UDim2.fromOffset(10, 5), UDim2.new(1, -200, 0, 18))
					mkLab(r, ("%d, %d, %d"):format(pl.x, pl.y, pl.z), 10, false, GRAY, UDim2.fromOffset(10, 24), UDim2.new(1, -140, 0, 14))
					sbtn(r, "GİT", 66, 52, function() H.placeGo(pl) end, GREEN)
					if pl.job and pl.job ~= "" and H.placeServer then sbtn(r, "SUNUCU", 124, 62, function() H.placeServer(pl) end, BLUE) end
					sbtn(r, arm == pl and "EMİN?" or "SİL", 8, 52, function(b)
						if arm == pl then
							table.remove(UI.places, i)
							dirty = true
							arm = nil
							kick(H.placeBoxes)
						else
							arm = pl
							b.Text = "EMİN?"
							task.delay(3, function() if arm == pl then arm = nil if b.Parent then b.Text = "SİL" end end end)
						end
					end)
				end
			end)
			return sf, sig
		end

		------------------------------------------------------------
		-- Kontrol: orbit, spin, zıplama, düşme, FOV, freecam, uçuş paneli
		------------------------------------------------------------
		H.orbI = 0
		function H.orbList()
			local l = {}
			for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then l[#l + 1] = p end end
			table.sort(l, function(a, b) return a.Name:lower() < b.Name:lower() end)
			return l
		end
		function H.orbText()
			local l = H.orbList()
			local p = l[H.orbI]
			return "Orbit Hedefi: " .. (p and p.DisplayName or "seç")
		end
		function H.orbCycle()
			local l = H.orbList()
			if #l == 0 then H.orbI = 0 return H.orbText() end
			H.orbI = (H.orbI % #l) + 1
			H.orbP = l[H.orbI]
			return H.orbText()
		end
		local ang, jpBase, spinAR = 0, nil, nil
		local fc = {on = false, yaw = 0, pitch = 0}
		local function fcStop()
			if not fc.on then return end
			fc.on = false
			local cam = workspace.CurrentCamera
			if cam then cam.CameraType = fc.type or Enum.CameraType.Custom end
			local r = root()
			if r then r.Anchored = false end
		end
		bind(RS.Heartbeat, function(dt)
			if not alive then return end
			local r, h = root(), hum()
			-- orbit
			if S.orbit then
				local tp = H.orbP
				local tr = tp and tp.Character and tp.Character:FindFirstChild("HumanoidRootPart")
				if r and tr and tp.Character:IsDescendantOf(workspace) then
					ang += CFG.orbSpd * dt
					tpGrace = 0.5
					r.AssemblyLinearVelocity = Vector3.zero
					local off = Vector3.new(math.cos(ang) * CFG.orbR, 0, math.sin(ang) * CFG.orbR)
					r.CFrame = CFrame.lookAt(tr.Position + off, tr.Position)
				elseif r and (not tp or not tp.Parent) then
					T.orbit(false)
					toast("Orbit hedefi yok, kapandı")
				end
			end
			-- karakter spin (yakında oyuncu varsa durur)
			if S.cspin and r and h then
				local near = false
				for _, p in ipairs(Players:GetPlayers()) do
					local pr = p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if pr and (pr.Position - r.Position).Magnitude < 15 then near = true break end
				end
				if spinAR == nil then spinAR = h.AutoRotate end
				h.AutoRotate = false
				if not near then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(CFG.cspinSpd * dt * 60), 0) end
			elseif spinAR ~= nil then
				if h then h.AutoRotate = spinAR end
				spinAR = nil
			end
			-- zıplama gücü
			if S.jpset and h then
				if not jpBase then jpBase = {h.UseJumpPower, h.JumpPower} end
				h.UseJumpPower = true
				h.JumpPower = CFG.jumpPow
			elseif jpBase then
				if h then h.UseJumpPower, h.JumpPower = jpBase[1], jpBase[2] end
				jpBase = nil
			end
			-- düşme koruması
			if S.antifall and r then
				local v = r.AssemblyLinearVelocity
				if v.Y < -CFG.fallMax then r.AssemblyLinearVelocity = Vector3.new(v.X, -CFG.fallMax, v.Z) end
			end
		end)
		local fovWas = false
		bind(RS.RenderStepped, function(dt)
			if not alive then return end
			local cam = workspace.CurrentCamera
			if not cam then return end
			if S.fovset then
				cam.FieldOfView = CFG.fov
				fovWas = true
			elseif fovWas then
				cam.FieldOfView = 70
				fovWas = false
			end
			if S.freecam then
				if not fc.on then
					local cf = cam.CFrame
					fc.pitch, fc.yaw = cf:ToOrientation()
					fc.pos, fc.type, fc.on = cf.Position, cam.CameraType, true
					cam.CameraType = Enum.CameraType.Scriptable
					local r = root()
					if r then r.Anchored = true end
				end
				local mv = getMove()
				local up = flyUp
				if not UIS:GetFocusedTextBox() then
					if UIS:IsKeyDown(Enum.KeyCode.E) then up = 1 elseif UIS:IsKeyDown(Enum.KeyCode.Q) then up = -1 end
				end
				local o = CFrame.fromOrientation(fc.pitch, fc.yaw, 0)
				fc.pos += (o.RightVector * mv.X + o.LookVector * (-mv.Z) + Vector3.new(0, up, 0)) * CFG.fcSpeed * dt
				cam.CFrame = CFrame.new(fc.pos) * o
			elseif fc.on then
				fcStop()
			end
		end)
		bind(UIS.InputChanged, function(i, gp)
			if not fc.on then return end
			local ut = i.UserInputType
			if (ut == Enum.UserInputType.MouseMovement and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) or (ut == Enum.UserInputType.Touch and not gp) then
				fc.yaw -= i.Delta.X * 0.004
				fc.pitch = math.clamp(fc.pitch - i.Delta.Y * 0.004, -1.5, 1.5)
			end
		end)

		-- ekran uçuş paneli: yukarı/aşağı/hız (sürüklenir, boyutu ayarlanır)
		do
			local pf = Instance.new("Frame")
			pf.Name = "_AM_FlyPanel"
			pf.AnchorPoint = Vector2.new(1, 0.5)
			pf.Position = UDim2.new(1, -12, 0.55, 0)
			pf.Size = UDim2.fromOffset(78, 190)
			pf.BackgroundColor3 = C_BG
			pf.BackgroundTransparency = 0.15
			pf.Active = true
			pf.Visible = false
			pf.ZIndex = 20
			pf.Parent = gui
			corner(pf, 14)
			local sc = Instance.new("UIScale")
			sc.Name = "_AM_BS"
			sc.Parent = pf
			local grip = mkLab(pf, "UÇUŞ", 10, true, GRAY, UDim2.fromOffset(0, 2), UDim2.new(1, 0, 0, 14))
			grip.TextXAlignment = Enum.TextXAlignment.Center
			grip.Active = true
			grip.ZIndex = 21
			makeDrag(grip, pf)
			local function pb(txt, y, hh, down, up, col)
				local b = Instance.new("TextButton")
				b.Position, b.Size = UDim2.fromOffset(6, y), UDim2.new(1, -12, 0, hh)
				b.Font, b.TextSize, b.Text, b.TextColor3 = Enum.Font.GothamBold, 11, txt, WHITE
				b.BackgroundColor3 = col
				b.AutoButtonColor = false
				b.ZIndex = 21
				b.Parent = pf
				corner(b, 10)
				bind(b.InputBegan, function(i) if isTap(i) then down() end end)
				bind(b.InputEnded, function(i) if isTap(i) then up() end end)
			end
			pb("YUKARI", 18, 56, function() flyUp = 1 end, function() flyUp = 0 end, Color3.fromRGB(50, 120, 200))
			pb("AŞAĞI", 78, 56, function() flyUp = -1 end, function() flyUp = 0 end, Color3.fromRGB(200, 90, 60))
			local function spd(f)
				local k = (S.vfly and not S.fly) and "vflySpeed" or "flySpeed"
				CFG[k] = math.clamp(math.floor(CFG[k] * f + 0.5), 10, 400)
				dirty = true
				toast("Hız: " .. CFG[k])
			end
			pb("HIZ -", 138, 24, function() spd(0.8) end, function() end, C_BTN)
			pb("HIZ +", 164, 22, function() spd(1.25) end, function() end, C_BTN)
			task.spawn(function()
				while alive do
					task.wait(0.4)
					local want = S.flypanel and (S.fly or S.freecam)
					pf.Visible = want and true or false
					sc.Scale = math.clamp((CFG.btnScale or 100) / 100, 0.6, 1.8)
				end
			end)
		end

		-- Araç kumanda paneli: büyük düğmeler. Yön için oyunun joystick'i yeterli; yön tuşları isteğe bağlı.
		H.vin = {f = 0, r = 0}
		do
			local pf = Instance.new("Frame")
			pf.Name = "_AM_VPanel"
			pf.AnchorPoint = Vector2.new(1, 1)
			pf.Position = UDim2.new(1, -12, 1, -90)
			pf.BackgroundColor3 = C_BG
			pf.BackgroundTransparency = 0.12
			pf.Active = true
			pf.Visible = false
			pf.ZIndex = 20
			pf.Parent = gui
			corner(pf, 16)
			local ps = Instance.new("UIStroke")
			ps.Color, ps.Thickness, ps.Transparency = COL.accent, 1.5, 0.3
			ps.Parent = pf
			local sc = Instance.new("UIScale")
			sc.Name = "_AM_BS"
			sc.Parent = pf
			local grip = mkLab(pf, "ARAÇ: yok", 11, true, WHITE, UDim2.fromOffset(6, 4), UDim2.new(1, -12, 0, 16))
			grip.TextXAlignment = Enum.TextXAlignment.Center
			grip.TextTruncate = Enum.TextTruncate.AtEnd
			grip.Active = true
			grip.ZIndex = 21
			makeDrag(grip, pf)
			local arrows = {}
			local function pb(txt, x, y, w, hh, down, up, col)
				local b = Instance.new("TextButton")
				b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, hh)
				b.Font, b.TextSize, b.Text, b.TextColor3 = Enum.Font.GothamBold, 12, txt, WHITE
				b.BackgroundColor3 = col
				b.AutoButtonColor = false
				b.TextWrapped = true
				b.ZIndex = 21
				b.Parent = pf
				corner(b, 12)
				bind(b.InputBegan, function(i) if isTap(i) then b.BackgroundTransparency = 0.35 if down then down(b) end end end)
				bind(b.InputEnded, function(i) if isTap(i) then b.BackgroundTransparency = 0 if up then up(b) end end end)
				return b
			end
			local BLUE, RED, GRN = Color3.fromRGB(50, 120, 200), Color3.fromRGB(170, 70, 60), Color3.fromRGB(40, 130, 90)
			local upB = pb("YUKARI", 6, 24, 98, 54, function() flyUp = 1 end, function() flyUp = 0 end, BLUE)
			local turbo = pb("TURBO\n(basılı tut)", 110, 24, 98, 54, function() H.veh.boost = 3 end, function() H.veh.boost = 1 end, Color3.fromRGB(150, 90, 200))
			local downB = pb("AŞAĞI", 6, 82, 98, 54, function() flyUp = -1 end, function() flyUp = 0 end, BLUE)
			pb("DUR", 110, 82, 98, 54, function() H.vin.f, H.vin.r, flyUp = 0, 0, 0 H.veh.goal = nil H.veh.land = false H.veh.stopNow = true end, nil, RED)
			pb("YAVAŞÇA İNDİR", 6, 140, 98, 36, function() H.veh.goal = nil H.veh.land = true end, nil, GRN)
			pb("BANA GETİR", 110, 140, 98, 36, function() if H.vehBring then H.vehBring() end end, nil, GRN)
			pb("HIZ -", 6, 180, 48, 30, function() CFG.vflySpeed = math.clamp(math.floor(CFG.vflySpeed * 0.75), 20, 1000) dirty = true toast("Araç hızı: " .. CFG.vflySpeed) end, nil, C_BTN)
			pb("HIZ +", 58, 180, 48, 30, function() CFG.vflySpeed = math.clamp(math.ceil(CFG.vflySpeed * 1.35), 20, 1000) dirty = true toast("Araç hızı: " .. CFG.vflySpeed) end, nil, C_BTN)
			pb("KAMERA", 110, 180, 48, 30, function() if H.vehCam then H.vehCam() end end, nil, C_BTN).TextSize = 10
			pb("ARAÇ SEÇ", 162, 180, 46, 30, function() if not H.vehPick(true) then toast("Yüklü, boş araç bulunamadı") end end, nil, C_BTN).TextSize = 10
			pb("KAPAT", 6, 214, 98, 28, function() T.vfly(false) end, nil, RED)
			pb("YÖN TUŞLARI", 110, 214, 98, 28, function() UI.hx = UI.hx or {} UI.hx.varrows = not UI.hx.varrows dirty = true end, nil, C_BTN)
			local MV = Color3.fromRGB(55, 70, 105)
			arrows[1] = pb("İLERİ", 77, 246, 60, 40, function() H.vin.f = 1 end, function() H.vin.f = 0 end, MV)
			arrows[2] = pb("SOL", 6, 290, 66, 40, function() H.vin.r = -1 end, function() H.vin.r = 0 end, MV)
			arrows[3] = pb("GERİ", 77, 290, 60, 40, function() H.vin.f = -1 end, function() H.vin.f = 0 end, MV)
			arrows[4] = pb("SAĞ", 142, 290, 66, 40, function() H.vin.r = 1 end, function() H.vin.r = 0 end, MV)
			task.spawn(function()
				while alive do
					task.wait(0.3)
					local want = S.vfly and not UI.novp
					local ar = type(UI.hx) == "table" and UI.hx.varrows == true
					for _, a in ipairs(arrows) do a.Visible = ar end
					pf.Size = UDim2.fromOffset(214, ar and 336 or 248)
					if want then
						local tn, d = H.vehTarget(), H.vehDist and H.vehDist()
						grip.Text = "ARAÇ: " .. (tn or "yok") .. (d and ("  ·  " .. d .. " m") or "") .. (H.vehOwn and H.vehOwn() or "")
					end
					if pf.Visible ~= (want and true or false) then
						pf.Visible = want and true or false
						if not want then H.vin.f, H.vin.r = 0, 0 H.veh.boost = 1 end
					end
					local v = gui.AbsoluteSize.Y
					sc.Scale = math.clamp(math.min((CFG.btnScale or 100) / 100, (v - 110) / (ar and 336 or 248)), 0.6, 1.8)
				end
			end)
		end

		------------------------------------------------------------
		-- Araç araçları
		------------------------------------------------------------
		local V = H.veh
		local function nearestSeat(freeOnly)
			local r = root()
			if not r or not V then return nil end
			local best, bd
			for seat in pairs(V.seats) do
				if seat.Parent and (not freeOnly or seat.Occupant == nil) then
					local d = (seat.Position - r.Position).Magnitude
					if not bd or d < bd then best, bd = seat, d end
				end
			end
			return best, bd
		end
		function H.vehFind()
			local seat, d = nearestSeat(false)
			if not seat then toast("Yakında araç yok") return end
			local m = seat:FindFirstAncestorOfClass("Model") or seat
			local hl = Instance.new("Highlight")
			hl.FillColor, hl.OutlineColor, hl.FillTransparency = Color3.fromRGB(255, 220, 60), WHITE, 0.55
			hl.Adornee = m
			hl.Parent = H.fx()
			task.delay(5, function() hl:Destroy() end)
			toast(("En yakın araç: %s · %d stud%s"):format(m.Name, math.floor(d), seat.Occupant and " (dolu)" or ""))
		end
		function H.vehBoard()
			local seat, d = nearestSeat(true)
			local r, h = root(), hum()
			if not seat or not r or not h then toast("Boş araç bulunamadı") return end
			tpGrace = 1.5
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = seat.CFrame * CFrame.new(0, 3, 0)
			task.delay(0.15, function() pcall(function() seat:Sit(h) end) end)
			toast("Araca biniliyor (" .. math.floor(d) .. " stud)")
		end
		local function actCars()
			local l = {}
			if V then
				for _, e in ipairs(V.list) do if e.seat.Parent then l[#l + 1] = e end end
			end
			if #l > 0 and not S.vmulti then l = {l[#l]} end
			return l
		end
		function H.vehFlip()
			local n = 0
			for _, e in ipairs(actCars()) do
				local r = e.seat.AssemblyRootPart
				if r then
					local p = e.seat.Position
					r.CFrame = CFrame.new(p) * CFrame.Angles(0, math.pi, 0) * CFrame.new(-p) * r.CFrame
					n += 1
				end
			end
			toast(n > 0 and "Araç 180° çevrildi" or "Sürdüğün araç yok")
		end
		function H.vehUpright()
			local n = 0
			for _, e in ipairs(actCars()) do
				local r = e.seat.AssemblyRootPart
				if r then
					local sc = e.seat.CFrame
					local lk = Vector3.new(sc.LookVector.X, 0, sc.LookVector.Z)
					if lk.Magnitude < 0.05 then lk = Vector3.new(0, 0, -1) end
					local p = sc.Position + Vector3.new(0, 4, 0)
					local rel = sc:ToObjectSpace(r.CFrame)
					r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
					r.CFrame = CFrame.lookAt(p, p + lk.Unit) * rel
					n += 1
				end
			end
			toast(n > 0 and "Araç düzeltildi" or "Sürdüğün araç yok")
		end
		function H.vehGoLast()
			local l = actCars()
			local e = l[#l]
			local r = root()
			if not e or not r then toast("Sürdüğün araç yok") return end
			tpGrace = 1.5
			r.CFrame = e.seat.CFrame * CFrame.new(0, 5, 0)
		end

		------------------------------------------------------------
		-- Eklentiler sekmesi
		------------------------------------------------------------
		H.plugBoxes, H.plName2, H.plCode2 = {}, "", ""
		function H.plugView(parent, height, order)
			local arm
			local sf, sig = mkList(parent, height, order, function(row)
				local list = H.plugRows and H.plugRows() or {}
				if #list == 0 then
					note(row(46), "Eklenti yok. Sağdan ad + kod yapıştırıp ekle ya da Mağaza'dan yükle.")
					return
				end
				for i, pl in ipairs(list) do
					local r = row(50)
					mkLab(r, pl.name, 13, true, WHITE, UDim2.fromOffset(10, 5), UDim2.new(1, -210, 0, 18))
					mkLab(r, pl.on and (pl.run and "çalışıyor" or "hata / başlamadı") or "kapalı", 11, false, pl.on and (pl.run and GREEN or RED) or GRAY, UDim2.fromOffset(10, 26), UDim2.new(1, -210, 0, 14))
					sbtn(r, pl.on and "KAPAT" or "AÇ", 128, 56, function() H.plugToggle(i) kick(H.plugBoxes) end, (not pl.on) and GREEN or nil)
					sbtn(r, "İZİN", 68, 52, function() H.plugPerm(i) end)
					sbtn(r, arm == pl.name and "EMİN?" or "SİL", 8, 54, function(b)
						if arm == pl.name then
							arm = nil
							H.plugDel(i)
							kick(H.plugBoxes)
						else
							arm = pl.name
							b.Text = "EMİN?"
							task.delay(3, function() if arm == pl.name then arm = nil if b.Parent then b.Text = "SİL" end end end)
						end
					end)
				end
			end)
			return sf, sig
		end
		function H.storeListText()
			local L = {"MAĞAZA (" .. #H.storeList .. " eklenti)", ""}
			for i, e in ipairs(H.storeList) do L[#L + 1] = ("%d. %s%s - %s"):format(i, e.name, e.ver and (" v" .. e.ver) or "", tostring(e.desc or "")) end
			if #H.storeList == 0 then L[#L + 1] = "Liste boş. Önce 'Mağazayı Yenile'ye bas." end
			return table.concat(L, "\n")
		end
		task.spawn(function()
			while alive do
				task.wait(2)
				if #H.plugBoxes > 0 then pcall(function()
					local s = ""
					for _, r in ipairs(H.plugRows and H.plugRows() or {}) do s ..= r.name .. tostring(r.on) .. tostring(r.run) end
					if s ~= H.plugSigS then H.plugSigS = s kick(H.plugBoxes) end
				end) end
			end
		end)

		------------------------------------------------------------
		-- Arşiv: oyuncu -> günler -> mesajlar
		------------------------------------------------------------
		H.arc = {lvl = 0}
		H.arcQ, H.arcWO, H.arcBoxes, H.arcId = "", false, {}, {}
		function H.arcKick() kick(H.arcBoxes) end
		local function watchedNames()
			local s = {}
			for _, n in pairs(H.watch or {}) do s[tostring(n):lower()] = true end
			return s
		end
		local function dayOf(t) return os.date("%Y-%m-%d", t) end
		local function arcCopy(lines)
			local t = table.concat(lines, "\n")
			if typeof(setclipboard) == "function" then pcall(setclipboard, t) toast("Kopyalandı") else H.viewer("Arşiv", t) end
		end
		function H.arcView(parent, height, order)
			local sf, sig = mkList(parent, height, order, function(row)
				local A = H.arc
				if A.lvl > 0 then
					local r = row(36)
					sbtn(r, "< GERİ", 8, 70, function()
						if A.lvl == 2 then A.lvl = 1 A.day = nil else A.lvl = 0 A.who = nil end
						H.arcKick()
					end)
					head(r, A.lvl == 1 and (A.who .. " · günler") or (A.who .. " · " .. tostring(A.day)))
				end
				local mine = {}
				for _, e in ipairs(H.saved or {}) do
					if A.lvl == 0 or e.n == A.who then mine[#mine + 1] = e end
				end
				if A.lvl == 0 then
					local by, order2, w = {}, {}, watchedNames()
					local q = H.arcQ:lower()
					for _, e in ipairs(mine) do
						local b = by[e.n]
						if not b then b = {n = e.n, c = 0, days = {}, last = 0, hit = (q == "") or e.n:lower():find(q, 1, true) ~= nil} by[e.n] = b order2[#order2 + 1] = b end
						b.c += 1
						b.days[dayOf(e.t)] = true
						if e.t > b.last then b.last = e.t end
						if q ~= "" and e.m:lower():find(q, 1, true) then b.hit = true end
					end
					local shown = 0
					table.sort(order2, function(a, b) return a.last > b.last end)
					for _, b in ipairs(order2) do
						if b.hit and (not H.arcWO or w[b.n:lower()]) then
							shown += 1
							local nd = 0
							for _ in pairs(b.days) do nd += 1 end
							local r = row(56)
							local av = Instance.new("ImageLabel")
							av.Position, av.Size = UDim2.fromOffset(8, 8), UDim2.fromOffset(40, 40)
							av.BackgroundColor3 = C_BG
							av.BorderSizePixel = 0
							av.Parent = r
							corner(av, 20)
							local id = H.arcId[b.n]
							if not id then
								local pl = Players:FindFirstChild(b.n)
								if pl then id = pl.UserId H.arcId[b.n] = id end
							end
							local function setImg(i) if av.Parent then av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. i .. "&w=150&h=150" end end
							if id then setImg(id) elseif id == nil then
								H.arcId[b.n] = false
								task.spawn(function()
									local ok, uid = pcall(function() return Players:GetUserIdFromNameAsync(b.n) end)
									if ok and uid then H.arcId[b.n] = uid setImg(uid) end
								end)
							end
							mkLab(r, b.n .. (H.noteTag and H.noteTag(b.n) or ""), 13, true, WHITE, UDim2.fromOffset(56, 6), UDim2.new(1, -150, 0, 18))
							mkLab(r, ("%d mesaj · %d gün · son: %s"):format(b.c, nd, os.date("%d.%m %H:%M", b.last)), 11, false, GRAY, UDim2.fromOffset(56, 26), UDim2.new(1, -150, 0, 14))
							if w[b.n:lower()] then
								local bd = mkLab(r, "İZLENİYOR", 9, true, DARK, UDim2.new(1, -140, 0, 6), UDim2.fromOffset(66, 13))
								bd.TextXAlignment = Enum.TextXAlignment.Center
								bd.BackgroundTransparency = 0
								bd.BackgroundColor3 = GREEN
								corner(bd, 6)
							end
							sbtn(r, "AÇ", 8, 50, function() A.lvl, A.who = 1, b.n H.arcKick() end, BLUE)
							sbtn(r, "NOT", 64, 40, function() if H.notePanel then H.notePanel(b.n) end end)
						end
					end
					if shown == 0 then note(row(40), "Eşleşen kayıtlı oyuncu yok.") end
				elseif A.lvl == 1 then
					local by, ds = {}, {}
					for _, e in ipairs(mine) do
						local d = dayOf(e.t)
						if not by[d] then by[d] = {c = 0, first = e.t, last = e.t} ds[#ds + 1] = d end
						by[d].c += 1
						by[d].last = math.max(by[d].last, e.t)
						by[d].first = math.min(by[d].first, e.t)
					end
					table.sort(ds, function(a, b) return a > b end)
					for _, d in ipairs(ds) do
						local r = row(44)
						mkLab(r, d, 13, true, WHITE, UDim2.fromOffset(10, 4), UDim2.new(1, -90, 0, 18))
						mkLab(r, ("%d mesaj · %s - %s"):format(by[d].c, os.date("%H:%M", by[d].first), os.date("%H:%M", by[d].last)), 11, false, GRAY, UDim2.fromOffset(10, 23), UDim2.new(1, -90, 0, 14))
						sbtn(r, "AÇ", 8, 50, function() A.lvl, A.day = 2, d H.arcKick() end, BLUE)
					end
					if #ds == 0 then note(row(40), "Bu oyuncunun kaydı yok.") end
				else
					local list = {}
					for _, e in ipairs(mine) do if dayOf(e.t) == A.day then list[#list + 1] = e end end
					local lines = {}
					for _, e in ipairs(list) do lines[#lines + 1] = ("[%s] %s%s"):format(os.date("%H:%M:%S", e.t), e.m, e.g ~= "" and ("  (" .. e.g .. ")") or "") end
					local r = row(34)
					head(r, #list .. " mesaj")
					sbtn(r, "KOPYALA", 8, 76, function() arcCopy(lines) end)
					local from = math.max(1, #list - 250 + 1)
					for i = from, #list do
						local e = list[i]
						local rr = row(nil)
						local l = Instance.new("TextLabel")
						l.BackgroundTransparency = 1
						l.AutomaticSize = Enum.AutomaticSize.Y
						l.Size = UDim2.new(1, -16, 0, 20)
						l.Position = UDim2.fromOffset(8, 0)
						l.Font, l.TextSize, l.TextColor3 = Enum.Font.Gotham, 12, WHITE
						l.TextXAlignment, l.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
						l.TextWrapped = true
						l.Text = lines[i]
						l.Parent = rr
						local pp = Instance.new("UIPadding")
						pp.PaddingTop, pp.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
						pp.Parent = rr
					end
					if #list == 0 then note(row(40), "Bu günde mesaj yok.") end
				end
			end)
			return sf, sig
		end
		task.spawn(function()
			local lastN = -1
			while alive do
				task.wait(5)
				if #H.arcBoxes > 0 and H.saved and #H.saved ~= lastN then lastN = #H.saved pcall(H.arcKick) end
			end
		end)

		------------------------------------------------------------
		-- Arkadaş listesi: çevrimdışılar + arama
		------------------------------------------------------------
		H.allFriends, H.allFriendsT, H.frQ = {}, -1e9, ""
		H.FRFILT[#H.FRFILT + 1] = "Sadece çevrimdışı"
		local function fetchAll()
			if H.allFetching or os.clock() - H.allFriendsT < 180 then return end
			H.allFetching = true
			task.spawn(function()
				local list = {}
				pcall(function()
					local pages = Players:GetFriendsAsync(lp.UserId)
					for _ = 1, 6 do
						for _, it in ipairs(pages:GetCurrentPage()) do list[#list + 1] = {Id = it.Id, Username = it.Username, DisplayName = it.DisplayName} end
						if pages.IsFinished then break end
						pages:AdvanceToNextPageAsync()
					end
				end)
				if #list > 0 then H.allFriends = list end
				H.allFriendsT = os.clock()
				H.allFetching = false
				pcall(H.friendKick)
			end)
		end
		do
			local o1 = H.friendRows
			H.friendRows = function(...)
				fetchAll()
				local rows = o1(...)
				local f = UI.frfilt or 0
				local q = (H.frQ or ""):lower()
				local onSet, out = {}, {}
				for _, x in ipairs(H.friends.list or {}) do onSet[x.VisitorId] = true end
				for _, r in ipairs(rows) do out[#out + 1] = r end
				if f == 0 or f == 4 then
					local off = {}
					for _, a in ipairs(H.allFriends) do
						if not onSet[a.Id] then
							off[#off + 1] = {name = a.DisplayName or a.Username, user = a.Username, id = a.Id, where = "çevrimdışı", dur = 0, here = false, ig = false, off = true}
						end
					end
					table.sort(off, function(a, b) return a.name:lower() < b.name:lower() end)
					for _, r in ipairs(off) do out[#out + 1] = r end
				end
				if q ~= "" then
					local keep = {}
					for _, r in ipairs(out) do
						if tostring(r.name):lower():find(q, 1, true) or tostring(r.user):lower():find(q, 1, true) then keep[#keep + 1] = r end
					end
					out = keep
				end
				return out
			end
			local o2 = H.friendSig
			H.friendSig = function(...) return #H.allFriends .. "/" .. (H.frQ or "") .. "/" .. o2(...) end
		end

		------------------------------------------------------------
		-- Sayfalar
		------------------------------------------------------------
		for _, pg in ipairs(H.TOOLS) do
			if pg.page == "Vehicle" then
				pg.cards[#pg.cards + 1] = {title = "Araç Araçları", rows = {
					{"btn", "En Yakın Aracı Bul", function() H.vehFind() end},
					{"btn", "En Yakın Boş Araca Bin", function() H.vehBoard() end},
					{"btn", "Sürdüğüm Araca Işınlan", function() H.vehGoLast() end},
					{"btn", "Aracı 180° Çevir", function() H.vehFlip() end},
					{"btn", "Aracı Düzelt (devrilmişse)", function() H.vehUpright() end},
				}}
			end
		end
		table.insert(H.TOOLS, {page = "Kontrol", cards = {
			{title = "Karakter", rows = {
				{"tog", "cspin"},
				{"step", "Spin Hızı", "cspinSpd", 2, 40, 2},
				{"tog", "orbit"},
				{"btn", function() return H.orbText() end, function() return H.orbCycle() end},
				{"step", "Orbit Yarıçapı", "orbR", 4, 60, 4},
				{"step", "Orbit Hızı", "orbSpd", 1, 10, 1},
				{"tog", "jpset"},
				{"step", "Zıplama Gücü", "jumpPow", 50, 400, 25},
				{"tog", "antifall"},
				{"step", "Maks. Düşüş Hızı", "fallMax", 30, 150, 10},
			}},
			{title = "Kamera", rows = {
				{"tog", "fovset"},
				{"step", "FOV", "fov", 30, 120, 5},
				{"btn", "FOV Varsayılana Dön (70)", function() CFG.fov = 70 if T.fovset then T.fovset(false) end local c = workspace.CurrentCamera if c then c.FieldOfView = 70 end dirty = true end},
				{"tog", "freecam"},
				{"step", "Freecam Hızı", "fcSpeed", 10, 300, 10},
				{"tog", "flypanel"},
				{"step", "Düğme Boyutu (%)", "btnScale", 60, 180, 20},
			}},
			{title = "Yer İmleri", w = 1.6, rows = {
				{"box", "Yer adı", function() return H.plName end, function(t) H.plName = t end},
				{"btn", "Buraya Kaydet", function() H.placeAdd() end},
				{"stat", "Kayıtlı yer", function() return #UI.places end},
				{"report", "Yerler", function()
					local L = {}
					for _, p in ipairs(UI.places) do L[#L + 1] = ("%s: %d, %d, %d"):format(p.n, p.x, p.y, p.z) end
					return #L > 0 and table.concat(L, "\n") or "Kayıtlı yer yok"
				end, H.placeBoxes, function(...) return H.placeView(...) end},
			}},
			{title = "Sunucu", rows = {
				{"stat", "Oyuncu", function() return #Players:GetPlayers() .. "/" .. Players.MaxPlayers end},
				{"btn", "Rejoin (aynı sunucu)", function() if not pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) then toast("Rejoin başarısız") end end},
				{"btn", "Server Hop (rastgele)", function() if not pcall(function() TS:Teleport(game.PlaceId, lp) end) then toast("Server Hop başarısız") end end},
				{"btn", "En Boş Sunucuya Geç", function() H.hop("low") end},
				{"btn", "En Dolu Sunucuya Geç", function() H.hop("high") end},
			}},
		}})
		table.insert(H.TOOLS2, {page = "Eklentiler", cards = {
			{title = "Yüklü Eklentiler", w = 1.7, rows = {
				{"report", "Eklentiler", function()
					local L = {}
					for _, r in ipairs(H.plugRows and H.plugRows() or {}) do L[#L + 1] = r.name .. (r.on and " (açık)" or " (kapalı)") end
					return #L > 0 and table.concat(L, "\n") or "Eklenti yok"
				end, H.plugBoxes, function(...) return H.plugView(...) end},
			}},
			{title = "Ekle", rows = {
				{"box", "Eklenti adı", function() return H.plName2 end, function(t) H.plName2 = t end},
				{"box", "Kodu yapıştır", function() return H.plCode2 end, function(t) H.plCode2 = t end},
				{"btn", "Ekle (izin taramasıyla)", function()
					local n, c = trim2(H.plName2), H.plCode2
					if n == "" or trim2(c) == "" then toast("Ad ve kod gerekli") return end
					if H.libInstall then H.libInstall(n, c) kick(H.plugBoxes) end
				end},
				{"btn", "Yapay Zeka Talimatını Kopyala", function() H.aiCopy() end},
				{"btn", function() return "İzin sorma: " .. (UI.plfree and "kapalı (hepsi çalışır)" or "açık (riskli bekler)") end, function() UI.plfree = (not UI.plfree) or nil dirty = true return "İzin sorma: " .. (UI.plfree and "kapalı (hepsi çalışır)" or "açık (riskli bekler)") end},
				{"btn", "İzin Taraması Nedir?", function() H.viewer("İzin taraması", H.PERMHELP) end},
				{"btn", "Kutuları Temizle", function() H.plName2, H.plCode2 = "", "" if H.refreshBoxes then H.refreshBoxes() end end},
				{"btn", "Gelişmiş Düzenleyici (Menü 1)", function() H.setLayout(1) if showTab then showTab("Eklenti") end end},
			}},
			{title = "Mağaza", rows = {
				{"btn", "Mağazayı Yenile", function() H.storeRefresh() end},
				{"btn", function() return H.storeText() end, function() return H.storeCycle() end},
				{"btn", "Seçilenin Bilgisi", function() H.storeInfo() end},
				{"btn", "Seçileni Yükle", function() H.storeInstall() end},
				{"btn", "Listeyi Göster", function() H.viewer("Mağaza", H.storeListText()) end},
			}},
		}})
		table.insert(H.TOOLS2, {page = "Arşiv", cards = {
			{title = "Arşiv", rows = {
				{"stat", "Kayıtlı oyuncu", function()
					local s, n = {}, 0
					for _, e in ipairs(H.saved or {}) do if not s[e.n] then s[e.n] = true n += 1 end end
					return n
				end},
				{"stat", "Toplam mesaj", function() return #(H.saved or {}) end},
				{"box", "Ara (oyuncu / kelime)", function() return H.arcQ end, function(t) H.arcQ = t H.arc.lvl = 0 H.arcKick() end},
				{"btn", function() return "Sadece izlenenler: " .. (H.arcWO and "açık" or "kapalı") end, function()
					H.arcWO = not H.arcWO
					H.arc.lvl = 0
					H.arcKick()
					return "Sadece izlenenler: " .. (H.arcWO and "açık" or "kapalı")
				end},
				{"btn", "En Üste Dön", function() H.arc.lvl, H.arc.who, H.arc.day = 0, nil, nil H.arcKick() end},
				{"btn", "Çoklu Kayıt: Oyuncu Seç", function() if H.watchPanel then H.watchPanel() end end},
			}},
			{title = "Kayıtlı Oyuncular", w = 2, rows = {
				{"report", "Arşiv", function() return H.savedText and H.savedText() or "" end, H.arcBoxes, function(...) return H.arcView(...) end},
			}},
		}})
	end)

	-- v3.11: uyarı seçimi, tehlike geçmişi, notlar, komutlar, sohbet zili
	H.safe("v3911a", function()
		local WHITE, GRAY, DARK = Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 165), Color3.fromRGB(20, 20, 24)
		local C_BG, C_ROW, C_BTN = Color3.fromRGB(20, 20, 26), Color3.fromRGB(34, 34, 43), Color3.fromRGB(60, 60, 75)
		local GREEN, RED, AMBER, BLUE = Color3.fromRGB(80, 220, 120), Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 190, 60), Color3.fromRGB(90, 160, 255)
		local mkList, mkLab, sbtn, kick = H.mkList, H.mkLab, H.sbtn, H.kick
		local function trim2(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end
		local function dragWin(w, h, title)
			local old = gui:FindFirstChild("_AM_Viewer")
			if old then old:Destroy() end
			local f = Instance.new("Frame")
			f.Name = "_AM_Viewer"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Size = UDim2.fromOffset(w, math.min(h, math.max(220, gui.AbsoluteSize.Y - 30)))
			f.ZIndex = 60
			f.Active = true
			f.Parent = gui
			corner(f, 12)
			paint(function() if f.Parent then f.BackgroundColor3 = COL.bg end end)
			local t = mkLab(f, title, 14, true, WHITE, UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 22))
			t.Active = true
			makeDrag(t, f)
			return f
		end

		------------------------------------------------------------
		-- Uyarı seçimi (ses / renk / süre)
		------------------------------------------------------------
		if type(UI.alerts) ~= "table" then UI.alerts = {} end
		H.ALK = {"info", "ok", "warn", "bad"}
		H.ALKN = {info = "Bilgi", ok = "Başarılı", warn = "Uyarı", bad = "Hata"}
		H.ALSND = {"Ping", "Zil", "Tık", "Kapalı"}
		H.ALCOL = {"Varsayılan", "Mavi", "Yeşil", "Sarı", "Kırmızı", "Mor", "Beyaz"}
		local ALC = {nil, Color3.fromRGB(90, 160, 255), Color3.fromRGB(80, 220, 120), Color3.fromRGB(255, 190, 60), Color3.fromRGB(255, 80, 80), Color3.fromRGB(170, 110, 255), Color3.fromRGB(255, 255, 255)}
		local ALD = {0, 3, 5, 8, 12}
		local function al(kind)
			local a = UI.alerts[kind]
			if type(a) ~= "table" then a = {} UI.alerts[kind] = a end
			a.s, a.c, a.d = a.s or 0, a.c or 0, a.d or 0
			return a
		end
		function H.alertColor(kind) local a = al(kind) return a.c > 0 and ALC[a.c + 1] or nil end
		function H.alertDur(kind) local a = al(kind) return a.d > 0 and ALD[a.d + 1] or nil end
		function H.alertSound(msg)
			local a = al(H.classify and H.classify(msg) or "info")
			if a.s == 0 then H.sfx("note") elseif a.s == 1 then H.bell() elseif a.s == 2 then H.sfx("open") end
		end
		function H.alertText(kind, what)
			local a = al(kind)
			if what == "s" then return H.ALKN[kind] .. " sesi: " .. H.ALSND[a.s + 1] end
			if what == "c" then return H.ALKN[kind] .. " rengi: " .. H.ALCOL[a.c + 1] end
			return H.ALKN[kind] .. " süresi: " .. (a.d == 0 and "otomatik" or (ALD[a.d + 1] .. " sn"))
		end
		function H.alertCycle(kind, what)
			local a = al(kind)
			if what == "s" then a.s = (a.s + 1) % #H.ALSND
			elseif what == "c" then a.c = (a.c + 1) % #H.ALCOL
			else a.d = (a.d + 1) % #ALD end
			dirty = true
			return H.alertText(kind, what)
		end
		function H.alertTest()
			toastHook("Bilgi bildirimi örneği")
			task.delay(0.5, function() toastHook("Kaydedildi: başarılı bildirim örneği") end)
			task.delay(1, function() toastHook("Uyarı: şüphe bildirimi örneği") end)
			task.delay(1.5, function() toastHook("Hata: başarısız işlem örneği") end)
		end

		------------------------------------------------------------
		-- Tehlike geçmişi
		------------------------------------------------------------
		local DF, DA = "AdminMenu_rip_tehlike.json", "AM_Tehlike"
		H.dangerLog = {}
		do
			local d = H.read(DF, DA)
			if d and type(d.l) == "table" then
				for _, e in ipairs(d.l) do
					if type(e) == "table" and type(e.t) == "number" and type(e.k) == "string" then
						H.dangerLog[#H.dangerLog + 1] = {t = e.t, k = e.k, near = type(e.near) == "string" and e.near or nil, job = tostring(e.job or ""), pid = tonumber(e.pid) or 0}
					end
				end
			end
		end
		H.DKEYS = {antifling = "Fling", antifling2 = "Fling", anticlickfling = "Click-Fling", antibang = "Bang", anticar = "Araç fling", antiseat = "Koltuk fling",
			antiattach = "Attach", antifreeze = "Dondurma", antitp = "Zorla ışınlama", antisit = "Zorla oturtma", anticam = "Kamera kilidi", antislow = "Yavaşlatma"}
		function H.danger(key, text)
			local nm = H.DKEYS[key]
			if not nm then return end
			local r, near, nd = root(), nil, nil
			if r then
				for _, p in ipairs(Players:GetPlayers()) do
					local pr = p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if pr then
						local d = (pr.Position - r.Position).Magnitude
						if d < 40 and (not nd or d < nd) then near, nd = p.Name, d end
					end
				end
			end
			H.dangerLog[#H.dangerLog + 1] = {t = os.time(), k = nm, near = near, job = game.JobId, pid = game.PlaceId}
			if #H.dangerLog > 400 then table.remove(H.dangerLog, 1) end
			H.dangerDirty = true
		end
		task.spawn(function()
			while alive do
				task.wait(20)
				if H.dangerDirty then
					H.dangerDirty = false
					H.write(DF, DA, {l = H.dangerLog})
				end
			end
		end)
		function H.dangerStats()
			local now, srv, today, hour, total = os.time(), 0, 0, 0, #H.dangerLog
			local day0 = os.date("%Y-%m-%d", now)
			local near = {}
			for _, e in ipairs(H.dangerLog) do
				if e.job == game.JobId then srv += 1 end
				if os.date("%Y-%m-%d", e.t) == day0 then today += 1 end
				if now - e.t < 3600 then hour += 1 end
				if e.near then near[e.near] = (near[e.near] or 0) + 1 end
			end
			return srv, today, hour, total, near
		end
		function H.dangerSummary()
			local srv, today, hour, total = H.dangerStats()
			return ("Bu sunucuda %d olay · bugün %d · son saat %d · toplam %d"):format(srv, today, hour, total)
		end
		function H.dangerWho()
			local _, _, _, _, near = H.dangerStats()
			local l = {}
			for n, c in pairs(near) do l[#l + 1] = {n, c} end
			table.sort(l, function(a, b) return a[2] > b[2] end)
			local L = {"OLAYLARDA YAKINDA OLANLAR", "(tahmin: olay anında 40 stud içindeki en yakın oyuncu; suçlu olduğunu kanıtlamaz)", ""}
			for i = 1, math.min(#l, 30) do L[#L + 1] = ("%s: %d olay"):format(l[i][1], l[i][2]) end
			if #l == 0 then L[#L + 1] = "Kayıt yok" end
			return table.concat(L, "\n")
		end
		H.dangerBoxes = {}
		function H.dangerView(parent, height, order)
			local sf, sig = mkList(parent, height, order, function(row)
				local r0 = row(34)
				mkLab(r0, H.dangerSummary(), 11, true, WHITE, UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, 0))
				local by, keys = {}, {}
				for i = #H.dangerLog, 1, -1 do
					local e = H.dangerLog[i]
					local hk = os.date("%d.%m %H:00", e.t)
					local b = by[hk]
					if not b then b = {n = 0, kinds = {}, near = {}, here = false} by[hk] = b keys[#keys + 1] = hk end
					b.n += 1
					b.kinds[e.k] = (b.kinds[e.k] or 0) + 1
					if e.near then b.near[e.near] = (b.near[e.near] or 0) + 1 end
					if e.job == game.JobId then b.here = true end
					if #keys > 48 then break end
				end
				for _, hk in ipairs(keys) do
					local b = by[hk]
					local ks, ns = {}, {}
					for k, c in pairs(b.kinds) do ks[#ks + 1] = k .. " " .. c end
					for n, c in pairs(b.near) do ns[#ns + 1] = n .. "(" .. c .. ")" end
					table.sort(ks) table.sort(ns)
					local r = row(46)
					mkLab(r, hk .. " · " .. b.n .. " olay" .. (b.here and " · bu sunucu" or ""), 12, true, b.here and AMBER or WHITE, UDim2.fromOffset(10, 4), UDim2.new(1, -20, 0, 16))
					mkLab(r, table.concat(ks, ", ") .. (#ns > 0 and ("  |  yakında: " .. table.concat(ns, ", ")) or ""), 10, false, GRAY, UDim2.fromOffset(10, 23), UDim2.new(1, -20, 0, 16))
				end
				if #keys == 0 then
					mkLab(row(40), "Henüz kayıtlı saldırı denemesi yok.", 12, false, GRAY, UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, 0))
				end
			end)
			return sf, sig
		end
		task.spawn(function()
			local last = -1
			while alive do
				task.wait(6)
				if #H.dangerBoxes > 0 and #H.dangerLog ~= last then last = #H.dangerLog pcall(kick, H.dangerBoxes) end
			end
		end)

		------------------------------------------------------------
		-- Oyuncu notları, risk geçmişi
		------------------------------------------------------------
		if type(UI.notes) ~= "table" then UI.notes = {} end
		H.NTAGS = {"yok", "dost", "dikkat", "şüpheli"}
		function H.noteOf(name) return UI.notes[tostring(name):lower()] end
		function H.noteTag(name)
			local n = H.noteOf(name)
			return (n and n.g and n.g ~= "" and n.g ~= "yok") and (" · [" .. n.g .. "]") or ""
		end
		function H.noteSet(name, tag, text)
			local k = tostring(name):lower()
			text = trim2(text):sub(1, 200)
			if (tag == nil or tag == "yok" or tag == "") and text == "" then UI.notes[k] = nil else UI.notes[k] = {g = tag or "yok", m = text, n = name} end
			dirty = true
		end
		function H.notePanel(name)
			local cur = H.noteOf(name) or {g = "yok", m = ""}
			local tag = cur.g or "yok"
			local f = dragWin(340, 250, "Not: " .. tostring(name))
			local tb = Instance.new("TextBox")
			tb.Position, tb.Size = UDim2.fromOffset(12, 34), UDim2.new(1, -24, 0, 90)
			tb.BackgroundColor3 = C_ROW
			tb.BorderSizePixel = 0
			tb.TextColor3, tb.PlaceholderColor3 = WHITE, GRAY
			tb.Font, tb.TextSize = Enum.Font.Gotham, 12
			tb.TextXAlignment, tb.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
			tb.MultiLine, tb.TextWrapped, tb.ClearTextOnFocus = true, true, false
			tb.PlaceholderText = "Kısa not yaz (en çok 200 karakter)"
			tb.Text = cur.m or ""
			tb.Parent = f
			corner(tb, 8)
			local btns = {}
			local function paintTags()
				for t, b in pairs(btns) do
					b.BackgroundColor3 = (t == tag) and GREEN or C_BTN
					b.TextColor3 = (t == tag) and DARK or WHITE
				end
			end
			for i, t in ipairs(H.NTAGS) do
				local b = Instance.new("TextButton")
				b.Position, b.Size = UDim2.new((i - 1) / 4, (i == 1) and 12 or 4, 0, 132), UDim2.new(0.25, (i == 1 or i == 4) and -16 or -8, 0, 28)
				b.Font, b.TextSize, b.Text = Enum.Font.GothamBold, 11, t
				b.AutoButtonColor = false
				b.Parent = f
				corner(b, 8)
				btns[t] = b
				bind(b.Activated, function() tag = t paintTags() end)
			end
			paintTags()
			local function fb(txt, x, w, cb)
				local b = Instance.new("TextButton")
				b.Position, b.Size = UDim2.new(x, 12, 1, -46), UDim2.new(w, -16, 0, 32)
				b.Font, b.TextSize, b.TextColor3, b.Text = Enum.Font.GothamBold, 12, WHITE, txt
				b.BackgroundColor3 = C_BTN
				b.Parent = f
				corner(b, 8)
				bind(b.Activated, cb)
			end
			fb("Kaydet", 0, 0.34, function() H.noteSet(name, tag, tb.Text) toast("Not kaydedildi") f:Destroy() if H.scanKick then H.scanKick() end H.arcKick() end)
			fb("Sil", 0.34, 0.33, function() H.noteSet(name, "yok", "") toast("Not silindi") f:Destroy() if H.scanKick then H.scanKick() end H.arcKick() end)
			fb("Kapat", 0.67, 0.33, function() f:Destroy() end)
		end
		function H.notesText()
			local L, n = {"OYUNCU NOTLARI", ""}, 0
			for _, v in pairs(UI.notes) do
				n += 1
				L[#L + 1] = ("%s [%s] %s"):format(v.n or "?", v.g or "yok", v.m or "")
			end
			table.sort(L, function(a, b) return a < b end)
			if n == 0 then return "Not yok. Tarama sekmesinde oyuncu satırındaki NOT düğmesine bas." end
			return table.concat(L, "\n")
		end
		H.scanHist = {}
		task.spawn(function()
			while alive do
				task.wait(15)
				pcall(function()
					for _, p in ipairs(Players:GetPlayers()) do
						if p ~= lp then
							local h = H.scanHist[p.Name]
							if not h then h = {} H.scanHist[p.Name] = h end
							h[#h + 1] = H.susScore and H.susScore(p) or 0
							if #h > 40 then table.remove(h, 1) end
						end
					end
				end)
			end
		end)
		function H.spark(name)
			local h = H.scanHist[name]
			if not h or #h == 0 then return "(henüz veri yok)" end
			local lv, out = " .:-=+*#", {}
			local mx = math.max(1, CFG.susMin * 2)
			for _, v in ipairs(h) do
				local i = math.clamp(math.floor(v / mx * 7 + 0.5), 0, 7)
				out[#out + 1] = lv:sub(i + 1, i + 1)
			end
			return "[" .. table.concat(out) .. "] son " .. math.floor(#h * 15 / 60) .. " dk, en yüksek " .. string.format("%.1f", math.max(table.unpack(h)))
		end

		------------------------------------------------------------
		-- Sohbet zili
		------------------------------------------------------------
		H.CBN = {"Kapalı", "Sadece izlenenler", "İzlenenler + anahtar kelime"}
		function H.cbText() return "Sohbet Zili: " .. H.CBN[(UI.chatbell or 0) + 1] end
		do
			local lastC = {}
			local function chk(name, text, uid)
				local m = UI.chatbell or 0
				if m == 0 or uid == lp.UserId then return end
				local key = tostring(uid) .. text
				if lastC[key] and os.clock() - lastC[key] < 2 then return end
				local hit = H.watch and H.watch[uid] ~= nil
				if not hit and m >= 2 then
					local low = text:lower()
					for w in tostring(UI.kw or ""):gmatch("[^,]+") do
						w = trim2(w):lower()
						if w ~= "" and low:find(w, 1, true) then hit = true break end
					end
				end
				if hit then
					lastC[key] = os.clock()
					H.bell()
					toast("Sohbet: " .. name .. ": " .. text:sub(1, 70))
				end
			end
			pcall(function()
				bind(TextChatService.MessageReceived, function(m)
					local s = m.TextSource
					if s then chk(s.Name, m.Text, s.UserId) end
				end)
			end)
			local function hook(p) if p ~= lp then bind(p.Chatted, function(msg) chk(p.Name, msg, p.UserId) end) end end
			for _, p in ipairs(Players:GetPlayers()) do hook(p) end
			bind(Players.PlayerAdded, hook)
		end

		------------------------------------------------------------
		-- Komutlar (sohbette !komut ya da komut çubuğu)
		------------------------------------------------------------
		H.CMDHELP = table.concat({
			"KOMUTLAR (sohbete !komut yaz ya da komut çubuğunu kullan)",
			"!open / !close / !toggle  menüyü aç, kapat",
			"!fly 80  fly aç ve hızı 80 yap   |  !fly off",
			"!noclip, !speed, !infjump, !esp, !vfly ...  anahtarı aç/kapat (on/off yazabilirsin)",
			"!tp ad  oyuncuya ışınlan (adın başı yeter)",
			"!hop low / !hop high / !rejoin  sunucu değiştir",
			"!void, !void2, !back, !counter  void komutları",
			"!fov 90  görüş alanı   |  !freecam   |  !orbit ad",
			"!place ad  kayıtlı yere git   |  !saveplace ad  buraya kaydet",
			"!profile ad  profil yükle   |  !template ad  şablon uygula",
			"!safe  güvenli mod menüsünü aç   |  !help  bu liste",
			"Not: sohbete yazdığın komut sohbette başkalarına da görünür.",
		}, "\n")
		local function findPlayer(q)
			q = tostring(q or ""):lower()
			if q == "" then return nil end
			local best
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp then
					local a, b = p.Name:lower(), p.DisplayName:lower()
					if a == q or b == q then return p end
					if not best and (a:sub(1, #q) == q or b:sub(1, #q) == q) then best = p end
				end
			end
			return best
		end
		local NUMKEY = {fly = "flySpeed", vfly = "vflySpeed", speed = "walkSpeed", fovset = "fov", freecam = "fcSpeed", jpset = "jumpPow"}
		function H.cmd(line)
			line = trim2(tostring(line):gsub("^[!/;]", ""))
			if line == "" then return end
			local parts = {}
			for w in line:gmatch("%S+") do parts[#parts + 1] = w end
			local c = parts[1]:lower()
			local a1 = parts[2]
			local rest = trim2(line:sub(#parts[1] + 1))
			local r2 = gui:FindFirstChild("Menu2")
			if c == "open" or c == "ac" then
				if H.barOpen and H.barOpen() then return end
				if r2 and not r2.Visible then H.toggleMenu() end
			elseif c == "close" or c == "kapat" then
				if r2 and r2.Visible then H.toggleMenu() end
			elseif c == "toggle" or c == "menu" then
				if H.barOpen and H.barOpen() then return end
				H.toggleMenu()
			elseif c == "help" or c == "yardim" then
				H.viewer("Komutlar", H.CMDHELP)
			elseif c == "tp" then
				local p = findPlayer(rest)
				if p then H.tpToPlayer(p) else toast("Oyuncu bulunamadı: " .. rest) end
			elseif c == "hop" then
				if a1 == "high" then H.hop("high") elseif a1 == "low" then H.hop("low") else pcall(function() TS:Teleport(game.PlaceId, lp) end) end
			elseif c == "rejoin" then
				pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end)
			elseif c == "fov" then
				local n = tonumber(a1)
				if n then CFG.fov = math.clamp(n, 30, 120) if T.fovset then T.fovset(true) end dirty = true else toast("!fov 90") end
			elseif c == "orbit" then
				local p = findPlayer(rest)
				if not p then toast("Oyuncu bulunamadı") return end
				H.orbP = p
				if T.orbit then T.orbit(true) end
			elseif c == "place" or c == "yer" then
				local q = rest:lower()
				for _, pl in ipairs(UI.places or {}) do
					if pl.n:lower():sub(1, #q) == q then H.placeGo(pl) return end
				end
				toast("Yer bulunamadı: " .. rest)
			elseif c == "saveplace" then
				H.plName = rest
				H.placeAdd()
			elseif c == "profile" or c == "profil" then
				if UI.profiles[rest] then H.profLoad(rest) else toast("Profil yok: " .. rest) end
			elseif c == "template" or c == "sablon" then
				if H.tplApply then H.tplApply(rest) end
			elseif c == "safe" then
				if H.openSafe then H.openSafe() end
			elseif H.ACT[c] then
				H.ACT[c][2]()
			elseif T[c] then
				local v = a1 and a1:lower()
				local n = tonumber(a1)
				if n and NUMKEY[c] then CFG[NUMKEY[c]] = n dirty = true T[c](true)
				elseif v == "off" or v == "0" or v == "kapat" then T[c](false)
				elseif v == "on" or v == "1" or v == "ac" then T[c](true)
				else T[c](not S[c]) end
				toast(c .. ": " .. (S[c] and "açık" or "kapalı"))
			else
				toast("Bilinmeyen komut: " .. c .. " (!help)")
			end
		end
		do
			local lastCmd = {}
			local function own(text)
				if type(text) ~= "string" or text:sub(1, 1) ~= "!" then return end
				if lastCmd[text] and os.clock() - lastCmd[text] < 0.8 then return end
				lastCmd[text] = os.clock()
				local ok, e = pcall(H.cmd, text)
				if not ok then toast("Komut hatası: " .. tostring(e):sub(1, 60)) end
			end
			bind(lp.Chatted, own)
			pcall(function()
				bind(TextChatService.MessageReceived, function(m)
					local s = m.TextSource
					if s and s.UserId == lp.UserId then own(m.Text) end
				end)
			end)
		end
		function H.cmdBar()
			local old = gui:FindFirstChild("_AM_CmdBar")
			if old then old:Destroy() return end
			local f = Instance.new("Frame")
			f.Name = "_AM_CmdBar"
			f.AnchorPoint = Vector2.new(0.5, 1)
			f.Position = UDim2.new(0.5, 0, 1, -70)
			f.Size = UDim2.fromOffset(300, 36)
			f.BackgroundColor3 = C_BG
			f.BackgroundTransparency = 0.1
			f.ZIndex = 30
			f.Active = true
			f.Parent = gui
			corner(f, 10)
			local gl = mkLab(f, "!", 16, true, GREEN, UDim2.fromOffset(0, 0), UDim2.fromOffset(22, 36))
			gl.TextXAlignment = Enum.TextXAlignment.Center
			gl.Active = true
			gl.ZIndex = 31
			makeDrag(gl, f)
			local tb = Instance.new("TextBox")
			tb.Position, tb.Size = UDim2.fromOffset(24, 4), UDim2.new(1, -62, 1, -8)
			tb.BackgroundColor3 = C_ROW
			tb.BorderSizePixel = 0
			tb.TextColor3, tb.PlaceholderColor3 = WHITE, GRAY
			tb.Font, tb.TextSize = Enum.Font.Gotham, 13
			tb.PlaceholderText = "komut yaz: fly 80, tp ali, hop low"
			tb.ClearTextOnFocus = false
			tb.Text = ""
			tb.ZIndex = 31
			tb.Parent = f
			corner(tb, 8)
			bind(tb.FocusLost, function(enter)
				if enter and trim2(tb.Text) ~= "" then
					local t = tb.Text
					tb.Text = ""
					local ok, e = pcall(H.cmd, t)
					if not ok then toast("Komut hatası: " .. tostring(e):sub(1, 60)) end
				end
			end)
			local x = Instance.new("TextButton")
			x.AnchorPoint = Vector2.new(1, 0.5)
			x.Position, x.Size = UDim2.new(1, -4, 0.5, 0), UDim2.fromOffset(30, 26)
			x.Font, x.TextSize, x.Text, x.TextColor3 = Enum.Font.GothamBold, 12, "X", WHITE
			x.BackgroundColor3 = C_BTN
			x.ZIndex = 31
			x.Parent = f
			corner(x, 8)
			bind(x.Activated, function() f:Destroy() end)
		end
		H.cmdBox = ""
	end)

	-- v3.11: ölçüm, hızlı çubuk, şablon, yedek, güncelleme, hata paneli, yer imi sunucu bağlantısı
	H.safe("v3911b", function()
		local WHITE, GRAY, DARK = Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 165), Color3.fromRGB(20, 20, 24)
		local C_BG, C_ROW, C_BTN = Color3.fromRGB(20, 20, 26), Color3.fromRGB(34, 34, 43), Color3.fromRGB(60, 60, 75)
		local GREEN, RED, AMBER, BLUE = Color3.fromRGB(80, 220, 120), Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 190, 60), Color3.fromRGB(90, 160, 255)
		local mkList, mkLab, sbtn, kick, note = H.mkList, H.mkLab, H.sbtn, H.kick, H.note
		local StatsS = game:GetService("Stats")
		local function trim2(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end
		local function onoff(v) return v and "açık" or "kapalı" end

		------------------------------------------------------------
		-- Ölçüm paneli
		------------------------------------------------------------
		local meterF
		local hist = {fps = {}, ping = {}}
		function H.meterOn(on)
			UI.meter = on and true or nil
			dirty = true
			if meterF then meterF:Destroy() meterF = nil end
			if not on then return end
			local f = Instance.new("Frame")
			f.Name = "_AM_Meter"
			f.Position = UDim2.new(1, -176, 0, 64)
			f.Size = UDim2.fromOffset(160, 104)
			f.BackgroundColor3 = C_BG
			f.BackgroundTransparency = 0.12
			f.ZIndex = 25
			f.Active = true
			f.Parent = gui
			corner(f, 10)
			meterF = f
			local lines = {}
			for i = 1, 4 do
				local l = mkLab(f, "", 11, true, WHITE, UDim2.fromOffset(8, 4 + (i - 1) * 16), UDim2.new(1, -16, 0, 14))
				l.ZIndex = 26
				lines[i] = l
			end
			lines[1].Active = true
			makeDrag(lines[1], f)
			local gr = Instance.new("Frame")
			gr.Position, gr.Size = UDim2.fromOffset(8, 70), UDim2.new(1, -16, 0, 28)
			gr.BackgroundTransparency = 1
			gr.ClipsDescendants = true
			gr.ZIndex = 26
			gr.Parent = f
			local bars = {}
			for i = 1, 30 do
				local b = Instance.new("Frame")
				b.AnchorPoint = Vector2.new(0, 1)
				b.Position = UDim2.new((i - 1) / 30, 0, 1, 0)
				b.Size = UDim2.new(1 / 30, -1, 0, 2)
				b.BorderSizePixel = 0
				b.BackgroundColor3 = GREEN
				b.ZIndex = 26
				b.Parent = gr
				bars[i] = b
			end
			local frames, t0 = 0, os.clock()
			local hb = RS.Heartbeat:Connect(function() frames += 1 end)
			task.spawn(function()
				while alive and f.Parent do
					task.wait(1)
					local now = os.clock()
					local fps = math.floor(frames / math.max(0.1, now - t0) + 0.5)
					frames, t0 = 0, now
					local ping = 0
					pcall(function() ping = math.floor(lp:GetNetworkPing() * 1000 + 0.5) end)
					local mem = 0
					pcall(function() mem = math.floor(StatsS:GetTotalMemoryUsageMb() + 0.5) end)
					local near, r = 0, root()
					if r then
						for _, p in ipairs(Players:GetPlayers()) do
							local pr = p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
							if pr and (pr.Position - r.Position).Magnitude <= 100 then near += 1 end
						end
					end
					lines[1].Text = "FPS " .. fps
					lines[1].TextColor3 = fps >= 45 and GREEN or (fps >= 25 and AMBER or RED)
					lines[2].Text = "Ping " .. ping .. " ms"
					lines[2].TextColor3 = ping <= 120 and GREEN or (ping <= 250 and AMBER or RED)
					lines[3].Text = "Bellek " .. mem .. " MB"
					lines[4].Text = "Yakında (100 stud): " .. near
					local h = hist.fps
					h[#h + 1] = fps
					if #h > 30 then table.remove(h, 1) end
					for i = 1, 30 do
						local v = h[i - (30 - #h)]
						if v then
							bars[i].Size = UDim2.new(1 / 30, -1, math.clamp(v / 90, 0.05, 1), 0)
							bars[i].BackgroundColor3 = v >= 45 and GREEN or (v >= 25 and AMBER or RED)
						end
					end
				end
				hb:Disconnect()
			end)
		end
		function H.meterText() return "Ölçüm Paneli: " .. onoff(UI.meter) end
		if UI.meter then task.defer(function() H.meterOn(true) end) end

		------------------------------------------------------------
		-- Hızlı çubuk
		------------------------------------------------------------
		if type(UI.qb) ~= "table" then UI.qb = {} end
		local QX = {["x:cmd"] = "Komut", ["x:meter"] = "Ölçüm", ["x:safe"] = "Güvenli"}
		function H.qbName(id)
			if QX[id] then return QX[id] end
			return H.actName and H.actName(id) or id
		end
		local function qbRun(id)
			if id == "x:cmd" then H.cmdBar()
			elseif id == "x:meter" then H.meterOn(not UI.meter)
			elseif id == "x:safe" then H.openSafe()
			else H.runAct(id) end
		end
		local qbF
		function H.qbBuild()
			if qbF then qbF:Destroy() qbF = nil end
			if not UI.qbshow or #UI.qb == 0 then return end
			local f = Instance.new("Frame")
			f.Name = "_AM_QuickBar"
			f.Position = UDim2.new(0.5, -120, 1, -112)
			f.Size = UDim2.fromOffset(math.min(#UI.qb, 6) * 62 + 26, 40)
			f.BackgroundColor3 = C_BG
			f.BackgroundTransparency = 0.12
			f.ZIndex = 28
			f.Active = true
			f.Parent = gui
			corner(f, 12)
			qbF = f
			local grip = mkLab(f, "::", 12, true, GRAY, UDim2.fromOffset(0, 0), UDim2.fromOffset(22, 40))
			grip.TextXAlignment = Enum.TextXAlignment.Center
			grip.Active = true
			grip.ZIndex = 29
			makeDrag(grip, f)
			local btns = {}
			for i, id in ipairs(UI.qb) do
				if i > 6 then break end
				local b = Instance.new("TextButton")
				b.Position, b.Size = UDim2.fromOffset(22 + (i - 1) * 62, 5), UDim2.fromOffset(58, 30)
				b.Font, b.TextSize, b.Text = Enum.Font.GothamBold, 10, H.qbName(id)
				b.TextTruncate = Enum.TextTruncate.AtEnd
				b.TextColor3, b.BackgroundColor3 = WHITE, C_BTN
				b.AutoButtonColor = false
				b.ZIndex = 29
				b.Parent = f
				corner(b, 8)
				bind(b.Activated, function() local ok, e = pcall(qbRun, id) if not ok then toast("Hata: " .. tostring(e):sub(1, 50)) end end)
				btns[#btns + 1] = {b, id}
			end
			task.spawn(function()
				while alive and f.Parent do
					for _, e in ipairs(btns) do
						local k = e[2]:match("^t:(.+)$")
						local on = (k and S[k]) or (e[2] == "x:meter" and UI.meter)
						e[1].BackgroundColor3 = on and GREEN or C_BTN
						e[1].TextColor3 = on and DARK or WHITE
					end
					task.wait(0.5)
				end
			end)
		end
		function H.qbText() return "Hızlı Çubuk: " .. onoff(UI.qbshow) .. " (" .. #UI.qb .. "/6)" end
		H.qbPick = 1
		function H.qbPickList()
			local l = {}
			for _, id in ipairs(H.actList()) do l[#l + 1] = id end
			l[#l + 1] = "x:cmd" l[#l + 1] = "x:meter" l[#l + 1] = "x:safe"
			return l
		end
		function H.qbPickText()
			local l = H.qbPickList()
			H.qbPick = math.clamp(H.qbPick, 1, #l)
			return "Seçili: " .. H.qbName(l[H.qbPick])
		end
		function H.qbPickCycle()
			local l = H.qbPickList()
			H.qbPick = (H.qbPick % #l) + 1
			return H.qbPickText()
		end
		function H.qbAdd()
			local l = H.qbPickList()
			local id = l[math.clamp(H.qbPick, 1, #l)]
			for _, v in ipairs(UI.qb) do if v == id then toast("Zaten çubukta") return end end
			if #UI.qb >= 6 then toast("En fazla 6 düğme") return end
			UI.qb[#UI.qb + 1] = id
			UI.qbshow = true
			dirty = true
			H.qbBuild()
			toast("Çubuğa eklendi: " .. H.qbName(id))
		end
		function H.qbClear() UI.qb = {} dirty = true H.qbBuild() toast("Hızlı çubuk temizlendi") end
		function H.qbToggle() UI.qbshow = (not UI.qbshow) or nil dirty = true H.qbBuild() return H.qbText() end
		task.defer(function() pcall(H.qbBuild) end)

		------------------------------------------------------------
		-- Profiller + şablonlar
		------------------------------------------------------------
		for _, k in ipairs({"vnoclip", "cspin", "fovset", "flypanel"}) do
			local has = false
			for _, v in ipairs(H.PROFKEYS) do if v == k then has = true end end
			if not has then H.PROFKEYS[#H.PROFKEYS + 1] = k end
		end
		H.profName, H.profSel = "", 1
		function H.profSelName()
			local n = H.profNames()
			if #n == 0 then return nil end
			H.profSel = math.clamp(H.profSel, 1, #n)
			return n[H.profSel]
		end
		function H.profSelText() return "Seçili profil: " .. (H.profSelName() or "yok") end
		function H.profSelCycle()
			local n = H.profNames()
			if #n > 0 then H.profSel = (H.profSel % #n) + 1 end
			return H.profSelText()
		end
		H.TPL = {
			["Savunma"] = {on = {"antifling", "antibang", "antivoid", "antifreeze", "anticlickfling"}, off = {"fly", "noclip"}},
			["Gezinti"] = {on = {"speed", "infjump", "esp"}, off = {"antibang"}},
			["Araç"] = {on = {"vfly", "vnoclip"}, off = {"fly", "noclip"}},
		}
		H.TPLN = {"Savunma", "Gezinti", "Araç"}
		H.tplI = 1
		function H.tplText() return "Şablon: " .. H.TPLN[H.tplI] end
		function H.tplCycle() H.tplI = (H.tplI % #H.TPLN) + 1 return H.tplText() end
		function H.tplApply(name)
			name = trim2(name or H.TPLN[H.tplI])
			local t
			for k, v in pairs(H.TPL) do if k:lower() == name:lower() then t = v name = k end end
			if not t then toast("Şablon yok: " .. name) return end
			for _, k in ipairs(t.off) do if T[k] and S[k] then T[k](false) end end
			for _, k in ipairs(t.on) do if T[k] and not S[k] then T[k](true) end end
			toast("Şablon uygulandı: " .. name)
		end
		function H.tplOff()
			local n = 0
			for k in pairs(S) do
				if S[k] == true and T[k] and k ~= "toast" then n += 1 end
			end
			for _, k in ipairs({"fly", "noclip", "speed", "infjump", "esp", "vfly", "vnoclip", "vspin", "cspin", "orbit", "freecam", "fovset", "jpset"}) do
				if T[k] and S[k] then T[k](false) end
			end
			toast("Gezinti/araç özellikleri kapatıldı (koruma anahtarlarına dokunulmadı)")
		end

		------------------------------------------------------------
		-- Yedekle / geri yükle
		------------------------------------------------------------
		H.bkBox = ""
		function H.bkMake()
			local d = H.collect()
			d.plugins = H.pluginList and H.pluginList() or {}
			d.follow = H.read("AdminMenu_rip_takip.json", "AM_Takip")
			d.watchl = H.read("AdminMenu_rip_izle.json", "AM_Izle")
			d.v = H.VER
			local ok, json = pcall(HttpService.JSONEncode, HttpService, d)
			if not ok then toast("Yedek oluşturulamadı") return end
			local fn = "AdminMenu_rip_yedek_" .. os.date("%Y%m%d_%H%M%S") .. ".json"
			local wrote = typeof(writefile) == "function" and pcall(writefile, fn, json)
			local copied = typeof(setclipboard) == "function" and pcall(setclipboard, json)
			H.bkLast = json
			toast("Yedek hazır" .. (wrote and (" · dosya: " .. fn) or "") .. (copied and " · panoya kopyalandı" or ""))
		end
		function H.bkRestore(text)
			text = trim2(text)
			if text == "" then toast("Kutuya yedek metnini yapıştır") return end
			local ok, d = pcall(HttpService.JSONDecode, HttpService, text)
			if not ok or type(d) ~= "table" then toast("Geçersiz yedek") return end
			H.importJson(text)
			if type(d.follow) == "table" then H.write("AdminMenu_rip_takip.json", "AM_Takip", d.follow) end
			if type(d.watchl) == "table" then
				H.write("AdminMenu_rip_izle.json", "AM_Izle", d.watchl)
				if type(d.watchl.ids) == "table" then
					for k, v in pairs(d.watchl.ids) do local id = tonumber(k) if id then H.watch[id] = tostring(v) end end
				end
			end
			dirty = true
			toast("Yedek geri yüklendi (takip listesi için yeniden başlatma gerekebilir)")
		end

		------------------------------------------------------------
		-- Güncelleme denetimi
		------------------------------------------------------------
		H.VURL = "https://raw.githubusercontent.com/XTurkX-01/Fling2.lua/main/version.json"
		H.MAINURL = "https://raw.githubusercontent.com/XTurkX-01/Fling2.lua/main/Fling2.lua"
		H.upd = nil
		local function verNum(v)
			local a, b, c = tostring(v):match("(%d+)%.(%d+)%.?(%d*)")
			return (tonumber(a) or 0) * 1000000 + (tonumber(b) or 0) * 1000 + (tonumber(c) or 0)
		end
		function H.updCheck(silent)
			task.spawn(function()
				local ok, d = pcall(function() return HttpService:JSONDecode(game:HttpGet(H.VURL)) end)
				if not ok or type(d) ~= "table" or not d.ver then
					H.updMsg = "Denetlenemedi"
					if not silent then toast("Güncelleme denetlenemedi") end
				elseif verNum(d.ver) > verNum(H.VER) then
					H.upd = d
					H.updMsg = "Yeni sürüm var: " .. tostring(d.ver)
					toast("Yeni sürüm var: " .. tostring(d.ver) .. " (Sistem sekmesi)")
				else
					H.upd = nil
					H.updMsg = "Güncel (" .. H.VER .. ")"
					if not silent then toast("Menü güncel") end
				end
				kick(H.updBoxes)
			end)
		end
		H.updBoxes, H.updArm = {}, false
		function H.updText()
			if H.upd then
				local L = {"YENİ SÜRÜM: " .. tostring(H.upd.ver), ""}
				for _, n in ipairs(type(H.upd.notes) == "table" and H.upd.notes or {}) do L[#L + 1] = "- " .. tostring(n) end
				return table.concat(L, "\n")
			end
			return H.updMsg or "Henüz denetlenmedi"
		end
		function H.updInstall()
			if not H.upd then toast("Önce denetle") return end
			if not H.updArm then
				H.updArm = true
				task.delay(5, function() H.updArm = false end)
				toast("Yeni sürüm yüklenecek: tekrar bas (5 sn)")
				return
			end
			H.updArm = false
			task.spawn(function()
				local ok, code = pcall(function() return game:HttpGet(H.MAINURL) end)
				if not ok or type(code) ~= "string" or #code < 1000 then toast("İndirilemedi") return end
				local fn, err = loadstring(code)
				if not fn then toast("Yeni sürüm derlenemedi: " .. tostring(err):sub(1, 60)) return end
				toast("Yeni sürüm yükleniyor…")
				task.wait(0.3)
				local ok2, e2 = pcall(fn)
				if not ok2 then toast("Yeni sürüm hata verdi: " .. tostring(e2):sub(1, 60)) end
			end)
		end
		task.delay(6, function() if alive then H.updCheck(true) end end)

		------------------------------------------------------------
		-- Hata raporu
		------------------------------------------------------------
		function H.errReport()
			local L = {"ADMIN MENU HATA RAPORU", "Sürüm: " .. H.VER, "Menü 2: " .. (H.m2ok and "yüklendi" or ("YÜKLENEMEDİ: " .. tostring(H.m2err))), ""}
			if #H.fails == 0 then L[#L + 1] = "Başarısız modül yok" end
			for _, n in ipairs(H.fails) do L[#L + 1] = "Modül: " .. n .. " -> " .. tostring(H.errtxt[n]) end
			if H.veh and H.veh.err then L[#L + 1] = "Vehicle: " .. tostring(H.veh.err) end
			local en = 0
			for k, v in pairs(H.errs) do
				en += 1
				if en <= 30 then L[#L + 1] = "Hata: " .. tostring(k) .. " -> " .. tostring(v) end
			end
			return table.concat(L, "\n")
		end
		function H.errCopy()
			local t = H.errReport()
			if typeof(setclipboard) == "function" and pcall(setclipboard, t) then toast("Hata raporu kopyalandı") else H.viewer("Hata raporu", t) end
		end
		function H.errFile()
			local fn = "AdminMenu_rip_hata.txt"
			if typeof(writefile) == "function" and pcall(writefile, fn, H.errReport()) then toast("Yazıldı: " .. fn) else toast("Dosya yazılamadı") end
		end
		function H.errRetry()
			local n, left = H.retryFailed()
			toast(("Yeniden denendi: %d düzeldi, %d kaldı"):format(n or 0, left or 0))
		end

		------------------------------------------------------------
		-- Yer imi sunucu bağlantısı
		------------------------------------------------------------
		local PF, PA = "AdminMenu_rip_bekleyen.json", "AM_Bekleyen"
		do
			local oldAdd = H.placeAdd
			function H.placeAdd()
				local before = #UI.places
				oldAdd()
				local p = UI.places[#UI.places]
				if #UI.places > before and p then p.pid, p.job = game.PlaceId, game.JobId dirty = true kick(H.placeBoxes) end
			end
			function H.placeServer(pl)
				if not pl.job or pl.job == "" or not pl.pid then toast("Bu yerde sunucu bilgisi yok (eski kayıt)") return end
				if pl.job == game.JobId then H.placeGo(pl) return end
				H.write(PF, PA, {pid = pl.pid, x = pl.x, y = pl.y, z = pl.z, t = os.time(), n = pl.n})
				toast("Sunucuya gidiliyor: " .. pl.n)
				local ok = pcall(function() TS:TeleportToPlaceInstance(pl.pid, pl.job, lp) end)
				if not ok then toast("Sunucuya gidilemedi") end
			end
			-- açılışta bekleyen ışınlanma
			local d = H.read(PF, PA)
			if d and type(d.t) == "number" then
				H.write(PF, PA, {})
				if d.pid == game.PlaceId and os.time() - d.t < 300 and tonumber(d.x) then
					task.spawn(function()
						local t0 = os.clock()
						while alive and os.clock() - t0 < 25 and not root() do task.wait(0.5) end
						local r = root()
						if r then
							task.wait(1.5)
							tpGrace = 1.5
							r.CFrame = CFrame.new(d.x, d.y + 3, d.z)
							toast("Yer imine ışınlandın: " .. tostring(d.n))
						end
					end)
				end
			end
		end

		------------------------------------------------------------
		-- Güvenli mod (ayrı dosya)
		------------------------------------------------------------
		H.SAFEURL = "https://raw.githubusercontent.com/XTurkX-01/Fling2.lua/main/Safe.lua"
		function H.openSafe(err)
			task.spawn(function()
				local ok, code = pcall(function() return game:HttpGet(H.SAFEURL) end)
				if not ok or type(code) ~= "string" or #code < 200 then toast("Safe.lua indirilemedi") return end
				local fn, e = loadstring(code)
				if not fn then toast("Safe.lua derlenemedi: " .. tostring(e):sub(1, 50)) return end
				_G.__AM_SAFE_ERR = err and tostring(err) or H.errReport()
				local ok2, e2 = pcall(fn)
				if not ok2 then toast("Safe.lua hata: " .. tostring(e2):sub(1, 50)) end
			end)
		end

		------------------------------------------------------------
		-- Sayfalar
		------------------------------------------------------------
		H.errBoxes = {}
		H.alSel = 1
		local function alKind() return H.ALK[H.alSel] end
		table.insert(H.TOOLS2, {page = "Sistem", cards = {
			{title = "Güncelleme", rows = {
				{"stat", "Kurulu sürüm", function() return H.VER end},
				{"btn", "Güncellemeyi Denetle", function() H.updCheck(false) end},
				{"report", "Durum", function() return H.updText() end, H.updBoxes},
				{"btn", "Yeni Sürümü Yükle (2 basış)", function() H.updInstall() end},
			}},
			{title = "Hata Paneli", rows = {
				{"stat", "Başarısız modül", function() return #H.fails end},
				{"btn", "Raporu Kopyala", function() H.errCopy() end},
				{"btn", "Modülleri Yeniden Dene", function() H.errRetry() kick(H.errBoxes) end},
				{"btn", "Dosyaya Yaz", function() H.errFile() end},
				{"report", "Rapor", function() return H.errReport() end, H.errBoxes},
			}},
			{title = "Yedek", rows = {
				{"btn", "Yedek Al (dosya + pano)", function() H.bkMake() end},
				{"box", "Geri yükleme metni", function() return H.bkBox end, function(t) H.bkBox = t end},
				{"btn", "Kutudan Geri Yükle", function() H.bkRestore(H.bkBox) end},
				{"btn", "Güvenli Mod Menüsü", function() H.openSafe() end},
			}},
		}})
		table.insert(H.TOOLS2, {page = "Profiller", cards = {
			{title = "Profiller", rows = {
				{"box", "Profil adı", function() return H.profName end, function(t) H.profName = t end},
				{"btn", "Mevcut Ayarı Kaydet", function() H.profSave(H.profName) H.profName = "" end},
				{"btn", function() return H.profSelText() end, function() return H.profSelCycle() end},
				{"btn", "Seçili Profili Yükle", function() local n = H.profSelName() if n then H.profLoad(n) else toast("Profil yok") end end},
				{"btn", "Seçili Profili Sil", function() local n = H.profSelName() if n then H.profDel(n) else toast("Profil yok") end end},
			}},
			{title = "Şablonlar", rows = {
				{"btn", function() return H.tplText() end, function() return H.tplCycle() end},
				{"btn", "Şablonu Uygula", function() H.tplApply() end},
				{"btn", "Gezinti/Araç Özelliklerini Kapat", function() H.tplOff() end},
			}},
			{title = "Hızlı Çubuk", rows = {
				{"btn", function() return H.qbText() end, function() return H.qbToggle() end},
				{"btn", function() return H.qbPickText() end, function() return H.qbPickCycle() end},
				{"btn", "Seçiliyi Çubuğa Ekle", function() H.qbAdd() end},
				{"btn", "Çubuğu Temizle", function() H.qbClear() end},
			}},
		}})
		table.insert(H.TOOLS2, {page = "Uyarılar", cards = {
			{title = "Uyarı Ayarları", rows = {
				{"btn", function() return "Tür: " .. H.ALKN[alKind()] end, function() H.alSel = (H.alSel % #H.ALK) + 1 return "Tür: " .. H.ALKN[alKind()] end},
				{"btn", function() return H.alertText(alKind(), "s") end, function() return H.alertCycle(alKind(), "s") end},
				{"btn", function() return H.alertText(alKind(), "c") end, function() return H.alertCycle(alKind(), "c") end},
				{"btn", function() return H.alertText(alKind(), "d") end, function() return H.alertCycle(alKind(), "d") end},
				{"btn", "Örnekleri Göster", function() H.alertTest() end},
			}},
			{title = "Ölçüm & Komut", rows = {
				{"btn", function() return H.meterText() end, function() H.meterOn(not UI.meter) return H.meterText() end},
				{"btn", "Komut Çubuğu (aç/kapat)", function() H.cmdBar() end},
				{"btn", "Komut Listesi", function() H.viewer("Komutlar", H.CMDHELP) end},
			}},
			{title = "Sohbet Zili", rows = {
				{"btn", function() return H.cbText() end, function() UI.chatbell = ((UI.chatbell or 0) + 1) % 3 dirty = true return H.cbText() end},
				{"box", "Anahtar kelimeler (virgülle)", function() return UI.kw end, function(t) UI.kw = t dirty = true end},
				{"btn", "Zili Dene", function() H.bell() end},
			}},
		}})
		table.insert(H.TOOLS2, {page = "Tehlike", cards = {
			{title = "Tehlike Geçmişi", w = 1.7, rows = {
				{"stat", "Bu sunucuda", function() local s = H.dangerStats() return s end},
				{"btn", "Yakında Olanlar (tahmin)", function() H.viewer("Yakında olanlar", H.dangerWho()) end},
				{"btn", "Geçmişi Sil", function()
					for i = #H.dangerLog, 1, -1 do table.remove(H.dangerLog, i) end
					H.dangerDirty = true
					kick(H.dangerBoxes)
					toast("Tehlike geçmişi silindi")
				end},
				{"report", "Saat saat", function() return H.dangerSummary() end, H.dangerBoxes, function(...) return H.dangerView(...) end},
			}},
			{title = "Notlar", rows = {
				{"stat", "Not sayısı", function() local n = 0 for _ in pairs(UI.notes) do n += 1 end return n end},
				{"btn", "Notları Göster", function() H.viewer("Oyuncu notları", H.notesText()) end},
			}},
		}})
	end)

	-- v3.11.2: kayıp oyuncu teşhisi
	H.safe("v3912", function()
		local kick = H.kick
		H.goneBoxes = {}
		function H.goneText()
			local L, mr = {}, root()
			local feats = {}
			if S.devlaganti then feats[#feats + 1] = "Dev/Lag Anti" end
			if S.antidev then feats[#feats + 1] = "Anti-Dev Boy" end
			if S.antilag then feats[#feats + 1] = "Anti-Lag" end
			if S.esyahide then feats[#feats + 1] = "Eşyaları Gizle" end
			L[1] = "Oyuncu gizleyebilen açık özellikler: " .. (#feats > 0 and table.concat(feats, ", ") or "yok")
			L[2] = "Lag kalkanı: " .. ((H.dev and H.dev.shield) and "AÇIK (en ağır 3 avatarı gizler)" or "kapalı")
			L[3] = ""
			local ok, bad, total = 0, 0, 0
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp then
					total += 1
					local why = {}
					local c = p.Character
					if not c then
						why[#why + 1] = "karakteri yok (yeniden doğuyor ya da çıkıyor)"
					elseif not c.Parent then
						why[#why + 1] = "karakter workspace'ten ayrılmış (sunucu/akış kaynaklı, menü değil)"
					else
						local r = c:FindFirstChild("HumanoidRootPart")
						if not r then
							why[#why + 1] = "kök parça yok (akıştan çıkmış, uzakta)"
						else
							local d = mr and (r.Position - mr.Position).Magnitude
							local hid, tot = 0, 0
							for _, pt in ipairs(c:GetDescendants()) do
								if pt:IsA("BasePart") then
									tot += 1
									if pt.LocalTransparencyModifier >= 0.8 or pt.Transparency >= 0.95 then hid += 1 end
								end
							end
							if tot > 0 and hid >= tot * 0.8 then
								local by = "bilinmiyor"
								if H.dev and H.dev.heavy[p] then by = "Dev/Lag Anti gizledi"
								elseif H.isIG and H.isIG(p) then by = "Yoksay listesinde"
								elseif S.antidev then by = "Anti-Dev Boy olabilir"
								elseif H.esya then by = "oyunun kendisi ya da başka eklenti" end
								why[#why + 1] = ("görünmez (%d/%d parça saydam) -> %s"):format(hid, tot, by)
							end
							if d and d > 400 then why[#why + 1] = ("çok uzakta (%d stud)"):format(d) end
						end
					end
					if #why > 0 then
						bad += 1
						L[#L + 1] = p.Name .. ": " .. table.concat(why, "; ")
					else
						ok += 1
					end
				end
			end
			L[3] = ("Görünür/normal: %d · sorunlu: %d · toplam: %d"):format(ok, bad, total)
			return table.concat(L, "\n")
		end
		function H.goneFix()
			if H.devRestoreAll then pcall(H.devRestoreAll) end
			for _, k in ipairs({"devlaganti", "antidev", "antilag"}) do
				if S[k] and T[k] then pcall(T[k], false) end
			end
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp and p.Character and not (H.isIG and H.isIG(p)) then
					for _, d in ipairs(p.Character:GetDescendants()) do
						if d:IsA("BasePart") and d.LocalTransparencyModifier > 0 then d.LocalTransparencyModifier = 0 end
					end
				end
			end
			toast("Gizleyen özellikler kapatıldı, avatarlar geri gösterildi")
			kick(H.goneBoxes)
		end
		for _, pg in ipairs(H.TOOLS2) do
			if pg.page == "Tehlike" then
				table.insert(pg.cards, {title = "Kayıp Oyuncu Teşhisi", w = 1.5, rows = {
					{"btn", "Teşhisi Yenile", function() kick(H.goneBoxes) end},
					{"btn", "Gizlemeleri Kaldır (hepsini göster)", function() H.goneFix() end},
					{"report", "Kimler neden görünmüyor", function() return H.goneText() end, H.goneBoxes},
				}})
			end
		end
	end)

	-- v3.11.3: kayip oyuncu onarimi (gizlemeleri geri al + akis iste)
	H.safe("v3913", function()
		function H.repairAll()
			if H.esyaRestore then pcall(H.esyaRestore) end
			if H.fireRestore then pcall(H.fireRestore) end
			if H.devRestoreAll then pcall(H.devRestoreAll) end
			local n = 0
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp and p.Character and not (H.isIG and H.isIG(p)) then
					for _, d in ipairs(p.Character:GetDescendants()) do
						if d:IsA("BasePart") and d.LocalTransparencyModifier > 0 then d.LocalTransparencyModifier = 0 n += 1 end
					end
				end
			end
			local asked = 0
			local mr0 = root()
			if workspace.StreamingEnabled and mr0 then
				for _, off in ipairs({Vector3.zero, Vector3.new(200, 0, 0), Vector3.new(-200, 0, 0), Vector3.new(0, 0, 200), Vector3.new(0, 0, -200)}) do
					pcall(function() lp:RequestStreamAroundAsync(mr0.Position + off, 1) end)
				end
			end
			if workspace.StreamingEnabled then
				for _, p in ipairs(Players:GetPlayers()) do
					local sn = H.seen and H.seen[p]
					if p ~= lp and not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and sn and sn.pos and asked < 3 then
						asked += 1
						pcall(function() lp:RequestStreamAroundAsync(sn.pos, 1.5) end)
					end
				end
			end
			toast(("Onarım: %d parça geri gösterildi, %d konum için yükleme istendi"):format(n, asked))
		end
		for _, pg in ipairs(H.TOOLS2) do
			if pg.page == "Tehlike" then
				table.insert(pg.cards, 1, {title = "Acil Onarım", rows = {
					{"btn", "Kayıp Oyuncuları Onar", function() H.repairAll() end},
				}})
			end
		end
	end)

	-- v3.11.4: Hatalar sekmesi, ESP sekmesi, Vücut Anti, Görünmezleri Göster
	H.safe("v3914", function()
		local kick = H.kick
		local LogService, ScriptContext = game:GetService("LogService"), game:GetService("ScriptContext")
		H.elog, H.elogBoxes, H.ecount = {}, {}, {menu = 0, oyun = 0, uyari = 0}
		local function addE(kind, msg)
			msg = tostring(msg):sub(1, 400)
			H.ecount[kind] = (H.ecount[kind] or 0) + 1
			local L = H.elog
			if #L > 0 and L[#L].m == msg then L[#L].n += 1 L[#L].t = os.date("%H:%M:%S") else
				L[#L + 1] = {t = os.date("%H:%M:%S"), k = kind, m = msg, n = 1}
				if #L > 150 then table.remove(L, 1) end
			end
			H.elogDirty = true
		end
		bind(ScriptContext.Error, function(msg, trace)
			local t = tostring(trace or "")
			local mine = (t:find("AdminMenu") or t:find("Fling2") or tostring(msg):find("Fling2")) and true or false
			addE(mine and "menu" or "oyun", tostring(msg) .. (t ~= "" and ("\n   " .. t:gsub("\n", "\n   "):sub(1, 220)) or ""))
		end)
		bind(LogService.MessageOut, function(msg, typ)
			if typ == Enum.MessageType.MessageWarning then
				if #H.elog < 150 and (tostring(msg):find("AM_") or tostring(msg):find("Admin")) then addE("uyari", msg) end
			end
		end)
		task.spawn(function()
			while alive do
				task.wait(1)
				if H.elogDirty then H.elogDirty = false kick(H.elogBoxes) end
			end
		end)
		function H.elogText(filter)
			local L = {}
			for i = #H.elog, 1, -1 do
				local e = H.elog[i]
				if not filter or e.k == filter then
					L[#L + 1] = ("[%s] %s%s %s"):format(e.t, e.k:upper(), e.n > 1 and (" x" .. e.n) or "", e.m)
				end
				if #L >= 60 then break end
			end
			if #L == 0 then return "Kayıt yok." end
			return table.concat(L, "\n")
		end
		function H.errAll()
			return H.errReport() .. "\n\n--- CANLI HATA KAYDI ---\n" .. H.elogText(nil)
		end
		function H.errAllCopy()
			local t = H.errAll()
			if typeof(setclipboard) == "function" and pcall(setclipboard, t) then toast("Tüm hata kaydı kopyalandı") else H.viewer("Hata kaydı", t) end
		end
		function H.errStatus()
			local up = math.floor(os.clock() - (H.t0 or os.clock()))
			return ("Sürüm %s · Menü 2 %s · başarısız modül %d · menü hatası %d · oyun hatası %d · uyarı %d"):format(
				H.VER, H.m2ok and "tamam" or "SORUNLU", #H.fails, H.ecount.menu, H.ecount.oyun, H.ecount.uyari)
		end

		-- Vücut Anti: yakındaki başkalarının parçaları sadece sende içinden geçilir olur
		local bodyOrig = setmetatable({}, {__mode = "k"})
		local function bodyRestore()
			for p, o in pairs(bodyOrig) do
				if p.Parent then p.CanCollide, p.CanTouch = o[1], o[2] end
				bodyOrig[p] = nil
			end
		end
		H.bodyRestore = bodyRestore
		bind(RS.Stepped, function()
			if not UI.bodyanti then return end
			local r = root()
			if not r then return end
			for _, p in ipairs(Players:GetPlayers()) do
				local c = p ~= lp and p.Character
				local pr = c and c:FindFirstChild("HumanoidRootPart")
				if pr then
					local near = (pr.Position - r.Position).Magnitude < 30
					for _, d in ipairs(c:GetDescendants()) do
						if d:IsA("BasePart") then
							if near then
								if not bodyOrig[d] then bodyOrig[d] = {d.CanCollide, d.CanTouch} end
								d.CanCollide, d.CanTouch = false, false
							elseif bodyOrig[d] then
								d.CanCollide, d.CanTouch = bodyOrig[d][1], bodyOrig[d][2]
								bodyOrig[d] = nil
							end
						end
					end
				end
			end
		end)
		function H.bodyText() return "Vücut Anti: " .. (UI.bodyanti and "açık (içimden geçsinler)" or "kapalı") end
		function H.bodyToggle()
			UI.bodyanti = (not UI.bodyanti) or nil
			dirty = true
			if not UI.bodyanti then bodyRestore() end
			return H.bodyText()
		end

		-- Görünmezleri Göster: Transparency'yi 1 yapan oyuncuları sadece sende görünür kıl
		local revOrig = setmetatable({}, {__mode = "k"})
		local function revRestore()
			for p, v in pairs(revOrig) do if p.Parent then p.Transparency = v end revOrig[p] = nil end
		end
		task.spawn(function()
			while alive do
				task.wait(0.5)
				if UI.reveal then
					for _, p in ipairs(Players:GetPlayers()) do
						local c = p ~= lp and p.Character
						if c then
							local tot, hid = 0, 0
							for _, d in ipairs(c:GetDescendants()) do
								if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
									tot += 1
									if d.Transparency >= 0.9 then hid += 1 end
								end
							end
							if tot > 0 and hid >= tot * 0.7 then
								for _, d in ipairs(c:GetDescendants()) do
									if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency >= 0.9 then
										revOrig[d] = revOrig[d] or d.Transparency
										d.Transparency = 0
									end
								end
							end
						end
					end
				elseif next(revOrig) then
					revRestore()
				end
			end
		end)
		function H.revText() return "Görünmezleri Göster: " .. (UI.reveal and "açık" or "kapalı") end
		function H.revToggle() UI.reveal = (not UI.reveal) or nil dirty = true return H.revText() end

		-- sayfalar
		local function espT() return "ESP: " .. (S.esp and "AÇIK" or "kapalı") end
		local function esp2T() return "ESP v2 (Avcı): " .. (S.esp2 and "açık" or "kapalı") end
				table.insert(H.TOOLS2, {page = "ESP", cards = {
			{title = "ESP", rows = {
				{"btn", espT, function() if T.esp then T.esp(not S.esp) end return espT() end},
				{"btn", esp2T, function() if T.esp2 then T.esp2(not S.esp2) end return esp2T() end},
			}},
			{title = "Görünürlük ve Vücut", rows = {
				{"btn", function() return H.revText() end, function() return H.revToggle() end},
				{"btn", function() return H.bodyText() end, function() return H.bodyToggle() end},
				{"btn", "Kayıp Oyuncuları Onar", function() H.repairAll() end},
			}},
		}})
		table.insert(H.TOOLS2, {page = "Hatalar", cards = {
			{title = "Durum", rows = {
				{"report", "Özet", function() return H.errStatus() end, H.elogBoxes},
				{"btn", "Tümünü Kopyala (rapor + kayıt)", function() H.errAllCopy() end},
				{"btn", "Sadece Menü Hatalarını Kopyala", function()
					local t = H.errReport() .. "\n\n" .. H.elogText("menu")
					if typeof(setclipboard) == "function" and pcall(setclipboard, t) then toast("Kopyalandı") else H.viewer("Menü hataları", t) end
				end},
				{"btn", "Modülleri Yeniden Dene", function() H.errRetry() kick(H.elogBoxes) end},
				{"btn", "Dosyaya Yaz", function()
					if typeof(writefile) == "function" and pcall(writefile, "AdminMenu_rip_hata.txt", H.errAll()) then toast("Yazıldı: AdminMenu_rip_hata.txt") else toast("Dosya yazılamadı") end
				end},
				{"btn", "Kaydı Temizle", function() H.elog = {} H.ecount = {menu = 0, oyun = 0, uyari = 0} kick(H.elogBoxes) end},
			}},
			{title = "Canlı Hata Kaydı", w = 1.8, rows = {
				{"report", "Son hatalar (yeni üstte)", function() return H.elogText(nil) end, H.elogBoxes},
			}},
		}})
	end)

	-- v3.11.7: harita bilgi raporu (geometri/script kopyalamaz; sadece özet bilgi)
	H.safe("v3917", function()
		local kick = H.kick
		local Market = game:GetService("MarketplaceService")
		H.mapBoxes, H.mapLast = {}, "Henüz oluşturulmadı. 'Raporu Oluştur'a bas."
		H.mapBusy = false
		function H.mapMake()
			if H.mapBusy then toast("Rapor zaten hazırlanıyor") return end
			H.mapBusy = true
			task.spawn(function()
				local ok, err = pcall(function()
					local name = "?"
					pcall(function() name = Market:GetProductInfo(game.PlaceId).Name end)
					local cnt = {part = 0, mesh = 0, model = 0, seat = 0, vseat = 0, light = 0, snd = 0, prompt = 0, click = 0, anch = 0, unanch = 0}
					local mn, mx = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
					local spawns = {}
					local i = 0
					for _, d in ipairs(workspace:GetDescendants()) do
						i += 1
						if i % 2500 == 0 then task.wait() end
						if d.Name:sub(1, 4) == "_AM_" then
						elseif d:IsA("BasePart") then
							cnt.part += 1
							if d:IsA("MeshPart") then cnt.mesh += 1 end
							if d.Anchored then cnt.anch += 1 else cnt.unanch += 1 end
							if d:IsA("SpawnLocation") and #spawns < 30 then spawns[#spawns + 1] = ("%s (%d, %d, %d)"):format(d.Name, d.Position.X, d.Position.Y, d.Position.Z) end
							if d:IsA("VehicleSeat") then cnt.vseat += 1 elseif d:IsA("Seat") then cnt.seat += 1 end
							if d.Anchored and d.Size.Magnitude < 2000 then
								local p = d.Position
								mn = Vector3.new(math.min(mn.X, p.X), math.min(mn.Y, p.Y), math.min(mn.Z, p.Z))
								mx = Vector3.new(math.max(mx.X, p.X), math.max(mx.Y, p.Y), math.max(mx.Z, p.Z))
							end
						elseif d:IsA("Model") then cnt.model += 1
						elseif d:IsA("Light") then cnt.light += 1
						elseif d:IsA("Sound") then cnt.snd += 1
						elseif d:IsA("ProximityPrompt") then cnt.prompt += 1
						elseif d:IsA("ClickDetector") then cnt.click += 1 end
					end
					local L = {
						"HARITA BİLGİ RAPORU (özet; harita dosyası değildir)",
						("Oyun: %s"):format(name),
						("PlaceId: %s · JobId: %s"):format(tostring(game.PlaceId), tostring(game.JobId)),
						("Oyuncu: %d / %d"):format(#Players:GetPlayers(), Players.MaxPlayers),
						("StreamingEnabled: %s · hedef yarıçap: %s"):format(tostring(workspace.StreamingEnabled), tostring(pcall(function() return workspace.StreamingTargetRadius end) and workspace.StreamingTargetRadius or "?")),
						("Yerçekimi: %.1f · Düşme sınırı Y: %s"):format(workspace.Gravity, tostring(workspace.FallenPartsDestroyHeight)),
						("Saat: %.1f · Aydınlatma: %s"):format(game:GetService("Lighting").ClockTime, tostring(game:GetService("Lighting").Technology)),
						("Terrain: %s"):format(workspace.Terrain and "var" or "yok"),
						"",
						("Parça %d (MeshPart %d, sabit %d, hareketli %d) · Model %d"):format(cnt.part, cnt.mesh, cnt.anch, cnt.unanch, cnt.model),
						("Koltuk %d · Araç koltuğu %d · Işık %d · Ses %d"):format(cnt.seat, cnt.vseat, cnt.light, cnt.snd),
						("ProximityPrompt %d · ClickDetector %d"):format(cnt.prompt, cnt.click),
					}
					if mn.X < 1e8 then
						L[#L + 1] = ("Sabit parça sınırları: (%d,%d,%d) - (%d,%d,%d)"):format(mn.X, mn.Y, mn.Z, mx.X, mx.Y, mx.Z)
					end
					L[#L + 1] = ""
					L[#L + 1] = "Doğma noktaları (" .. #spawns .. "):"
					for _, s in ipairs(spawns) do L[#L + 1] = "  " .. s end
					L[#L + 1] = ""
					L[#L + 1] = "Workspace ana öğeleri (en büyük 25):"
					local top = {}
					for _, c in ipairs(workspace:GetChildren()) do
						if not Players:GetPlayerFromCharacter(c) and c.Name ~= "Camera" then
							top[#top + 1] = {c.Name, c.ClassName, #c:GetDescendants()}
						end
					end
					table.sort(top, function(a, b) return a[3] > b[3] end)
					for k = 1, math.min(25, #top) do L[#L + 1] = ("  %s [%s] · %d alt öğe"):format(top[k][1], top[k][2], top[k][3]) end
					H.mapLast = table.concat(L, "\n")
				end)
				if not ok then H.mapLast = "Rapor hatası: " .. tostring(err) end
				H.mapBusy = false
				kick(H.mapBoxes)
				toast("Harita raporu hazır")
			end)
		end
		function H.mapCopy()
			if typeof(setclipboard) == "function" and pcall(setclipboard, H.mapLast) then toast("Harita raporu kopyalandı")
			else H.viewer("Harita raporu", H.mapLast) end
		end
		function H.mapFile()
			local fn = "AdminMenu_rip_harita_" .. tostring(game.PlaceId) .. ".txt"
			if typeof(writefile) == "function" and pcall(writefile, fn, H.mapLast) then toast("Yazıldı: " .. fn) else toast("Dosya yazılamadı") end
		end
		for _, pg in ipairs(H.TOOLS2) do
			if pg.page == "Hatalar" then
				table.insert(pg.cards, {title = "Harita Bilgisi", w = 1.5, rows = {
					{"btn", "Raporu Oluştur", function() H.mapMake() end},
					{"btn", "Kopyala", function() H.mapCopy() end},
					{"btn", "Dosyaya Yaz", function() H.mapFile() end},
					{"report", "Rapor", function() return H.mapLast end, H.mapBoxes},
				}})
			end
		end
	end)

	-- v3.11.8: kod editörü, araç tanılama, oyuncu hızlı işlem, not dışa aktarma
	H.safe("v3918", function()
		local kick = H.kick
		local WHITE, GRAY = Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 165)
		local mkLab = H.mkLab
		local function trim3(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end

		-- Oyun içi eklenti kod editörü (çok satırlı)
		H.ed = {name = "", code = ""}
		function H.codeEditor()
			local old = gui:FindFirstChild("_AM_Editor")
			if old then old:Destroy() end
			local f = Instance.new("Frame")
			f.Name = "_AM_Editor"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Size = UDim2.new(0.94, 0, 0.8, 0)
			f.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
			f.ZIndex = 60
			f.Active = true
			f.Parent = gui
			corner(f, 12)
			local cs = Instance.new("UISizeConstraint")
			cs.MaxSize = Vector2.new(620, 520)
			cs.Parent = f
			local head = mkLab(f, "Eklenti Kod Editörü  (sürükle)", 13, true, WHITE, UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 20))
			head.ZIndex = 61
			head.Active = true
			makeDrag(head, f)
			local nm = Instance.new("TextBox")
			nm.Position, nm.Size = UDim2.fromOffset(10, 32), UDim2.new(1, -20, 0, 30)
			nm.BackgroundColor3 = Color3.fromRGB(34, 34, 43)
			nm.TextColor3, nm.PlaceholderColor3 = WHITE, GRAY
			nm.PlaceholderText = "Eklenti adı"
			nm.Font, nm.TextSize, nm.ClearTextOnFocus = Enum.Font.GothamBold, 13, false
			nm.Text = H.ed.name
			nm.ZIndex = 61
			nm.Parent = f
			corner(nm, 8)
			local sf = Instance.new("ScrollingFrame")
			sf.Position, sf.Size = UDim2.fromOffset(10, 68), UDim2.new(1, -20, 1, -140)
			sf.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
			sf.BorderSizePixel = 0
			sf.ScrollBarThickness = 6
			sf.CanvasSize = UDim2.new()
			sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
			sf.ZIndex = 61
			sf.Parent = f
			corner(sf, 8)
			local tb = Instance.new("TextBox")
			tb.Position, tb.Size = UDim2.fromOffset(6, 4), UDim2.new(1, -14, 0, 200)
			tb.AutomaticSize = Enum.AutomaticSize.Y
			tb.BackgroundTransparency = 1
			tb.MultiLine, tb.TextWrapped, tb.ClearTextOnFocus = true, true, false
			tb.TextXAlignment, tb.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
			tb.Font, tb.TextSize, tb.TextColor3 = Enum.Font.Code, 12, Color3.fromRGB(220, 235, 255)
			tb.PlaceholderText = "Kodu buraya yapıştır (satırlar korunur)"
			tb.PlaceholderColor3 = GRAY
			tb.Text = H.ed.code
			tb.ZIndex = 62
			tb.Parent = sf
			local function save() H.ed.name, H.ed.code = nm.Text, tb.Text end
			bind(tb.FocusLost, save)
			bind(nm.FocusLost, save)
			local info = mkLab(f, "", 11, false, GRAY, UDim2.new(0, 12, 1, -70), UDim2.new(1, -24, 0, 14))
			info.ZIndex = 61
			local function setInfo() info.Text = ("%d karakter · %d satır"):format(#tb.Text, select(2, tb.Text:gsub("\n", "\n")) + 1) end
			bind(tb:GetPropertyChangedSignal("Text"), setInfo)
			setInfo()
			local function b(txt, i, n, cb, col)
				local x = Instance.new("TextButton")
				local w = 1 / n
				x.Position, x.Size = UDim2.new(w * (i - 1), (i == 1) and 10 or 3, 1, -48), UDim2.new(w, (i == 1 or i == n) and -13 or -6, 0, 38)
				x.Font, x.TextSize, x.Text, x.TextColor3 = Enum.Font.GothamBold, 11, txt, WHITE
				x.BackgroundColor3 = col or Color3.fromRGB(60, 60, 75)
				x.AutoButtonColor = false
				x.ZIndex = 61
				x.Parent = f
				corner(x, 8)
				bind(x.Activated, function() save() cb() end)
			end
			b("YAPIŞTIR", 1, 5, function()
				if typeof(getclipboard) == "function" then
					local ok, t = pcall(getclipboard)
					if ok and type(t) == "string" then tb.Text = t H.ed.code = t return end
				end
				toast("Bu executor panoyu okuyamıyor: kutuya uzun basıp yapıştır")
			end)
			b("EKLE", 2, 5, function()
				local n, c = trim3(nm.Text), tb.Text
				if n == "" or trim3(c) == "" then toast("Ad ve kod gerekli") return end
				if H.libInstall then H.libInstall(n, c) if H.plugBoxes then kick(H.plugBoxes) end end
			end, Color3.fromRGB(60, 150, 90))
			b("DENE", 3, 5, function()
				local fn, e = loadstring(tb.Text)
				if not fn then toast("Derleme hatası: " .. tostring(e):sub(1, 70)) return end
				local ok, e2 = pcall(fn)
				toast(ok and "Çalıştı (kaydedilmedi)" or ("Hata: " .. tostring(e2):sub(1, 70)))
			end, Color3.fromRGB(70, 110, 170))
			b("TEMİZLE", 4, 5, function() tb.Text, nm.Text, H.ed.code, H.ed.name = "", "", "", "" end)
			b("KAPAT", 5, 5, function() f:Destroy() end, Color3.fromRGB(150, 60, 60))
		end
		for _, pg in ipairs(H.TOOLS2) do
			if pg.page == "Eklentiler" then
				for _, c in ipairs(pg.cards) do
					if c.title == "Ekle" then
						table.insert(c.rows, 1, {"btn", "KOD EDİTÖRÜ AÇ (oyun içinde yaz/yapıştır)", function() H.codeEditor() end})
					end
				end
			end
		end

		-- Araç tanılama
		function H.vehDiag()
			local V = H.veh
			if not V then return "Araç modülü yüklenmedi" end
			local L = {}
			L[#L + 1] = "Açık: vfly=" .. tostring(S.vfly) .. " vaim=" .. tostring(S.vaim) .. " vnoclip=" .. tostring(S.vnoclip) .. " vspin=" .. tostring(S.vspin) .. " vhold=" .. tostring(S.vhold)
			L[#L + 1] = "Hız ayarı: " .. tostring(CFG.vflySpeed) .. " · spin: " .. tostring(CFG.vspinPow)
			L[#L + 1] = "Hata: " .. tostring(V.err or "yok")
			local ns = 0
			for seat in pairs(V.seats) do if seat.Parent then ns += 1 end end
			L[#L + 1] = "Bilinen koltuk: " .. ns .. " · hafızadaki araç: " .. #V.list
			local nc = 0
			for _ in pairs(V.cons) do nc += 1 end
			L[#L + 1] = "Aktif kontrol: " .. nc .. " · spin duraklatıldı: " .. tostring(V.spinPaused or false)
			L[#L + 1] = "Kontrol modülü: " .. (V.pm == nil and "henüz denenmedi" or (V.pm and "tamam" or "okunamadı (MoveDirection kullanılır)"))
			local h = hum()
			L[#L + 1] = "Oturduğum koltuk: " .. (h and h.SeatPart and h.SeatPart.Name or "yok")
			for i, e in ipairs(V.list) do
				local r = e.seat.AssemblyRootPart
				L[#L + 1] = ("  [%d] %s · kök %s · %s"):format(i, e.model.Name, r and "var" or "YOK", (r and r.Anchored) and "SABİT (kontrol edilemez)" or "hareketli")
			end
			return table.concat(L, "\n")
		end
		for _, pg in ipairs(H.TOOLS) do
			if pg.page == "Vehicle" then
				for _, c in ipairs(pg.cards) do
					if c.title == "Araç Araçları" then
						c.rows[#c.rows + 1] = {"btn", "Araç Tanılama (hata listesi)", function() H.viewer("Araç tanılama", H.vehDiag()) end}
						c.rows[#c.rows + 1] = {"btn", "Araç Tanılamayı Kopyala", function()
							local t = H.vehDiag()
							if typeof(setclipboard) == "function" and pcall(setclipboard, t) then toast("Kopyalandı") else H.viewer("Araç tanılama", t) end
						end}
					end
				end
			end
		end

		-- Oyuncu hızlı işlem
		H.qaName = ""
		local function qaFind()
			local q = trim3(H.qaName):lower()
			if q == "" then toast("Önce oyuncu adı yaz") return nil end
			local best
			for _, p in ipairs(Players:GetPlayers()) do
				local a, d = p.Name:lower(), p.DisplayName:lower()
				if a == q or d == q then return p end
				if not best and (a:find(q, 1, true) or d:find(q, 1, true)) then best = p end
			end
			if not best then toast("Oyuncu bulunamadı: " .. q) end
			return best
		end
		local qaCard = {title = "Oyuncu Hızlı İşlem", rows = {
			{"box", "Oyuncu adı (kısaltılabilir)", function() return H.qaName end, function(t) H.qaName = t end},
			{"btn", "Işınlan", function() local p = qaFind() if p then H.tpToPlayer(p) end end},
			{"btn", "ESP ile İşaretle / Kaldır", function()
				local p = qaFind()
				if p then H.espSel[p] = (not H.espSel[p]) or nil toast(p.Name .. (H.espSel[p] and ": işaretlendi" or ": işaret kalktı")) end
			end},
			{"btn", "Orbit Hedefi Yap", function() local p = qaFind() if p then H.orbP = p toast("Orbit hedefi: " .. p.Name) end end},
			{"btn", "Not / Etiket Ekle", function() local p = qaFind() if p then H.notePanel(p.Name) end end},
			{"btn", "Kullanıcı Adı + ID Kopyala", function()
				local p = qaFind()
				if p then
					local t = p.Name .. " (" .. p.DisplayName .. ") " .. p.UserId
					if typeof(setclipboard) == "function" and pcall(setclipboard, t) then toast("Kopyalandı: " .. t) else H.viewer("Oyuncu", t) end
				end
			end},
		}}
		for _, lst in ipairs({H.TOOLS, H.TOOLS2}) do
			for _, pg in ipairs(lst) do
				if pg.page == "Tarama" then pg.cards[#pg.cards + 1] = qaCard end
			end
		end

		-- Notları dışa/içe aktar
		function H.notesExport()
			local ok, j = pcall(HttpService.JSONEncode, HttpService, UI.notes)
			if not ok then toast("Dışa aktarılamadı") return end
			if typeof(setclipboard) == "function" and pcall(setclipboard, j) then toast("Notlar panoya kopyalandı") else H.viewer("Notlar (JSON)", j) end
			if typeof(writefile) == "function" then pcall(writefile, "AdminMenu_rip_notlar.json", j) end
		end
		H.noteImp = ""
		function H.notesImport()
			local ok, d = pcall(HttpService.JSONDecode, HttpService, trim3(H.noteImp))
			if not ok or type(d) ~= "table" then toast("Geçersiz not verisi") return end
			local n = 0
			for k, v in pairs(d) do
				if type(k) == "string" and type(v) == "table" then UI.notes[k:lower()] = {g = tostring(v.g or "yok"), m = tostring(v.m or ""):sub(1, 200), n = tostring(v.n or k)} n += 1 end
			end
			dirty = true
			toast(n .. " not içe aktarıldı")
		end
		for _, pg in ipairs(H.TOOLS2) do
			if pg.page == "Tehlike" then
				for _, c in ipairs(pg.cards) do
					if c.title == "Notlar" then
						c.rows[#c.rows + 1] = {"btn", "Notları Dışa Aktar (pano + dosya)", function() H.notesExport() end}
						c.rows[#c.rows + 1] = {"box", "İçe aktarılacak not verisi", function() return H.noteImp end, function(t) H.noteImp = t end}
						c.rows[#c.rows + 1] = {"btn", "Kutudan İçe Aktar", function() H.notesImport() end}
					end
				end
			end
		end
	end)

	-- v3.11.9: yakın oyuncu sayacı + otomatik teşhis kaydı, anti-teleport, uçan oyuncu uyarısı, araç sahipliği, sıfırlama, komut geçmişi, örnek eklentiler
	H.safe("v3919", function()
		local kick = H.kick
		H.dlog, H.nearBoxes, H.nearLines = {}, {}, {}
		H.ncount = {loaded = 0, miss = 0, inv = 0, near = 0}
		local function rec(kind, name, detail)
			local L = H.dlog
			L[#L + 1] = ("[%s] %s: %s - %s"):format(os.date("%H:%M:%S"), kind, name, detail)
			if #L > 80 then table.remove(L, 1) end
		end
		local function hiders()
			local t = {}
			for _, k in ipairs({"esyaanti", "esyahide", "antidev", "devlaganti", "antilag", "antifling", "antifling2", "antibang"}) do
				if S[k] then t[#t + 1] = k end
			end
			if UI.reveal then t[#t + 1] = "reveal" end
			if UI.bodyanti then t[#t + 1] = "bodyanti" end
			return #t > 0 and table.concat(t, ",") or "yok"
		end
		local prev = {}
		task.spawn(function()
			while alive do
				task.wait(1)
				local mr = root()
				local nl, nm, ni, nn = 0, 0, 0, 0
				local lines = {}
				local rad = "?"
				pcall(function() rad = tostring(workspace.StreamingTargetRadius) end)
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= lp then
						local c = p.Character
						local pr = c and c:FindFirstChild("HumanoidRootPart")
						local loaded = pr and pr:IsDescendantOf(workspace) and true or false
						local inv = false
						if loaded then
							local tot, vis = 0, 0
							for _, d in ipairs(c:GetChildren()) do
								if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
									tot += 1
									if d.Transparency < 0.95 then vis += 1 end
								end
							end
							inv = tot >= 4 and vis == 0
						end
						local state = loaded and (inv and "inv" or "ok") or "miss"
						local dist = (loaded and mr) and math.floor((pr.Position - mr.Position).Magnitude) or nil
						local pv = prev[p]
						if not pv then pv = {s = state, t = os.clock()} prev[p] = pv end
						if pv.s ~= state then
							if state == "miss" then
								rec("KAYBOLDU", p.Name, ("son mesafe %s stud · akış yarıçapı %s · karakter %s · gizleyen özellikler: %s · bende konum %s"):format(
									tostring(pv.d), rad, c and (c.Parent and "var" or "workspace dışı") or "yok", hiders(), mr and "var" or "yok"))
							elseif state == "inv" then
								rec("GÖRÜNMEZ", p.Name, ("%s stud · gizleyen özellikler: %s (parçalar saydam: büyük ihtimalle oyuncunun kendisi)"):format(tostring(dist), hiders()))
							elseif pv.s == "miss" then
								rec("GERİ YÜKLENDİ", p.Name, ("%d sn sonra, %s stud"):format(os.clock() - pv.t, tostring(dist)))
							end
							pv.s, pv.t = state, os.clock()
						end
						-- anti-teleport
						if loaded and UI.tpwatch and pv.pos and pv.c == c and (pr.Position - pv.pos).Magnitude > 150 and os.clock() - (pv.tpT or -99) > 10 then
							pv.tpT = os.clock()
							rec("IŞINLANMA", p.Name, ("%d stud ani sıçrama"):format((pr.Position - pv.pos).Magnitude))
							toast("Işınlanma/ani sıçrama: " .. p.Name)
						end
						-- uçan oyuncu (tahmin)
						if loaded and UI.flywatch then
							local h = c:FindFirstChildOfClass("Humanoid")
							local air = h and h.FloorMaterial == Enum.Material.Air and not h.Sit and h:GetState() ~= Enum.HumanoidStateType.Climbing
							if air and math.abs(pr.AssemblyLinearVelocity.Y) < 3 then pv.air = (pv.air or 0) + 1 else pv.air = 0 end
							if pv.air >= 5 and os.clock() - (pv.flyT or -99) > 30 then
								pv.flyT = os.clock()
								rec("HAVADA", p.Name, "5 sn+ havada sabit (uçuyor olabilir, tahmin)")
								toast("Uçuyor olabilir (tahmin): " .. p.Name)
							end
						end
						pv.pos, pv.c, pv.d = loaded and pr.Position or pv.pos, c, dist or pv.d
						if loaded then nl += 1 else nm += 1 end
						if inv then ni += 1 end
						if dist and dist <= 100 then nn += 1 end
						local txt
						if state == "ok" then txt = ("yüklü · %s stud"):format(tostring(dist))
						elseif state == "inv" then txt = ("GÖRÜNMEZ (parçalar saydam) · %s stud"):format(tostring(dist))
						else txt = ("YÜKLENMEMİŞ · %d sn · son %s stud"):format(os.clock() - pv.t, tostring(pv.d)) end
						lines[#lines + 1] = {dist or 99999, p.Name .. ": " .. txt}
					end
				end
				for p in pairs(prev) do if not p.Parent then prev[p] = nil end end
				H.ncount = {loaded = nl, miss = nm, inv = ni, near = nn}
				table.sort(lines, function(a, b) return a[1] < b[1] end)
				local out = {}
				for i, l in ipairs(lines) do if i <= 40 then out[#out + 1] = l[2] end end
				H.nearLines = out
				kick(H.nearBoxes)
			end
		end)
		function H.nearText()
			local c = H.ncount
			local L = {("Yüklü %d · yüklenmemiş %d · görünmez %d · 100 stud içinde %d"):format(c.loaded, c.miss, c.inv, c.near), ("Gizleyen özellikler: %s"):format(hiders()), ""}
			for _, l in ipairs(H.nearLines) do L[#L + 1] = l end
			return table.concat(L, "\n")
		end
		function H.dlogText()
			if #H.dlog == 0 then return "Olay yok. Biri kaybolunca burada nedeni yazar." end
			local L = {}
			for i = #H.dlog, 1, -1 do L[#L + 1] = H.dlog[i] if #L >= 50 then break end end
			return table.concat(L, "\n")
		end
		local function tw() return "Anti-Teleport: " .. (UI.tpwatch and "açık" or "kapalı") end
		local function fw() return "Uçan Oyuncu Uyarısı: " .. (UI.flywatch and "açık (tahmin)" or "kapalı") end
		for _, pg in ipairs(H.TOOLS2) do
			if pg.page == "ESP" then
				table.insert(pg.cards, {title = "Yakın Oyuncular", w = 1.6, rows = {
					{"report", "Canlı durum", function() return H.nearText() end, H.nearBoxes},
					{"btn", tw, function() UI.tpwatch = (not UI.tpwatch) or nil dirty = true return tw() end},
					{"btn", fw, function() UI.flywatch = (not UI.flywatch) or nil dirty = true return fw() end},
					{"btn", "Teşhis Kaydını Kopyala", function()
						local t = H.nearText() .. "\n\n--- OLAYLAR ---\n" .. H.dlogText()
						if typeof(setclipboard) == "function" and pcall(setclipboard, t) then toast("Teşhis kaydı kopyalandı") else H.viewer("Teşhis kaydı", t) end
					end},
					{"btn", "Olay Kaydını Göster", function() H.viewer("Olaylar", H.dlogText()) end},
					{"btn", "Kaydı Temizle", function() H.dlog = {} toast("Olay kaydı temizlendi") end},
				}})
			end
		end

		-- araç ağ sahipliği
		function H.vehOwn()
			local V = H.veh
			local e = V and V.list[#V.list]
			local r = e and e.seat.AssemblyRootPart
			if not r or typeof(isnetworkowner) ~= "function" then return "" end
			local ok, o = pcall(isnetworkowner, r)
			if not ok then return "" end
			return o and " [sahip: sen]" or " [sahip: başkası, sadece sen görürsün]"
		end

		-- ayar sıfırlama
		H.rstArm = false
		function H.settingsReset()
			if not H.rstArm then
				H.rstArm = true
				task.delay(5, function() H.rstArm = false end)
				toast("Tüm ayarlar silinecek: 5 sn içinde tekrar bas")
				return
			end
			H.rstArm = false
			H.resetting = true
			H.write(SAVE_FILE, H.PLACE_ATTR, {})
			toast("Ayarlar sıfırlandı. Menüyü yeniden çalıştır")
		end

		-- komut geçmişi
		H.cmdHist = {}
		do
			local oldCmd = H.cmd
			if oldCmd then
				H.cmd = function(line)
					table.insert(H.cmdHist, 1, tostring(line))
					if #H.cmdHist > 30 then table.remove(H.cmdHist) end
					return oldCmd(line)
				end
			end
		end

		-- örnek eklentiler
		H.EX = {
			{"Koordinat", [==[local AM = ...
local s = AM.page("Koordinat")
AM.button(s, "Konumumu göster", function()
	local r = AM.root()
	if r then
		AM.toast(string.format("X %d  Y %d  Z %d", r.Position.X, r.Position.Y, r.Position.Z))
	else
		AM.toast("Karakter yok")
	end
end)]==]},
			{"Yakin Sayac", [==[local AM = ...
local s = AM.page("Yakın Sayaç")
AM.button(s, "100 stud içindekiler", function()
	local r = AM.root()
	if not r then return AM.toast("Karakter yok") end
	local n = 0
	for _, p in ipairs(AM.players()) do
		local c = p.Character
		local pr = c and c:FindFirstChild("HumanoidRootPart")
		if pr and (pr.Position - r.Position).Magnitude <= 100 then n += 1 end
	end
	AM.toast("Yakında " .. n .. " oyuncu var")
end)]==]},
			{"Hiz Ayari", [==[local AM = ...
local s = AM.page("Hız Ayarı")
AM.stepper(s, "Yürüme hızı", 16, 16, 100, 12, function(v)
	local h = AM.hum()
	if h then h.WalkSpeed = v end
end)]==]},
		}
		H.exI = 1
		function H.exText() return "Örnek eklenti: " .. H.EX[H.exI][1] end
		function H.exCycle() H.exI = (H.exI % #H.EX) + 1 return H.exText() end
		function H.exInstall() local e = H.EX[H.exI] if H.libInstall then H.libInstall(e[1], e[2]) if H.plugBoxes then kick(H.plugBoxes) end end end

		local function addRow(page, title, row)
			for _, pg in ipairs(H.TOOLS2) do
				if pg.page == page then
					for _, c in ipairs(pg.cards) do if c.title == title then c.rows[#c.rows + 1] = row end end
				end
			end
		end
		addRow("Sistem", "Yedek", {"btn", "Ayarları Sıfırla (2 basış)", function() H.settingsReset() end})
		addRow("Uyarılar", "Ölçüm & Komut", {"btn", "Komut Geçmişi", function() H.viewer("Komut geçmişi", #H.cmdHist > 0 and table.concat(H.cmdHist, "\n") or "Henüz komut yok") end})
		addRow("Eklentiler", "Ekle", {"btn", function() return H.exText() end, function() return H.exCycle() end})
		addRow("Eklentiler", "Ekle", {"btn", "Örnek Eklentiyi Ekle", function() H.exInstall() end})
	end)

	-- v4.0: Hareketler, Oyuncular+, Menü sekmeleri
	H.safe("v400", function()
		if type(UI.hx) ~= "table" then UI.hx = {} end
		local X = UI.hx
		local kick = H.kick
		-- Galaksi teması bir kez otomatik uygulanır; sonra "Tema" düğmesiyle değiştirilebilir.
		if not X.theme400 then X.theme400 = true applyTheme(#THEMES) dirty = true end
		local cam = function() return workspace.CurrentCamera end
		local function save() dirty = true end
		local function onoff(v) return v and "AÇIK" or "kapalı" end
		local function tg(title, key, apply)
			local function t() return title .. ": " .. onoff(X[key]) end
			return {"btn", t, function() X[key] = not X[key] save() if apply then apply(X[key]) end return t() end}
		end
		local function cyc(title, key, list, apply)
			local function t() return title .. ": " .. tostring(X[key] or list[1]) end
			return {"btn", t, function()
				local i = table.find(list, X[key] or list[1]) or 1
				X[key] = list[(i % #list) + 1]
				save()
				if apply then apply(X[key]) end
				return t()
			end}
		end

		------------------------------------------------ HAREKET
		local B = {moveHist = {}, jumps = 0, falls = {}, lastHp = nil, lastState = "-"}
		local zoom0 = {lp.CameraMinZoomDistance, lp.CameraMaxZoomDistance}
		local jp0
		local function applyJump()
			local h = hum()
			if not h then return end
			local v = tonumber(X.jump) or 0
			if v > 0 then
				jp0 = jp0 or {h.UseJumpPower, h.JumpPower}
				h.UseJumpPower = true
				h.JumpPower = v
			elseif jp0 then
				h.UseJumpPower, h.JumpPower = jp0[1], jp0[2]
				jp0 = nil
			end
		end
		local function applyZoom()
			local d = tonumber(X.camd) or 0
			if d > 0 then
				lp.CameraMaxZoomDistance = math.max(d, lp.CameraMinZoomDistance)
				lp.CameraMinZoomDistance = d
				lp.CameraMaxZoomDistance = d
			else
				lp.CameraMinZoomDistance = zoom0[1]
				lp.CameraMaxZoomDistance = zoom0[2]
			end
		end
		-- yürüyüş animasyonları (yalnızca kendi karakterin)
		local ANIM = {
			Ninja = {walk = 656121766, run = 656118852, jump = 656117878, idle = 656117400},
			Zombi = {walk = 616168032, run = 616163682, jump = 616161997, idle = 616158929},
			Robot = {walk = 616095330, run = 616091570, jump = 616090535, idle = 616088211},
			Havada = {walk = 616013216, run = 616010382, jump = 616008936, idle = 616006778},
			Havali = {walk = 616146177, run = 616140816, jump = 616139451, idle = 616136790},
		}
		local orig = setmetatable({}, {__mode = "k"})
		local function applyAnim()
			local c = lp.Character
			local an = c and c:FindFirstChild("Animate")
			if not an then toast("Bu oyunda animasyon değiştirilemiyor") return end
			local set = ANIM[X.anim or ""]
			local map = {walk = {"walk", "WalkAnim"}, run = {"run", "RunAnim"}, jump = {"jump", "JumpAnim"}, idle = {"idle", "Animation1"}}
			for k, path in pairs(map) do
				local f = an:FindFirstChild(path[1])
				local a = f and f:FindFirstChild(path[2])
				if a then
					orig[a] = orig[a] or a.AnimationId
					a.AnimationId = set and ("rbxassetid://" .. set[k]) or orig[a]
				end
			end
			local h = hum()
			local animator = h and h:FindFirstChildOfClass("Animator")
			if animator then
				for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do tr:Stop() end
			end
			an.Disabled = true
			an.Disabled = false
		end
		local previewTrack
		local function preview(id)
			local h = hum()
			id = tostring(id or ""):match("%d+")
			if not h or not id then toast("Animasyon ID yaz") return end
			local ok = pcall(function()
				if previewTrack then previewTrack:Stop() end
				local a = Instance.new("Animation")
				a.AnimationId = "rbxassetid://" .. id
				previewTrack = h:LoadAnimation(a)
				previewTrack:Play()
				local tr = previewTrack
				task.delay(6, function() tr:Stop() end)
			end)
			toast(ok and "Animasyon 6 sn oynatılıyor" or "Bu animasyon açılamadı")
		end
		local MOVEKEYS = {"jump", "air", "stab", "safeland", "antilaunch", "camfollow", "camd", "anim"}
		local function reset()
			for _, k in ipairs(MOVEKEYS) do X[k] = nil end
			applyJump() applyZoom() applyAnim()
			local h = hum()
			if h then h.WalkSpeed = (base.ws or 16) end
			save()
			toast("Hareket ayarları sıfırlandı")
		end
		local PRESETS = {
			Normal = {},
			Parkur = {jump = 80, air = true, stab = true, safeland = true},
			["Güvenli"] = {stab = true, safeland = true, antilaunch = true},
			["Geniş Kamera"] = {camd = 30},
		}
		local function loadSet(set)
			for _, k in ipairs(MOVEKEYS) do X[k] = set[k] end
			applyJump() applyZoom() applyAnim()
			save()
		end
		X.profiles = type(X.profiles) == "table" and X.profiles or {}
		local slot = 1
		local function goHist(sec)
			local r = root()
			if not r then return end
			local t = os.clock()
			for i = #B.moveHist, 1, -1 do
				local e = B.moveHist[i]
				if t - e.t >= sec then
					tpGrace = 1
					r.AssemblyLinearVelocity = Vector3.zero
					r.CFrame = CFrame.new(e.p)
					toast(sec .. " sn önceki yerine döndün")
					return
				end
			end
			toast("O kadar eski kayıt yok")
		end
		local function compass(v)
			if v.Magnitude < 1 then return "duruyor" end
			local names = {"Kuzey", "Kuzeydoğu", "Doğu", "Güneydoğu", "Güney", "Güneybatı", "Batı", "Kuzeybatı"}
			local a = math.deg(math.atan2(v.X, -v.Z)) % 360
			return names[math.floor((a + 22.5) / 45) % 8 + 1]
		end
		local function infoText()
			local r, h = root(), hum()
			if not r or not h then return "Karakter yok" end
			local v = r.AssemblyLinearVelocity
			local p = r.Position
			return table.concat({
				("Hız: %.0f (yatay %.0f, dikey %.0f)"):format(v.Magnitude, Vector3.new(v.X, 0, v.Z).Magnitude, v.Y),
				"Yön: " .. compass(Vector3.new(v.X, 0, v.Z)),
				("Konum: %.0f, %.0f, %.0f"):format(p.X, p.Y, p.Z),
				"Durum: " .. h:GetState().Name,
				"Zıplama sayısı: " .. B.jumps,
				("Can: %.0f/%.0f"):format(h.Health, h.MaxHealth),
				"Düşme hasarı kayıtları: " .. #B.falls,
			}, "\n")
		end
		local hooked
		local function hook(h)
			if hooked == h then return end
			hooked = h
			bind(h.StateChanged, function(_, new)
				B.lastState = new.Name
				if new == Enum.HumanoidStateType.Jumping then B.jumps += 1 end
				if new == Enum.HumanoidStateType.Freefall then B.lastHp = h.Health end
				if new == Enum.HumanoidStateType.Landed then
					local r = root()
					if X.stab and r then
						r.AssemblyAngularVelocity = Vector3.zero
						local m = h.MoveDirection * h.WalkSpeed
						r.AssemblyLinearVelocity = Vector3.new(m.X, 0, m.Z)
					end
					local before = B.lastHp
					task.delay(0.3, function()
						if before and h.Health < before then
							B.falls[#B.falls + 1] = os.date("%H:%M:%S") .. "  -" .. math.floor(before - h.Health) .. " can"
							if #B.falls > 20 then table.remove(B.falls, 1) end
							toast("Düşme hasarı: " .. math.floor(before - h.Health))
						end
					end)
				end
			end)
		end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		bind(RS.Heartbeat, function(dt)
			local r, h = root(), hum()
			if not r or not h then return end
			if S.fly or S.vfly or S.voidhold or S.freecam or h.SeatPart then return end
			local v = r.AssemblyLinearVelocity
			local falling = h:GetState() == Enum.HumanoidStateType.Freefall
			if X.air and falling and h.MoveDirection.Magnitude > 0.1 then
				local want = h.MoveDirection * h.WalkSpeed
				local k = math.min(1, dt * 6)
				r.AssemblyLinearVelocity = Vector3.new(v.X + (want.X - v.X) * k, v.Y, v.Z + (want.Z - v.Z) * k)
			end
			if X.safeland and v.Y < -70 then
				rp.FilterDescendantsInstances = {lp.Character}
				if workspace:Raycast(r.Position, Vector3.new(0, v.Y * 0.15 - 6, 0), rp) then
					r.AssemblyLinearVelocity = Vector3.new(v.X, -30, v.Z)
				end
			end
			if X.antilaunch and tpGrace <= 0 and (v.Y > 180 or Vector3.new(v.X, 0, v.Z).Magnitude > 250) then
				r.AssemblyLinearVelocity = Vector3.zero
				r.AssemblyAngularVelocity = Vector3.zero
				toast("Fırlatma engellendi")
			end
		end)
		bind(RS.RenderStepped, function(dt)
			if not X.camfollow or S.freecam then return end
			local r, h, c = root(), hum(), cam()
			if not r or not h or not c or c.CameraType ~= Enum.CameraType.Custom or h.MoveDirection.Magnitude < 0.1 then return end
			local off = c.CFrame.Position - c.Focus.Position
			local flat = Vector3.new(off.X, 0, off.Z)
			local back = -Vector3.new(h.MoveDirection.X, 0, h.MoveDirection.Z)
			if flat.Magnitude < 1 or back.Magnitude < 0.1 or flat.Unit:Dot(back.Unit) < -0.7 then return end
			local d = flat.Unit:Lerp(back.Unit, math.min(1, dt * 1.5))
			if d.Magnitude < 0.05 then return end
			local pos = c.Focus.Position + d.Unit * flat.Magnitude + Vector3.new(0, off.Y, 0)
			c.CFrame = CFrame.lookAt(pos, c.Focus.Position)
		end)
		bind(lp.CharacterAdded, function()
			jp0, hooked = nil, nil
			task.delay(1.5, function()
				if not alive then return end
				applyJump()
				if X.anim then applyAnim() end
			end)
		end)

		-- ekrandaki küçük hareket göstergesi
		local hudL = Instance.new("TextLabel")
		hudL.Name = "_AM_MoveHud"
		hudL.Size = UDim2.fromOffset(190, 64)
		hudL.Position = UDim2.new(1, -200, 0.32, 0)
		hudL.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
		hudL.BackgroundTransparency = 0.3
		hudL.TextColor3 = Color3.new(1, 1, 1)
		hudL.Font = Enum.Font.GothamMedium
		hudL.TextSize = 12
		hudL.Visible = false
		hudL.Parent = gui
		corner(hudL, 10)

		------------------------------------------------ OYUNCULAR
		local P = {}            -- yalnızca sayı/konum tutar; karakter referansı saklanmaz
		local selA, selB, spec, alertId
		local function byId(id) return id and Players:GetPlayerByUserId(id) end
		local function rec(p)
			local r = P[p.UserId]
			if not r then
				r = {first = os.time(), moved = os.clock(), dist = 0, jumps = 0, deaths = 0, hist = {}}
				P[p.UserId] = r
			end
			return r
		end
		local function partOf(p)
			local c = p and p.Character
			local r = c and c:IsDescendantOf(workspace) and c:FindFirstChild("HumanoidRootPart")
			return r or nil, c and c:FindFirstChildOfClass("Humanoid")
		end
		local function others()
			local l = {}
			for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then l[#l + 1] = p end end
			table.sort(l, function(a, b) return a.Name:lower() < b.Name:lower() end)
			return l
		end
		local function nextPl(id)
			local l = others()
			if #l == 0 then toast("Başka oyuncu yok") return id end
			local i = 0
			for k, p in ipairs(l) do if p.UserId == id then i = k end end
			return l[(i % #l) + 1].UserId
		end
		local function nm(id)
			local p = byId(id)
			return p and (p.DisplayName .. " (@" .. p.Name .. ")") or "seçilmedi"
		end
		local function status(p)
			local r = partOf(p)
			if not r then return "karakter yüklü değil" end
			local idle = os.clock() - rec(p).moved
			return idle < 3 and "hareket ediyor" or ("%d sn'dir duruyor"):format(math.floor(idle))
		end
		local function dist(p)
			local r, me = partOf(p), root()
			return (r and me) and math.floor((r.Position - me.Position).Magnitude) or nil
		end
		local function profile(id)
			local p = byId(id)
			if not p then return "Oyuncu seç" end
			local r, h = partOf(p)
			local e = rec(p)
			local d = dist(p)
			local tool = p.Character and p.Character:FindFirstChildOfClass("Tool")
			return table.concat({
				p.DisplayName .. " (@" .. p.Name .. ")",
				"ID: " .. p.UserId .. " · hesap yaşı: " .. p.AccountAge .. " gün",
				"Takım: " .. (p.Team and p.Team.Name or "yok"),
				"Aktiflik: " .. status(p),
				"Mesafe: " .. (d and (d .. " stud") or "?"),
				h and ("Can: %.0f · Hız: %.0f"):format(h.Health, r and r.AssemblyLinearVelocity.Magnitude or 0) or "Can: ?",
				"Elinde: " .. (tool and tool.Name or "yok"),
				("İzlenen süre: %d dk · yol: %d · zıplama: %d · ölüm: %d"):format(math.floor((os.time() - e.first) / 60), math.floor(e.dist), e.jumps, e.deaths),
			}, "\n")
		end
		local function histText(id)
			local p = byId(id)
			if not p then return "Oyuncu seç" end
			local L = {p.DisplayName .. " geçmiş konumlar (yeni üstte):"}
			local h = rec(p).hist
			for i = #h, math.max(1, #h - 29), -1 do L[#L + 1] = h[i] end
			return table.concat(L, "\n")
		end
		local function compare()
			local a, b = byId(selA), byId(selB)
			if not a or not b then return "İki oyuncu seç (A ve B)" end
			local ea, eb = rec(a), rec(b)
			local function row(t, x, y) return ("%s:  %s  |  %s"):format(t, tostring(x), tostring(y)) end
			local ra, rb = partOf(a), partOf(b)
			return table.concat({
				row("Oyuncu", a.DisplayName, b.DisplayName),
				row("Hesap yaşı", a.AccountAge, b.AccountAge),
				row("Mesafe", dist(a) or "?", dist(b) or "?"),
				row("Alınan yol", math.floor(ea.dist), math.floor(eb.dist)),
				row("Zıplama", ea.jumps, eb.jumps),
				row("Ölüm", ea.deaths, eb.deaths),
				row("Aktiflik", status(a), status(b)),
				"Aralarındaki mesafe: " .. ((ra and rb) and math.floor((ra.Position - rb.Position).Magnitude) or "?"),
			}, "\n")
		end
		local function stopSpec()
			spec = nil
			local h, c = hum(), cam()
			if h and c then c.CameraSubject = h end
		end
		local function toggleSpec()
			if spec then stopSpec() return end
			local _, h = partOf(byId(selA))
			if not h then toast("Seçili oyuncu yüklü değil") return end
			spec = selA
			cam().CameraSubject = h
		end
		-- favori grupları
		X.groups = type(X.groups) == "table" and X.groups or {}
		local GN = {"Favori", "Arkadaş", "İzleme", "Dikkat"}
		local gi = 1
		local function grp() X.groups[GN[gi]] = X.groups[GN[gi]] or {} return X.groups[GN[gi]] end
		local function groupText()
			local L = {}
			for _, g in ipairs(GN) do
				L[#L + 1] = "[" .. g .. "]"
				local any
				for id, name in pairs(X.groups[g] or {}) do
					local on = byId(tonumber(id))
					L[#L + 1] = "  " .. name .. (on and " · sunucuda" or " · yok")
					any = true
				end
				if not any then L[#L + 1] = "  (boş)" end
			end
			return table.concat(L, "\n")
		end
		bind(Players.PlayerAdded, function(p)
			local g = X.groups["İzleme"]
			if g and g[tostring(p.UserId)] then toast("İzleme listesinden biri girdi: " .. p.DisplayName) end
		end)

		-- oyuncu kartı: avatar resmi (karaktere dokunmaz)
		H.picBoxes = {}
		local pics = {}
		local function picMaker(body, _, ri)
			local img = Instance.new("ImageLabel")
			img.Size = UDim2.new(1, -4, 0, 150)
			img.BackgroundTransparency = 1
			img.ScaleType = Enum.ScaleType.Fit
			img.LayoutOrder = ri
			img.Parent = body
			pics[#pics + 1] = img
			local dummy = Instance.new("TextLabel")
			return nil, dummy
		end
		local function setPics()
			for _, img in ipairs(pics) do
				img.Image = selA and ("rbxthumb://type=Avatar&id=" .. selA .. "&w=420&h=420") or ""
			end
		end

		H.plpBoxes, H.phBoxes, H.grpBoxes, H.cmpBoxes, H.mvBoxes, H.ncBoxes, H.ssBoxes = {}, {}, {}, {}, {}, {}, {}
		local function refreshPl() setPics() kick(H.plpBoxes) kick(H.phBoxes) kick(H.cmpBoxes) end

		local acc, posAcc = 0, 0
		task.spawn(function()
			while alive do
				task.wait(0.5)
				local ok, err = pcall(function()
					acc += 1
					local r, h = root(), hum()
					if h then hook(h) end
					if r and acc % 4 == 0 then
						B.moveHist[#B.moveHist + 1] = {t = os.clock(), p = r.Position}
						if #B.moveHist > 90 then table.remove(B.moveHist, 1) end
					end
					if (tonumber(X.jump) or 0) > 0 and h and h.JumpPower ~= X.jump then applyJump() end
					hudL.Visible = X.hud == true
					if hudL.Visible and r and h then
						local v = r.AssemblyLinearVelocity
						hudL.Text = ("Hız %.0f · %s\n%.0f, %.0f, %.0f\n%s · zıplama %d"):format(v.Magnitude, compass(Vector3.new(v.X, 0, v.Z)), r.Position.X, r.Position.Y, r.Position.Z, h:GetState().Name, B.jumps)
					end
					posAcc += 1
					for _, p in ipairs(Players:GetPlayers()) do
						if p ~= lp then
							local e = rec(p)
							local pr, ph = partOf(p)
							if pr then
								local pos = pr.Position
								if e.pos then
									local d = (pos - e.pos).Magnitude
									if d > 1 and d < 100 then e.dist += d e.moved = os.clock() end
									if d > 5 and alertId == p.UserId and os.clock() - (e.al or 0) > 8 then
										e.al = os.clock()
										toast(p.DisplayName .. " hareket etti")
									end
								end
								e.pos = pos
								local up = pr.AssemblyLinearVelocity.Y > 25
								if up and not e.up then e.jumps += 1 end
								e.up = up
								if posAcc % 20 == 0 then
									e.hist[#e.hist + 1] = ("%s  %.0f, %.0f, %.0f"):format(os.date("%H:%M:%S"), pos.X, pos.Y, pos.Z)
									if #e.hist > 100 then table.remove(e.hist, 1) end
								end
							else
								e.pos = nil
							end
							if ph then
								local dead = ph.Health <= 0
								if dead and not e.dead then e.deaths += 1 end
								e.dead = dead
							end
						end
					end
					if spec then
						local _, sh = partOf(byId(spec))
						if sh then cam().CameraSubject = sh else stopSpec() end
					end
					if acc % 4 == 0 then kick(H.mvBoxes) kick(H.plpBoxes) kick(H.ssBoxes) end
				end)
				if not ok and not H.v400err then H.v400err = true warn("[AdminMenu] v400: " .. tostring(err)) end
			end
		end)

		------------------------------------------------ MENÜ
		local notes = {}
		local oldHook = toastHook
		toastHook = function(msg, src)
			notes[#notes + 1] = os.date("%H:%M:%S") .. "  " .. tostring(msg)
			if #notes > 80 then table.remove(notes, 1) end
			return oldHook(msg, src)
		end
		local function notesText()
			local L = {}
			for i = #notes, math.max(1, #notes - 29), -1 do L[#L + 1] = notes[i] end
			return #L > 0 and table.concat(L, "\n") or "Bildirim yok"
		end
		local started = os.time()
		local function sessionText()
			return table.concat({
				"Oturum süresi: " .. math.floor((os.time() - started) / 60) .. " dk",
				"Oyun: " .. game.PlaceId,
				"Sunucu: " .. tostring(game.JobId):sub(1, 18),
				"Oyuncu: " .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers,
				"Menü sürümü: " .. H.VER,
				"Yüklenemeyen bölüm: " .. #H.fails,
			}, "\n")
		end
		local function place() if H.place2 then H.place2() end save() end
		local function step(key, delta, lo, hi, def)
			X[key] = math.clamp((tonumber(X[key]) or def) + delta, lo, hi)
			place()
		end
		local function alpha(d)
			UI.bdt = math.clamp((UI.bdt or 0.12) + d, 0, 0.9)
			if H.bd2 then H.bd2.BackgroundTransparency = UI.bdt end
			save()
			toast("Arka plan saydamlığı %" .. math.floor(UI.bdt * 100))
		end
		local function perf(on)
			if on then
				X.prev = {noanim = UI.noanim == true, bgmode = UI.bgmode or 0}
				UI.noanim, UI.bgmode, X.noaurora = true, 0, true
			elseif X.prev then
				UI.noanim, UI.bgmode, X.noaurora = X.prev.noanim, X.prev.bgmode, nil
				X.prev = nil
			end
			H.bgApply()
			save()
		end

		------------------------------------------------ SAYFALAR
		local animList = {"Yok", "Ninja", "Zombi", "Robot", "Havada", "Havali"}
		local animId = ""
		local KB = {{"fly", "Fly"}, {"noclip", "Noclip"}, {"speed", "Hız"}, {"infjump", "Sonsuz Zıplama"}, {"esp", "ESP"}, {"freecam", "Serbest Kamera"}}
		local kbi = 1
		table.insert(H.TOOLS2, {page = "Hareketler", cards = {
			{title = "Hareket", rows = {
				{"btn", function() return "Zıplama gücü: " .. ((tonumber(X.jump) or 0) > 0 and X.jump or "oyunun") end, function()
					local l = {0, 50, 70, 90, 120, 160}
					local i = table.find(l, X.jump or 0) or 1
					X.jump = l[(i % #l) + 1]
					applyJump() save()
					return "Zıplama gücü: " .. (X.jump > 0 and X.jump or "oyunun")
				end},
				tg("Havada kontrol", "air"),
				tg("İniş dengeleyici", "stab"),
				tg("Güvenli iniş", "safeland"),
				tg("Anti-Launch", "antilaunch"),
				tg("Ekran göstergesi", "hud"),
				{"btn", "10 sn önceki yerime", function() goHist(10) end},
				{"btn", "30 sn önceki yerime", function() goHist(30) end},
				{"btn", "Hareketleri Sıfırla", reset},
			}},
			{title = "Kamera ve Animasyon", rows = {
				tg("Kamera takibi", "camfollow"),
				{"btn", function() return "Kamera uzaklığı: " .. ((tonumber(X.camd) or 0) > 0 and X.camd or "serbest") end, function()
					local l = {0, 10, 20, 30, 50, 80}
					local i = table.find(l, X.camd or 0) or 1
					X.camd = l[(i % #l) + 1]
					applyZoom() save()
					return "Kamera uzaklığı: " .. (X.camd > 0 and X.camd or "serbest")
				end},
				cyc("Yürüyüş", "anim", animList, function() applyAnim() end),
				{"box", "Animasyon ID (ön izleme)", function() return animId end, function(t) animId = t end},
				{"btn", "Animasyonu Ön İzle", function() preview(animId) end},
				{"btn", function() return "Tuş atanacak: " .. KB[kbi][2] end, function() kbi = (kbi % #KB) + 1 return "Tuş atanacak: " .. KB[kbi][2] end},
				{"btn", "Klavye Tuşu Ata (PC)", function()
					H.BIND.pending = KB[kbi][1]
					toast("Şimdi bir tuşa bas (Esc: kaldır)")
				end},
			}},
			{title = "Profil ve Durum", rows = {
				{"btn", "Hazır: Normal", function() loadSet(PRESETS.Normal) toast("Normal") end},
				{"btn", "Hazır: Parkur", function() loadSet(PRESETS.Parkur) toast("Parkur") end},
				{"btn", "Hazır: Güvenli", function() loadSet(PRESETS["Güvenli"]) toast("Güvenli") end},
				{"btn", "Hazır: Geniş Kamera", function() loadSet(PRESETS["Geniş Kamera"]) toast("Geniş kamera") end},
				{"btn", function() return "Profil yuvası: " .. slot end, function() slot = slot % 3 + 1 return "Profil yuvası: " .. slot end},
				{"btn", "Profili Kaydet", function()
					local set = {}
					for _, k in ipairs(MOVEKEYS) do set[k] = X[k] end
					X.profiles["p" .. slot] = set save() toast("Profil " .. slot .. " kaydedildi")
				end},
				{"btn", "Profili Yükle", function()
					local set = X.profiles["p" .. slot]
					if set then loadSet(set) toast("Profil " .. slot .. " yüklendi") else toast("Bu yuva boş") end
				end},
				{"report", "Karakter durumu", infoText, H.mvBoxes},
			}},
		}})
		table.insert(H.TOOLS2, {page = "Oyuncular+", cards = {
			{title = "Seç", rows = {
				{"box", "Oyuncu bul (ad yaz)", function() return "" end, function(t)
					t = t:lower()
					if t == "" then return end
					for _, p in ipairs(others()) do
						if p.Name:lower():find(t, 1, true) or p.DisplayName:lower():find(t, 1, true) then
							selA = p.UserId refreshPl() toast("Seçildi: " .. p.DisplayName) return
						end
					end
					toast("Bulunamadı")
				end},
				{"btn", function() return "A: " .. nm(selA) end, function() selA = nextPl(selA) refreshPl() return "A: " .. nm(selA) end},
				{"report", "Avatar", function() return "" end, H.picBoxes, picMaker},
				{"btn", function() return spec and "İzlemeyi Bırak" or "Seçileni İzle" end, function() toggleSpec() end},
				{"btn", function() return "Hareket uyarısı: " .. onoff(alertId ~= nil and alertId == selA) end, function()
					if alertId == selA then alertId = nil else alertId = selA end
					return "Hareket uyarısı: " .. onoff(alertId ~= nil and alertId == selA)
				end},
				{"btn", "Nota Ekle", function()
					local p = byId(selA)
					if p and H.notePanel then H.notePanel(p.Name) else toast("Oyuncu seç") end
				end},
			}},
			{title = "Profil ve İstatistik", w = 1.5, rows = {
				{"report", "Profil", function() return profile(selA) end, H.plpBoxes},
				{"report", "Geçmiş", function() return histText(selA) end, H.phBoxes},
			}},
			{title = "Karşılaştır", rows = {
				{"btn", function() return "B: " .. nm(selB) end, function() selB = nextPl(selB) kick(H.cmpBoxes) return "B: " .. nm(selB) end},
				{"report", "Karşılaştırma", compare, H.cmpBoxes},
			}},
			{title = "Favori Grupları", rows = {
				{"btn", function() return "Grup: " .. GN[gi] end, function() gi = gi % #GN + 1 return "Grup: " .. GN[gi] end},
				{"btn", "Seçileni Gruba Ekle", function()
					local p = byId(selA)
					if not p then toast("Oyuncu seç") return end
					grp()[tostring(p.UserId)] = p.DisplayName .. " (@" .. p.Name .. ")"
					save() kick(H.grpBoxes)
				end},
				{"btn", "Seçileni Gruptan Çıkar", function() if selA then grp()[tostring(selA)] = nil save() kick(H.grpBoxes) end end},
				{"report", "Gruplar", groupText, H.grpBoxes},
			}},
		}})
		table.insert(H.TOOLS2, {page = "Menü", cards = {
			{title = "Boyut ve Konum", rows = {
				{"btn", "Büyüt", function() step("msc", 0.05, 0.6, 1.2, 1) end},
				{"btn", "Küçült", function() step("msc", -0.05, 0.6, 1.2, 1) end},
				{"btn", "Kompakt (küçük ekran)", function() X.msc = 0.8 X.mox, X.moy = 0, 0 place() end},
				{"btn", "Sola", function() step("mox", -20, -300, 300, 0) end},
				{"btn", "Sağa", function() step("mox", 20, -300, 300, 0) end},
				{"btn", "Yukarı", function() step("moy", -20, -200, 200, 0) end},
				{"btn", "Aşağı", function() step("moy", 20, -200, 200, 0) end},
				{"btn", "Boyut/Konum Sıfırla", function() X.msc, X.mox, X.moy = nil, nil, nil place() end},
			}},
			{title = "Görünüm", rows = {
				{"btn", "Daha Saydam", function() alpha(0.1) end},
				{"btn", "Daha Koyu", function() alpha(-0.1) end},
				tg("Canlı ışıklar kapalı", "noaurora"),
				tg("Performans modu", "perf", perf),
				{"btn", "Açılışı Önizle", function() H.splashShow(true) end},
			}},
			{title = "Bildirim Merkezi", w = 1.4, rows = {
				{"report", "Son bildirimler", notesText, H.ncBoxes},
				{"btn", "Yenile", function() kick(H.ncBoxes) end},
				{"btn", "Temizle", function() table.clear(notes) kick(H.ncBoxes) end},
				{"btn", function() return "Konum: " .. ({"üst orta", "sağ üst", "sağ alt"})[UI.npos or 1] end, function()
					UI.npos = ((UI.npos or 1) % 3) + 1
					if H.toastPlace then H.toastPlace() end
					save()
					toast("Bildirim konumu değişti")
					return "Konum: " .. ({"üst orta", "sağ üst", "sağ alt"})[UI.npos]
				end},
				{"btn", "Deneme bildirimi", function() H.nextIcon = lp.UserId toast("Örnek oyuncu oyuna girdi: Örnek Oyun") end},
			}},
			{title = "Oturum", rows = {
				{"report", "Oturum bilgisi", sessionText, H.ssBoxes},
				{"btn", "Sunucu ID Kopyala", function()
					if typeof(setclipboard) == "function" then setclipboard(tostring(game.JobId)) toast("Kopyalandı") else toast("Pano yok") end
				end},
			}},
		}})
		applyJump()
		if (tonumber(X.camd) or 0) > 0 then applyZoom() end
		if X.anim and X.anim ~= "Yok" then task.delay(1, applyAnim) end
	end)

	-- v4.0: büyük mesaj arşivi (diske yazar, belleği doldurmaz; en fazla ~1.000.000 mesaj)
	H.safe("v401", function()
		local kick = H.kick
		local PER, MAXP = 5000, 200
		local IDX = "AdminMenu_arsiv_idx.txt"
		local can = typeof(appendfile) == "function" and typeof(readfile) == "function" and typeof(writefile) == "function" and typeof(isfile) == "function"
		local function fname(n) return "AdminMenu_arsiv_" .. n .. ".txt" end
		local first, last, cnt = 1, 1, 0
		local buf = {}
		if can then
			pcall(function()
				if isfile(IDX) then
					local a, b = readfile(IDX):match("(%d+),(%d+)")
					if a then first, last = tonumber(a), tonumber(b) end
				end
				if isfile(fname(last)) then
					local _, n = readfile(fname(last)):gsub("\n", "")
					cnt = n
				end
			end)
		end
		local function flush()
			if not can or #buf == 0 then return end
			local ok = pcall(function()
				local i = 1
				while i <= #buf do
					if cnt >= PER then last += 1 cnt = 0 if isfile(fname(last)) then writefile(fname(last), "") end end
					local n = math.min(PER - cnt, #buf - i + 1)
					local chunk = table.concat(buf, "\n", i, i + n - 1) .. "\n"
					if isfile(fname(last)) then appendfile(fname(last), chunk) else writefile(fname(last), chunk) end
					cnt += n
					i += n
				end
				while last - first + 1 > MAXP do
					if typeof(delfile) == "function" and isfile(fname(first)) then delfile(fname(first)) end
					first += 1
				end
				writefile(IDX, first .. "," .. last)
			end)
			if ok then table.clear(buf) end
		end
		local oldKeep = H.keep
		if oldKeep then
			H.keep = function(name, text, tag, uid)
				local before = H.saved and H.saved[#H.saved]
				oldKeep(name, text, tag, uid)
				local e = H.saved and H.saved[#H.saved]
				if can and not H.test and e and e ~= before then
					buf[#buf + 1] = os.date("%Y-%m-%d %H:%M:%S", e.t) .. "\t" .. (e.n:gsub("[\t\n\r]", " ")) .. "\t" .. (e.m:gsub("[\t\n\r]", " "))
					if #buf > 5000 then table.remove(buf, 1) end
				end
			end
		end
		task.spawn(function()
			while alive do task.wait(6) flush() end
		end)
		gui.Destroying:Connect(function() flush() end)

		H.arsBoxes = {}
		local page, part, query, results = 1, nil, "", nil
		local searching = false
		local function lines(n)
			local out = {}
			pcall(function()
				if isfile(fname(n)) then
					for l in readfile(fname(n)):gmatch("[^\n]+") do out[#out + 1] = l end
				end
			end)
			return out
		end
		local function pretty(l)
			local t, n, m = l:match("^([^\t]*)\t([^\t]*)\t(.*)$")
			if not t then return l end
			return ("%s · %s\n   %s"):format(t:sub(6), n, m)
		end
		local function text()
			if not can then return "Bu executor dosyaya ekleme (appendfile) desteklemiyor; arşiv çalışmıyor." end
			local L = {}
			if results then
				L[1] = ("Arama \"%s\": %d sonuç%s"):format(query, #results, searching and " (aranıyor...)" or "")
				for i = (page - 1) * 40 + 1, math.min(page * 40, #results) do L[#L + 1] = pretty(results[i]) end
				L[#L + 1] = ("Sayfa %d/%d"):format(page, math.max(1, math.ceil(#results / 40)))
			else
				part = math.clamp(part or last, first, last)
				local all = lines(part)
				local pages = math.max(1, math.ceil(#all / 40))
				page = math.clamp(page, 1, pages)
				L[1] = ("Toplam yaklaşık %d mesaj · bölüm %d/%d · sayfa %d/%d (yeni üstte)"):format((last - first) * PER + cnt, part - first + 1, last - first + 1, page, pages)
				for i = #all - (page - 1) * 40, math.max(1, #all - page * 40 + 1), -1 do
					if all[i] then L[#L + 1] = pretty(all[i]) end
				end
			end
			return table.concat(L, "\n")
		end
		local function search(q)
			if searching then return end
			query, page = q, 1
			if q == "" then results = nil kick(H.arsBoxes) return end
			results, searching = {}, true
			task.spawn(function()
				pcall(function()
					flush()
					local low = q:lower()
					for n = last, first, -1 do
						local all = lines(n)
						for i = #all, 1, -1 do
							if all[i]:lower():find(low, 1, true) then results[#results + 1] = all[i] end
							if #results >= 400 then return end
						end
						task.wait()
						if not alive then return end
					end
				end)
				searching = false
				kick(H.arsBoxes)
			end)
		end
		local function go(d) page = math.max(1, page + d) kick(H.arsBoxes) end
		table.insert(H.TOOLS2, {page = "Büyük Arşiv", cards = {
			{title = "Gez", rows = {
				{"box", "Ara (ad veya kelime)", function() return query end, search},
				{"btn", "Sonraki Sayfa", function() go(1) end},
				{"btn", "Önceki Sayfa", function() go(-1) end},
				{"btn", "Daha Eski Bölüm", function() part = (part or last) - 1 page = 1 results = nil kick(H.arsBoxes) end},
				{"btn", "Daha Yeni Bölüm", function() part = (part or last) + 1 page = 1 results = nil kick(H.arsBoxes) end},
				{"btn", "Yenile", function() flush() results = nil part, page = nil, 1 kick(H.arsBoxes) end},
				{"btn", "Ekrandakini Kopyala", function()
					if typeof(setclipboard) == "function" then setclipboard(text()) toast("Kopyalandı") else toast("Pano yok") end
				end},
			}},
			{title = "Ön İzleme", w = 2.4, rows = {
				{"report", "Arşiv ön izleme", text, H.arsBoxes},
				{"btn", "Büyük Aç", function() H.viewer("Büyük Arşiv", text()) end},
			}},
		}})
	end)

	-- v5.0: ortak yardımcılar
	H.safe("v500", function()
		if type(UI.hx) ~= "table" then UI.hx = {} end
		local V = {X = UI.hx, boxes = {}, tick = {}}
		H.v5 = V
		local X = V.X
		function V.save() dirty = true end
		function V.tbl(k) if type(X[k]) ~= "table" then X[k] = {} end return X[k] end
		function V.onoff(v) return v and "AÇIK" or "kapalı" end
		function V.tg(title, key, apply)
			local function t() return title .. ": " .. V.onoff(X[key]) end
			return {"btn", t, function() X[key] = not X[key] V.save() if apply then apply(X[key]) end return t() end}
		end
		function V.cyc(title, key, list, apply)
			local function t() return title .. ": " .. tostring(X[key] == nil and list[1] or X[key]) end
			return {"btn", t, function()
				local cur = X[key] == nil and list[1] or X[key]
				local i = table.find(list, cur) or 1
				X[key] = list[(i % #list) + 1]
				V.save()
				if apply then apply(X[key]) end
				return t()
			end}
		end
		function V.act(title, fn) return {"btn", title, function() fn() V.refresh() end} end
		function V.box(title, get, set) return {"box", title, get, set} end
		function V.rep(title, fn)
			local bx = {}
			V.boxes[#V.boxes + 1] = bx
			return {"report", title, fn, bx, h = 150}
		end
		function V.refresh()
			for _, bx in ipairs(V.boxes) do if #bx > 0 then H.kick(bx) end end
		end
		function V.page(name, cards) table.insert(H.TOOLS2, {page = name, cards = cards}) end
		function V.every(sec, fn) V.tick[#V.tick + 1] = {sec, 0, fn} end
		function V.copy(t)
			if typeof(setclipboard) == "function" and pcall(setclipboard, t) then toast("Kopyalandı") else H.viewer("Metin", t) end
		end
		function V.sound(id, vol)
			local s = Instance.new("Sound")
			s.SoundId = tostring(id):find("rbx") and tostring(id) or ("rbxassetid://" .. tostring(id))
			s.Volume = vol or 0.6
			s.Parent = game:GetService("SoundService")
			s:Play()
			task.delay(6, function() s:Destroy() end)
		end
		function V.confirm(text, yes, fn)
			local old = gui:FindFirstChild("_AM_Confirm")
			if old then old:Destroy() end
			local f = Instance.new("Frame")
			f.Name, f.AnchorPoint, f.Position = "_AM_Confirm", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.45)
			f.Size, f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = UDim2.fromOffset(280, 150), COL.bg, 0, 60
			f.Parent = gui
			corner(f, 12)
			local function mk(cls, x, y, w, h, t, col)
				local o = Instance.new(cls)
				o.Position, o.Size, o.Text, o.TextColor3 = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), t, Color3.new(1, 1, 1)
				o.Font, o.TextSize, o.TextWrapped, o.ZIndex = Enum.Font.GothamMedium, 13, true, 61
				o.BorderSizePixel = 0
				if col then o.BackgroundColor3 = col corner(o, 8) else o.BackgroundTransparency = 1 end
				o.Parent = f
				return o
			end
			mk("TextLabel", 12, 8, 256, 90, text)
			bind(mk("TextButton", 12, 104, 122, 34, yes, COL.on).Activated, function() f:Destroy() pcall(fn) end)
			bind(mk("TextButton", 146, 104, 122, 34, "Vazgeç", COL.off).Activated, function() f:Destroy() end)
		end
		task.spawn(function()
			while alive do
				task.wait(1)
				local now = os.clock()
				for _, t in ipairs(V.tick) do
					if now - t[2] >= t[1] then
						t[2] = now
						local ok, err = pcall(t[3])
						if not ok and not V.err then V.err = tostring(err) warn("[AdminMenu] v5: " .. V.err) end
					end
				end
			end
		end)
	end)

	-- v5.0: arkadaşlar (1-6, 25-31, 90)
	H.safe("v501", function()
		local V = H.v5
		local X = V.X
		local selId, lastList, awayShown = nil, {}, false
		local function all()
			local map, out = {}, {}
			for _, f in ipairs(H.friends.list) do map[f.VisitorId] = true out[#out + 1] = {id = f.VisitorId, name = tostring(f.DisplayName or f.UserName), f = f} end
			for k, v in pairs(V.tbl("seen")) do
				local id = tonumber(k)
				if id and not map[id] then out[#out + 1] = {id = id, name = v.name} end
			end
			return out
		end
		local function nick(id, name) return V.tbl("nick")[tostring(id)] or name end
		local function cur()
			for _, e in ipairs(all()) do if e.id == selId then return e end end
		end
		local function selName() local e = cur() return e and nick(e.id, e.name) or "seçili değil" end
		local function ingame(f) return f and f.PlaceId and f.PlaceId ~= 0 end
		local function join(f)
			if not (f and f.PlaceId and f.GameId) then toast("Bu arkadaşa katılım kapalı") return end
			local ok = pcall(function() TS:TeleportToPlaceInstance(f.PlaceId, f.GameId, lp) end)
			toast(ok and "Sunucusuna gidiliyor…" or "Işınlanma başarısız")
		end
		function H.friendAction(f)
			return function()
				selId = f.VisitorId
				V.confirm(tostring(f.DisplayName or f.UserName) .. "\n" .. H.gameLabel(f), "Katıl", function() join(f) end)
			end
		end
		local function hist(id, name, what)
			local l = V.tbl("fhist")
			l[#l + 1] = {os.time(), id, name, what}
			while #l > 200 do table.remove(l, 1) end
		end
		local paired = {}
		local prevGame = {}
		V.every(5, function()
			local list = H.friends.list
			if #list == 0 then return end
			local byPlace = {}
			for _, f in ipairs(list) do
				local id, name = f.VisitorId, tostring(f.DisplayName or f.UserName)
				local g = ingame(f) and H.gameLabel(f) or nil
				local seen = V.tbl("seen")[tostring(id)]
				if not awayShown and seen and seen.pid ~= (g and f.PlaceId or nil) then lastList[#lastList + 1] = nick(id, name) .. ": " .. (seen.game or "çevrimiçi") .. " -> " .. (g or "çevrimiçi") end
				V.tbl("seen")[tostring(id)] = {name = name, t = os.time(), game = g, pid = g and f.PlaceId or nil}
				if g and prevGame[id] ~= f.PlaceId then
					if awayShown then hist(id, name, g) end
					local bid = V.tbl("bellid")[tostring(id)]
					if bid then V.sound(bid) end
				end
				prevGame[id] = ingame(f) and f.PlaceId or nil
				if g then byPlace[f.PlaceId] = byPlace[f.PlaceId] or {} table.insert(byPlace[f.PlaceId], nick(id, name)) end
				-- saatlik etkinlik örneği
				local act = V.tbl("act")
				local k = os.date("%Y%m%d") .. ":" .. id
				act[k] = act[k] or {}
				act[k][os.date("%H")] = true
			end
			for k in pairs(V.tbl("act")) do if not k:find("^" .. os.date("%Y%m%d")) then X.act[k] = nil end end
			if X.pair then
				for pid, names in pairs(byPlace) do
					if #names >= 2 then
						table.sort(names)
						local key = pid .. table.concat(names, ",")
						if not paired[key] then paired[key] = true toast(names[1] .. " ve " .. names[2] .. " aynı oyunda") end
					end
				end
			end
			if not awayShown then
				awayShown = true
				if X.away and #lastList > 0 then toast("Sen yokken: " .. #lastList .. " arkadaşın durumu değişti (Arkadaş+)") end
			end
			V.save()
		end)
		-- arkadaşlar için ayrı renk (menünün kendi klasöründe, karaktere dokunmaz)
		local marks = {}
		V.every(2, function()
			local friends = {}
			if X.fcolor then
				for _, e in ipairs(all()) do
					local p = Players:GetPlayerByUserId(e.id)
					if p and p.Character then friends[p] = p.Character end
				end
			end
			for p, h in pairs(marks) do if not friends[p] or not h.Parent then h:Destroy() marks[p] = nil end end
			for p, c in pairs(friends) do
				local h = marks[p]
				if not h then
					h = Instance.new("Highlight")
					h.FillColor, h.OutlineColor, h.FillTransparency = Color3.fromRGB(80, 220, 120), Color3.new(1, 1, 1), 0.7
					h.Parent = H.fx()
					marks[p] = h
				end
				h.Adornee = c
			end
		end)
		local function fmtAgo(t)
			local s = os.time() - t
			if s < 90 then return "şimdi" end
			if s < 3600 then return math.floor(s / 60) .. " dk önce" end
			if s < 86400 then return math.floor(s / 3600) .. " sa önce" end
			return math.floor(s / 86400) .. " gün önce"
		end
		local function info()
			local e = cur()
			if not e then return "Önce arkadaş seç" end
			local k = tostring(e.id)
			local s = V.tbl("seen")[k]
			local hours = {}
			local a = V.tbl("act")[os.date("%Y%m%d") .. ":" .. e.id] or {}
			for i = 0, 23 do hours[#hours + 1] = a[("%02d"):format(i)] and "|" or "." end
			return table.concat({
				nick(e.id, e.name) .. " (ID " .. k .. ")",
				"Durum: " .. (e.f and (ingame(e.f) and H.gameLabel(e.f) or "çevrimiçi") or "görünmüyor"),
				"Son görülme: " .. (s and fmtAgo(s.t) or "?"),
				"Bugün 00-23: " .. table.concat(hours),
				"(| = o saatte menü onu çevrimiçi gördü)",
				"Bildirim: " .. (V.tbl("mute")[k] and "sessiz" or "açık"),
				"Özel zil: " .. (V.tbl("bellid")[k] or "yok"),
			}, "\n")
		end
		local function histText()
			local L = {}
			local l = V.tbl("fhist")
			for i = #l, math.max(1, #l - 39), -1 do L[#L + 1] = os.date("%d.%m %H:%M", l[i][1]) .. "  " .. nick(l[i][2], l[i][3]) .. ": " .. l[i][4] end
			return #L > 0 and table.concat(L, "\n") or "Henüz kayıt yok"
		end
		local function topText()
			local c, arr = {}, {}
			for _, h in ipairs(V.tbl("fhist")) do c[h[4]] = (c[h[4]] or 0) + 1 end
			for g, n in pairs(c) do arr[#arr + 1] = {g, n} end
			table.sort(arr, function(a, b) return a[2] > b[2] end)
			local L = {}
			for i = 1, math.min(10, #arr) do L[#L + 1] = i .. ". " .. arr[i][1] .. " (" .. arr[i][2] .. " giriş)" end
			return #L > 0 and table.concat(L, "\n") or "Henüz veri yok"
		end
		local function groupText()
			local g, L = {}, {}
			for _, f in ipairs(H.friends.list) do
				local k = ingame(f) and H.gameLabel(f) or "Oyunda değil"
				g[k] = g[k] or {}
				table.insert(g[k], nick(f.VisitorId, tostring(f.DisplayName or f.UserName)))
			end
			for k, v in pairs(g) do L[#L + 1] = k .. " (" .. #v .. ")\n   " .. table.concat(v, ", ") end
			table.sort(L)
			return #L > 0 and table.concat(L, "\n") or "Çevrimiçi arkadaş yok"
		end
		local nickTxt, bellTxt = "", ""
		V.page("Arkadaş+", {
			{title = "Seç ve Katıl", rows = {
				{"btn", function() return "Arkadaş: " .. selName() end, function()
					local l = all()
					if #l == 0 then toast("Liste boş") return end
					local i = 0
					for k, e in ipairs(l) do if e.id == selId then i = k end end
					selId = l[(i % #l) + 1].id
					V.refresh()
					return "Arkadaş: " .. selName()
				end},
				V.act("Sunucusuna Katıl", function() local e = cur() join(e and e.f) end),
				V.act("Bildirimlerini Sessize Al / Aç", function()
					local e = cur()
					if not e then toast("Arkadaş seç") return end
					local m, k = V.tbl("mute"), tostring(e.id)
					m[k] = (not m[k]) and e.name or nil
					V.save()
				end),
				V.box("Takma ad (boş = sil)", function() return nickTxt end, function(t)
					local e = cur()
					if not e then toast("Arkadaş seç") return end
					V.tbl("nick")[tostring(e.id)] = t ~= "" and t:sub(1, 24) or nil
					V.save() V.refresh()
				end),
				V.box("Özel zil: ses ID (boş = sil)", function() return bellTxt end, function(t)
					local e = cur()
					if not e then toast("Arkadaş seç") return end
					local n = t:match("%d+")
					V.tbl("bellid")[tostring(e.id)] = n
					if n then V.sound(n) end
					V.save() V.refresh()
				end),
				V.rep("Bilgi", info),
			}},
			{title = "Geçmiş ve Oyunlar", w = 1.4, rows = {
				V.rep("Etkinlik geçmişi", histText),
				V.rep("En çok oynanan", topText),
				V.rep("Oyuna göre grup", groupText),
				V.act("Geçmişi Sil", function() X.fhist = {} V.save() end),
			}},
			{title = "Ayarlar", rows = {
				V.tg("İki arkadaş aynı oyunda uyarısı", "pair"),
				V.tg("Girişte 'sen yokken' özeti", "away"),
				V.rep("Sen yokken", function() return #lastList > 0 and table.concat(lastList, "\n") or "Değişiklik yok" end),
				V.tg("Arkadaşlara yeşil işaret", "fcolor"),
			}},
		})
		V.nick = nick
	end)

	-- v5.0: bildirim süzgeçleri (6-9)
	H.safe("v502", function()
		local V = H.v5
		local X = V.X
		local function quiet()
			if not X.quiet then return false end
			local h, a, b = tonumber(os.date("%H")), X.qa or 23, X.qb or 8
			if a <= b then return h >= a and h < b end
			return h >= a or h < b
		end
		local KINDS = {{"info", "Bilgi"}, {"ok", "Tamam"}, {"warn", "Uyarı"}, {"bad", "Hata"}}
		function H.toastDrop(msg)
			msg = tostring(msg)
			local kind = H.classify and H.classify(msg) or "info"
			if (X.dnd or quiet()) and kind ~= "bad" then return true end
			if X["no_" .. kind] then return true end
			for _, name in pairs(V.tbl("mute")) do if msg:find(name, 1, true) then return true end end
			return false
		end
		local prev = toastHook
		toastHook = function(msg, src)
			msg = tostring(msg)
			if H.toastDrop(msg) then H.nextIcon, H.nextAction = nil, nil return end
			for id, nk in pairs(V.tbl("nick")) do
				local s = V.tbl("seen")[id]
				if s and s.name ~= nk then
					local a, b = msg:find(s.name, 1, true)
					if a then msg = msg:sub(1, a - 1) .. nk .. msg:sub(b + 1) end
				end
			end
			return prev(msg, src)
		end
		local rows = {
			V.tg("Rahatsız etme (yalnız hatalar)", "dnd"),
			V.tg("Sessiz saatler", "quiet"),
			{"btn", function() return "Başlangıç: " .. (X.qa or 23) .. ":00" end, function() X.qa = ((X.qa or 23) + 1) % 24 V.save() return "Başlangıç: " .. X.qa .. ":00" end},
			{"btn", function() return "Bitiş: " .. (X.qb or 8) .. ":00" end, function() X.qb = ((X.qb or 8) + 1) % 24 V.save() return "Bitiş: " .. X.qb .. ":00" end},
		}
		for _, k in ipairs(KINDS) do
			local key = "no_" .. k[1]
			local function t() return k[2] .. " bildirimleri: " .. V.onoff(not X[key]) end
			rows[#rows + 1] = {"btn", t, function() X[key] = not X[key] V.save() return t() end}
		end
		V.page("Kişisel", {{title = "Bildirim Süzgeçleri", rows = rows}})
	end)

	-- v5.0: sohbet (18, 19, 32-34, 58, 91-94)
	H.safe("v503", function()
		local V = H.v5
		local X = V.X
		local links, ffeed, words, nwords = {}, {}, {}, 0
		local quick = V.tbl("quick")
		if #quick == 0 then quick[1], quick[2], quick[3] = "Selam", "Nasılsın?", "Görüşürüz" end
		local qi, newQ, lastSend = 1, "", 0
		local marks = {}
		local function mention(text)
			local low = text:lower()
			return low:find(lp.Name:lower(), 1, true) or low:find(lp.DisplayName:lower(), 1, true)
		end
		local function onMsg(name, text, uid)
			text = tostring(text)
			for w in text:gmatch("%S+") do
				if w:find("^https?://") or w:find("%.gg/") or w:find("^@%w") then
					links[#links + 1] = os.date("%H:%M") .. "  " .. tostring(name) .. ": " .. w
					if #links > 60 then table.remove(links, 1) end
				end
				w = w:lower()
				if #w > 2 then
					if words[w] then words[w] += 1 elseif nwords < 3000 then words[w] = 1 nwords += 1 end
				end
			end
			if uid == lp.UserId then return end
			if X.mention and mention(text) then
				H.bell()
				H.nextIcon = uid
				toast("ADIN GEÇTİ: " .. tostring(name) .. ": " .. text:sub(1, 120))
			end
			local isFriend = V.tbl("seen")[tostring(uid)] ~= nil
			if isFriend then
				ffeed[#ffeed + 1] = os.date("%H:%M") .. "  " .. tostring(name) .. ": " .. text:sub(1, 200)
				if #ffeed > 80 then table.remove(ffeed, 1) end
			end
			local w = X.watchname
			if w and w ~= "" and tostring(name):lower():find(w:lower(), 1, true) then
				V.sound("rbxasset://sounds/electronicpingshort.wav", 1)
				toast(tostring(name) .. " yazdı")
			end
			if X.talkmark then
				local p = Players:GetPlayerByUserId(uid)
				if p and p.Character then
					local h = marks[p]
					if not h or not h.Parent then
						h = Instance.new("Highlight")
						h.FillColor, h.FillTransparency = Color3.fromRGB(255, 220, 60), 0.6
						h.Parent = H.fx()
						marks[p] = h
					end
					h.Adornee = p.Character
					local mine = os.clock()
					h:SetAttribute("t", mine)
					task.delay(4, function() if h:GetAttribute("t") == mine then h:Destroy() end end)
				end
			end
		end
		local oc = H.onChat
		H.onChat = function(name, text, uid)
			pcall(onMsg, name, text, uid)
			if oc then return oc(name, text, uid) end
		end
		local function send(msg)
			if os.clock() - lastSend < 2 then toast("Biraz bekle") return end
			lastSend = os.clock()
			local ok = pcall(function()
				local ch = TextChatService:FindFirstChild("TextChannels")
				local gen = ch and ch:FindFirstChild("RBXGeneral")
				if gen then gen:SendAsync(msg) return end
				game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(msg, "All")
			end)
			if not ok then toast("Bu oyunda mesaj gönderilemedi") end
		end
		local bubble0
		local function bubbles(v)
			local c = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
			if not c then toast("Bu oyunda balon ayarı yok") return end
			bubble0 = bubble0 or c.TextSize
			c.TextSize = v == "normal" and bubble0 or v
		end
		local trIn, trOut, trTo = "", "Yazıyı kutuya gir, sonra Çevir", 1
		local TL = {{"en|tr", "İngilizce > Türkçe"}, {"tr|en", "Türkçe > İngilizce"}}
		local function translate()
			if trIn == "" then toast("Önce yazı gir") return end
			trOut = "Çevriliyor…"
			V.refresh()
			task.spawn(function()
				local ok, res = pcall(function()
					local url = "https://api.mymemory.translated.net/get?q=" .. HttpService:UrlEncode(trIn:sub(1, 400)) .. "&langpair=" .. HttpService:UrlEncode(TL[trTo][1])
					return HttpService:JSONDecode(game:HttpGet(url)).responseData.translatedText
				end)
				trOut = ok and tostring(res) or "Çeviri alınamadı"
				V.refresh()
			end)
		end
		local function statText()
			local arr = {}
			for w, n in pairs(words) do arr[#arr + 1] = {w, n} end
			table.sort(arr, function(a, b) return a[2] > b[2] end)
			local L = {}
			for i = 1, math.min(15, #arr) do L[#L + 1] = i .. ". " .. arr[i][1] .. " (" .. arr[i][2] .. ")" end
			return #L > 0 and table.concat(L, "\n") or "Henüz mesaj yok"
		end
		local function calText()
			local c, order = {}, {}
			for _, e in ipairs(H.saved or {}) do
				local d = os.date("%Y-%m-%d", e.t)
				if not c[d] then c[d] = 0 order[#order + 1] = d end
				c[d] += 1
			end
			table.sort(order, function(a, b) return a > b end)
			local L = {}
			for i = 1, math.min(31, #order) do L[#L + 1] = order[i] .. ": " .. c[order[i]] .. " mesaj" end
			return #L > 0 and table.concat(L, "\n") or "Kayıtlı mesaj yok"
		end
		local dayQ = ""
		local function openDay()
			local L = {}
			for _, e in ipairs(H.saved or {}) do
				if os.date("%Y-%m-%d", e.t) == dayQ then L[#L + 1] = os.date("%H:%M", e.t) .. " " .. e.n .. ": " .. e.m end
				if #L >= 400 then break end
			end
			H.viewer(dayQ, #L > 0 and table.concat(L, "\n") or "O gün kayıt yok")
		end
		local function last(t) local L = {} for i = #t, math.max(1, #t - 29), -1 do L[#L + 1] = t[i] end return #L > 0 and table.concat(L, "\n") or "Boş" end
		V.page("Sohbet+", {
			{title = "Hızlı Mesaj", rows = {
				{"btn", function() return "Seçili: " .. tostring(quick[qi] or "-") end, function() qi = qi % math.max(1, #quick) + 1 return "Seçili: " .. tostring(quick[qi]) end},
				V.act("Gönder", function() if quick[qi] then send(quick[qi]) end end),
				V.box("Yeni hazır mesaj", function() return newQ end, function(t) if t ~= "" and #quick < 20 then quick[#quick + 1] = t:sub(1, 150) qi = #quick V.save() V.refresh() end end),
				V.act("Seçiliyi Sil", function() if #quick > 1 then table.remove(quick, qi) qi = 1 V.save() end end),
			}},
			{title = "Uyarılar", rows = {
				V.tg("Adım geçince uyar", "mention"),
				V.tg("Yazanı sarı işaretle", "talkmark"),
				V.box("Bu kişi yazınca ses çal (ad)", function() return X.watchname or "" end, function(t) X.watchname = t V.save() end),
				V.cyc("Balon yazı boyutu", "bubble", {"normal", 20, 26, 32}, bubbles),
			}},
			{title = "Çeviri (internete gönderir)", rows = {
				V.box("Çevrilecek yazı", function() return trIn end, function(t) trIn = t end),
				{"btn", function() return TL[trTo][2] end, function() trTo = 3 - trTo return TL[trTo][2] end},
				V.act("Çevir", translate),
				V.rep("Sonuç", function() return trOut end),
				V.act("Sonucu Kopyala", function() V.copy(trOut) end),
			}},
			{title = "Arkadaşlar ve Linkler", w = 1.4, rows = {
				V.rep("Yalnız arkadaş mesajları", function() return last(ffeed) end),
				V.rep("Link ve adlar", function() return last(links) end),
				V.act("Linkleri Kopyala", function() V.copy(table.concat(links, "\n")) end),
			}},
			{title = "İstatistik ve Takvim", rows = {
				V.rep("En sık kelimeler", statText),
				V.rep("Kayıtlı günler", calText),
				V.box("Gün aç (YYYY-AA-GG)", function() return dayQ end, function(t) dayQ = t:match("%d+%-%d+%-%d+") or "" if dayQ ~= "" then openDay() end end),
			}},
		})
	end)

	-- v5.0: sunucu (10-12, 64-69)
	H.safe("v504", function()
		local V = H.v5
		local X = V.X
		local joined = {}
		for _, p in ipairs(Players:GetPlayers()) do joined[p] = os.clock() end
		local pop, sel, mut = {}, 0, "Oyuncu seçip Ortak Arkadaşlar'a bas"
		local function check(p)
			if X.joinsnd then V.sound("rbxasset://sounds/electronicpingshort.wav", 0.8) toast(p.DisplayName .. " sunucuya girdi") end
			if X.newacc and p.AccountAge < 7 then toast("Uyarı: çok yeni hesap " .. p.Name .. " (" .. p.AccountAge .. " gün)") end
			if X.staff and game.CreatorType == Enum.CreatorType.Group then
				task.spawn(function()
					local ok, r = pcall(function() return p:GetRankInGroup(game.CreatorId) end)
					if ok and r >= (X.srank or 200) then H.bell() toast("Uyarı: yetkili olabilir: " .. p.Name .. " (rütbe " .. r .. ")") end
				end)
			end
		end
		bind(Players.PlayerAdded, function(p) joined[p] = os.clock() check(p) end)
		bind(Players.PlayerRemoving, function(p) joined[p] = nil end)
		V.every(30, function() pop[#pop + 1] = {os.date("%H:%M"), #Players:GetPlayers()} if #pop > 30 then table.remove(pop, 1) end end)
		local function popText()
			local L = {}
			for _, v in ipairs(pop) do L[#L + 1] = v[1] .. " " .. string.rep("|", math.min(v[2], 50)) .. " " .. v[2] end
			return #L > 0 and table.concat(L, "\n") or "Ölçülüyor…"
		end
		local function longText()
			local a = {}
			for p, t in pairs(joined) do a[#a + 1] = {p, t} end
			table.sort(a, function(x, y) return x[2] < y[2] end)
			local L = {"(menü açıldığından beri)"}
			for i = 1, math.min(12, #a) do L[#L + 1] = ("%s · %d dk · hesap %d gün"):format(a[i][1].DisplayName, math.floor((os.clock() - a[i][2]) / 60), a[i][1].AccountAge) end
			return table.concat(L, "\n")
		end
		local function others() local t = {} for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then t[#t + 1] = p end end return t end
		local function selP() local o = others() return o[sel] end
		local function ids(uid)
			local set, pages = {}, Players:GetFriendsAsync(uid)
			for _ = 1, 20 do
				for _, f in ipairs(pages:GetCurrentPage()) do set[f.Id] = f.Username end
				if pages.IsFinished then break end
				pages:AdvanceToNextPageAsync()
			end
			return set
		end
		local function mutual()
			local p = selP()
			if not p then toast("Oyuncu seç") return end
			mut = "Aranıyor…"
			task.spawn(function()
				local ok, res = pcall(function()
					local mine, theirs, L = ids(lp.UserId), ids(p.UserId), {}
					for id, n in pairs(theirs) do if mine[id] then L[#L + 1] = n end end
					return p.Name .. " ile ortak: " .. #L .. "\n" .. table.concat(L, ", ")
				end)
				mut = ok and res or "Liste alınamadı (gizli olabilir)"
				V.refresh()
			end)
		end
		-- favori oyunlar ve son sunucular
		local fav, srv = V.tbl("favg"), V.tbl("servers")
		local fi, si = 1, 1
		local gname = "Place " .. game.PlaceId
		task.spawn(function()
			local ok, i = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
			if ok and i and i.Name then
				gname = i.Name
				if srv[1] and srv[1].job == game.JobId then srv[1].name = gname V.save() end
			end
		end)
		if game.JobId ~= "" then
			for i = #srv, 1, -1 do if srv[i].job == game.JobId then table.remove(srv, i) end end
			table.insert(srv, 1, {place = game.PlaceId, job = game.JobId, t = os.time(), name = gname})
			while #srv > 10 do table.remove(srv) end
			V.save()
		end
		local function favT() local f = fav[fi] return "Favori: " .. (f and f.name or "yok") end
		local function srvT() local s = srv[si] return s and (si .. ". " .. s.name .. " " .. os.date("%d.%m %H:%M", s.t)) or "Sunucu yok" end
		bind(game:GetService("GuiService").ErrorMessageChanged, function()
			if not X.reconn or V.reconning then return end
			local msg = game:GetService("GuiService"):GetErrorMessage()
			if msg == "" then return end
			V.reconning = true
			task.spawn(function()
				task.wait(6)
				if not pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) then pcall(function() TS:Teleport(game.PlaceId, lp) end) end
				task.wait(20)
				V.reconning = false
			end)
		end)
		V.page("Sunucu+", {
			{title = "Favori Oyunlar", rows = {
				V.act("Bu Oyunu Ekle", function()
					for _, f in ipairs(fav) do if f.place == game.PlaceId then toast("Zaten ekli") return end end
					fav[#fav + 1] = {place = game.PlaceId, name = gname} fi = #fav V.save() toast("Eklendi")
				end),
				{"btn", favT, function() fi = fi % math.max(1, #fav) + 1 return favT() end},
				V.act("Favoriye Git", function() local f = fav[fi] if f then V.confirm(f.name, "Git", function() TS:Teleport(f.place, lp) end) end end),
				V.act("Favoriden Sil", function() if fav[fi] then table.remove(fav, fi) fi = 1 V.save() end end),
			}},
			{title = "Son Sunucular", rows = {
				{"btn", srvT, function() si = si % math.max(1, #srv) + 1 return srvT() end},
				V.act("O Sunucuya Dön", function() local s = srv[si] if s then V.confirm(s.name, "Dön", function() TS:TeleportToPlaceInstance(s.place, s.job, lp) end) end end),
				V.tg("Bağlantı kopunca yeniden bağlan", "reconn"),
			}},
			{title = "Giriş Uyarıları", rows = {
				V.tg("Yeni oyuncuda ses", "joinsnd"),
				V.tg("Çok yeni hesap uyarısı", "newacc"),
				V.tg("Yetkili uyarısı (grup oyunu)", "staff", function(v) if v then for _, p in ipairs(others()) do check(p) end end end),
				V.cyc("Yetkili en az rütbe", "srank", {200, 100, 250, 2}),
			}},
			{title = "Oyuncular", w = 1.4, rows = {
				V.rep("En uzun kalanlar ve hesap yaşı", longText),
				{"btn", function() local p = selP() return "Oyuncu: " .. (p and p.DisplayName or "-") end, function()
					sel = sel % math.max(1, #others()) + 1
					local p = selP()
					return "Oyuncu: " .. (p and p.DisplayName or "-")
				end},
				V.act("Ortak Arkadaşlar", mutual),
				V.rep("Ortak", function() return mut end),
				V.rep("Sunucu kalabalığı", popText),
			}},
		})
		V.every(5, V.refresh)
	end)

	-- v5.0: görünüm ve dünya (22-24, 46-50, 54-61)
	H.safe("v505", function()
		local V = H.v5
		local X = V.X
		local UIS2 = game:GetService("UserInputService")
		local Lighting = game:GetService("Lighting")
		local function cam() return workspace.CurrentCamera end
		local hud = Instance.new("Frame")
		hud.Name, hud.Size, hud.BackgroundTransparency = "_AM_HUD5", UDim2.fromScale(1, 1), 1
		hud.ZIndex = 5
		hud.Parent = gui
		V.hud = hud
		function V.label(x, y, w, h)
			local l = Instance.new("TextLabel")
			l.AnchorPoint = Vector2.new(0.5, 0)
			l.Position, l.Size = UDim2.new(x, 0, y, 0), UDim2.fromOffset(w, h)
			l.BackgroundColor3, l.BackgroundTransparency, l.BorderSizePixel = Color3.new(0, 0, 0), 0.45, 0
			l.TextColor3, l.Font, l.TextSize, l.TextWrapped = Color3.new(1, 1, 1), Enum.Font.GothamBold, 13, true
			l.Visible, l.ZIndex = false, 6
			l.Parent = hud
			corner(l, 8)
			return l
		end
		local function frame(parent, size, pos, col, tr)
			local f = Instance.new("Frame")
			f.Size, f.Position, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = size, pos, col, tr or 0, 0
			f.Parent = parent
			return f
		end

		-- 22: boşta ekran karartma
		local lastInput = os.clock()
		local dim = frame(hud, UDim2.new(1, 0, 1, 100), UDim2.fromOffset(0, -60), Color3.new(0, 0, 0), 0.1)
		dim.ZIndex, dim.Visible = 4, false
		local function awake() lastInput = os.clock() dim.Visible = false end
		bind(UIS2.InputBegan, awake)
		bind(UIS2.InputChanged, awake)
		V.every(2, function() dim.Visible = X.afkdim == true and os.clock() - lastInput > 60 end)

		-- 23: fotoğraf modu
		local function photo()
			local sg = Instance.new("ScreenGui")
			sg.Name, sg.ResetOnSpawn, sg.DisplayOrder = "_AM_Photo", false, 999
			sg.Parent = gui.Parent
			local hidden = {}
			local pg = lp:FindFirstChildOfClass("PlayerGui")
			for _, holder in ipairs({pg, gui.Parent}) do
				for _, g in ipairs(holder and holder:GetChildren() or {}) do
					if g:IsA("ScreenGui") and g ~= sg and g.Enabled then
						local ok = pcall(function() g.Enabled = false end)
						if ok then hidden[#hidden + 1] = g end
					end
				end
			end
			local starter = game:GetService("StarterGui")
			pcall(function() starter:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
			local b = Instance.new("TextButton")
			b.AnchorPoint, b.Position, b.Size = Vector2.new(1, 0), UDim2.new(1, -6, 0, 6), UDim2.fromOffset(34, 34)
			b.Text, b.TextColor3, b.BackgroundColor3, b.BackgroundTransparency = "X", Color3.new(1, 1, 1), Color3.new(0, 0, 0), 0.7
			b.Parent = sg
			corner(b, 17)
			bind(b.Activated, function()
				for _, g in ipairs(hidden) do pcall(function() g.Enabled = true end) end
				pcall(function() starter:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
				sg:Destroy()
			end)
		end

		-- 24, 59-61: ışık (yalnız sende; kapatınca eski hâline döner)
		local orig = {}
		local function setL(k, v) if orig[k] == nil then orig[k] = Lighting[k] end Lighting[k] = v end
		local function resetL(...)
			for _, k in ipairs({...}) do if orig[k] ~= nil then Lighting[k] = orig[k] orig[k] = nil end end
		end
		local hour, night, nofog = 0, false, false
		local atm = {}
		V.every(1, function()
			if hour > 0 then setL("ClockTime", hour) end
			if night then setL("Ambient", Color3.fromRGB(180, 180, 180)) setL("OutdoorAmbient", Color3.fromRGB(180, 180, 180)) setL("Brightness", 2.5) end
			if nofog then
				setL("FogEnd", 1e6)
				for _, a in ipairs(Lighting:GetChildren()) do
					if a:IsA("Atmosphere") then atm[a] = atm[a] or a.Density a.Density = 0 end
				end
			end
		end)
		local mySky, oldSkies = nil, {}
		local skyId = ""
		local function sky(t)
			skyId = t
			local id = t:match("%d+")
			if mySky then mySky:Destroy() mySky = nil end
			for s in pairs(oldSkies) do s.Parent = Lighting end
			table.clear(oldSkies)
			if not id then return end
			for _, s in ipairs(Lighting:GetChildren()) do if s:IsA("Sky") then oldSkies[s] = true s.Parent = nil end end
			mySky = Instance.new("Sky")
			for _, f in ipairs({"SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp"}) do mySky[f] = "rbxassetid://" .. id end
			mySky.Parent = Lighting
		end

		-- 46: ping / FPS grafiği
		local hist, frames, t0, warned = {}, 0, os.clock(), 0
		bind(RS.RenderStepped, function() frames += 1 end)
		V.every(2, function()
			local fps = math.floor(frames / math.max(0.1, os.clock() - t0))
			frames, t0 = 0, os.clock()
			local ping = 0
			pcall(function() ping = math.floor(lp:GetNetworkPing() * 2000) end)
			hist[#hist + 1] = {fps, ping}
			if #hist > 20 then table.remove(hist, 1) end
			if X.netwarn and os.clock() - warned > 30 and (fps < 20 or ping > 350) then
				warned = os.clock()
				toast("Uyarı: FPS " .. fps .. " / ping " .. ping)
			end
		end)
		local function netText()
			local L = {"FPS | ping"}
			for _, v in ipairs(hist) do L[#L + 1] = ("%3d %s\n%4dms %s"):format(v[1], string.rep("|", math.min(30, v[1] // 3)), v[2], string.rep(":", math.min(30, v[2] // 20))) end
			return table.concat(L, "\n")
		end

		-- 47: cetvel
		local pa, pb
		local function ruler()
			if not pa then return "A noktasını koy" end
			if not pb then return "B noktasını koy" end
			local d = pb - pa
			return ("Mesafe: %.1f stud\nYatay: %.1f  Yükseklik: %.1f"):format(d.Magnitude, Vector2.new(d.X, d.Z).Magnitude, d.Y)
		end

		-- 48: mini harita, 49: pusula
		local map = frame(hud, UDim2.fromOffset(130, 130), UDim2.new(0, 8, 0, 60), Color3.fromRGB(10, 10, 16), 0.3)
		corner(map, 65)
		map.Visible = false
		local me = frame(map, UDim2.fromOffset(6, 6), UDim2.new(0.5, -3, 0.5, -3), Color3.fromRGB(80, 220, 120))
		corner(me, 3)
		local dots = {}
		local comp = V.label(0.5, 0.01, 150, 24)
		local acc = 0
		bind(RS.Heartbeat, function(dt)
			acc += dt
			if acc < 0.2 then return end
			acc = 0
			local c = cam()
			if not c then return end
			local look = c.CFrame.LookVector
			local yaw = math.atan2(look.X, -look.Z)
			comp.Visible = X.compass == true
			if X.compass then
				local deg = math.floor(math.deg(yaw)) % 360
				local names = {"K", "KD", "D", "GD", "G", "GB", "B", "KB"}
				comp.Text = names[math.floor((deg + 22.5) / 45) % 8 + 1] .. "  " .. deg
			end
			map.Visible = X.minimap == true
			if not X.minimap then return end
			local r = root()
			local i = 0
			if r then
				for _, p in ipairs(Players:GetPlayers()) do
					local o = p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if o then
						local d = o.Position - r.Position
						local x, z = d.X * math.cos(yaw) + d.Z * math.sin(yaw), -d.X * math.sin(yaw) + d.Z * math.cos(yaw)
						local len = math.sqrt(x * x + z * z)
						if len > 200 then x, z = x / len * 200, z / len * 200 end
						i += 1
						local dot = dots[i]
						if not dot then dot = frame(map, UDim2.fromOffset(5, 5), UDim2.new(), Color3.fromRGB(255, 90, 90)) corner(dot, 3) dots[i] = dot end
						dot.Visible = true
						dot.Position = UDim2.new(0.5 + x / 440, -2, 0.5 + z / 440, -2)
					end
				end
			end
			for k = i + 1, #dots do dots[k].Visible = false end
		end)

		-- 50: ızgara
		local grid = frame(hud, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(), 1)
		grid.Visible = false
		for i = 1, 2 do
			frame(grid, UDim2.new(0, 1, 1, 0), UDim2.fromScale(i / 3, 0), Color3.new(1, 1, 1), 0.6)
			frame(grid, UDim2.new(1, 0, 0, 1), UDim2.fromScale(0, i / 3), Color3.new(1, 1, 1), 0.6)
		end
		local function gridSet() grid.Visible = X.grid == true end
		gridSet()

		-- 54-56: kamera
		local views, path, running = {}, {}, false
		local vi = 1
		local function free() local c = cam() c.CameraType = Enum.CameraType.Custom local h = hum() if h then c.CameraSubject = h end end
		local function saveView()
			local r = root()
			if not r then return end
			views[#views + 1] = r.CFrame:ToObjectSpace(cam().CFrame)
			vi = #views
			toast("Açı " .. vi .. " kaydedildi")
		end
		local function useView()
			local r, v = root(), views[vi]
			if not (r and v) then toast("Kayıtlı açı yok") return end
			cam().CameraType = Enum.CameraType.Scriptable
			cam().CFrame = r.CFrame:ToWorldSpace(v)
		end
		local function play()
			if #path < 2 or running then toast("En az 2 nokta ekle") return end
			running = true
			task.spawn(function()
				local ok = pcall(function()
					cam().CameraType = Enum.CameraType.Scriptable
					cam().CFrame = path[1]
					for i = 2, #path do
						if not running then break end
						local tw = H.TW:Create(cam(), TweenInfo.new(3, Enum.EasingStyle.Sine), {CFrame = path[i]})
						tw:Play()
						tw.Completed:Wait()
					end
				end)
				running = false
				free()
			end)
		end
		local offset0
		local function shoulder(v)
			local h = hum()
			if not h then return end
			if v then offset0 = offset0 or h.CameraOffset h.CameraOffset = Vector3.new(2.2, 0.4, 0) else h.CameraOffset = offset0 or Vector3.zero end
		end

		-- 57: baktığın oyuncu
		local look = V.label(0.5, 0.56, 200, 24)
		V.every(1, function()
			if not X.lookname then look.Visible = false return end
			local c = cam()
			local best, bd
			for _, p in ipairs(Players:GetPlayers()) do
				local o = p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if o then
					local d = o.Position - c.CFrame.Position
					if d.Magnitude < 300 and d.Unit:Dot(c.CFrame.LookVector) > 0.985 and (not bd or d.Magnitude < bd) then best, bd = p, d.Magnitude end
				end
			end
			look.Visible = best ~= nil
			if best then look.Text = best.DisplayName .. " (" .. math.floor(bd) .. " m)" end
		end)

		V.page("Kamera+", {
			{title = "Açılar", rows = {
				V.act("Bu Açıyı Kaydet", saveView),
				{"btn", function() return "Açı: " .. vi .. "/" .. #views end, function() vi = vi % math.max(1, #views) + 1 return "Açı: " .. vi .. "/" .. #views end},
				V.act("Seçili Açıya Geç (sabit)", useView),
				V.act("Normal Kameraya Dön", function() running = false free() end),
				{"btn", "Omuz Kamerası", function() X.shoulder = not X.shoulder shoulder(X.shoulder) V.save() end},
				V.tg("Baktığın oyuncunun adı", "lookname"),
			}},
			{title = "Sinematik", rows = {
				V.act("Nokta Ekle", function() path[#path + 1] = cam().CFrame toast("Nokta " .. #path) end),
				V.act("Oynat", play),
				V.act("Noktaları Sil", function() table.clear(path) running = false end),
				V.act("Fotoğraf Modu", photo),
			}},
		})
		V.page("Dünya", {
			{title = "Işık (sadece sende)", rows = {
				{"btn", function() return "Saat: " .. (hour > 0 and hour or "oyunun") end, function()
					hour = (hour + 3) % 24
					if hour == 0 then resetL("ClockTime") end
					return "Saat: " .. (hour > 0 and hour or "oyunun")
				end},
				{"btn", "Gece Görüşü", function() night = not night if not night then resetL("Ambient", "OutdoorAmbient", "Brightness") end toast("Gece görüşü " .. V.onoff(night)) end},
				{"btn", "Sisi Kaldır", function()
					nofog = not nofog
					if not nofog then resetL("FogEnd") for a, d in pairs(atm) do a.Density = d end table.clear(atm) end
					toast("Sis kaldırma " .. V.onoff(nofog))
				end},
				V.box("Gökyüzü resim ID (boş = eski)", function() return skyId end, sky),
			}},
			{title = "Harita Araçları", rows = {
				V.tg("Mini harita", "minimap"),
				V.tg("Pusula", "compass"),
				V.tg("Ekran ızgarası", "grid", gridSet),
				V.act("Cetvel: A noktası", function() local r = root() if r then pa, pb = r.Position, nil end end),
				V.act("Cetvel: B noktası", function() local r = root() if r and pa then pb = r.Position end end),
				V.rep("Ölçüm", ruler),
			}},
			{title = "Performans", rows = {
				V.tg("Düşük FPS / yüksek ping uyarısı", "netwarn"),
				V.tg("Boşta ekranı karart (60 sn)", "afkdim"),
				V.rep("FPS ve ping", netText),
			}},
		})
		if X.shoulder then task.delay(2, function() shoulder(true) end) end
	end)

	-- v5.0: gezinme, süs ve araç (78-89)
	H.safe("v506", function()
		local V = H.v5
		local X = V.X
		local start, home
		local path, last = {}, nil
		local info = V.label(0.5, 0.07, 230, 40)
		local speedo = V.label(0.5, 0.86, 160, 26)
		local function mkpart(size, pos, col, tr)
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size, p.Position, p.Color, p.Transparency, p.Material = size, pos, col, tr, Enum.Material.Neon
			p.Parent = H.fx()
			return p
		end
		local function clearPath() for _, p in ipairs(path) do p:Destroy() end table.clear(path) last = nil end

		-- hava
		local sky, emit
		local function weather(kind)
			if sky then sky:Destroy() sky, emit = nil, nil end
			if kind == "yok" then return end
			sky = mkpart(Vector3.new(80, 1, 80), Vector3.zero, Color3.new(1, 1, 1), 1)
			emit = Instance.new("ParticleEmitter")
			emit.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			local rain = kind == "yağmur"
			emit.Rate, emit.Lifetime = rain and 400 or 150, NumberRange.new(rain and 1 or 5)
			emit.Speed, emit.EmissionDirection = NumberRange.new(rain and 45 or 8), Enum.NormalId.Bottom
			emit.Size = NumberSequence.new(rain and 0.15 or 0.35)
			emit.Color = ColorSequence.new(rain and Color3.fromRGB(150, 190, 255) or Color3.new(1, 1, 1))
			emit.SpreadAngle = Vector2.new(8, 8)
			emit.Parent = sky
		end
		bind(RS.Heartbeat, function()
			local c = workspace.CurrentCamera
			if sky and c then sky.Position = c.CFrame.Position + Vector3.new(0, 30, 0) end
		end)

		-- iz (kendi karakterin)
		local trail = {}
		local function trailSet(v)
			for _, o in ipairs(trail) do o:Destroy() end
			table.clear(trail)
			local r = root()
			if not (v and r) then return end
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, 1, 0), Vector3.new(0, -1, 0)
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission = a0, a1, 0.8, 1
			t.Color = ColorSequence.new(Color3.fromRGB(120, 90, 255), Color3.fromRGB(0, 220, 255))
			t.Transparency = NumberSequence.new(0.2, 1)
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = Color3.fromRGB(150, 200, 255)
			a0.Parent, a1.Parent, t.Parent, sp.Parent = r, r, r, r
			trail = {a0, a1, t, sp}
		end
		bind(lp.CharacterAdded, function() task.wait(2) if X.trail then trailSet(true) end end)

		-- ad etiketleri (menünün kendi etiketleri)
		local tags = {}
		V.every(1, function()
			local mode = X.tags or "kapalı"
			for p, b in pairs(tags) do if mode == "kapalı" or not p.Parent or b.Name ~= mode then b:Destroy() tags[p] = nil end end
			if mode == "kapalı" then return end
			for _, p in ipairs(Players:GetPlayers()) do
				local head = p ~= lp and p.Character and p.Character:FindFirstChild("Head")
				if head then
					local b = tags[p]
					if not b or not b.Parent then
						b = Instance.new("BillboardGui")
						b.Name, b.Size, b.StudsOffset, b.AlwaysOnTop, b.MaxDistance = mode, UDim2.fromOffset(140, 18), Vector3.new(0, 3.2, 0), true, 250
						local l = Instance.new("TextLabel")
						l.Size, l.BackgroundTransparency, l.Font = UDim2.fromScale(1, 1), 1, Enum.Font.GothamBold
						l.TextSize = mode == "küçük" and 10 or 14
						l.TextColor3 = mode == "renkli" and Color3.fromHSV((p.UserId % 100) / 100, 0.7, 1) or Color3.new(1, 1, 1)
						l.TextStrokeTransparency = 0.4
						l.Text = p.DisplayName
						l.Parent = b
						b.Parent = H.fx()
						tags[p] = b
					end
					b.Adornee = head
				end
			end
		end)

		local function arrow(target, name)
			local r, c = root(), workspace.CurrentCamera
			if not (r and c and target) then return nil end
			local d = target - r.Position
			local rel = c.CFrame:VectorToObjectSpace(d)
			local dir = math.abs(rel.X) > math.abs(rel.Z) and (rel.X > 0 and "SAĞDA >>" or "<< SOLDA") or (rel.Z < 0 and "ÖNDE" or "ARKADA")
			return name .. ": " .. math.floor(d.Magnitude) .. " m  " .. dir
		end

		-- 84: işaretler
		local marks = V.tbl("marks")
		local pid = tostring(game.PlaceId)
		if type(marks[pid]) ~= "table" then marks[pid] = {} end
		local list = marks[pid]
		local mi, mname = 1, ""
		local function markText()
			local r, L = root(), {}
			for i, m in ipairs(list) do
				local d = r and math.floor((Vector3.new(m[2], m[3], m[4]) - r.Position).Magnitude) or 0
				L[#L + 1] = (i == mi and "> " or "  ") .. m[1] .. " (" .. d .. " m)"
			end
			return #L > 0 and table.concat(L, "\n") or "İşaret yok"
		end

		-- 85: parkur, 86: rekorlar
		local pstart, pfin, pt0, plast, pbest = nil, nil, nil, "-", nil
		local rec = V.tbl("rec")
		local park
		local seated = false
		bind(RS.Heartbeat, function()
			local r, h = root(), hum()
			if not (r and h) then return end
			start = start or r.Position
			local v = r.AssemblyLinearVelocity
			local hs = Vector2.new(v.X, v.Z).Magnitude
			if h.SeatPart == nil and hs > (rec.speed or 0) and hs < 1000 then rec.speed = math.floor(hs) end
			local up = r.Position.Y - start.Y
			if up > (rec.high or 0) and up < 5000 then rec.high = math.floor(up) end
			if pstart and pfin then
				local ds = (r.Position - pstart).Magnitude
				if ds < 5 then pt0 = os.clock()
				elseif pt0 and (r.Position - pfin).Magnitude < 6 then
					local t = os.clock() - pt0
					pt0 = nil
					plast = ("%.2f sn"):format(t)
					if not pbest or t < pbest then pbest = t toast("Yeni parkur rekoru: " .. plast) else toast("Parkur: " .. plast) end
				end
			end
			if X.drawpath and (not last or (r.Position - last).Magnitude > 5) then
				last = r.Position
				path[#path + 1] = mkpart(Vector3.new(0.6, 0.2, 0.6), r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(0, 220, 255), 0.3)
				if #path > 150 then table.remove(path, 1):Destroy() end
			end
			local seat = h.SeatPart
			speedo.Visible = X.speedo == true and seat ~= nil
			if speedo.Visible then speedo.Text = "Hız: " .. math.floor(seat.AssemblyLinearVelocity.Magnitude) .. " stud/sn" end
			if seat and not seated then
				seated = true
				if X.drivecam then h.CameraOffset = Vector3.new(0, 3, 0) end
			elseif not seat and seated then
				seated = false
				park = r.Position
				if X.drivecam then h.CameraOffset = Vector3.zero end
			end
		end)
		V.every(0.3, function()
			local L = {}
			if X.tostart then L[#L + 1] = arrow(start, "Başlangıç") end
			if X.tohome then L[#L + 1] = arrow(home, "Ev") end
			if X.topark then L[#L + 1] = arrow(park, "Park") end
			info.Visible = #L > 0
			info.Text = table.concat(L, "\n")
		end)
		local function goTo(pos)
			local r = root()
			if not (r and pos) then toast("Nokta yok") return end
			tpGrace = 1.5
			r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
		end
		V.page("Gezinme", {
			{title = "Yol Bulma", rows = {
				V.tg("Yolumu çiz", "drawpath", function(v) if not v then clearPath() end end),
				V.act("Çizgiyi Temizle", clearPath),
				V.tg("Başlangıca ok", "tostart"),
				V.act("Eve Noktası Koy", function() local r = root() if r then home = r.Position toast("Ev noktası kondu") end end),
				V.tg("Eve ok", "tohome"),
				V.act("Eve Dön", function() goTo(home) end),
			}},
			{title = "İşaretler", rows = {
				V.box("İşaret adı yaz (buraya koyar)", function() return mname end, function(t)
					local r = root()
					if t == "" or not r or #list >= 30 then return end
					list[#list + 1] = {t:sub(1, 30), math.floor(r.Position.X), math.floor(r.Position.Y), math.floor(r.Position.Z)}
					mi = #list V.save() V.refresh()
				end),
				V.act("Sıradaki", function() mi = mi % math.max(1, #list) + 1 end),
				V.act("İşarete Git", function() local m = list[mi] if m then goTo(Vector3.new(m[2], m[3], m[4])) end end),
				V.act("İşareti Sil", function() if list[mi] then table.remove(list, mi) mi = 1 V.save() end end),
				V.rep("İşaretler", markText),
			}},
			{title = "Parkur ve Rekor", rows = {
				V.act("Başlangıç Çizgisi", function() local r = root() if r then pstart = r.Position end end),
				V.act("Bitiş Çizgisi", function() local r = root() if r then pfin, pbest = r.Position, nil end end),
				V.rep("Sonuçlar", function()
					return "Son: " .. plast .. "\nEn iyi: " .. (pbest and ("%.2f sn"):format(pbest) or "-") .. "\nEn yüksek hız: " .. (rec.speed or 0) .. "\nEn yüksek irtifa: " .. (rec.high or 0)
				end),
				V.act("Rekorları Sıfırla", function() rec.speed, rec.high, pbest, plast = nil, nil, nil, "-" V.save() end),
			}},
			{title = "Araç", rows = {
				V.tg("Hız göstergesi", "speedo"),
				V.tg("Park yerine ok", "topark"),
				V.tg("Sürüş kamerası (yüksek)", "drivecam"),
			}},
			{title = "Süs (sadece sende)", rows = {
				V.cyc("Hava", "weather", {"yok", "kar", "yağmur"}, weather),
				V.tg("Karakter izi", "trail", trailSet),
				V.cyc("Ad etiketi", "tags", {"kapalı", "küçük", "büyük", "renkli"}),
			}},
		})
		if X.weather and X.weather ~= "yok" then weather(X.weather) end
		if X.trail then trailSet(true) end
	end)

	-- v5.0: araçlar ve eğlence (15-17, 20, 21, 51-53, 62, 63, 70-73)
	H.safe("v507", function()
		local V = H.v5
		local X = V.X
		local UIS2 = game:GetService("UserInputService")
		local function btn(parent, x, y, w, h, t, fn)
			local b = Instance.new("TextButton")
			b.Position, b.Size, b.Text = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), t
			b.BackgroundColor3, b.TextColor3, b.BorderSizePixel = COL.off, Color3.new(1, 1, 1), 0
			b.Font, b.TextSize, b.ZIndex = Enum.Font.GothamBold, 13, 41
			b.Parent = parent
			corner(b, 8)
			if fn then bind(b.Activated, fn) end
			return b
		end
		local function panel(name, w, h, title)
			local old = gui:FindFirstChild(name)
			if old then old:Destroy() return nil end
			local f = Instance.new("Frame")
			f.Name, f.AnchorPoint, f.Position = name, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			f.Size, f.BackgroundColor3, f.BorderSizePixel, f.ZIndex, f.Active = UDim2.fromOffset(w, h), COL.bg, 0, 40, true
			f.Parent = gui
			corner(f, 12)
			btn(f, w - 34, 4, 30, 26, "X", function() f:Destroy() end)
			local l = Instance.new("TextLabel")
			l.Position, l.Size, l.BackgroundTransparency, l.Text = UDim2.fromOffset(10, 4), UDim2.fromOffset(w - 50, 26), 1, title
			l.TextColor3, l.Font, l.TextSize, l.ZIndex, l.TextXAlignment = Color3.new(1, 1, 1), Enum.Font.GothamBold, 13, 41, Enum.TextXAlignment.Left
			l.Parent = f
			return f
		end

		-- 15, 16
		local remMin, remText, alarms = 5, "Hatırlatma", 0
		local swStart, swAcc, cdEnd, cdMin = nil, 0, nil, 1
		local function sw() return swAcc + (swStart and os.clock() - swStart or 0) end
		local function timeText()
			local t = sw()
			local c = cdEnd and math.max(0, cdEnd - os.clock())
			return ("Kronometre: %02d:%04.1f\nGeri sayım: %s\nBekleyen hatırlatıcı: %d"):format(t // 60, t % 60, c and ("%02d:%02d"):format(c // 60, c % 60) or "-", alarms)
		end
		V.every(1, function() if cdEnd and os.clock() >= cdEnd then cdEnd = nil H.bell() toast("Geri sayım bitti") end end)

		-- 17: not defteri
		local notes = V.tbl("pad")
		local function padText() local L = {} for i, n in ipairs(notes) do L[#L + 1] = i .. ". " .. n end return #L > 0 and table.concat(L, "\n") or "Not yok" end

		-- 20: nişangah
		local cross
		local function crossSet(v)
			if cross then cross:Destroy() cross = nil end
			if v == "kapalı" then return end
			cross = Instance.new("Frame")
			cross.AnchorPoint, cross.Position, cross.Size, cross.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(30, 30), 1
			cross.Parent = gui
			local function bar(w, h, x, y, round)
				local f = Instance.new("Frame")
				f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, x, 0.5, y), UDim2.fromOffset(w, h)
				f.BackgroundColor3, f.BorderSizePixel = Color3.fromRGB(0, 255, 140), 0
				f.Parent = cross
				if round then corner(f, 10) end
			end
			if v == "nokta" then bar(5, 5, 0, 0, true)
			elseif v == "artı" then bar(2, 16, 0, 0) bar(16, 2, 0, 0)
			else bar(2, 8, 0, -9) bar(2, 8, 0, 9) bar(8, 2, -9, 0) bar(8, 2, 9, 0) end
		end

		-- 51-53: emote / animasyon
		local function wheel()
			local f = panel("_AM_Wheel", 240, 250, "Emote Çarkı")
			if not f then return end
			local names = {"wave", "point", "cheer", "laugh", "dance", "dance2", "dance3"}
			for i, n in ipairs(names) do
				local a = (i - 1) / #names * math.pi * 2
				btn(f, 92 + math.floor(math.sin(a) * 82), 122 - math.floor(math.cos(a) * 82), 56, 34, n, function()
					local h = hum()
					local ok, res = pcall(function() return h:PlayEmote(n) end)
					if not ok or res == false then toast("Bu oyunda emote yok") end
				end)
			end
		end
		local anims = V.tbl("anims")
		local ai, track = 1, nil
		local function stopAnim() if track then track:Stop() track = nil end end
		local function animator() local h = hum() return h and h:FindFirstChildOfClass("Animator") end
		local function load(id)
			local an = animator()
			if not an then return nil end
			local a = Instance.new("Animation")
			a.AnimationId = id
			local ok, t = pcall(function() return an:LoadAnimation(a) end)
			return ok and t or nil
		end
		local function playFav()
			stopAnim()
			if not anims[ai] then toast("Favori yok") return end
			track = load("rbxassetid://" .. anims[ai])
			if track then track:Play() else toast("Oynatılamadı") end
		end
		local copySel, copying, copies = 0, false, {}
		local function others() local t = {} for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then t[#t + 1] = p end end return t end
		local function stopCopy() copying = false for _, t in pairs(copies) do t:Stop() end table.clear(copies) end
		V.every(0.5, function()
			if not copying then return end
			local p = others()[copySel]
			local h = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local an = h and h:FindFirstChildOfClass("Animator")
			if not an then return end
			local now = {}
			for _, t in ipairs(an:GetPlayingAnimationTracks()) do
				local id = t.Animation and t.Animation.AnimationId
				if id and t.Priority.Value >= Enum.AnimationPriority.Action.Value or (id and t.Looped and t.WeightTarget > 0.5) then
					now[id] = true
					if not copies[id] then
						local m = load(id)
						if m then m.Priority = Enum.AnimationPriority.Action m:Play() copies[id] = m end
					end
				end
			end
			for id, t in pairs(copies) do if not now[id] then t:Stop() copies[id] = nil end end
		end)

		-- 62: müzik, 63: sesler
		local songs = V.tbl("songs")
		local music, mvol, mi = nil, 0.5, 1
		local function stopMusic() if music then music:Destroy() music = nil end end
		local function playMusic()
			stopMusic()
			if not songs[mi] then toast("Önce ses ID ekle") return end
			music = Instance.new("Sound")
			music.SoundId, music.Volume, music.Looped = "rbxassetid://" .. songs[mi], mvol, true
			music.Parent = game:GetService("SoundService")
			music:Play()
		end
		local found, si, muted = {}, 1, {}
		local function scanSounds()
			table.clear(found)
			for _, root_ in ipairs({workspace, game:GetService("SoundService")}) do
				for _, s in ipairs(root_:GetDescendants()) do
					if s:IsA("Sound") and s.IsPlaying and s ~= music and #found < 60 then found[#found + 1] = s end
				end
			end
			si = 1
			toast(#found .. " çalan ses bulundu")
		end
		local function sndName() local s = found[si] return s and (si .. ". " .. s.Name .. (muted[s] and " (kısık)" or "")) or "Ses yok" end

		-- 70: yapışkan not (sürüklenir)
		local sticky
		local function stickySet()
			if sticky then sticky:Destroy() sticky = nil end
			local t = X.sticky
			if not t or t == "" then return end
			sticky = Instance.new("TextButton")
			sticky.Position = UDim2.fromOffset(X.stx or 20, X.sty or 200)
			sticky.Size, sticky.AutomaticSize = UDim2.fromOffset(150, 40), Enum.AutomaticSize.Y
			sticky.BackgroundColor3, sticky.TextColor3 = Color3.fromRGB(255, 225, 90), Color3.fromRGB(30, 30, 30)
			sticky.Text, sticky.TextWrapped, sticky.Font, sticky.TextSize, sticky.AutoButtonColor = t, true, Enum.Font.GothamMedium, 13, false
			sticky.Parent = gui
			corner(sticky, 6)
			local drag, from, pos
			bind(sticky.InputBegan, function(i)
				if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then drag, from, pos = i, i.Position, sticky.Position end
			end)
			bind(UIS2.InputChanged, function(i)
				if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then
					local d = i.Position - from
					sticky.Position = UDim2.fromOffset(pos.X.Offset + d.X, pos.Y.Offset + d.Y)
				end
			end)
			bind(UIS2.InputEnded, function(i)
				if drag and i.UserInputType == drag.UserInputType then drag = nil X.stx, X.sty = sticky.Position.X.Offset, sticky.Position.Y.Offset V.save() end
			end)
		end

		-- 71: hesap makinesi (loadstring kullanmaz)
		local function calc(str)
			local s, i = str:gsub("%s", ""):gsub(",", "."), 1
			local expr
			local function factor()
				local c = s:sub(i, i)
				if c == "-" then i += 1 return -factor() end
				if c == "(" then i += 1 local v = expr() assert(s:sub(i, i) == ")") i += 1 return v end
				local n = s:match("^%d*%.?%d+", i)
				assert(n)
				i += #n
				return tonumber(n)
			end
			local function term()
				local v = factor()
				while s:sub(i, i) == "*" or s:sub(i, i) == "/" do
					local op = s:sub(i, i)
					i += 1
					local w = factor()
					v = op == "*" and v * w or v / w
				end
				return v
			end
			expr = function()
				local v = term()
				while s:sub(i, i) == "+" or s:sub(i, i) == "-" do
					local op = s:sub(i, i)
					i += 1
					local w = term()
					v = op == "+" and v + w or v - w
				end
				return v
			end
			local ok, v = pcall(function() local r = expr() assert(i > #s) return r end)
			return ok and tostring(v) or "Hatalı işlem"
		end
		local calcIn, calcOut = "", "-"
		local luck = "-"
		local wheelItems = "Evet,Hayır,Belki"

		-- 73: yılan
		local function snake()
			local N, C = 12, 18
			local f = panel("_AM_Snake", N * C + 20, N * C + 130, "Yılan")
			if not f then return end
			local cells = {}
			for y = 0, N - 1 do
				for x = 0, N - 1 do
					local c = Instance.new("Frame")
					c.Position, c.Size, c.BorderSizePixel, c.ZIndex = UDim2.fromOffset(10 + x * C, 34 + y * C), UDim2.fromOffset(C - 1, C - 1), 0, 41
					c.Parent = f
					cells[y * N + x] = c
				end
			end
			local body, dx, dy, nx, ny, food, score = {6 * N + 4, 6 * N + 3}, 1, 0, 1, 0, 6 * N + 8, 0
			local function turn(a, b) if a ~= -dx or b ~= -dy then nx, ny = a, b end end
			local bx, by = (N * C + 20) // 2 - 25, N * C + 40
			btn(f, bx, by, 50, 38, "^", function() turn(0, -1) end)
			btn(f, bx - 56, by + 44, 50, 38, "<", function() turn(-1, 0) end)
			btn(f, bx, by + 44, 50, 38, "v", function() turn(0, 1) end)
			btn(f, bx + 56, by + 44, 50, 38, ">", function() turn(1, 0) end)
			task.spawn(function()
				while alive and f.Parent do
					dx, dy = nx, ny
					local head = body[1]
					local hx, hy = head % N + dx, head // N + dy
					local new = hy * N + hx
					if hx < 0 or hy < 0 or hx >= N or hy >= N or table.find(body, new) then toast("Yılan bitti, skor: " .. score) f:Destroy() return end
					table.insert(body, 1, new)
					if new == food then
						score += 1
						repeat food = math.random(0, N * N - 1) until not table.find(body, food) or #body >= N * N
					else table.remove(body) end
					for k, c in pairs(cells) do c.BackgroundColor3 = k == food and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(30, 30, 40) end
					for _, k in ipairs(body) do cells[k].BackgroundColor3 = Color3.fromRGB(80, 220, 120) end
					task.wait(0.28)
				end
			end)
		end

		local noteIn, songIn, animIn = "", "", ""
		V.page("Araç Kutusu", {
			{title = "Zaman", rows = {
				V.rep("Durum", timeText),
				V.act("Kronometre Başlat/Durdur", function() if swStart then swAcc, swStart = sw(), nil else swStart = os.clock() end end),
				V.act("Kronometre Sıfırla", function() swAcc, swStart = 0, nil end),
				{"btn", function() return "Geri sayım süresi: " .. cdMin .. " dk" end, function() cdMin = cdMin % 30 + 1 return "Geri sayım süresi: " .. cdMin .. " dk" end},
				V.act("Geri Sayım Başlat/İptal", function() cdEnd = not cdEnd and os.clock() + cdMin * 60 or nil end),
				{"btn", function() return "Hatırlatma: " .. remMin .. " dk sonra" end, function() remMin = remMin % 60 + 5 return "Hatırlatma: " .. remMin .. " dk sonra" end},
				V.box("Hatırlatma yazısı", function() return remText end, function(t) remText = t end),
				V.act("Hatırlatıcı Kur", function()
					alarms += 1
					local txt = remText
					task.delay(remMin * 60, function() alarms -= 1 if alive then H.bell() toast("Hatırlatma: " .. txt) end end)
					toast("Kuruldu")
				end),
			}},
			{title = "Not ve Hesap", rows = {
				V.box("Yeni not", function() return noteIn end, function(t) if t ~= "" and #notes < 40 then notes[#notes + 1] = t:sub(1, 200) V.save() V.refresh() end end),
				V.rep("Notlar", padText),
				V.act("Son Notu Sil", function() table.remove(notes) V.save() end),
				V.act("Notları Kopyala", function() V.copy(padText()) end),
				V.box("Yapışkan not (boş = kaldır)", function() return X.sticky or "" end, function(t) X.sticky = t:sub(1, 120) stickySet() V.save() end),
				V.box("Hesap: örn (12+3)*4", function() return calcIn end, function(t) calcIn = t calcOut = calc(t) V.refresh() end),
				V.rep("Sonuç", function() return calcIn .. " = " .. calcOut end),
			}},
			{title = "Ekran", rows = {
				V.cyc("Nişangah", "cross", {"kapalı", "nokta", "artı", "açık artı"}, crossSet),
				{"btn", "FPS Sınırı", function()
					local f = typeof(getgenv) == "function" and getgenv().setfpscap
					if not f then toast("Executor FPS sınırını desteklemiyor") return end
					local l = {30, 60, 120, 240}
					X.fpscap = l[((table.find(l, X.fpscap) or 0) % #l) + 1]
					pcall(f, X.fpscap)
					V.save()
					toast("FPS sınırı " .. X.fpscap)
				end},
			}},
		})
		V.page("Eğlence", {
			{title = "Emote ve Animasyon", rows = {
				V.act("Emote Çarkı", wheel),
				V.box("Favori animasyon ID ekle", function() return animIn end, function(t) local n = t:match("%d+") if n then anims[#anims + 1] = n ai = #anims V.save() toast("Eklendi") end end),
				{"btn", function() return "Favori: " .. (anims[ai] or "-") end, function() ai = ai % math.max(1, #anims) + 1 return "Favori: " .. (anims[ai] or "-") end},
				V.act("Favoriyi Oynat", playFav),
				V.act("Animasyonu Durdur", function() stopAnim() stopCopy() end),
				V.act("Favoriyi Sil", function() if anims[ai] then table.remove(anims, ai) ai = 1 V.save() end end),
				{"btn", function() local p = others()[copySel] return "Kopyalanacak: " .. (p and p.DisplayName or "-") end, function()
					stopCopy()
					copySel = copySel % math.max(1, #others()) + 1
					local p = others()[copySel]
					return "Kopyalanacak: " .. (p and p.DisplayName or "-")
				end},
				V.act("Dansını Kopyala", function() if others()[copySel] then copying = true toast("Kopyalanıyor") else toast("Oyuncu seç") end end),
			}},
			{title = "Müzik (sadece sende)", rows = {
				V.box("Ses ID ekle", function() return songIn end, function(t) local n = t:match("%d+") if n then songs[#songs + 1] = n mi = #songs V.save() playMusic() end end),
				{"btn", function() return "Şarkı: " .. (songs[mi] or "-") end, function() mi = mi % math.max(1, #songs) + 1 return "Şarkı: " .. (songs[mi] or "-") end},
				V.act("Çal", playMusic),
				V.act("Durdur", stopMusic),
				{"btn", "Ses Seviyesi", function() mvol = mvol >= 1 and 0.25 or mvol + 0.25 if music then music.Volume = mvol end toast("Ses %" .. mvol * 100) end},
				V.act("Şarkıyı Sil", function() if songs[mi] then table.remove(songs, mi) mi = 1 V.save() end end),
			}},
			{title = "Oyun Sesleri", rows = {
				V.act("Çalan Sesleri Tara", scanSounds),
				{"btn", sndName, function() si = si % math.max(1, #found) + 1 return sndName() end},
				V.act("Seçili Sesi Kıs / Aç", function()
					local s = found[si]
					if not s then return end
					if muted[s] then s.Volume = muted[s] muted[s] = nil else muted[s] = s.Volume s.Volume = 0 end
				end),
				V.act("Hepsini Geri Aç", function() for s, v in pairs(muted) do s.Volume = v end table.clear(muted) end),
			}},
			{title = "Şans ve Oyun", rows = {
				V.rep("Sonuç", function() return luck end),
				V.act("Zar At", function() luck = "Zar: " .. math.random(1, 6) end),
				V.act("Yazı Tura", function() luck = math.random() < 0.5 and "Yazı" or "Tura" end),
				V.box("Çark seçenekleri (virgülle)", function() return wheelItems end, function(t) wheelItems = t end),
				V.act("Çarkı Çevir", function()
					local l = wheelItems:split(",")
					luck = "Çark: " .. tostring(l[math.random(1, #l)])
				end),
				V.act("Yılan Oyunu", snake),
			}},
		})
		if X.cross and X.cross ~= "kapalı" then crossSet(X.cross) end
		stickySet()
	end)

	-- v5.0: kişiselleştirme (13, 14, 25, 35-45, 74-77, 95-100)
	H.safe("v508", function()
		local V = H.v5
		local X = V.X
		local function menu() return H.M2 end

		-- 25, 75: süre ve istatistik
		local days, stats = V.tbl("days"), V.tbl("stats")
		stats.opens = (stats.opens or 0) + 1
		V.every(30, function()
			local d = os.date("%Y-%m-%d")
			days[d] = (days[d] or 0) + 30
			stats.total = (stats.total or 0) + 30
			V.save()
		end)
		local function playText()
			local keys = {}
			for k in pairs(days) do keys[#keys + 1] = k end
			table.sort(keys, function(a, b) return a > b end)
			local L = {"Menü açılışı: " .. stats.opens, "Toplam süre: " .. ((stats.total or 0) // 60) .. " dk"}
			for i = 1, math.min(14, #keys) do L[#L + 1] = keys[i] .. ": " .. (days[keys[i]] // 60) .. " dk" end
			return table.concat(L, "\n")
		end

		-- 37, 38: anahtar kullanımı ve geri alma
		local use, prev, undo = V.tbl("use"), {}, nil
		for k, v in pairs(S) do prev[k] = v end
		V.every(1, function()
			for k, v in pairs(S) do
				if prev[k] ~= nil and prev[k] ~= v then use[k] = (use[k] or 0) + 1 undo = {k, prev[k]} end
				prev[k] = v
			end
		end)
		local function top()
			local a = {}
			for k, n in pairs(use) do if T[k] then a[#a + 1] = {k, n} end end
			table.sort(a, function(x, y) return x[2] > y[2] end)
			return a
		end
		local function title(k) local i = H.INFO2 and H.INFO2[k] return i and i[1] or k end
		local ti = 1

		-- 13: özellik arama
		local q, hits, hi = "", {}, 1
		local function search(text)
			q = text
			table.clear(hits)
			hi = 1
			local low = text:lower()
			if low == "" then return end
			local seen = {}
			for _, list in ipairs({H.TOOLS, H.TOOLS2}) do
				for _, pg in ipairs(list) do
					for _, c in ipairs(pg.cards) do
						for _, r in ipairs(c.rows) do
							local t
							if r[1] == "tog" then t = title(r[2])
							elseif r[1] == "btn" or r[1] == "report" or r[1] == "box" then
								t = r[2]
								if type(t) == "function" then local ok, v = pcall(t) t = ok and v or nil end
							end
							if type(t) == "string" and t:lower():find(low, 1, true) and not seen[pg.page .. t] then
								seen[pg.page .. t] = true
								if #hits < 40 then hits[#hits + 1] = {pg.page, t} end
							end
						end
					end
				end
			end
		end
		local function hitText()
			local L = {}
			for i, h in ipairs(hits) do L[#L + 1] = (i == hi and "> " or "") .. h[1] .. " : " .. h[2] end
			return #L > 0 and table.concat(L, "\n") or (q == "" and "Aranacak kelimeyi yaz" or "Sonuç yok")
		end

		-- 35, 42: sekmeler
		local EN = {Ana = "Home", ["Anahtarlar"] = "Switches", Oyuncu = "Player", ["Arkadaş"] = "Friend", ["Şüpheli"] = "Suspect", Tarama = "Scan", Merkez = "Center",
			Kaydedilenler = "Saved", ["Görsel"] = "Visual", Kontrol = "Control", ["Araçlar"] = "Tools", Oyun = "Game", ["Eklentiler"] = "Plugins", Sistem = "System",
			Profiller = "Profiles", ["Uyarılar"] = "Alerts", Hatalar = "Errors", Ayar = "Settings", ["Sohbet+"] = "Chat+", ["Sunucu+"] = "Server+", ["Dünya"] = "World",
			["Kamera+"] = "Camera+", Gezinme = "Navigate", ["Eğlence"] = "Fun", ["Kişisel"] = "Personal", ["Araç Kutusu"] = "Toolbox"}
		local tsel = 1
		local function applyTabs()
			local m = menu()
			if not m then return end
			local hidden, order = V.tbl("hidden"), V.tbl("torder")
			for i, n in ipairs(m.names) do
				local b = m.tabs[n]
				if b then
					b.LayoutOrder = order[n] or i * 2
					b.Visible = not hidden[n] or n == "Kişisel"
					b.Text = (X.lang == "English" and EN[n]) or n
				end
			end
			if H.navApply then H.navApply() end
		end
		local function tname() local m = menu() return m and m.names[tsel] or "-" end
		local function moveTab(dir)
			local m = menu()
			if not m then return end
			local order, l = V.tbl("torder"), {}
			for i, n in ipairs(m.names) do l[#l + 1] = {n, order[n] or i * 2} end
			table.sort(l, function(a, b) return a[2] < b[2] end)
			for k, e in ipairs(l) do
				if e[1] == tname() then
					local o = l[k + dir]
					if o then order[e[1]], order[o[1]] = o[2], e[2] end
					break
				end
			end
			applyTabs()
			V.save()
		end

		-- 14: menü kilidi
		local lock
		local function lockMenu()
			local m = menu()
			if not m or lock then return end
			lock = Instance.new("TextButton")
			lock.Size, lock.BackgroundColor3, lock.BackgroundTransparency = UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 0.6
			lock.Text, lock.TextColor3, lock.Font, lock.TextSize, lock.ZIndex = "MENÜ KİLİTLİ\n2 saniye basılı tut", Color3.new(1, 1, 1), Enum.Font.GothamBold, 16, 50
			lock.Parent = m.root
			local down = 0
			bind(lock.MouseButton1Down, function()
				down += 1
				local mine = down
				task.delay(2, function() if lock and down == mine then lock:Destroy() lock = nil end end)
			end)
			bind(lock.MouseButton1Up, function() down += 1 end)
		end

		-- 39: kendi temam, 99: sade
		local function rgb(s, d)
			local r, g, b = tostring(s or ""):match("(%d+)%D+(%d+)%D+(%d+)")
			return r and Color3.fromRGB(math.min(255, r), math.min(255, g), math.min(255, b)) or d
		end
		local base_ = THEMES[1]
		local mine = {n = "Benim", bg = base_.bg, off = base_.off, on = base_.on, tab = base_.tab, tabOn = base_.tabOn, accent = base_.accent}
		THEMES[#THEMES + 1] = mine
		local mineIdx = #THEMES
		local function fillMine()
			mine.bg = rgb(X.cbg, base_.bg)
			mine.accent = rgb(X.cac, base_.accent)
			mine.tabOn = rgb(X.cbtn, base_.tabOn)
		end
		local function useMine() fillMine() applyTheme(mineIdx) X.mine = true dirty = true end
		fillMine()
		if X.mine then applyTheme(mineIdx) end

		-- 40: arka plan resmi
		local bgimg
		local function bgSet()
			local m = menu()
			if not m then return end
			if bgimg then bgimg:Destroy() bgimg = nil end
			if not X.bgid then return end
			bgimg = Instance.new("ImageLabel")
			bgimg.Size, bgimg.BackgroundTransparency, bgimg.ImageTransparency, bgimg.ZIndex = UDim2.fromScale(1, 1), 1, 0.65, 0
			bgimg.ScaleType, bgimg.Image = Enum.ScaleType.Crop, "rbxassetid://" .. X.bgid
			bgimg.Parent = m.root
			corner(bgimg, 12)
		end

		-- 41: yazı boyutu
		local sizes = setmetatable({}, {__mode = "k"})
		local function fontApply()
			local m = menu()
			if not m then return end
			local d = tonumber(X.font) or 0
			for _, o in ipairs(m.root:GetDescendants()) do
				if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
					sizes[o] = sizes[o] or o.TextSize
					o.TextSize = math.clamp(sizes[o] + d, 8, 28)
				end
			end
		end

		H.fontApply = function() if (tonumber(X.font) or 0) ~= 0 then fontApply() end end

		-- 44: basılı tutunca açıklama
		local hooked = setmetatable({}, {__mode = "k"})
		local function helpFor(text)
			for k, i in pairs(H.INFO2 or {}) do
				if i[1] and text:find(i[1], 1, true) then return i[1] .. ": " .. tostring(i[2] or "") end
			end
			return text
		end
		V.every(3, function()
			local m = menu()
			if not (m and X.help) then return end
			for _, o in ipairs(m.root:GetDescendants()) do
				if o:IsA("TextButton") and not hooked[o] then
					hooked[o] = 0
					bind(o.MouseButton1Down, function()
						hooked[o] += 1
						local mine_ = hooked[o]
						task.delay(0.8, function()
							if X.help and o.Parent and hooked[o] == mine_ then
								local t = o.Text
								if t == "" then for _, c in ipairs(o.Parent:GetChildren()) do if c:IsA("TextLabel") then t = c.Text break end end end
								toast(helpFor(t))
							end
						end)
					end)
					bind(o.MouseButton1Up, function() hooked[o] += 1 end)
				end
			end
		end)

		-- 95: günlük yedek
		local function backup()
			if typeof(writefile) ~= "function" then toast("Executor dosya yazamıyor") return false end
			local ok = pcall(function() writefile("AdminMenu_yedek_" .. game.PlaceId .. "_" .. os.date("%Y%m%d") .. ".json", HttpService:JSONEncode({S = S, CFG = CFG, hx = X})) end)
			return ok
		end

		-- 74: ayar kodu
		local codeIn = ""
		local SHARE = {"minimap", "compass", "grid", "cross", "tags", "weather", "speedo", "dnd", "quiet", "qa", "qb", "mention", "lang", "font", "cbg", "cac", "cbtn", "mine", "help"}
		local function makeCode() local o = {} for _, k in ipairs(SHARE) do o[k] = X[k] end return HttpService:JSONEncode(o) end
		local function useCode(t)
			local ok, d = pcall(function() return HttpService:JSONDecode(t) end)
			if not ok or type(d) ~= "table" then toast("Geçersiz kod") return end
			for _, k in ipairs(SHARE) do
				local v = d[k]
				if v == nil or type(v) == "boolean" or type(v) == "number" or (type(v) == "string" and #v < 40) then X[k] = v end
			end
			V.save()
			toast("Uygulandı (bazıları yeniden açınca etkinleşir)")
		end

		-- 96, 97, 98
		local function lite(v)
			if v then UI.noanim, UI.bgmode, X.noaurora = true, 0, true else UI.noanim, X.noaurora = false, nil end
			dirty = true
		end
		if X.lite then lite(true) end
		local function autosize()
			local c = workspace.CurrentCamera
			if not c then return end
			local v = c.ViewportSize
			X.msc = math.clamp(math.floor(math.min(v.X / 720, v.Y / 420) * 20) / 20, 0.6, 1.2)
			if H.place2 then H.place2() end
		end
		local function lefty(v)
			local c = workspace.CurrentCamera
			X.mox = v and c and -math.floor(math.max(0, c.ViewportSize.X - 640) / 2) or nil
			if H.place2 then H.place2() end
		end

		local GUIDE = table.concat({
			"HIZLI REHBER",
			"Kişisel > Özellik Ara: aradığın düğmenin sekmesini bulur.",
			"Arkadaş+: arkadaş seç, katıl, takma ad, geçmiş.",
			"Sohbet+: hızlı mesaj, uyarılar, çeviri, takvim.",
			"Sunucu+: favori oyun, son sunucu, giriş uyarıları.",
			"Kamera+ / Dünya / Gezinme: görünüm ve harita araçları.",
			"Araç Kutusu / Eğlence: zaman, not, hesap, müzik, oyun.",
			"Kişisel: sekmeler, tema, yazı boyutu, yedek.",
			"Oyuna göre ayrı ayar dosyası kendiliğinden tutulur.",
		}, "\n")

		local bgIn = ""
		V.page("Kişisel", {
			{title = "Özellik Ara", w = 1.3, rows = {
				V.box("Özellik adı", function() return q end, function(t) search(t) V.refresh() end),
				V.act("Sıradaki Sonuç", function() hi = hi % math.max(1, #hits) + 1 end),
				V.act("Sekmeye Git", function() local m, h = menu(), hits[hi] if m and h and m.pages[h[1]] then m.show(h[1]) elseif h then toast("Sekme: " .. h[1]) end end),
				V.rep("Sonuçlar", hitText),
			}},
			{title = "Sekmeler", rows = {
				{"btn", function() return "Sekme: " .. tname() end, function() local m = menu() if m then tsel = tsel % #m.names + 1 end return "Sekme: " .. tname() end},
				V.act("Gizle / Göster", function() local h = V.tbl("hidden") h[tname()] = not h[tname()] or nil applyTabs() V.save() end),
				V.act("Sola Taşı", function() moveTab(-1) end),
				V.act("Sağa Taşı", function() moveTab(1) end),
				V.act("Sekmeleri Sıfırla", function() X.hidden, X.torder = {}, {} applyTabs() V.save() end),
				V.act("Açılış Sekmesi Yap", function() X.home = tname() V.save() toast("Açılışta: " .. X.home) end),
				V.cyc("Sekme dili", "lang", {"Türkçe", "English"}, applyTabs),
			}},
			{title = "Kısayol ve Kilit", rows = {
				{"btn", function() local e = top()[ti] return "Sık: " .. (e and title(e[1]) or "-") end, function()
					ti = ti % math.max(1, math.min(8, #top())) + 1
					local e = top()[ti]
					return "Sık: " .. (e and title(e[1]) or "-")
				end},
				V.act("Sık Kullanılanı Aç/Kapat", function() local e = top()[ti] if e and T[e[1]] then T[e[1]](not S[e[1]]) end end),
				V.act("Son Anahtarı Geri Al", function() if undo and T[undo[1]] then T[undo[1]](undo[2]) toast("Geri alındı: " .. title(undo[1])) else toast("Geri alınacak yok") end end),
				V.act("Menüyü Kilitle", lockMenu),
				V.tg("Basılı tutunca açıklama", "help"),
			}},
			{title = "Görünüm", rows = {
				V.box("Arka plan rengi R,G,B", function() return X.cbg or "" end, function(t) X.cbg = t useMine() end),
				V.box("Vurgu rengi R,G,B", function() return X.cac or "" end, function(t) X.cac = t useMine() end),
				V.box("Sekme rengi R,G,B", function() return X.cbtn or "" end, function(t) X.cbtn = t useMine() end),
				V.act("Temamı Kullan", useMine),
				V.act("Sade Tema", function() X.mine = false lite(true) applyTheme(5) end),
				V.box("Arka plan resim ID (boş = kaldır)", function() return bgIn end, function(t) bgIn = t X.bgid = t:match("%d+") bgSet() V.save() end),
				V.cyc("Yazı boyutu farkı", "font", {0, 1, 2, 3, -1, -2}, fontApply),
				V.tg("Hafif mod (açılışta)", "lite", lite),
				V.tg("Otomatik boyut", "autosize", function(v) if v then autosize() else X.msc = nil if H.place2 then H.place2() end end end),
				V.tg("Sol el düzeni", "lefty", lefty),
			}},
			{title = "Açılış", rows = {
				V.box("Açılış logosundaki ad", function() return X.sname or "" end, function(t) X.sname = t:sub(1, 24) V.save() end),
				V.box("Açılış sesi ID (boş = yok)", function() return X.ssound or "" end, function(t) X.ssound = t:match("%d+") if X.ssound then V.sound(X.ssound) end V.save() end),
			}},
			{title = "Yedek ve Paylaşım", rows = {
				V.tg("Günlük otomatik yedek", "autob", function(v) if v and backup() then toast("Yedek yazıldı") end end),
				V.act("Ayar Kodunu Kopyala", function() V.copy(makeCode()) end),
				V.box("Arkadaşının ayar kodu", function() return codeIn end, function(t) codeIn = t if t ~= "" then useCode(t) end end),
			}},
			{title = "İstatistik ve Rehber", rows = {
				V.rep("Süre ve kullanım", playText),
				V.act("Rehberi Aç", function() H.viewer("Rehber", GUIDE) end),
				V.act("Yenilikler", function() H.showNotes() end),
			}},
		})

		if X.ssound then V.sound(X.ssound) end
		-- menü hazır olunca uygula
		task.spawn(function()
			local t0 = os.clock()
			while alive and not H.M2 and os.clock() - t0 < 30 do task.wait(0.5) end
			local m = H.M2
			if not (m and alive) then return end
			pcall(applyTabs)
			pcall(bgSet)
			if (tonumber(X.font) or 0) ~= 0 then pcall(fontApply) end
			if X.autosize then pcall(autosize) end
						if X.autob then pcall(backup) end
			if not X.guided then X.guided = true dirty = true H.viewer("İlk kullanım", GUIDE) end
		end)
	end)

	-- v5.1: menü yapısı (kategoriler, favoriler, son kullanılanlar, kaydırma, boyut, açıklamalar)
	H.safe("v509", function()
		if type(UI.hx) ~= "table" then UI.hx = {} end
		local X = UI.hx
		local UIS2 = game:GetService("UserInputService")
		local CATS = {
			{"Koruma", "KR", {"Ana", "Anahtarlar", "Merkez", "Şüpheli", "Uyarılar", "Void", "Target"}},
			{"Sosyal", "SS", {"Arkadaş", "Arkadaş+", "Oyuncu", "Oyuncular+", "Sohbet+", "Kaydedilenler", "Büyük Arşiv", "Sunucu+", "Tarama", "Parrot"}},
			{"Hareket", "HR", {"Hareketler", "Vehicle", "Kontrol", "Gezinme"}},
			{"Görünüm", "GR", {"Görsel", "ESP", "Kamera+", "Dünya"}},
			{"Araçlar", "AR", {"Favoriler", "Araçlar", "Oyun", "Araç Kutusu", "Eğlence", "Eklentiler"}},
			{"Sistem", "SY", {"Sistem", "Profiller", "Hatalar", "Log", "Menü", "Kişisel", "Ayar"}},
		}
		local catOf = {}
		for i, c in ipairs(CATS) do for _, n in ipairs(c[3]) do catOf[n] = i end end
		local NAV = {"6 kategori (sol)", "6 kategori (üst)", "Eski sekmeler"}
		local NEW = {["Favoriler"] = true, ["Arkadaş+"] = true, ["Sohbet+"] = true, ["Sunucu+"] = true, ["Kamera+"] = true, ["Dünya"] = true, ["Gezinme"] = true, ["Araç Kutusu"] = true, ["Eğlence"] = true, ["Kişisel"] = true}
		local UIKEYS = {toast = true, hud = true, clock = true, quickbar = true, counterbtn = true, v2btn = true, sfx = true}
		local curCat = 1
		local catBar, recentBar, strip, counter, sizeB, navB, favList
		H.tabErr = {}
		function H.navText() return "Sekme düzeni: " .. NAV[X.nav or 1] end
		local function M() return H.M2 end
		local function new(cls, props, parent)
			local o = Instance.new(cls)
			for k, v in pairs(props) do o[k] = v end
			o.Parent = parent
			return o
		end
		local function mkbtn(parent, text, fn, size, pos, col)
			local b = new("TextButton", {Text = text, Size = size, Position = pos or UDim2.new(), BackgroundColor3 = col or Color3.fromRGB(40, 40, 48),
				TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0, TextWrapped = true, ZIndex = 3}, parent)
			corner(b, 8)
			if fn then bind(b.Activated, function() fn(b) end) end
			return b
		end

		-- 28: düğme açıklamaları (ada göre)
		local DESC = {
			{"Kopyala", "Metni panoya kopyalar"}, {"Sil", "Seçili kaydı kaldırır"}, {"Temizle", "Listeyi boşaltır"}, {"Sıfırla", "Varsayılana döndürür"},
			{"Yenile", "Bilgiyi günceller"}, {"Kaydet", "Şu anki durumu saklar"}, {"Yükle", "Kayıtlı olanı geri getirir"}, {"Katıl", "O sunucuya ışınlanır"},
			{"Işınlan", "Seçilen yere gider"}, {"Git", "Seçilen yere gider"}, {"Dön", "Kayıtlı yere gider"}, {"Ekle", "Listeye yeni kayıt ekler"},
			{"Sıralama", "Liste sırasını değiştirir"}, {"Süzgeç", "Gösterilenleri daraltır"}, {"İzle", "Kamerayı o oyuncuya verir"},
			{"Dışa Aktar", "Dosyaya veya panoya yazar"}, {"Raporu", "Ayrıntılı döküm çıkarır"}, {"Durdur", "Çalışan işlemi keser"},
			{"Oynat", "Seçileni başlatır"}, {"Tara", "Şimdi yeniden kontrol eder"}, {"Seç", "Sıradaki seçeneğe geçer"},
			{":", "Basınca sıradaki değere geçer"},
		}
		function H.desc(title)
			if X.desc == false then return nil end
			for _, d in ipairs(DESC) do if title:find(d[1], 1, true) then return d[2] end end
			return nil
		end

		-- 19, 20: kayıtlı düğmeler
		H.btnReg = {}
		local function recent() if type(X.recent) ~= "table" then X.recent = {} end return X.recent end
		local function favb() if type(X.favb) ~= "table" then X.favb = {} end return X.favb end
		local function refreshRecent() end
		function H.used(id)
			local r = recent()
			local i = table.find(r, id)
			if i then table.remove(r, i) end
			table.insert(r, 1, id)
			while #r > 8 do table.remove(r) end
			dirty = true
			refreshRecent()
		end
		local function label_(id) return id:match("|(.*)$") or (H.INFO2 and H.INFO2[id] and H.INFO2[id][1]) or (H.INFO and H.INFO[id] and H.INFO[id][1]) or id end
		local function run(id)
			local page = id:match("^(.-)|")
			if page then
				if H.lazy and H.lazy[page] then H.renderLazy(page) end
				local f = H.btnReg[id]
				if f then f() else toast("Bu düğme şu an yok: " .. label_(id)) end
			elseif T[id] then
				T[id](not S[id])
				toast(label_(id) .. ": " .. (S[id] and "açık" or "kapalı"))
			end
		end
		function H.renderLazy(name)
			local f = H.lazy and H.lazy[name]
			if not f then return end
			H.lazy[name] = nil
			local ok, err = pcall(f)
			if ok and H.fontApply then pcall(H.fontApply) end
			if not ok then H.tabErr[name] = true warn("[AdminMenu] " .. name .. " çizilemedi: " .. tostring(err)) if H.navApply then H.navApply() end end
		end

		-- 29: hata noktaları
		local MODTAB = {v501 = "Arkadaş+", v502 = "Kişisel", v503 = "Sohbet+", v504 = "Sunucu+", v505 = "Kamera+", v506 = "Gezinme", v507 = "Araç Kutusu", v508 = "Kişisel", v400 = "Hareketler", v401 = "Büyük Arşiv", arkadas = "Arkadaş"}
		local function dot(btn_, on)
			local d = btn_:FindFirstChild("_dot")
			if on and not d then
				d = new("Frame", {Name = "_dot", Size = UDim2.fromOffset(7, 7), Position = UDim2.new(1, -5, 0, 1), BackgroundColor3 = Color3.fromRGB(255, 60, 60), BorderSizePixel = 0, ZIndex = 5}, btn_)
				corner(d, 4)
			elseif d and not on then d:Destroy() end
		end

		function H.navApply()
			local m = M()
			if not m or not catBar then return end
			local nav = X.nav or 1
			local hidden = type(X.hidden) == "table" and X.hidden or {}
			for _, n in ipairs(m.names) do
				local b = m.tabs[n]
				if b then
					b.Visible = (nav == 3 or (catOf[n] or 5) == curCat) and (not hidden[n] or n == "Kişisel")
					dot(b, H.tabErr[n] == true)
					local tag = b:FindFirstChild("_new")
					local isNew = NEW[n] and not (type(X.visited) == "table" and X.visited[n])
					if isNew and not tag then
						new("TextLabel", {Name = "_new", Text = "YENİ", Size = UDim2.fromOffset(24, 9), Position = UDim2.new(0.5, -12, 1, -8), BackgroundTransparency = 1,
							TextColor3 = Color3.fromRGB(80, 255, 150), Font = Enum.Font.GothamBold, TextSize = 8, ZIndex = 4}, b)
					elseif tag and not isNew then tag:Destroy() end
				end
			end
			for _, o in ipairs(m.dock:GetChildren()) do if o:IsA("Frame") then o.Visible = nav == 3 end end
			catBar.Visible = nav ~= 3
			if nav == 1 then
				catBar.Position, catBar.Size = UDim2.fromOffset(6, 44), UDim2.new(0, 56, 1, -106)
			else
				catBar.Position, catBar.Size = UDim2.fromOffset(14, 44), UDim2.new(1, -28, 0, 30)
			end
			catBar.ScrollingDirection = nav == 1 and Enum.ScrollingDirection.Y or Enum.ScrollingDirection.X
			catBar.AutomaticCanvasSize = nav == 1 and Enum.AutomaticSize.Y or Enum.AutomaticSize.X
			catBar.UIListLayout.FillDirection = nav == 1 and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
			for i, c in ipairs(CATS) do
				local b = catBar:FindFirstChild("C" .. i)
				b.Size = nav == 1 and UDim2.fromOffset(54, 40) or UDim2.fromOffset(78, 28)
				b.Text = nav == 1 and (c[2] .. "\n" .. c[1]) or c[1]
				b.TextSize = nav == 1 and 10 or 12
				b.BackgroundColor3 = i == curCat and COL.accent or Color3.fromRGB(40, 40, 48)
				b.TextColor3 = i == curCat and Color3.fromRGB(20, 20, 24) or Color3.new(1, 1, 1)
				local bad = false
				for _, n in ipairs(c[3]) do if H.tabErr[n] then bad = true end end
				dot(b, bad)
			end
			local left = nav == 1 and 68 or 14
			local top = nav == 2 and 78 or 44
			local showRecent = X.recentbar ~= false
			recentBar.Visible = showRecent
			recentBar.Position, recentBar.Size = UDim2.fromOffset(left, top), UDim2.new(1, -left - 14, 0, 22)
			if showRecent then top += 26 end
			m.content.Position = UDim2.fromOffset(left, top)
			m.content.Size = UDim2.new(1, -left - 14, 1, -top - 74)
			strip.Position, strip.Size = UDim2.new(0, left, 1, -73), UDim2.new(1, -left - 274, 0, 14)
		end

		-- 24, 25: pencere boyutu
		local oldPlace = H.place2
		local function applySize()
			local m = M()
			if not m then return end
			local w = math.clamp(tonumber(X.ww) or 1, 0.6, 1)
			local h = math.clamp(tonumber(X.wh) or 1, 0.55, 1)
			m.root.Size = UDim2.fromScale(w, h)
			m.root.Position = UDim2.new(0.5, tonumber(X.mox) or 0, h < 1 and (1 - h / 2) or 0.5, tonumber(X.moy) or 0)
		end
		function H.place2() if oldPlace then oldPlace() end applySize() end

		refreshRecent = function()
			if not recentBar then return end
			for _, o in ipairs(recentBar:GetChildren()) do if o:IsA("TextButton") then o:Destroy() end end
			for i, id in ipairs(recent()) do
				local b = mkbtn(recentBar, label_(id), function() run(id) end, UDim2.fromOffset(96, 22))
				b.LayoutOrder, b.TextTruncate, b.TextWrapped = i, Enum.TextTruncate.AtEnd, false
			end
		end
		local function buildFav()
			if not favList then return end
			for _, o in ipairs(favList:GetChildren()) do if not o:IsA("UIListLayout") then o:Destroy() end end
			local n = 0
			local function row(t, fn) n += 1 local b = mkbtn(favList, t, fn, UDim2.new(1, -6, 0, 30)) b.LayoutOrder, b.TextSize = n, 12 return b end
			row("+ Son kullanılanı favoriye ekle", function()
				local id = recent()[1]
				if not id then toast("Önce bir düğme kullan") return end
				local f = favb()
				if not table.find(f, id) then f[#f + 1] = id dirty = true end
				buildFav()
			end)
			row(X.favdel and "Silme modu: AÇIK (dokunduğunu kaldırır)" or "Silme modu: kapalı", function() X.favdel = not X.favdel buildFav() end)
			local stars = {}
			for k, v in pairs(UI.fav or {}) do if v and T[k] then stars[#stars + 1] = k end end
			table.sort(stars)
			for _, k in ipairs(stars) do
				row(label_(k) .. (S[k] and "  [açık]" or "  [kapalı]"), function()
					if X.favdel then UI.fav[k] = nil dirty = true else run(k) end
					task.defer(buildFav)
				end)
			end
			for _, id in ipairs(favb()) do
				row(label_(id), function()
					if X.favdel then table.remove(favb(), table.find(favb(), id)) dirty = true else run(id) end
					task.defer(buildFav)
				end)
			end
		end

		-- 10: değiştirilen ayarlar
		local function changed()
			local L = {"AÇIK/KAPALI (varsayılandan farklı):"}
			for k, v in pairs(S) do if H.S0[k] ~= nil and H.S0[k] ~= v then L[#L + 1] = "  " .. label_(k) .. ": " .. (v and "açık" or "kapalı") end end
			L[#L + 1] = "SAYILAR:"
			for k, v in pairs(CFG) do if H.CFG0[k] ~= nil and H.CFG0[k] ~= v then L[#L + 1] = "  " .. k .. ": " .. tostring(H.CFG0[k]) .. " -> " .. tostring(v) end end
			table.sort(L, function(a, b) if a:sub(1, 2) == "  " and b:sub(1, 2) == "  " then return a < b end return false end)
			return table.concat(L, "\n")
		end

		table.insert(H.TOOLS2, {page = "Kişisel", cards = {
			{title = "Menü Düzeni", rows = {
				{"btn", H.navText, function() X.nav = (X.nav or 1) % 3 + 1 dirty = true H.navApply() return H.navText() end},
				{"btn", "Son kullanılanlar satırı aç/kapat", function() X.recentbar = X.recentbar == false dirty = true H.navApply() end},
				{"btn", "Düğme açıklamaları aç/kapat", function() X.desc = X.desc == false dirty = true toast("Menüyü yeniden açınca uygulanır") end},
				{"btn", function() return "Gece/gündüz teması: " .. (X.autotheme and "AÇIK" or "kapalı") end, function()
					X.autotheme = not X.autotheme dirty = true H.phase = nil
					return "Gece/gündüz teması: " .. (X.autotheme and "AÇIK" or "kapalı")
				end},
				{"btn", "Değiştirilen Ayarlar", function() H.viewer("Değiştirilen ayarlar", changed()) end},
			}},
		}})

		task.spawn(function()
			local t0 = os.clock()
			while alive and not H.M2 and os.clock() - t0 < 30 do task.wait(0.5) end
			task.wait(1.2)
			local m = H.M2
			if not (m and alive) then return end
			local root2 = m.root
			catBar = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), ZIndex = 3}, root2)
			new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, catBar)
			for i, c in ipairs(CATS) do
				local b = mkbtn(catBar, c[1], function()
					curCat = i
					H.navApply()
					for _, n in ipairs(c[3]) do local tb = m.tabs[n] if tb and tb.Visible then m.M.show(n) break end end
				end, UDim2.fromOffset(54, 40))
				b.Name, b.LayoutOrder = "C" .. i, i
			end
			recentBar = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 3}, root2)
			new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, recentBar)
			-- 8: mini bildirim şeridi
			strip = new("TextLabel", {BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(190, 190, 210), Font = Enum.Font.Gotham, TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "", ZIndex = 3}, root2)
			local oldHook = toastHook
			toastHook = function(msg, src)
				if not (H.toastDrop and H.toastDrop(msg)) then
					strip.Text = os.date("%H:%M ") .. tostring(msg)
					local k = H.classify and H.classify(tostring(msg))
					if k == "bad" or k == "warn" then H.alertAt, H.alertKind = os.clock(), k end
				end
				return oldHook(msg, src)
			end
			local info = new("TextLabel", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 1, -73), Size = UDim2.fromOffset(250, 14),
				TextColor3 = Color3.fromRGB(150, 200, 255), Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = 3}, root2)
			local frames, last = 0, os.clock()
			bind(RS.RenderStepped, function() frames += 1 end)
			task.spawn(function()
				while alive do
					task.wait(1)
					local fps = math.floor(frames / math.max(0.1, os.clock() - last))
					frames, last = 0, os.clock()
					local ping = 0
					pcall(function() ping = math.floor(lp:GetNetworkPing() * 2000) end)
					info.Text = ("FPS %d  ·  %d ms  ·  %d oyuncu  ·  %s"):format(fps, ping, #Players:GetPlayers(), os.date("%H:%M"))
				end
			end)
			-- 22, 23: açık özellik sayacı ve hepsini kapat
			local function onList() local l = {} for k, v in pairs(S) do if v and T[k] and not UIKEYS[k] then l[#l + 1] = k end end return l end
			counter = mkbtn(root2, "Açık: 0", function(b)
				if b:GetAttribute("sure") then
					b:SetAttribute("sure", nil)
					for _, k in ipairs(onList()) do pcall(T[k], false) end
					toast("Açık özellikler kapatıldı")
				else
					b:SetAttribute("sure", true)
					b.Text = "Hepsi kapansın mı?"
					task.delay(3, function() b:SetAttribute("sure", nil) end)
				end
			end, UDim2.fromOffset(84, 30), UDim2.fromOffset(150, 6))
			sizeB = mkbtn(root2, "Yarım / Tam", function()
				local half = (tonumber(X.wh) or 1) < 1
				X.wh, X.ww = half and 1 or 0.65, 1
				dirty = true
				applySize()
			end, UDim2.fromOffset(66, 30), UDim2.fromOffset(238, 6))
			local grab = mkbtn(root2, "//", nil, UDim2.fromOffset(24, 24), UDim2.new(1, -26, 1, -26))
			local drag, from, sw, sh
			bind(grab.InputBegan, function(i)
				if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
					drag, from, sw, sh = i, i.Position, tonumber(X.ww) or 1, tonumber(X.wh) or 1
				end
			end)
			bind(UIS2.InputChanged, function(i)
				if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then
					local v, d = gui.AbsoluteSize, i.Position - from
					X.ww = math.clamp(sw + d.X * 2 / v.X, 0.6, 1)
					X.wh = math.clamp(sh + d.Y * 2 / v.Y, 0.55, 1)
					applySize()
				end
			end)
			bind(UIS2.InputEnded, function(i) if drag and i.UserInputType == drag.UserInputType then drag = nil dirty = true end end)
			-- 9: kaydırarak sekme değiştirme
			local sFrom, sAt, sTouch
			local function inside(o, p) local a, s = o.AbsolutePosition, o.AbsoluteSize return p.X >= a.X and p.Y >= a.Y and p.X <= a.X + s.X and p.Y <= a.Y + s.Y end
			bind(UIS2.InputBegan, function(i)
				if i.UserInputType == Enum.UserInputType.Touch and root2.Visible and inside(m.content, i.Position) then sTouch, sFrom, sAt = i, i.Position, os.clock() end
			end)
			bind(UIS2.InputEnded, function(i)
				if i ~= sTouch then return end
				sTouch = nil
				local d = i.Position - sFrom
				if drag or os.clock() - sAt > 0.5 or math.abs(d.X) < 110 or math.abs(d.Y) > 60 then return end
				local pg = m.pages[m.M.page]
				if not pg then return end
				for _, c in ipairs(pg:GetChildren()) do if c:IsA("ScrollingFrame") and c.ScrollingDirection == Enum.ScrollingDirection.X then return end end
				local vis = {}
				for _, n in ipairs(m.names) do local b = m.tabs[n] if b and b.Visible then vis[#vis + 1] = {n, b.LayoutOrder} end end
				table.sort(vis, function(a, b) return a[2] < b[2] end)
				for k, e in ipairs(vis) do
					if e[1] == m.M.page then
						local o = vis[k + (d.X < 0 and 1 or -1)]
						if o then m.M.show(o[1]) end
						break
					end
				end
			end)
			-- favoriler sayfası
			local fp = m.pages["Favoriler"]
			if fp then
				favList = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
					CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, fp)
				new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, favList)
			end
			-- 18: her sekmenin üstünde arama (o sekmedeki düğmeleri süzer)
			local function filterPage()
				local n = m.M.page
				if n == "Anahtarlar" or n == "Oyuncu" or not m.pages[n] then return end
				local q = m.search.Text:lower()
				for _, o in ipairs(m.pages[n]:GetDescendants()) do
					local par = o.Parent
					if o:IsA("GuiObject") and par:IsA("ScrollingFrame") and par:FindFirstChildOfClass("UIListLayout") then
						local t
						if o:IsA("TextButton") then t = o.Text
						elseif o:IsA("Frame") then local l = o:FindFirstChildOfClass("TextLabel") t = l and l.Text end
						if t then
							local hide = q ~= "" and not t:lower():find(q, 1, true)
							if hide and o.Visible then o:SetAttribute("AMHid", true) o.Visible = false
							elseif not hide and o:GetAttribute("AMHid") then o:SetAttribute("AMHid", nil) o.Visible = true end
						end
					end
				end
			end
			bind(m.search:GetPropertyChangedSignal("Text"), filterPage)
			-- sekme açılışı: tembel çizim, kategori, son sekme
			local show0 = m.M.show
			m.M.show = function(n)
				if not m.pages[n] then return end
				H.renderLazy(n)
				if type(X.visited) ~= "table" then X.visited = {} end
				X.visited[n] = true
				X.last = n
				dirty = true
				if catOf[n] then curCat = catOf[n] end
				local changedPage = m.M.page ~= n
				show0(n)
				if n ~= "Anahtarlar" and n ~= "Oyuncu" then
					if changedPage then m.search.Text = "" end
					m.search.PlaceholderText = "Bu sekmede ara…"
					m.search.Visible = true
				end
				if n == "Favoriler" then buildFav() end
				H.navApply()
			end
			m.show = m.M.show
			for mod, tab in pairs(MODTAB) do if H.errtxt[mod] then H.tabErr[tab] = true end end
			if #H.fails > 0 then H.tabErr["Hatalar"] = true end
			-- 26: balon durum rengi, 7: gece/gündüz, 22: sayaç
			task.spawn(function()
				while alive do
					pcall(function()
						local hot = H.alertAt and os.clock() - H.alertAt < 12
						m.stroke.Color = hot and (H.alertKind == "bad" and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(255, 190, 60)) or Color3.fromRGB(80, 220, 120)
						if not counter:GetAttribute("sure") then counter.Text = "Açık: " .. #onList() .. "\nkapat" end
						if X.autotheme then
							local h = tonumber(os.date("%H"))
							local p = (h >= 7 and h < 19) and 4 or 8
							if H.phase ~= p then H.phase = p applyTheme(p) H.navApply() end
						end
					end)
					task.wait(1)
				end
			end)
			H.place2()
			refreshRecent()
			local start = (X.home and m.pages[X.home] and X.home) or (X.last and m.pages[X.last] and X.last) or "Ana"
			m.M.show(start)
		end)
	end)

	-- v5.2: araç kontrolü (fly çakışması, uzaktan kumanda, indirme, getirme, hedefe sürme)
	H.safe("v510", function()
		if type(UI.hx) ~= "table" then UI.hx = {} end
		local X = UI.hx
		local V = H.veh
		local function release()
			V.goal, V.land, V.boost = nil, false, 1
			flyUp = 0
			if H.vin then H.vin.f, H.vin.r = 0, 0 end
			V.dropAll()
		end
		local setFly, setVfly = T.fly, T.vfly
		if setFly and setVfly then
			T.vfly = function(v)
				if v and S.fly then setFly(false) end
				setVfly(v)
				if not v then
					if S.vnoclip and T.vnoclip then T.vnoclip(false) end -- havada bırakınca haritanın altına düşmesin
					release()
				end
			end
			T.fly = function(v)
				if v then
					for _, k in ipairs({"vfly", "vspin", "vhold", "vaim", "vnoclip"}) do
						if S[k] and T[k] then T[k](false) end
					end
					release()
					local h = hum()
					if h and h.SeatPart then h.Sit = false h.Jump = true task.wait(0.15) end -- araçtan in, sonra uç
				end
				setFly(v)
			end
		end
		local function target()
			local e = V.list[#V.list]
			if e and e.seat:IsDescendantOf(workspace) then return e, e.seat.AssemblyRootPart end
		end
		function H.vehDist()
			local r = root()
			local _, p = target()
			return r and p and math.floor((p.Position - r.Position).Magnitude) or nil
		end
		function H.vehBring()
			local r, h = root(), hum()
			local e, p = target()
			if not (r and p) then toast("Araç yok ya da yüklü değil") return end
			if h and h.SeatPart then toast("Zaten araçtasın") return end
			local occ = e.seat:IsA("VehicleSeat") and e.seat.Occupant
			if occ and occ.Parent ~= lp.Character then toast("Araçta başkası var") return end
			V.goal = nil
			p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			p.CFrame = CFrame.new(r.Position + r.CFrame.LookVector * 12 + Vector3.new(0, 4, 0)) * p.CFrame.Rotation
			toast("Araç yanına getirildi (sunucu izin verirse kalır)")
		end
		function H.vehCam()
			X.vcam = X.vcam == false
			dirty = true
			toast("Araç kamerası: " .. (X.vcam ~= false and "AÇIK" or "kapalı"))
		end
		-- uzaktan kumanda: kamera araca geçer, karakterin yerinde bekler
		local camOn, hold = false, nil
		bind(RS.Heartbeat, function()
			local r, h = root(), hum()
			local e = S.vfly and target() or nil
			local remote = e ~= nil and r ~= nil and h ~= nil and h.SeatPart == nil
			local cam = workspace.CurrentCamera
			if remote and X.vcam ~= false then
				if cam.CameraSubject ~= e.seat then cam.CameraSubject = e.seat end
				camOn = true
			elseif camOn then
				camOn = false
				if h then cam.CameraSubject = h end
			end
			if remote and X.vstay ~= false then
				hold = hold or r.CFrame
				r.CFrame = hold
				r.AssemblyLinearVelocity = Vector3.zero
			else
				hold = nil
			end
		end)
		bind(lp.CharacterAdded, function() hold = nil camOn = false end)
		-- uzaktaki araç akıştan çıkmasın
		task.spawn(function()
			while alive do
				task.wait(2)
				if S.vfly or S.vspin then
					local e = V.list[#V.list]
					local pos = e and (e.seat:IsDescendantOf(workspace) and e.seat.Position or e.pos)
					if pos and workspace.StreamingEnabled then pcall(function() lp:RequestStreamAroundAsync(pos, 3) end) end
				end
			end
		end)
		local pointTxt = "yok"
		for _, pg in ipairs(H.TOOLS) do
			if pg.page == "Vehicle" then
				table.insert(pg.cards, 2, {title = "Kolay Kontrol", rows = {
					{"btn", "Vehicle Fly Aç / Kapat", function() T.vfly(not S.vfly) end},
					{"btn", "Yavaşça İndir", function() if not S.vfly then T.vfly(true) end V.goal = nil V.land = true end},
					{"btn", "Bana Getir", function() H.vehBring() end},
					{"btn", "Araç Kamerası Aç/Kapat", function() H.vehCam() end},
					{"btn", function() return "Karakterim yerinde kalsın: " .. (X.vstay ~= false and "AÇIK" or "kapalı") end, function()
						X.vstay = X.vstay == false dirty = true
						return "Karakterim yerinde kalsın: " .. (X.vstay ~= false and "AÇIK" or "kapalı")
					end},
					{"btn", "Buraya Hedef Koy", function() local r = root() if r then V.point = r.Position pointTxt = math.floor(r.Position.X) .. ", " .. math.floor(r.Position.Z) toast("Hedef kondu") end end},
					{"btn", "Aracı Hedefe Sür", function()
						if not V.point then toast("Önce hedef koy") return end
						if not S.vfly then T.vfly(true) end
						V.land, V.goal = false, V.point + Vector3.new(0, 8, 0)
					end},
					{"stat", "Hedef", function() return pointTxt end},
				}})
			end
		end
	end)

	-- Menü 1 sayfaları
	for _, pg in ipairs(H.TOOLS) do
		local page = newPage(pg.page, "grid")
		for _, cd in ipairs(pg.cards) do
			section(page, cd.title)
			for _, row in ipairs(cd.rows) do
				local k = row[1]
				if k == "btn" then
					local t = row[2]
					local b = btn(page, type(t) == "function" and t() or t, function(bb)
						local r = row[3](bb)
						if type(r) == "string" then bb.Text = r end
					end, type(t) == "string" and t or cd.title)
					if type(t) == "function" then H.dyn[#H.dyn + 1] = {b, t} end
				elseif k == "tog" then
					tog(page, H.INFO2[row[2]][1], row[2], H.ONCH[row[2]])
				elseif k == "step" then
					stepBtn(page, row[2], row[3], row[4], row[5], row[6])
				elseif k == "stat" then
					local b = btn(page, row[2] .. ": -", nil, row[2])
					H.stats[#H.stats + 1] = {b, row[2], row[3]}
				elseif k == "report" then
					if row[6] then
						btn(page, tostring(row[2]) .. ": Aç", function() row[6]() end, tostring(row[2]))
					else
						btn(page, "Büyük Aç: " .. tostring(row[2]), function() H.viewer(row[2], row[3]()) end, tostring(row[2]))
					end
				elseif k == "plist" then
					local which = row[2]
					local b = btn(page, H.selText(which), function(bb) bb.Text = H.selCycle(which) end, "hedef oyuncu sec")
					H.dyn[#H.dyn + 1] = {b, function() return H.selText(which) end}
				elseif k == "box" then
					local b = btn(page, row[2], nil, row[2])
					b.TextXAlignment = Enum.TextXAlignment.Left
					b.TextSize = 12
					local tb = H.boxIn(b, row[3](), 0.45)
					bind(tb.FocusLost, function() row[4](tb.Text) end)
					H.boxRef[#H.boxRef + 1] = function() tb.Text = tostring(row[3]()) end
				end
			end
		end
	end
	if tabs["Eklenti"] then tabs["Eklenti"].LayoutOrder = 9999 end

	H.widgetsRebuild()

	-- bildirimlere ses
	local oldToast = toastHook
	toastHook = function(msg, src)
		if H.toastDrop and H.toastDrop(msg) then H.nextIcon, H.nextAction = nil, nil return end
		if H.alertSound then pcall(H.alertSound, msg) else H.sfx("note") end
		oldToast(msg, src)
	end
end)

H.m2ok, H.m2err = pcall(function()
	local TweenService = game:GetService("TweenService")
	local WHITE = Color3.new(1, 1, 1)
	local GRAY = Color3.fromRGB(150, 150, 165)
	local DARK = Color3.fromRGB(20, 20, 24)
	local CARD = Color3.fromRGB(22, 22, 27)
	local FIELD = Color3.fromRGB(40, 40, 48)
	local STAR = Color3.fromRGB(255, 200, 60)

	local M = {
		renders = {}, themed = {}, esp = H.espSel, hl = {}, espAll = false,
		page = "Ana", cat = "Hepsi", quickRows = {}, plRows = {},
		rowOfPlayer = {}, dist = {}, rowOf = {}, logRows = {}, fn = 0, ft = 0,
	}
	if type(UI.fav) ~= "table" then
		UI.fav = {fly = true, noclip = true, speed = true, infjump = true, antifling = true, antivoid = true}
	end

	local INFO = {
		fly = {"Fly", "Havada özgürce uç"},
		noclip = {"Noclip", "Duvarlardan geç"},
		speed = {"Hız", "Yürüme hızını artır"},
		infjump = {"Sonsuz Zıplama", "Havada tekrar zıpla"},
		zoom = {"Sınırsız Zoom", "Kamera uzaklığını aç"},
		antifling = {"Anti-Fling", "Fırlatılmaya karşı koru"},
		anticar = {"Anti-CarFling", "Hızlı araç ve cisimleri etkisiz bırak"},
		antiseat = {"Anti-Seat Fling", "Hızlı koltuk ve araçlara karşı"},
		antivoid = {"Anti-Void", "Boşluğa düşmeyi engelle"},
		antiragdoll = {"Anti-Ragdoll", "Düşme ve ragdoll engeli"},
		antisit = {"Anti-Sit", "Zorla oturtmayı engelle"},
		antitp = {"Anti-TP", "Zorla ışınlanmayı engelle"},
		antiattach = {"Anti-Attach", "Weld ve güç nesnelerini sil"},
		antifreeze = {"Anti-Freeze", "Anchor ve dondurmayı çöz"},
		antislow = {"Anti-Yavaşlatma", "Hız ve zıplama düşürmeyi engelle"},
		antifall = {"Anti-Fall", "Düşme hızını kır"},
		anticam = {"Anti-Camera Lock", "Kamera kilidini kır"},
		antibang = {"Anti-Bang", "Yakın takipte void'e geç"},
		antidev = {"Anti-Dev Boy", "Dev avatarları saydamlaştır"},
		antilag = {"Anti-Lag", "Parçacık ve ışıkları kapat"},
		antisound = {"Anti-Ses Spam", "Diğer oyuncuların sesini kıs"},
		antifx = {"Anti-Blur/Flash", "Ekran efektlerini kapat"},
		antiafk = {"Anti-AFK", "Boşta kalma atmasını engelle"},
		antispam = {"Anti-Chat Spam", "Tekrarlanan mesajları gizle"},
		voidhold = {"Void'de Kal", "Sen kapatana kadar void'de dur"},
		quickbar = {"Hızlı Bar", "Ekranda void kısayolları"},
		counterbtn = {"Counter Butonu", "Ekranda Counterattack düğmesi"},
		v2btn = {"Void v2 Butonu", "Ekranda Void v2 düğmesi"},
		toast = {"Bildirim", "Kısa uyarı yazıları"},
		hud = {"Ekran Bilgisi", "Alt barda sürüm, FPS, ping, koruma"},
		anticarmax = {"Anti-Araç Maks", "Ağır araçların çarpışmasını kapat"},
		esp = {"ESP (herkes)", "Tüm oyuncuları işaretle"},
		avatarwatch = {"Avatar Kopya Uyarısı", "Avatarını kopyalayanı bildir"},
		clock = {"Saat", "Sağ üstte tarih ve saat"},
	}
	H.INFO = INFO
	for k, v in pairs(H.INFO2 or {}) do INFO[k] = v end
	local CATS = {
		Hareket = {"fly", "noclip", "speed", "infjump", "zoom"},
		Koruma = {"antifling", "anticar", "antiseat", "antivoid", "antiragdoll", "antisit", "antitp",
			"antiattach", "antifreeze", "antislow", "antifall", "anticam", "antibang", "anticarmax", "antifling2", "anticlickfling", "esyaanti", "devlaganti", "atesanti"},
		["Gelişmiş"] = {"antidev", "antilag", "antisound", "antifx", "antiafk", "antispam", "avatarwatch", "esyahide", "friendon", "friendbell", "saveall"},
	}
	CATS["Görsel"] = {"esp", "esp2", "streamassist", "clock"}
	CATS["Kontrol"] = {"cspin", "orbit", "jpset", "antifall", "fovset", "freecam", "flypanel"}
	CATS["Araç"] = {"vfly", "vaim", "vhold", "vnoclip", "vmulti", "vspin", "vanti"}
	local CAT_ORDER = {"Hareket", "Araç", "Kontrol", "Koruma", "Gelişmiş", "Görsel"}
	local ORDER = {}
	M.catOf = {}
	for _, c in ipairs(CAT_ORDER) do
		for _, k in ipairs(CATS[c]) do
			ORDER[#ORDER + 1] = k
			M.catOf[k] = c
		end
	end

	------------------------------------------------------------
	-- küçük yardımcılar
	------------------------------------------------------------
	local function mk(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end

	local function themed(obj, fn)
		M.themed[#M.themed + 1] = {obj, fn}
		fn()
	end
	paint(function()
		for i = #M.themed, 1, -1 do
			local e = M.themed[i]
			if e[1].Parent then pcall(e[2]) else table.remove(M.themed, i) end
		end
		if M.sync then M.sync() end
		if M.show and M.page then pcall(M.show, M.page) end
	end)

	function M.sync()
		for sw, r in pairs(M.renders) do
			if sw.Parent then pcall(r) else M.renders[sw] = nil end
		end
	end

	local function mkSwitch(parent, getFn, setFn)
		local sw = mk("TextButton", {
			AutoButtonColor = false, Text = "", BorderSizePixel = 0, BackgroundColor3 = FIELD,
			Size = UDim2.fromOffset(42, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0),
		}, parent)
		corner(sw, 11)
		local knob = mk("Frame", {
			Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3),
			BackgroundColor3 = WHITE, BorderSizePixel = 0,
		}, sw)
		corner(knob, 8)
		local first = true
		local function render()
			local on = getFn() == true
			local pos = UDim2.fromOffset(on and 23 or 3, 3)
			if first then
				knob.Position = pos
				first = false
			else
				TweenService:Create(knob, TweenInfo.new(0.12), {Position = pos}):Play()
			end
			sw.BackgroundColor3 = on and COL.tabOn or FIELD
		end
		bind(sw.Activated, function() setFn(not getFn()) end)
		M.renders[sw] = render
		render()
		return sw
	end

	local function label(parent, props)
		props.BackgroundTransparency = 1
		props.Font = props.Font or Enum.Font.Gotham
		props.TextSize = props.TextSize or 12
		props.TextColor3 = props.TextColor3 or WHITE
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
		return mk("TextLabel", props, parent)
	end

	local function card(parent, title, x, w, y, h)
		local f = mk("Frame", {
			BackgroundColor3 = CARD, BackgroundTransparency = 0.1, BorderSizePixel = 0,
			Position = UDim2.new(x, 0, y, 0), Size = UDim2.new(w, 0, h, 0),
		}, parent)
		corner(f, 14)
		mk("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 195))}, f)
		local cst = mk("UIStroke", {Thickness = 1, Color = Color3.fromRGB(70, 70, 82), Transparency = 0.5}, f)
		themed(cst, function() cst.Color = COL.accent:Lerp(Color3.fromRGB(70, 70, 82), 0.6) end)
		local t = label(f, {
			Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18),
			Text = title, Font = Enum.Font.GothamBold, TextSize = 14,
		})
		local ul = mk("Frame", {Position = UDim2.fromOffset(12, 27), Size = UDim2.fromOffset(44, 3), BorderSizePixel = 0}, f)
		corner(ul, 2)
		themed(ul, function() ul.BackgroundColor3 = COL.accent end)
		local body = mk("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 32),
			Size = UDim2.new(1, -16, 1, -40), CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 2,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, f)
		mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, body)
		-- başlığa dokununca kart kapanır/açılır
		local fold = mk("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 0, 30)}, f)
		local full
		bind(fold.Activated, function()
			if body.Visible then
				full = f.Size
				body.Visible = false
				f.ClipsDescendants = true
				f.Size = UDim2.new(full.X.Scale, full.X.Offset, 0, 36)
			else
				body.Visible = true
				f.Size = full
			end
		end)
		return f, body, t
	end

	local function hover(b)
		bind(b.MouseEnter, function() TweenService:Create(b, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(58, 58, 72)}):Play() end)
		bind(b.MouseLeave, function() TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = FIELD}):Play() end)
	end

	local function pill(parent, text, cb, order, h)
		local b = mk("TextButton", {
			Size = UDim2.new(1, -4, 0, h or 34), BackgroundColor3 = FIELD, BorderSizePixel = 0,
			Text = text, TextColor3 = WHITE, Font = Enum.Font.GothamMedium, TextSize = 13,
			TextWrapped = true, LayoutOrder = order or 0,
		}, parent)
		corner(b, 10)
		hover(b)
		local bs = mk("UIStroke", {Thickness = 1, Transparency = 0.75, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
		themed(bs, function() bs.Color = COL.accent end)
		bind(b.MouseButton1Down, function() TweenService:Create(bs, TweenInfo.new(0.08), {Transparency = 0, Thickness = 2}):Play() end)
		bind(b.MouseButton1Up, function() TweenService:Create(bs, TweenInfo.new(0.25), {Transparency = 0.75, Thickness = 1}):Play() end)
		if cb then bind(b.Activated, function() cb(b) end) end
		return b
	end

	local function pillRow(parent, t1, f1, t2, f2, order)
		local r = mk("Frame", {Size = UDim2.new(1, -4, 0, 32), BackgroundTransparency = 1, LayoutOrder = order}, parent)
		local function half(t, f, xs, xo)
			local b = mk("TextButton", {
				Position = UDim2.new(xs, xo, 0, 0), Size = UDim2.new(0.5, -2, 1, 0),
				BackgroundColor3 = FIELD, BorderSizePixel = 0, Text = t, TextColor3 = WHITE,
				Font = Enum.Font.GothamMedium, TextSize = 12, TextWrapped = true,
			}, r)
			corner(b, 10)
			hover(b)
			bind(b.Activated, function() f(b) end)
			return b
		end
		return half(t1, f1, 0, 0), half(t2, f2, 0.5, 2)
	end

	local function statRow(parent, caption, order)
		local f = mk("Frame", {Size = UDim2.new(1, -4, 0, 28), BackgroundTransparency = 1, LayoutOrder = order}, parent)
		label(f, {Size = UDim2.new(0.5, 0, 1, 0), Text = caption, TextColor3 = GRAY})
		return label(f, {
			Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), Text = "-",
			Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right,
		})
	end

	local function stepRow(parent, name, key, lo, hi, step, order)
		local f = mk("Frame", {Size = UDim2.new(1, -4, 0, 50), BackgroundTransparency = 1, LayoutOrder = order}, parent)
		label(f, {Size = UDim2.new(1, -112, 0, 30), Text = name, TextSize = 12, TextWrapped = true})
		local val = mk("TextBox", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -30, 0, 1), Size = UDim2.fromOffset(46, 28),
			BackgroundColor3 = FIELD, BorderSizePixel = 0, ClearTextOnFocus = false, TextColor3 = WHITE,
			Font = Enum.Font.GothamBold, TextSize = 13, Text = "",
		}, f)
		corner(val, 8)
		local bar = mk("Frame", {
			Position = UDim2.new(0, 2, 1, -14), Size = UDim2.new(1, -8, 0, 8), BackgroundColor3 = FIELD, BorderSizePixel = 0,
		}, f)
		corner(bar, 4)
		local fill = mk("Frame", {Size = UDim2.fromScale(0, 1), BorderSizePixel = 0}, bar)
		corner(fill, 4)
		themed(fill, function() fill.BackgroundColor3 = COL.tabOn end)
		local function show()
			val.Text = tostring(CFG[key])
			fill.Size = UDim2.fromScale(math.clamp((CFG[key] - lo) / (hi - lo), 0, 1), 1)
		end
		show()
		local function setv(v)
			v = math.clamp(v, lo, hi)
			CFG[key] = math.floor(v * 100 + 0.5) / 100
			show()
			for _, fn in ipairs(H.stepRef) do pcall(fn) end
			dirty = true
		end
		local function bump(d) setv(CFG[key] + d * step) end
		bind(val.FocusLost, function()
			local n = tonumber(val.Text)
			if n then setv(n) else show() end
		end)
		local dragging = false
		local function fromX(x)
			local t = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
			setv(math.floor((lo + (hi - lo) * t) / step + 0.5) * step)
		end
		bind(bar.InputBegan, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				fromX(i.Position.X)
			end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				fromX(i.Position.X)
			end
		end)
		bind(UIS.InputEnded, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end)
		H.stepRef[#H.stepRef + 1] = function() if f.Parent then show() end end
		local function sbtn(txt, xo, d)
			local bb = mk("TextButton", {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xo, 0, 1), Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = FIELD, BorderSizePixel = 0, Text = txt, TextColor3 = WHITE,
				Font = Enum.Font.GothamBold, TextSize = 16,
			}, f)
			corner(bb, 14)
			bind(bb.Activated, function() bump(d) end)
		end
		sbtn("-", -78, -1)
		sbtn("+", 0, 1)
		return f
	end

	local function toggleRow(parent, key, order, withStar)
		local info = INFO[key]
		local row = mk("Frame", {Size = UDim2.new(1, -4, 0, 42), BackgroundTransparency = 1, LayoutOrder = order}, parent)
		local rightPad = withStar and -88 or -54
		label(row, {
			Position = UDim2.fromOffset(2, 3), Size = UDim2.new(1, rightPad, 0, 18), Text = info[1],
			Font = Enum.Font.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
		})
		label(row, {
			Position = UDim2.fromOffset(2, 21), Size = UDim2.new(1, rightPad, 0, 16), Text = info[2],
			TextSize = 11, TextColor3 = GRAY, TextTruncate = Enum.TextTruncate.AtEnd,
		})
		mkSwitch(row, function() return S[key] end, function(v) if T[key] then T[key](v) end end)
		if withStar then
			local st = mk("TextButton", {
				BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -48, 0.5, 0),
				Size = UDim2.fromOffset(28, 28), Font = Enum.Font.GothamBold, TextSize = 18, Text = "",
			}, row)
			local function r()
				st.Text = UI.fav[key] and "★" or "☆"
				st.TextColor3 = UI.fav[key] and STAR or GRAY
			end
			r()
			bind(st.Activated, function()
				UI.fav[key] = (not UI.fav[key]) or nil
				r()
				dirty = true
				M.rebuildQuick()
				M.applyFilter()
			end)
		end
		return row
	end

	------------------------------------------------------------
	-- ANA ÇERÇEVE: üst çubuk, içerik, alt dock
	------------------------------------------------------------
	local root2 = mk("Frame", {
		Name = "Menu2", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 0,
	}, gui)

	do
		local bd = mk("Frame", {
			Name = "Backdrop", BackgroundColor3 = COL.bg, BackgroundTransparency = 0.12, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 0,
		}, root2)
		paint(function() bd.BackgroundColor3 = COL.bg end)
		H.bd2 = bd
		if UI.bdt then bd.BackgroundTransparency = UI.bdt end
		H.bgAdd(bd, true)
		if H.deepAdd then pcall(H.deepAdd, bd) end
		H.partAdd(bd)
	end

	do
		-- boyut / konum
		root2.AnchorPoint = Vector2.new(0.5, 0.5)
		function H.place2()
			local X = type(UI.hx) == "table" and UI.hx or {}
			root2.Position = UDim2.new(0.5, tonumber(X.mox) or 0, 0.5, tonumber(X.moy) or 0)
			local sc = root2:FindFirstChild("_AM_SC")
			if not sc then
				sc = Instance.new("UIScale")
				sc.Name = "_AM_SC"
				sc.Parent = root2
			end
			sc.Scale = tonumber(X.msc) or 1
			root2:SetAttribute("AMScale", sc.Scale)
		end
		H.place2()
		-- yavaşça süzülen ışıklar (arka plan)
		local aurora = mk("Frame", {Name = "Aurora", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 0}, root2)
		local COLS = {Color3.fromRGB(120, 80, 255), Color3.fromRGB(0, 200, 220), Color3.fromRGB(255, 70, 160), Color3.fromRGB(60, 120, 255)}
		local orbs = {}
		for i = 1, 4 do
			local o = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(180 + i * 30, 180 + i * 30), BackgroundColor3 = COLS[i], BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 0}, aurora)
			corner(o, 200)
			orbs[i] = o
		end
		local acc = 0
		bind(RS.Heartbeat, function(dt)
			acc += dt
			if acc < 1 / 30 then return end
			acc = 0
			local X = type(UI.hx) == "table" and UI.hx or {}
			aurora.Visible = not X.noaurora
			if not root2.Visible or not aurora.Visible then return end
			local t = os.clock() * 0.12
			for i, o in ipairs(orbs) do
				o.Position = UDim2.fromScale(0.5 + math.sin(t * (1 + i * 0.3) + i * 2) * 0.42, 0.5 + math.cos(t * (0.8 + i * 0.2) + i) * 0.38)
			end
		end)
	end

	local ttl = label(root2, {
		Position = UDim2.fromOffset(14, 4), Size = UDim2.fromOffset(96, 20), Text = (type(UI.hx) == "table" and type(UI.hx.sname) == "string" and UI.hx.sname ~= "") and UI.hx.sname or "Admin Menü",
		Font = Enum.Font.GothamBold, TextSize = 15,
	})
	local sub = label(root2, {
		Position = UDim2.fromOffset(14, 22), Size = UDim2.fromOffset(130, 14), Text = "by rip · v" .. H.VER,
		Font = Enum.Font.GothamMedium, TextSize = 11,
	})
	themed(sub, function() sub.TextColor3 = COL.accent end)

	do
		local hl = mk("Frame", {Name = "HeadLine", Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 2), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = 2}, root2)
		corner(hl, 1)
		local hg = mk("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1)})}, hl)
		themed(hl, function() hl.BackgroundColor3 = COL.accent end)
		local dotf = mk("Frame", {Position = UDim2.fromOffset(4, 10), Size = UDim2.fromOffset(6, 20), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = 2}, root2)
		corner(dotf, 3)
		themed(dotf, function() dotf.BackgroundColor3 = COL.accent end)
	end

	local search2 = mk("TextBox", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -198, 0, 6), Size = UDim2.fromOffset(190, 30),
		BackgroundColor3 = FIELD, BorderSizePixel = 0, ClearTextOnFocus = false, PlaceholderText = "Ara…",
		PlaceholderColor3 = GRAY, Text = "", TextColor3 = WHITE, Font = Enum.Font.Gotham, TextSize = 13,
	}, root2)
	corner(search2, 15)

	local content = mk("Frame", {
		BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 44), Size = UDim2.new(1, -28, 1, -102),
	}, root2)

	local pages2, tabs2 = {}, {}
	local function newPage(name)
		local p = mk("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false}, content)
		pages2[name] = p
		return p
	end

	local dock = mk("ScrollingFrame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(600, 48),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0, BackgroundColor3 = Color3.fromRGB(18, 18, 22),
		BackgroundTransparency = 0.05, BorderSizePixel = 0,
	}, root2)
	corner(dock, 22)
	local dst = mk("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(70, 70, 82), Transparency = 0.35}, dock)
	themed(dst, function() dst.Color = COL.accent end)
	local dockLay = mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4),
		VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
	}, dock)
	local function fitDock()
		local need = dockLay.AbsoluteContentSize.X + 16
		dock.Size = UDim2.fromOffset(math.max(120, math.min(need, gui.AbsoluteSize.X - 16)), 48)
	end
	bind(dockLay:GetPropertyChangedSignal("AbsoluteContentSize"), fitDock)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, dock)

	local TAB_NAMES = {"Ana", "Favoriler", "Anahtarlar", "Oyuncu", "Arkadaş", "Arkadaş+", "Sohbet+", "Sunucu+", "Şüpheli", "Tarama", "Merkez", "Kaydedilenler", "Büyük Arşiv", "Görsel", "ESP", "Oyuncular+", "Hareketler", "Vehicle", "Kontrol", "Araçlar", "Oyun", "Target", "Parrot", "Void", "Eklentiler", "Sistem", "Profiller", "Uyarılar", "Hatalar", "Log", "Kamera+", "Dünya", "Gezinme", "Araç Kutusu", "Eğlence", "Kişisel", "Menü", "Ayar"}
	local TAB_GROUP_END = {["Sunucu+"] = true, ["Büyük Arşiv"] = true, Kontrol = true, Void = true, Eklentiler = true, ["Uyarılar"] = true}

	function M.show(name)
		M.page = name
		for n, p in pairs(pages2) do p.Visible = (n == name) end
		for n, b in pairs(tabs2) do
			local on = (n == name)
			b.BackgroundTransparency = on and 0 or 1
			b.BackgroundColor3 = on and COL.accent or WHITE
			b.TextColor3 = on and DARK or Color3.fromRGB(200, 200, 210)
		end
		search2.PlaceholderText = (name == "Oyuncu") and "Oyuncu ara…" or "Anahtar ara…"
		search2.Visible = (name == "Anahtarlar" or name == "Oyuncu")
		local tb0 = tabs2[name]
		if tb0 then
			task.defer(function()
				pcall(function()
					local tx = tb0.AbsolutePosition.X - dock.AbsolutePosition.X + dock.CanvasPosition.X - (dock.AbsoluteSize.X - tb0.AbsoluteSize.X) / 2
					local mx = math.max(0, dock.AbsoluteCanvasSize.X - dock.AbsoluteSize.X)
					TweenService:Create(dock, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {CanvasPosition = Vector2.new(math.clamp(tx, 0, mx), 0)}):Play()
				end)
			end)
		end
		local pg = pages2[name]
		if pg and not UI.noanim then
			pg.Position = UDim2.fromOffset(18, 0)
			TweenService:Create(pg, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new()}):Play()
		end
	end

	for i, n in ipairs(TAB_NAMES) do
		local b = mk("TextButton", {
			AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36), BackgroundColor3 = WHITE,
			BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = n,
			Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE, LayoutOrder = i * 2,
		}, dock)
		corner(b, 16)
		if UI.tabsz then b.TextSize = UI.tabsz end
		mk("UIPadding", {PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7)}, b)
		tabs2[n] = b
		bind(b.Activated, function() M.show(n) end)
		newPage(n)
		if TAB_GROUP_END[n] then
			mk("Frame", {Size = UDim2.fromOffset(2, 20), BackgroundColor3 = Color3.fromRGB(90, 90, 105), BorderSizePixel = 0, LayoutOrder = i * 2 + 1}, dock)
		end
	end

	-- küçült / aç
	local open2 = mk("TextButton", {
		Position = UDim2.new(0, 10, 0.45, 0), Size = UDim2.fromOffset(46, 46), Text = "",
		AutoButtonColor = false, Visible = false,
	}, gui)
	corner(open2, 12)
	paint(function() open2.BackgroundColor3 = COL.bg end)
	local open2Stroke = mk("UIStroke", {Thickness = 1.5}, open2)
	paint(function() open2Stroke.Color = COL.tabOn end)
	gripIcon(open2, 8, 3)

	local function toggle2()
		local show = not root2.Visible
		root2.Visible = show
		open2.Visible = not show
		if show then H.popIn(root2) else H.sfx("close") end
	end
	makeDrag(open2, open2, toggle2)

	local closeB = mk("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -150, 0, 6), Size = UDim2.fromOffset(34, 30),
		BackgroundColor3 = FIELD, BorderSizePixel = 0, Text = "–", TextColor3 = WHITE,
		Font = Enum.Font.GothamBold, TextSize = 18,
	}, root2)
	corner(closeB, 15)
	bind(closeB.Activated, toggle2)

	-- RightShift ve eski çağrılar için tek giriş noktası
	H.toggleMenu = function()
		if UI.layout == 2 then
			toggle2()
		else
			local show = not main.Visible
			main.Visible = show
			openB.Visible = not show
			if show then H.popIn(main) else H.sfx("close") end
		end
	end

	------------------------------------------------------------
	-- SAYFA: ANA
	------------------------------------------------------------
	do
		local p = pages2["Ana"]
		local _, b1 = card(p, "Durum", 0, 0.325, 0, 0.52)
		M.vFps = statRow(b1, "FPS", 1)
		M.vPing = statRow(b1, "Ping", 2)
		M.vSpd = statRow(b1, "Hız", 3)
		M.vBlk = statRow(b1, "Engellenen", 4)

		local _, b2 = card(p, "Koruma", 0, 0.325, 0.54, 0.46)
		M.vAnti = statRow(b2, "Açık koruma", 1)
		M.antiBtn = pill(b2, "Hepsini Aç", function()
			local n = 0
			for _, k in ipairs(ANTI) do if S[k] then n = n + 1 end end
			setAll(ANTI, n ~= #ANTI)
		end, 2, 32)

		local _, b3 = card(p, "Favoriler", 0.3375, 0.325, 0, 1)
		M.quickBody = b3

		local _, b4 = card(p, "Void", 0.675, 0.325, 0, 0.55)
		pillRow(b4, "Void'e Kaç", function() voidGo(true, "Menü 2: void") end,
			"Void v2", function() H.voidV2() end, 1)
		pillRow(b4, "Counterattack", function() counterStart() end,
			"Geri Dön", function() voidBack() end, 2)

		local _, b5 = card(p, "Sunucu", 0.675, 0.325, 0.57, 0.43)
		M.vPl = statRow(b5, "Oyuncu", 1)
		M.vAge = statRow(b5, "Sunucu Yaşı", 2)
		H.stats[#H.stats + 1] = {M.vAge, nil, function() return H.fmtTime(workspace.DistributedGameTime) end}
		pillRow(b5, "Rejoin", function()
			if not pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) then warn("Rejoin başarısız") end
		end, "Server Hop", function()
			if not pcall(function() TS:Teleport(game.PlaceId, lp) end) then warn("Server Hop başarısız") end
		end, 3)
		pillRow(b5, "Boş Sunucu", function() H.hop("low") end, "Dolu Sunucu", function() H.hop("high") end, 4)
	end

	function M.rebuildQuick()
		for _, c in ipairs(M.quickRows) do c:Destroy() end
		M.quickRows = {}
		local n = 0
		for _, key in ipairs(ORDER) do
			if UI.fav[key] then
				n = n + 1
				M.quickRows[#M.quickRows + 1] = toggleRow(M.quickBody, key, n, false)
			end
		end
		if n == 0 then
			M.quickRows[1] = label(M.quickBody, {
				Size = UDim2.new(1, -4, 0, 40), Text = "Henüz favori yok. Anahtarlar sekmesinde yıldıza dokun.",
				TextWrapped = true, TextColor3 = GRAY,
			})
		end
	end

	------------------------------------------------------------
	-- SAYFA: ANAHTARLAR
	------------------------------------------------------------
	local chipBtns = {}
	do
		local p = pages2["Anahtarlar"]
		local _, bl = card(p, "Değerler", 0, 0.3, 0, 1)
		stepRow(bl, "Fly Hızı", "flySpeed", 20, 200, 20, 1)
		stepRow(bl, "Yürüme Hızı", "walkSpeed", 30, 150, 20, 2)
		stepRow(bl, "Araç Kütle Sınırı", "carMass", 20, 400, 20, 3)
		stepRow(bl, "Fling Hız Eşiği", "flingLin", 60, 300, 20, 4)
		stepRow(bl, "Işınlanma Mesafesi", "tpDist", 20, 200, 20, 5)
		stepRow(bl, "Araç Yarıçapı", "carRadius", 20, 100, 5, 6)
		stepRow(bl, "Araç Hız Eşiği", "carSpeed", 40, 200, 10, 7)
		stepRow(bl, "Dönme Eşiği", "carSpin", 40, 200, 10, 8)
		stepRow(bl, "Fling Darbe Eşiği", "flingDv", 40, 300, 20, 9)
		stepRow(bl, "Click Fling Sıçrama", "clickJump", 15, 80, 5, 10)
		stepRow(bl, "Click Fling Engel Süresi", "clickHold", 1, 10, 1, 11)

		local _, br = card(p, "Anahtarlar", 0.3125, 0.6875, 0, 1)
		local chipFrame = mk("Frame", {Size = UDim2.new(1, -4, 0, 28), BackgroundTransparency = 1, LayoutOrder = 0}, br)
		mk("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		}, chipFrame)
		for i, c in ipairs({"Hepsi", "Hareket", "Koruma", "Gelişmiş", "Görsel", "Favori"}) do
			local b = mk("TextButton", {
				AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), BorderSizePixel = 0,
				AutoButtonColor = false, Text = c, Font = Enum.Font.GothamMedium, TextSize = 12, LayoutOrder = i,
				BackgroundColor3 = FIELD, TextColor3 = WHITE,
			}, chipFrame)
			corner(b, 13)
			mk("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, b)
			chipBtns[c] = b
			bind(b.Activated, function()
				M.cat = c
				M.applyFilter()
			end)
		end
		for i, key in ipairs(ORDER) do
			M.rowOf[key] = toggleRow(br, key, 10 + i, true)
		end
	end

	function M.applyFilter()
		local q = fold(search2.Text)
		if M.page ~= "Anahtarlar" and q ~= "" then q = "" end
		for _, key in ipairs(ORDER) do
			local row = M.rowOf[key]
			if row then
				local ok = true
				if M.cat == "Favori" then
					ok = UI.fav[key] == true
				elseif M.cat ~= "Hepsi" then
					ok = (M.catOf[key] == M.cat)
				end
				if ok and q ~= "" then
					ok = fold(INFO[key][1] .. " " .. INFO[key][2]):find(q, 1, true) ~= nil
				end
				row.Visible = ok
			end
		end
		for c, b in pairs(chipBtns) do
			local on = (c == M.cat)
			b.BackgroundColor3 = on and WHITE or FIELD
			b.TextColor3 = on and DARK or Color3.fromRGB(200, 200, 210)
		end
	end

	------------------------------------------------------------
	-- SAYFA: OYUNCU
	------------------------------------------------------------
	local function withSel(fn)
		return function()
			local p = M.sel
			if not p or not p.Parent then
				toastHook("Önce listeden bir oyuncu seç")
				return
			end
			fn(p)
			M.refreshSel()
		end
	end

	do
		local pg = pages2["Oyuncu"]
		local f, body = card(pg, "Oyuncu", 0, 0.42, 0, 1)
		body.Visible = false
		M.pImg = mk("ImageLabel", {
			BackgroundColor3 = FIELD, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 34),
			Size = UDim2.fromOffset(64, 64), Image = "",
		}, f)
		corner(M.pImg, 12)
		M.pName = label(f, {
			Position = UDim2.fromOffset(86, 38), Size = UDim2.new(1, -98, 0, 22), Text = "Oyuncu seç",
			Font = Enum.Font.GothamBold, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd,
		})
		M.pUser = label(f, {Position = UDim2.fromOffset(86, 60), Size = UDim2.new(1, -98, 0, 16), Text = "", TextColor3 = GRAY, TextSize = 11})
		M.pAge = label(f, {Position = UDim2.fromOffset(86, 78), Size = UDim2.new(1, -98, 0, 16), Text = "", TextColor3 = GRAY, TextSize = 11})

		local grid = mk("Frame", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 108), Size = UDim2.new(1, -24, 1, -116),
		}, f)
		mk("UIGridLayout", {
			CellSize = UDim2.new(0.5, -4, 0, 28), CellPadding = UDim2.fromOffset(6, 4), SortOrder = Enum.SortOrder.LayoutOrder,
		}, grid)
		local function gbtn(text, cb, order)
			local b = mk("TextButton", {
				BackgroundColor3 = FIELD, BorderSizePixel = 0, Text = text, TextColor3 = WHITE,
				Font = Enum.Font.GothamMedium, TextSize = 12, TextWrapped = true, LayoutOrder = order,
			}, grid)
			corner(b, 10)
			hover(b)
			bind(b.Activated, function() cb(b) end)
			return b
		end
		gbtn("Git", withSel(function(p) H.tpToPlayer(p) end), 1)
		gbtn("Işınlanma Günlüğü", function() if H.viewer then H.viewer("Işınlanma günlüğü", H.tpLogText and H.tpLogText() or "-") end end, 10)
		M.bEsp = gbtn("ESP: kapalı", withSel(function(p) M.esp[p] = (not M.esp[p]) or nil end), 2)
		M.bSpec = gbtn("İzle: kapalı", withSel(function(p) spectate(p) end), 3)
		M.bMute = gbtn("Sustur: kapalı", withSel(function(p) muted[p.UserId] = (not muted[p.UserId]) or nil end), 4)
		gbtn("Adı Kopyala", withSel(function(p)
			if typeof(setclipboard) == "function" then
				pcall(setclipboard, p.Name)
				toastHook("Kopyalandı: " .. p.Name)
			else
				toastHook("Bu ortamda panoya kopyalama yok")
			end
		end), 5)
		gbtn("Şüpheli Listesi", function() M.show("Şüpheli") end, 9)
		M.bEspAll = gbtn("Hepsine ESP: kapalı", function()
			if T.esp then T.esp(not S.esp) end
			M.refreshSel()
		end, 6)
		M.bWl = gbtn("Whitelist: kapalı", withSel(function(p) H.toggleWL(p) end), 7)
		M.bIg = gbtn("Yoksay: kapalı", withSel(function(p) H.toggleIG(p) end), 8)

		local _, bl, tl = card(pg, "Oyuncular", 0.4325, 0.5675, 0, 1)
		M.plTitle, M.plBody = tl, bl
	end

	function M.refreshSel()
		local p = M.sel
		M.bEsp.Text = "ESP: " .. ((p and M.esp[p]) and "açık" or "kapalı")
		M.bSpec.Text = "İzle: " .. ((p and specTarget == p) and "açık" or "kapalı")
		M.bMute.Text = "Sustur: " .. ((p and muted[p.UserId]) and "açık" or "kapalı")
		M.bEspAll.Text = "Hepsine ESP: " .. (S.esp and "açık" or "kapalı")
		M.bWl.Text = "Whitelist: " .. ((p and H.isWL(p)) and "açık" or "kapalı")
		M.bIg.Text = "Yoksay: " .. ((p and H.isIG(p)) and "açık" or "kapalı")
	end

	function M.select(p)
		M.sel = p
		for q, r in pairs(M.rowOfPlayer) do r.BackgroundTransparency = (q == p) and 0.2 or 1 end
		if p then
			M.pName.Text = p.DisplayName
			M.pUser.Text = "@" .. p.Name
			M.pAge.Text = "Hesap yaşı: " .. p.AccountAge .. " gün"
			M.pImg.Image = "rbxthumb://type=AvatarBust&id=" .. p.UserId .. "&w=150&h=150"
		else
			M.pName.Text, M.pUser.Text, M.pAge.Text, M.pImg.Image = "Oyuncu seç", "", "", ""
		end
		M.refreshSel()
	end

	function M.playerFilter()
		local q = fold(search2.Text)
		if M.page ~= "Oyuncu" then q = "" end
		for p, row in pairs(M.rowOfPlayer) do
			row.Visible = (q == "") or (fold(p.Name .. " " .. p.DisplayName):find(q, 1, true) ~= nil)
		end
	end

	function M.rebuildPlayers()
		for _, c in ipairs(M.plRows) do c:Destroy() end
		M.plRows, M.dist, M.rowOfPlayer = {}, {}, {}
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then list[#list + 1] = p end
		end
		table.sort(list, function(a, b) return a.Name < b.Name end)
		M.plTitle.Text = "Oyuncular (" .. #list .. ")"
		for i, p in ipairs(list) do
			local row = mk("TextButton", {
				Size = UDim2.new(1, -4, 0, 44), BackgroundColor3 = FIELD, BackgroundTransparency = 1,
				AutoButtonColor = false, Text = "", BorderSizePixel = 0, LayoutOrder = i,
			}, M.plBody)
			corner(row, 10)
			local img = mk("ImageLabel", {
				BackgroundColor3 = FIELD, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(32, 32),
				Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150",
			}, row)
			corner(img, 16)
			label(row, {
				Position = UDim2.fromOffset(46, 5), Size = UDim2.new(1, -52, 0, 18), Text = p.DisplayName,
				Font = Enum.Font.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
			})
			M.dist[p] = label(row, {
				Position = UDim2.fromOffset(46, 23), Size = UDim2.new(1, -52, 0, 16), Text = "@" .. p.Name,
				TextSize = 11, TextColor3 = GRAY, TextTruncate = Enum.TextTruncate.AtEnd,
			})
			M.plRows[#M.plRows + 1] = row
			M.rowOfPlayer[p] = row
			bind(row.Activated, function() M.select(p) end)
		end
		if M.sel and not M.rowOfPlayer[M.sel] then M.sel = nil end
		M.select(M.sel)
		M.playerFilter()
	end

	bind(search2:GetPropertyChangedSignal("Text"), function()
		M.applyFilter()
		M.playerFilter()
	end)

	------------------------------------------------------------
	-- SAYFA: VOID
	------------------------------------------------------------
	do
		local p = pages2["Void"]
		local _, b1 = card(p, "Void", 0, 0.325, 0, 1)
		pillRow(b1, "Void'e Kaç", function() voidGo(true, "Menü 2: void") end,
			"Void v2", function() H.voidV2() end, 1)
		pillRow(b1, "Counterattack", function() counterStart() end,
			"Geri Dön", function() voidBack() end, 2)
		toggleRow(b1, "antibang", 3, false)
		toggleRow(b1, "voidhold", 4, false)
		toggleRow(b1, "antivoid", 5, false)

		local _, b2 = card(p, "Ayarlar", 0.3375, 0.325, 0, 1)
		stepRow(b2, "Bang Mesafe", "bangDist", 3, 10, 1, 1)
		stepRow(b2, "Bang Süre (sn)", "bangTime", 0.5, 3, 0.5, 2)
		stepRow(b2, "Void Süre (sn)", "voidStay", 1.5, 8, 0.5, 3)
		stepRow(b2, "Bang Bekleme (sn)", "bangCool", 2, 10, 1, 4)
		stepRow(b2, "Counter Süre (ms)", "cHold", 100, 1000, 100, 5)

		local _, b3 = card(p, "Ekran Düğmeleri", 0.675, 0.325, 0, 1)
		toggleRow(b3, "quickbar", 1, false)
		toggleRow(b3, "counterbtn", 2, false)
		toggleRow(b3, "v2btn", 3, false)
	end

	------------------------------------------------------------
	-- SAYFA: GÖRSEL (ESP)
	------------------------------------------------------------
	do
		local p = pages2["Görsel"]
		local _, b1 = card(p, "ESP", 0, 0.5, 0, 1)
		toggleRow(b1, "esp", 1, false)
		for i, m in ipairs({{"name", "İsim"}, {"dist", "Mesafe"}, {"hp", "Can"}, {"hl", "Vurgu"},
			{"box", "Kutu"}, {"tr", "Çizgi"}, {"team", "Takım Kontrolü"}, {"sus", "Şüphe Nedeni"}}) do
			local function t() return m[2] .. ": " .. (UI.ev[m[1]] and "açık" or "kapalı") end
			pill(b1, t(), function(b)
				UI.ev[m[1]] = not UI.ev[m[1]]
				b.Text = t()
				dirty = true
			end, 1 + i, 28)
		end

		local _, b2 = card(p, "Renk ve Listeler", 0.5125, 0.4875, 0, 1)
		local function setCol(c) UI.espcol = c dirty = true end
		pillRow(b2, "Tema Rengi", function() setCol("") end, "Kırmızı", function() setCol("255,60,60") end, 1)
		pillRow(b2, "Mavi", function() setCol("60,140,255") end, "Sarı", function() setCol("255,210,60") end, 2)
		local cb = mk("TextBox", {
			Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = FIELD, BorderSizePixel = 0, ClearTextOnFocus = false,
			PlaceholderText = "Özel renk: 255,0,0", PlaceholderColor3 = GRAY, Text = UI.espcol, TextColor3 = WHITE,
			Font = Enum.Font.Gotham, TextSize = 12, LayoutOrder = 3,
		}, b2)
		corner(cb, 10)
		bind(cb.FocusLost, function()
			if cb.Text == "" or cb.Text:match("^%s*%d+%s*,%s*%d+%s*,%s*%d+%s*$") then
				setCol(cb.Text)
			else
				cb.Text = UI.espcol
				toastHook("Renk 'R,G,B' biçiminde olmalı")
			end
		end)
		M.vWl = statRow(b2, "Whitelist", 4)
		M.vIg = statRow(b2, "Yoksayılan", 5)
		pillRow(b2, "WL Temizle", function() UI.wl = {} dirty = true end, "Yoksay Temizle", function() H.clearIG() end, 6)
		toggleRow(b2, "clock", 7, false)
		toggleRow(b2, "avatarwatch", 8, false)
	end

	------------------------------------------------------------
	-- SAYFALAR: ARAÇLAR / OYUN (H.TOOLS verisinden üretilir)
	------------------------------------------------------------
	local allTools = {}
	for _, p0 in ipairs(H.TOOLS or {}) do allTools[#allTools + 1] = p0 end
	for _, p0 in ipairs(H.TOOLS2 or {}) do allTools[#allTools + 1] = p0 end
	do
		local MERGE = {Tehlike = "Uyarılar", ["Teşhis"] = "Hatalar", ["Arşiv"] = "Kaydedilenler"}
		local order, byName = {}, {}
		for _, pg in ipairs(allTools) do
			local name = MERGE[pg.page] or pg.page
			local g = byName[name]
			if not g then
				g = {page = name, cards = {}}
				byName[name] = g
				order[#order + 1] = g
			end
			for _, c in ipairs(pg.cards) do g.cards[#g.cards + 1] = c end
		end
		allTools = order
	end
	H.lazy = {}
	local LAZY = {["Arkadaş+"] = true, ["Sohbet+"] = true, ["Sunucu+"] = true, ["Kamera+"] = true, ["Dünya"] = true, ["Gezinme"] = true,
		["Araç Kutusu"] = true, ["Eğlence"] = true, ["Kişisel"] = true, ["Oyuncular+"] = true, ["Hareketler"] = true, ["Menü"] = true}
	for _, pg in ipairs(allTools) do
		local page = pages2[pg.page]
		local function render()
			local n = #pg.cards
			local gap = 0.0125
			local tw = 0
			for _, c0 in ipairs(pg.cards) do tw += (c0.w or 1) end
			local usable = 1 - gap * (n - 1)
			local host = page
			if n > 3 then
				host = mk("ScrollingFrame", {
					Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
					ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromScale(n / 3, 0),
				}, page)
			end
			local xcur = 0
			for ci, cd in ipairs(pg.cards) do
				local w = usable * (cd.w or 1) / tw
				local _, body = card(host, cd.title, xcur, w, 0, 1)
				xcur += w + gap
				for ri, row in ipairs(cd.rows) do
					local k = row[1]
					if k == "btn" then
						local t = row[2]
						local first = type(t) == "function" and t() or t
						local id = pg.page .. "|" .. (first:match("^[^:]+") or first)
						local function press(bb)
							local r = row[3](bb)
							if type(r) == "string" then bb.Text = r end
						end
						local pb = pill(body, first, function(bb)
							if H.used then H.used(id) end
							press(bb)
						end, ri, 30)
						if H.btnReg then H.btnReg[id] = function() press(pb) end end
						local d = H.desc and H.desc(first)
						if d then
							pb.Size = UDim2.new(1, -4, 0, 42)
							pb.TextYAlignment = Enum.TextYAlignment.Top
							mk("UIPadding", {PaddingTop = UDim.new(0, 6)}, pb)
							mk("TextLabel", {BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, 0, 0, 14),
								Text = d, TextColor3 = GRAY, Font = Enum.Font.Gotham, TextSize = 10}, pb)
						end
						if type(t) == "function" then H.dyn[#H.dyn + 1] = {pb, t} end
					elseif k == "tog" then
						toggleRow(body, row[2], ri, false)
					elseif k == "step" then
						stepRow(body, row[2], row[3], row[4], row[5], row[6], ri)
					elseif k == "stat" then
						local l = statRow(body, row[2], ri)
						H.stats[#H.stats + 1] = {l, nil, row[3]}
					elseif k == "plist" then
						local which = row[2]
						local open = false
						local cont = mk("Frame", {Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = ri}, body)
						mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, cont)
						local hb = pill(cont, "", nil, 0, 30)
						local lf = mk("Frame", {Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Visible = false}, cont)
						mk("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, lf)
						local function htext() return H.selText(which) .. (open and "  [-]" or "  [+]") end
						local function rebuild()
							for _, c in ipairs(lf:GetChildren()) do
								if c:IsA("TextButton") then c:Destroy() end
							end
							local sel = H.selOf(which)
							for i, p in ipairs(H.others()) do
								pill(lf, (sel == p and "> " or "") .. p.DisplayName .. " (@" .. p.Name .. ")", function()
									H.selSet(which, p)
									open = false
									lf.Visible = false
									hb.Text = htext()
								end, i, 26)
							end
						end
						hb.Text = htext()
						bind(hb.Activated, function()
							open = not open
							lf.Visible = open
							if open then rebuild() end
							hb.Text = htext()
						end)
						bind(Players.PlayerAdded, function() if open then rebuild() end end)
						bind(Players.PlayerRemoving, function() if open then task.defer(rebuild) end end)
						H.dyn[#H.dyn + 1] = {hb, htext}
					elseif k == "box" then
						local tb = mk("TextBox", {
							Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = FIELD, BorderSizePixel = 0, ClearTextOnFocus = false,
							PlaceholderText = row[2], PlaceholderColor3 = GRAY, Text = tostring(row[3]()), TextColor3 = WHITE,
							Font = Enum.Font.Gotham, TextSize = 12, LayoutOrder = ri,
						}, body)
						corner(tb, 10)
						bind(tb.FocusLost, function() row[4](tb.Text) end)
						H.boxRef[#H.boxRef + 1] = function() tb.Text = tostring(row[3]()) end
					elseif k == "report" then
						local _, rl = (row[5] or H.makeView)(body, row.h or (row[5] and 380 or 320), ri, row[3] and row[3]() or H.diagText or "")
						local boxes = row[4] or H.diagBoxes
						boxes[#boxes + 1] = rl
						if row[3] and not row[5] then H.rfn = H.rfn or {} H.rfn[rl] = row[3] end
					elseif k == "graph" then
						local gf = mk("Frame", {Size = UDim2.new(1, -4, 0, 40), BackgroundColor3 = FIELD, BorderSizePixel = 0, LayoutOrder = ri}, body)
						corner(gf, 8)
						local bars = {}
						for i = 1, 40 do
							local bar = mk("Frame", {
								AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) / 40, 1, 1, -3),
								Size = UDim2.new(1 / 40, -1, 0, 2), BorderSizePixel = 0,
							}, gf)
							themed(bar, function() bar.BackgroundColor3 = COL.accent end)
							bars[i] = bar
						end
						H.graphs[#H.graphs + 1] = function()
							if not gf.Parent then return end
							local mx = 1
							for _, v in ipairs(H.pingH) do mx = math.max(mx, v) end
							local off = 40 - #H.pingH
							for i = 1, 40 do
								local v = H.pingH[i - off]
								bars[i].Size = UDim2.new(1 / 40, -1, 0, v and math.max(2, v / mx * 32) or 2)
							end
						end
					end
				end
			end
		end
		if page then
			if LAZY[pg.page] and H.renderLazy then H.lazy[pg.page] = render else render() end
		end
	end

	------------------------------------------------------------
	H.M2 = {tabs = tabs2, pages = pages2, root = root2, show = M.show, names = TAB_NAMES, M = M, content = content, dock = dock, stroke = open2Stroke, search = search2}

	------------------------------------------------------------
	-- SAYFA: LOG
	------------------------------------------------------------
	do
		local _, b = card(pages2["Log"], "Koruma Kaydı", 0, 1, 0, 1)
		M.logBody = b
		pill(b, "Logu Temizle", function()
			for _, l in ipairs(M.logRows) do l:Destroy() end
			M.logRows = {}
		end, 0, 30)
	end

	local logN = 0
	function M.addLog(line)
		logN = logN + 1
		local l = label(M.logBody, {
			Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = line, TextWrapped = true,
			TextColor3 = Color3.fromRGB(215, 215, 230), LayoutOrder = logN,
		})
		M.logRows[#M.logRows + 1] = l
		if #M.logRows > 80 then table.remove(M.logRows, 1):Destroy() end
		M.logBody.CanvasPosition = Vector2.new(0, 1e6)
	end
	do
		local oldHook = logHook
		logHook = function(line)
			if oldHook then oldHook(line) end
			M.addLog(line)
		end
		for _, l in ipairs(logs) do M.addLog(l) end
	end

	------------------------------------------------------------
	-- SAYFA: AYAR
	------------------------------------------------------------
	do
		local p = pages2["Ayar"]
		local _, b1 = card(p, "Görünüm", 0, 0.5, 0, 1)
		pill(b1, "Eklenti ve Tuş Atama paneli", function() H.setLayout(1) if showTab then showTab("Eklenti") end end, 1, 32)
		M.themeBtn = pill(b1, "Tema: " .. THEMES[themeIdx].n, function(b)
			applyTheme(themeIdx + 1)
			b.Text = "Tema: " .. THEMES[themeIdx].n
		end, 2, 32)
		toggleRow(b1, "toast", 3, false)
		toggleRow(b1, "hud", 4, false)
		pill(b1, "Ayarları Kaydet", function()
			toastHook(save() and "Ayarlar kaydedildi" or "Kaydedilemedi")
		end, 5, 32)
		pill(b1, H.bgText(), function(b)
			UI.bgmode = ((UI.bgmode or 0) + 1) % 4
			H.bgApply()
			b.Text = H.bgText()
			dirty = true
		end, 6, 32)
		pill(b1, "Animasyonlar: " .. (UI.noanim and "kapalı" or "açık"), function(b)
			UI.noanim = (not UI.noanim) or nil
			b.Text = "Animasyonlar: " .. (UI.noanim and "kapalı" or "açık")
			dirty = true
		end, 7, 32)
		toggleRow(b1, "clock", 8, false)
		pill(b1, "Yenilikler (v" .. H.VER .. ")", function() H.showNotes() end, 9, 32)
		pill(b1, H.splashText(), function(b)
			UI.splashmode = ((UI.splashmode or 0) + 1) % 3
			b.Text = H.splashText()
			dirty = true
		end, 10, 32)
		pill(b1, "Açılışı Önizle", function() H.splashShow(true) end, 11, 32)
		pill(b1, H.rgbText(), function(b)
			UI.rgb = ((UI.rgb or 0) + 1) % 4
			H.rgbApply()
			b.Text = H.rgbText()
			dirty = true
		end, 12, 32)
		if H.navText then
			pill(b1, H.navText(), function(b)
				UI.hx.nav = (UI.hx.nav or 1) % 3 + 1
				dirty = true
				H.navApply()
				b.Text = H.navText()
			end, 13, 32)
		end
		pill(b1, H.shadowText(), function(b)
			UI.shadow = (not UI.shadow) or nil
			H.rgbApply()
			b.Text = H.shadowText()
			dirty = true
		end, 13, 32)
		pill(b1, H.palText(), function(b)
			UI.rgbpal = ((UI.rgbpal or 0) + 1) % #H.PALN
			if (UI.rgb or 0) == 0 then UI.rgb = 1 end
			H.rgbApply()
			b.Text = H.palText()
			dirty = true
		end, 14, 32)
		pill(b1, H.spdText(), function(b)
			UI.rgbspd = ((UI.rgbspd or 3) % 5) + 1
			b.Text = H.spdText()
			dirty = true
		end, 15, 32)
		do
			local BDT = {0.05, 0.12, 0.25, 0.4, 0.6}
			local function bdText() return "Menü Şeffaflığı: " .. math.floor((UI.bdt or 0.12) * 100) .. "%" end
			pill(b1, bdText(), function(b)
				local cur, nx = UI.bdt or 0.12, BDT[1]
				for i, v in ipairs(BDT) do if math.abs(v - cur) < 0.001 then nx = BDT[(i % #BDT) + 1] end end
				UI.bdt = nx
				if H.bd2 then H.bd2.BackgroundTransparency = nx end
				b.Text = bdText()
				dirty = true
			end, 16, 32)
			local function tzText() return "Sekme Yazısı: " .. (UI.tabsz or 13) end
			pill(b1, tzText(), function(b)
				local v = UI.tabsz or 13
				v = (v >= 16) and 11 or (v + 1)
				UI.tabsz = v
				for _, tb in pairs(tabs2) do tb.TextSize = v end
				b.Text = tzText()
				dirty = true
			end, 17, 32)
		end
		pill(b1, "Açılış Çubuğu: " .. (UI.nobar and "kapalı" or "açık"), function(b)
			UI.nobar = (not UI.nobar) or nil
			b.Text = "Açılış Çubuğu: " .. (UI.nobar and "kapalı" or "açık")
			dirty = true
		end, 18, 32)

		local _, b2 = card(p, "Bilgi", 0.5125, 0.4875, 0, 1)
		label(b2, {
			Size = UDim2.new(1, -4, 0, 70), LayoutOrder = 1, TextWrapped = true, TextColor3 = GRAY,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = "RightShift: menüyü aç/kapat.\nSağ üstteki – düğmesi menüyü küçültür, sürüklenebilir düğme geri açar.\nEklentiler ve tuş atama için Ayar > Eklenti ve Tuş Atama paneli.",
		})
		pill(b2, "Eklenti paneli", function()
			H.setLayout(1)
			showTab("Eklenti")
		end, 2, 32)
		pill(b2, "Anti-Fling Testi", function() H.flingTest() end, 3, 32)
		M.bslotBtn = pill(b2, "Yedek Yuvası: 1", function(b)
			H.bslot = (H.bslot % 3) + 1
			b.Text = "Yedek Yuvası: " .. H.bslot
		end, 6, 32)
		pillRow(b2, "Yedeğe Kaydet", function() H.backup(H.bslot) end, "Geri Yükle", function() H.restore(H.bslot) end, 7)
		M.profName = mk("TextBox", {
			Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = FIELD, BorderSizePixel = 0, ClearTextOnFocus = false,
			PlaceholderText = "Profil adı (Oyun, Savunma…)", PlaceholderColor3 = GRAY, Text = "", TextColor3 = WHITE,
			Font = Enum.Font.Gotham, TextSize = 12, LayoutOrder = 4,
		}, b2)
		corner(M.profName, 10)
		M.profRows = {}
		function M.rebuildProf()
			for _, r in ipairs(M.profRows) do r:Destroy() end
			M.profRows = {}
			for i, n in ipairs(H.profNames()) do
				local b3, b4 = pillRow(b2, "▶ " .. n, function() H.profLoad(n) end, "Sil", function()
					H.profDel(n)
					M.rebuildProf()
				end, 20 + i)
				M.profRows[#M.profRows + 1] = b3.Parent
			end
		end
		pill(b2, "Mevcut Ayarı Profile Kaydet", function()
			H.profSave(M.profName.Text)
			M.profName.Text = ""
			M.rebuildProf()
		end, 5, 32)
		M.rebuildProf()
	end

	------------------------------------------------------------
	-- DÜZEN DEĞİŞTİRME
	------------------------------------------------------------
	function H.setLayout(n)
		UI.layout = (n == 2) and 2 or 1
		dirty = true
		if UI.layout == 2 then
			main.Visible = false
			openB.Visible = false
			root2.Visible = true
			open2.Visible = false
			M.show(M.page)
			M.applyFilter()
			M.sync()
		else
			root2.Visible = false
			open2.Visible = false
			main.Visible = true
			openB.Visible = false
			H.popIn(main)
		end
	end

	H.layoutBtn = btn(P5, "< Ana Menüye Dön", function()
		H.setLayout(2)
	end, "ana menuye don")

	-- anahtar değişince Menü 2 anahtarları da güncellensin
	for k, f in pairs(T) do
		T[k] = function(v)
			f(v)
			M.sync()
		end
	end

	-- oyuncu listesi değişince Menü 2 listesi de yenilensin
	do
		local oldRebuild = rebuildPlayers
		rebuildPlayers = function()
			if oldRebuild then oldRebuild() end
			M.rebuildPlayers()
		end
	end

	------------------------------------------------------------
	-- DÖNGÜLER
	------------------------------------------------------------
	bind(RS.Heartbeat, function(dt)
		M.fn = M.fn + 1
		M.ft = M.ft + dt
	end)

	function M.espStep()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then
				local want = M.espAll or M.esp[p]
				local hl = M.hl[p]
				local ch = p.Character
				if ch and not ch:IsDescendantOf(workspace) then ch = nil end
				if want and ch then
					if not hl or hl.Adornee ~= ch or not hl.Parent then
						if hl then hl:Destroy() end
						hl = Instance.new("Highlight")
						hl.Name = "_AM_ESP"
						hl.FillTransparency = 0.75
						hl.OutlineTransparency = 0
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Adornee = ch
						hl.Parent = H.fx()
						M.hl[p] = hl
					end
					hl.OutlineColor = COL.accent
					hl.FillColor = COL.tabOn
				elseif hl then
					hl:Destroy()
					M.hl[p] = nil
				end
			end
		end
		for p, hl in pairs(M.hl) do
			if not p.Parent then
				hl:Destroy()
				M.hl[p] = nil
			end
		end
	end

	function M.update()
		if not root2.Visible then return end
		local fps = M.ft > 0 and math.floor(M.fn / M.ft + 0.5) or 0
		M.fn, M.ft = 0, 0
		local r = root()
		M.vFps.Text = tostring(fps)
		M.vPing.Text = math.floor(lp:GetNetworkPing() * 1000) .. " ms"
		M.vSpd.Text = r and tostring(math.floor(r.AssemblyLinearVelocity.Magnitude)) or "-"
		M.vBlk.Text = tostring(blocked)
		local n = 0
		for _, k in ipairs(ANTI) do
			if S[k] then n = n + 1 end
		end
		M.vAnti.Text = n .. "/" .. #ANTI
		M.antiBtn.Text = (n == #ANTI) and "Hepsini Kapat" or "Hepsini Aç"
		M.vPl.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
		if M.vWl then
			local a, b2 = 0, 0
			for _ in pairs(UI.wl) do a += 1 end
			for _ in pairs(UI.ig) do b2 += 1 end
			M.vWl.Text, M.vIg.Text = tostring(a), tostring(b2)
		end
		for p, lbl in pairs(M.dist) do
			if lbl.Parent then
				local pr = p.Character and p.Character:IsDescendantOf(workspace) and p.Character:FindFirstChild("HumanoidRootPart")
				local d = (pr and r) and (" · " .. math.floor((pr.Position - r.Position).Magnitude) .. "m") or ""
				lbl.Text = "@" .. p.Name .. d
			else
				M.dist[p] = nil
			end
		end
	end

	task.spawn(function()
		while alive do
			pcall(M.update)
			task.wait(0.5)
		end
	end)

	gui.Destroying:Connect(function()
		for _, hl in pairs(M.hl) do pcall(function() hl:Destroy() end) end
	end)

	------------------------------------------------------------
	-- İLK DURUM
	------------------------------------------------------------
	M.rebuildQuick()
	M.rebuildPlayers()
	M.applyFilter()
	M.show("Ana")
	M.sync()
	H.setLayout(2) -- Menü 2 artık ana menü; Menü 1 sadece eklenti/tuş paneli olarak gizli kalır

	-- Açılış çubuğu: !open yazana ya da dokunana kadar menü kapalı bekler (tek sefer)
	H.barOpen = function() return false end
	if not UI.nobar then
		root2.Visible, open2.Visible, main.Visible, openB.Visible = false, false, false, false
		local TW = H.TW
		local anim = not UI.noanim
		local bar = Instance.new("Frame")
		bar.Name = "_AM_StartBar"
		bar.AnchorPoint = Vector2.new(0.5, 0)
		bar.Position = UDim2.new(0.5, 0, 0, anim and -70 or 10)
		bar.Size = UDim2.fromOffset(math.min(300, math.max(220, gui.AbsoluteSize.X - 24)), 46)
		bar.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
		bar.BackgroundTransparency = 0.02
		bar.ZIndex = 40
		bar.Parent = gui
		corner(bar, 14)
		local bst = Instance.new("UIStroke")
		bst.Thickness = 1.5
		bst.Transparency = 0.15
		bst.Parent = bar
		paint(function() if bst.Parent then bst.Color = COL.tabOn end end)
		local function lab(txt, size, bold, col, x, y, w, h, al)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Position, l.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
			l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
			l.TextSize, l.TextColor3, l.Text = size, col, txt
			l.TextXAlignment = al or Enum.TextXAlignment.Left
			l.TextTruncate = Enum.TextTruncate.AtEnd
			l.ZIndex = 42
			l.Parent = bar
			return l
		end
		-- logo (halka + harf)
		local logo = Instance.new("Frame")
		logo.Position, logo.Size = UDim2.fromOffset(10, 8), UDim2.fromOffset(28, 28)
		logo.BorderSizePixel = 0
		logo.ZIndex = 42
		logo.Parent = bar
		corner(logo, 14)
		paint(function() if logo.Parent then logo.BackgroundColor3 = COL.accent end end)
		local lg = lab("A", 15, true, Color3.fromRGB(20, 20, 24), 10, 8, 28, 28, Enum.TextXAlignment.Center)
		lg.ZIndex = 43
		lab("ADMIN MENÜ", 13, true, Color3.new(1, 1, 1), 48, 5, 120, 16)
		local stl = lab("Başlıyor...", 10, false, Color3.fromRGB(165, 165, 180), 48, 22, 150, 14)
		stl.Size = UDim2.new(1, -130, 0, 14)
		local verl = lab("v" .. H.VER, 10, false, Color3.fromRGB(120, 120, 140), 0, 5, 80, 14, Enum.TextXAlignment.Right)
		verl.Position = UDim2.new(1, -90, 0, 5)
		local pct = lab("0%", 12, true, Color3.new(1, 1, 1), 0, 20, 60, 14, Enum.TextXAlignment.Right)
		pct.Position = UDim2.new(1, -70, 0, 20)
		-- ilerleme çizgisi
		local track = Instance.new("Frame")
		track.Position, track.Size = UDim2.new(0, 12, 1, -7), UDim2.new(1, -24, 0, 3)
		track.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
		track.BorderSizePixel = 0
		track.ZIndex = 42
		track.Parent = bar
		corner(track, 2)
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0, 1)
		fill.BorderSizePixel = 0
		fill.BackgroundColor3 = Color3.new(1, 1, 1)
		fill.ZIndex = 43
		fill.Parent = track
		corner(fill, 2)
		local fg = Instance.new("UIGradient")
		fg.Parent = fill
		paint(function()
			if fg.Parent then
				fg.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, COL.accent), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, COL.accent)})
			end
		end)
		local function setP(v, txt)
			if txt then stl.Text = txt end
			pct.Text = math.floor(v * 100) .. "%"
			TW:Create(fill, TweenInfo.new(anim and 0.3 or 0, Enum.EasingStyle.Quad), {Size = UDim2.fromScale(v, 1)}):Play()
		end
		-- tıklama alanı
		local hit = Instance.new("TextButton")
		hit.Size = UDim2.fromScale(1, 1)
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.ZIndex = 50
		hit.Parent = bar
		if anim then TW:Create(bar, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 10)}):Play() end
		-- parlama: tek tween (kare başına döngü yok)
		if anim then
			fg.Offset = Vector2.new(-1, 0)
			TW:Create(fg, TweenInfo.new(1.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), {Offset = Vector2.new(1, 0)}):Play()
		end

		local used, ready = false, false
		local function openNow()
			if used then return false end
			used = true
			H.barOpen = function() return false end
			if bar.Parent then
				if anim then
					TW:Create(bar, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, 0, 0, -70)}):Play()
					task.delay(0.25, function() if bar.Parent then bar:Destroy() end end)
				else
					bar:Destroy()
				end
			end
			root2.Visible = false
			toggle2()
			return true
		end
		H.barOpen = openNow
		bind(hit.Activated, openNow)

		-- gerçek aşamalar: modüller, arayüz, eklentiler, güncelleme denetimi
		task.spawn(function()
			local function wait2(t) if anim then task.wait(t) end end
			setP(0.12, "Koruma modülleri denetleniyor...")
			wait2(0.25)
			local nf = #H.fails
			setP(0.38, nf == 0 and "Modüller tamam" or (nf .. " modül sorunlu (Sistem > Hata Paneli)"))
			wait2(0.25)
			setP(0.62, H.m2ok and "Arayüz hazır" or "Arayüz sorunlu")
			wait2(0.25)
			local np = 0
			pcall(function() np = #(H.plugRows and H.plugRows() or {}) end)
			setP(0.82, np .. " eklenti yüklü")
			local t0 = os.clock()
			while bar.Parent and not H.updMsg and os.clock() - t0 < 2.5 do task.wait(0.2) end
			if not bar.Parent then return end
			setP(1, nil)
			ready = true
			local msg = H.upd and ("Yeni sürüm var: " .. tostring(H.upd.ver) .. " - ") or ""
			stl.Text = msg .. "Hazır - dokun ya da !open yaz"
			stl.TextColor3 = (nf > 0) and Color3.fromRGB(255, 190, 60) or Color3.fromRGB(80, 220, 120)
			if anim then
				TW:Create(bst, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Transparency = 0.7}):Play()
			end
		end)
		local oldTM = H.toggleMenu
		H.toggleMenu = function()
			if H.barOpen() then return end
			oldTM()
		end
	end
end)
if not H.m2ok then UI.layout = 1 warn("[AdminMenu] Menü 2 yüklenemedi: " .. tostring(H.m2err)) end


H.step("11-araclar")
------------------------------------------------------------
-- BAŞLANGIÇ: kayıtlı ayarları uygula, arayüzü eşitle
------------------------------------------------------------
if not H.test and saved and type(saved.S) == "table" then
	for _, k in ipairs(FLAGS) do
		if not NOSAVE[k] and type(saved.S[k]) == "boolean" then S[k] = saved.S[k] end
	end
end
if H.test == 3 then
	-- kayıtlı açık ayarları tek tek aç: hangisinden sonra bozulduğunu bul
	local ui = {quickbar = true, toast = true, counterbtn = true, v2btn = true, hud = true, clock = true, kwalert = true,
		friendnote = true, targetlog = true, susalert = true, friendon = true, friendbell = true, flypanel = true,
		saveall = true, sfx = true, chatfilter = true, inspect = true}
	local list = {}
	for _, k in ipairs(FLAGS) do
		if not NOSAVE[k] and H.testSaved and H.testSaved[k] == true then
			if ui[k] then S[k] = true else list[#list + 1] = k end
		end
	end
	-- önceki turda temiz geçenler: açılır ama tek tek denenmez
	local passed = {zoom = true, antifling = true, anticar = true, antiseat = true, antivoid = true,
		antiragdoll = true, antisit = true, antitp = true, antisound = true, antiafk = true}
	for _, k in ipairs(list) do
		if passed[k] then
			S[k] = true
		elseif k == "esp" then
			local opts = {"name", "dist", "hp", "sus", "hl", "box", "tr"}
			for _, o in ipairs(opts) do UI.ev[o] = false end
			S.esp = true
			H.step("esp-hepsi-kapali")
			for _, o in ipairs(opts) do
				UI.ev[o] = true
				H.step("esp-" .. o)
			end
		else
			S[k] = true
			H.step("ayar:" .. k)
		end
	end
end
if H.test == 3 then
	-- anahtarları 8'erli gruplar halinde uygula ve her grubu dene
	local keys = {}
	for k in pairs(T) do keys[#keys + 1] = k end
	table.sort(keys)
	for i = 1, #keys, 8 do
		local group = {}
		for j = i, math.min(i + 7, #keys) do
			pcall(T[keys[j]], S[keys[j]])
			group[#group + 1] = keys[j]
		end
		H.step("T" .. ((i + 7) // 8), table.concat(group, ","))
	end
else
	for k, fn in pairs(T) do pcall(fn, S[k]) end
end
rebuildPlayers()
rebuildPos()
showTab("Hareket")
filter()
H.step("B-arayuz")
for k in pairs(curSec) do curSec[k] = nil end -- eklenti düğmeleri son bölüme karışmasın
if H.startPlugins then H.startPlugins() end
filter()
H.step("C-eklenti")
if H.rgbApply then pcall(H.rgbApply) end
if H.animateButtons then pcall(H.animateButtons, gui) end
H.step("D-renk")
if H.test == 3 and H.diagRun then pcall(H.diagRun, true) end
H.step("E-teshis")
task.delay(6, function()
	if H.diagRun and H.test ~= 3 then
		pcall(H.diagRun, true)
		if (H.diagIssues or 0) > 0 then toastHook("Teşhis: " .. H.diagIssues .. " sorun bulundu (Teşhis sekmesi)") end
	end
end)
if UI.seen ~= H.VER then
	UI.seen = H.VER
	task.delay(5, function() pcall(H.showNotes) end)
	task.delay(4, function() pcall(save) end)
end
dirty = false
if H.test == 3 then pcall(H.showNotes) end
H.step("F-son")
-- AM_TEST = 4: hepsi tek seferde. Önce her şey kapalı, sonra kayıtlı açık ayarların tek tek açılır.
if H.test == 4 then
	H.auto = true
	H.step("hepsi-kapali")
	local skip = {fly = true, noclip = true, speed = true, infjump = true, voidhold = true, parrot = true, freecam = true,
		vfly = true, vnoclip = true, vspin = true, cspin = true, orbit = true, afkmode = true, hud = true, toast = true}
	local list = {}
	for k, v in pairs(H.testSaved or {}) do if v == true and not skip[k] and T[k] then list[#list + 1] = k end end
	table.sort(list)
	for _, k in ipairs(list) do
		pcall(T[k], true)
		H.step(k)
	end
	H.halt(("Bitti: %d açık ayar tek tek denendi, hiçbirinde bozulmadı."):format(#list))
end
