-- CC probe. Executor client-side.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local svc = RS:FindFirstChild("CCPanelService", true)
if not svc then
	warn("CCPanelService não encontrado")
	return
end

local log = {}
local function out(s)
	table.insert(log, s)
	print(s)
end

local function describe(v)
	if type(v) ~= "table" then
		return tostring(v)
	end
	local parts = {}
	for k, val in pairs(v) do
		table.insert(parts, tostring(k) .. "=" .. tostring(val))
	end
	return "{" .. table.concat(parts, ", ") .. "}"
end

out("CanUseCCPanel (antes): " .. tostring(LP:GetAttribute("CanUseCCPanel")))

-- Abre o painel privado, se for evento ou função
local open = svc:FindFirstChild("OpenPrivatePanel", true)
if open then
	local ok, res = pcall(function()
		if open:IsA("RemoteFunction") then
			return open:InvokeServer()
		end
		open:FireServer()
		return "(evento disparado)"
	end)
	out(string.format("OpenPrivatePanel -> ok=%s res=%s", tostring(ok), describe(res)))
else
	out("OpenPrivatePanel não encontrado")
end

-- Formas de argumento para testar em cada RF
-- FILL: ajustar os valores conforme o que o servidor aceitar
local variants = {
	{},
	{ true },
	{ false },
	{ "CCPanel", true },   -- FILL: nome real da flag
	{ "help" },            -- FILL: comando de teste válido
	{ 1 },
}

local targets = { "FullFlow", "SetFlow", "ExecuteCommand" }

for _, name in ipairs(targets) do
	local rf = svc:FindFirstChild(name, true)
	if not rf then
		out(name .. " não existe")
	elseif not rf:IsA("RemoteFunction") then
		out(name .. " não é RemoteFunction (" .. rf.ClassName .. ")")
	else
		for i, args in ipairs(variants) do
			local ok, res = pcall(function()
				return rf:InvokeServer(table.unpack(args, 1, #args))
			end)
			out(string.format("%s #%d args=%d -> ok=%s res=%s",
				name, i, #args, tostring(ok), describe(res)))
			task.wait(0.2)
		end
	end
end

task.wait(0.5)
out("CanUseCCPanel (depois): " .. tostring(LP:GetAttribute("CanUseCCPanel")))

local text = table.concat(log, "\n")
if setclipboard then
	setclipboard(text)
	print("Saída copiada")
end
