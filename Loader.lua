-- Admin Menü yükleyici: ana menü derlenmez/çalışmazsa güvenli mod menüsünü (Safe.lua) açar.
-- Bunu çalıştır:
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/XTurkX-01/Fling2.lua/main/Loader.lua"))()
local BASE = "https://raw.githubusercontent.com/XTurkX-01/Fling2.lua/main/"
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local lp = Players.LocalPlayer

local function openSafe(err)
	_G.__AM_SAFE_ERR = tostring(err)
	local ok, code = pcall(function() return game:HttpGet(BASE .. "Safe.lua") end)
	if not ok then warn("[Loader] Safe.lua indirilemedi: " .. tostring(code)) return end
	local fn, e = loadstring(code)
	if not fn then warn("[Loader] Safe.lua derlenemedi: " .. tostring(e)) return end
	local ok2, e2 = pcall(fn)
	if not ok2 then warn("[Loader] Safe.lua hata: " .. tostring(e2)) end
end

-- !safe her zaman güvenli modu açar (eski dinleyiciler temizlenir)
if _G.__AM_LOADER_CONN then
	for _, c in ipairs(_G.__AM_LOADER_CONN) do pcall(function() c:Disconnect() end) end
end
local conns = {}
_G.__AM_LOADER_CONN = conns
local last = 0
local function onText(t)
	if type(t) == "string" and t:lower():match("^!safe%s*$") and os.clock() - last > 1 then
		last = os.clock()
		openSafe("Elle açıldı (!safe)")
	end
end
conns[#conns + 1] = lp.Chatted:Connect(onText)
pcall(function()
	conns[#conns + 1] = TextChatService.MessageReceived:Connect(function(m)
		if m.TextSource and m.TextSource.UserId == lp.UserId then onText(m.Text) end
	end)
end)

local ok, code = pcall(function() return game:HttpGet(BASE .. "Fling2.lua") end)
if not ok or type(code) ~= "string" or #code < 1000 then
	openSafe("Ana dosya indirilemedi: " .. tostring(code))
	return
end
local fn, cerr = loadstring(code)
if not fn then
	openSafe("Derleme hatası: " .. tostring(cerr))
	return
end
local ok2, rerr = pcall(fn)
if not ok2 then
	openSafe("Çalışma hatası: " .. tostring(rerr))
end
