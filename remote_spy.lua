-- Diagnóstico CCPanelService (executor). Não altera nada no servidor.
local RS = game:GetService("ReplicatedStorage")

local svc = RS:WaitForChild("Packages"):WaitForChild("Knit")
	:WaitForChild("Services"):WaitForChild("CCPanelService")
local RE = svc:WaitForChild("RE")
local RF = svc:WaitForChild("RF")

local function log(tag, ...)
	local args = table.pack(...)
	local parts = {}
	for i = 1, args.n do
		parts[i] = tostring(args[i])
	end
	print(string.format("[CCDBG] %s | %s", tag, table.concat(parts, ", ")))
end

-- Eventos vindos do servidor
for _, ev in ipairs(RE:GetChildren()) do
	if ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(...)
			log("S>C " .. ev.Name, ...)
		end)
	end
end

-- Chamadas do cliente para o servidor (RemoteFunction)
local old
old = hookmetamethod(game, "__namecall", function(self, ...)
	local method = getnamecallmethod()
	if (method == "InvokeServer" or method == "FireServer")
		and typeof(self) == "Instance"
		and self:IsDescendantOf(svc) then
		log("C>S " .. self.Name, ...)
	end
	return old(self, ...)
end)

print("[CCDBG] ativo. Abra o painel CC no jogo e observe o output.")
