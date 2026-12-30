-- CCPanel diagnóstico (mobile, leve). Só escuta eventos, não altera nada.
local RS = game:GetService("ReplicatedStorage")

local ok, svc = pcall(function()
	return RS:WaitForChild("Packages", 10)
		:WaitForChild("Knit", 10)
		:WaitForChild("Services", 10)
		:WaitForChild("CCPanelService", 10)
end)

if not ok or not svc then
	warn("[CCDBG] CCPanelService não encontrado. Erro: " .. tostring(svc))
	return
end

local RE = svc:FindFirstChild("RE")
if not RE then
	warn("[CCDBG] pasta RE não encontrada")
	return
end

local function fmt(...)
	local args = table.pack(...)
	local parts = {}
	for i = 1, args.n do
		local v = args[i]
		parts[i] = type(v) == "table" and "{table}" or tostring(v)
	end
	return table.concat(parts, ", ")
end

for _, ev in ipairs(RE:GetChildren()) do
	if ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(...)
			print("[CCDBG] S>C " .. ev.Name .. " | " .. fmt(...))
		end)
	end
end

print("[CCDBG] ativo. Abra o painel CC e copie o output.")
