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
