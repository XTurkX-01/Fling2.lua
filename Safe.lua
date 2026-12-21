-- Admin Menü - Güvenli Mod: ana menüden bağımsız, küçük yedek menü.
-- Loader.lua ana menü açılmazsa bunu otomatik çalıştırır; sohbete !safe yazarak da açılır.
local BASE = "https://raw.githubusercontent.com/XTurkX-01/Fling2.lua/main/"
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TeleportService")
local TextChatService = game:GetService("TextChatService")
local lp = Players.LocalPlayer

if _G.__AM_SAFE_CLEAN then pcall(_G.__AM_SAFE_CLEAN) end

local err = tostring(_G.__AM_SAFE_ERR or "Hata bilgisi yok")
local conns, gui = {}, nil
local state = {fly = false, noclip = false, inf = false, speed = false}

local function toast(t) pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {Title = "Güvenli Mod", Text = tostring(t), Duration = 3}) end) end
local function root() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end

-- özellikler
local function setFly(on)
	state.fly = on
	local h = hum()
	if h and not on then h.PlatformStand = false end
end
conns[#conns + 1] = RS.Heartbeat:Connect(function()
	local r, h = root(), hum()
	if not r or not h then return end
	if state.fly then
		local cam = workspace.CurrentCamera
		local md = h.MoveDirection
		if md.Magnitude > 0.05 and cam then
			local look = cam.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
			local up = look.Y * md:Dot(flat)
			r.AssemblyLinearVelocity = (md + Vector3.new(0, up, 0)).Unit * 60
		else
			r.AssemblyLinearVelocity = Vector3.zero
		end
	end
	if state.speed then h.WalkSpeed = 50 end
end)
conns[#conns + 1] = RS.Stepped:Connect(function()
	if state.noclip and lp.Character then
		for _, p in ipairs(lp.Character:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end
end)
conns[#conns + 1] = UIS.JumpRequest:Connect(function()
	if state.inf then local h = hum() if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)

local function rejoin() pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) end
local function hop() pcall(function() TS:Teleport(game.PlaceId, lp) end) end
local function retry()
	if gui then gui.Enabled = false end
	local ok, code = pcall(function() return game:HttpGet(BASE .. "Fling2.lua") end)
	if not ok then toast("İndirilemedi") if gui then gui.Enabled = true end return end
	local fn, e = loadstring(code)
	if not fn then toast("Hâlâ derlenmiyor: " .. tostring(e):sub(1, 60)) if gui then gui.Enabled = true end return end
	local ok2, e2 = pcall(fn)
	if not ok2 then toast("Çalışma hatası: " .. tostring(e2):sub(1, 60)) if gui then gui.Enabled = true end return end
	if _G.__AM_SAFE_CLEAN then _G.__AM_SAFE_CLEAN() end
end

-- arayüz
local parent
pcall(function() parent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui") end)
parent = parent or lp:WaitForChild("PlayerGui")
gui = Instance.new("ScreenGui")
gui.Name = "_AM_Safe"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = parent

local function corner(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = o end
local f = Instance.new("Frame")
f.Position, f.Size = UDim2.new(0.5, -150, 0.5, -170), UDim2.fromOffset(300, 340)
f.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
f.Active = true
f.Parent = gui
corner(f, 12)

local function label(txt, y, h, size, bold, col)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = UDim2.fromOffset(10, y), UDim2.new(1, -20, 0, h)
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize, l.TextColor3, l.Text = size, col or Color3.new(1, 1, 1), txt
	l.TextXAlignment, l.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	l.TextWrapped = true
	l.Parent = f
	return l
end
local title = label("Güvenli Mod (yedek menü)", 8, 20, 14, true)
title.Active = true
-- sürükleme
do
	local drag, start, orig
	title.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag, start, orig = true, i.Position, f.Position
		end
	end)
	conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - start
			f.Position = UDim2.new(orig.X.Scale, orig.X.Offset + d.X, orig.Y.Scale, orig.Y.Offset + d.Y)
		end
	end)
	conns[#conns + 1] = UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
	end)
end

