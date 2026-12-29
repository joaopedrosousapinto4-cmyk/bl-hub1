-- Blue Lock Rivals | diagnóstico (não altera nada)
local Players = game:GetService("Players")
local player = Players.LocalPlayer

print("[DIAG] iniciando")

local function dump(t, depth)
	depth = depth or 0
	if type(t) ~= "table" then return tostring(t) end
	if depth > 2 then return "{...}" end
	local parts = {}
	for k, v in pairs(t) do
		table.insert(parts, tostring(k) .. "=" .. dump(v, depth + 1))
	end
	return "{" .. table.concat(parts, ", ") .. "}"
end

-- 1) captura o que o cliente envia para AbilityService.UpdateMyCooldowns
local wrap = newcclosure or function(f) return f end
if hookmetamethod and getnamecallmethod then
	local old
	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		local m = getnamecallmethod()
		if m == "FireServer" and typeof(self) == "Instance" and self.Name == "UpdateMyCooldowns" then
			print("[DIAG] UpdateMyCooldowns enviado:", dump(table.pack(...)))
		end
		return old(self, ...)
	end))
	print("[DIAG] hook de cooldown ativo")
else
	print("[DIAG] hook indisponível")
end

-- 2) mostra a velocidade e a escala do personagem a cada 2s
task.spawn(function()
	while true do
		task.wait(2)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			print(string.format("[DIAG] WalkSpeed=%.1f rig=%s", hum.WalkSpeed, hum.RigType.Name))
			for _, n in ipairs({ "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }) do
				local v = hum:FindFirstChild(n)
				print("[DIAG]  ", n, v and v.Value or "não existe")
			end
		end
	end
end)
