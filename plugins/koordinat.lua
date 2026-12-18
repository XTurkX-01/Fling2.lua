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