local box = Instance.new("TextBox")
box.Position, box.Size = UDim2.fromOffset(10, 32), UDim2.new(1, -20, 0, 70)
box.BackgroundColor3 = Color3.fromRGB(34, 34, 43)
box.TextColor3 = Color3.fromRGB(255, 150, 150)
box.Font, box.TextSize = Enum.Font.Code, 11
box.TextXAlignment, box.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
box.TextWrapped, box.MultiLine, box.ClearTextOnFocus, box.TextEditable = true, true, false, false
box.Text = err
box.Parent = f
corner(box, 8)

local function btn(txt, x, y, w, cb)
	local b = Instance.new("TextButton")
	b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, 30)
	b.Font, b.TextSize, b.Text, b.TextColor3 = Enum.Font.GothamBold, 11, txt, Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
	b.AutoButtonColor = false
	b.Parent = f
	corner(b, 8)
	b.Activated:Connect(function() cb(b) end)
	return b
end
local function tog(txt, key, x, y, onChange)
	btn(txt .. ": kapalı", x, y, 135, function(b)
		state[key] = not state[key]
		if onChange then onChange(state[key]) end
		b.Text = txt .. ": " .. (state[key] and "açık" or "kapalı")
		b.BackgroundColor3 = state[key] and Color3.fromRGB(80, 220, 120) or Color3.fromRGB(60, 60, 75)
		b.TextColor3 = state[key] and Color3.fromRGB(20, 20, 24) or Color3.new(1, 1, 1)
	end)
end
btn("Hatayı Kopyala", 10, 108, 135, function()
	if typeof(setclipboard) == "function" and pcall(setclipboard, err) then toast("Kopyalandı") else box.TextEditable = true toast("Metni elle kopyala") end
end)
btn("Ana Menüyü Dene", 155, 108, 135, function() retry() end)
tog("Fly", "fly", 10, 146, setFly)
tog("Noclip", "noclip", 155, 146)
tog("Sınırsız Zıplama", "inf", 10, 184)
tog("Hız 50", "speed", 155, 184, function(on) local h = hum() if h and not on then h.WalkSpeed = 16 end end)
btn("Rejoin", 10, 222, 135, rejoin)
btn("Server Hop", 155, 222, 135, hop)
btn("Gizle (!open ile geri)", 10, 260, 135, function() f.Visible = false end)
btn("Kapat", 155, 260, 135, function() if _G.__AM_SAFE_CLEAN then _G.__AM_SAFE_CLEAN() end end)
label("Komutlar: !open !close !fly !noclip !rejoin !hop !retry !safe", 298, 36, 10, false, Color3.fromRGB(150, 150, 165))

-- sohbet komutları
local last = {}
local function cmd(t)
	if type(t) ~= "string" or t:sub(1, 1) ~= "!" then return end
	if last[t] and os.clock() - last[t] < 0.8 then return end
	last[t] = os.clock()
	local c = t:sub(2):lower():match("^(%S+)")
	if c == "open" or c == "safe" then f.Visible = true gui.Enabled = true
	elseif c == "close" then f.Visible = false
	elseif c == "fly" then state.fly = not state.fly setFly(state.fly) toast("Fly: " .. (state.fly and "açık" or "kapalı"))
	elseif c == "noclip" then state.noclip = not state.noclip toast("Noclip: " .. (state.noclip and "açık" or "kapalı"))
	elseif c == "rejoin" then rejoin()
	elseif c == "hop" then hop()
	elseif c == "retry" then retry() end
end
conns[#conns + 1] = lp.Chatted:Connect(cmd)
pcall(function()
	conns[#conns + 1] = TextChatService.MessageReceived:Connect(function(m)
		if m.TextSource and m.TextSource.UserId == lp.UserId then cmd(m.Text) end
	end)
end)

_G.__AM_SAFE_CLEAN = function()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	state.fly, state.noclip, state.inf, state.speed = false, false, false, false
	local h = hum()
	if h then h.PlatformStand = false end
	if gui then gui:Destroy() end
	_G.__AM_SAFE_CLEAN = nil
end
