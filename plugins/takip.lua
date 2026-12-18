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
