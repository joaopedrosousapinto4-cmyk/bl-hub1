-- Blue Lock Rivals | diagnóstico na tela (não altera nada)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer

local parent = CoreGui
if gethui then
	local ok, p = pcall(gethui)
	if ok and p then parent = p end
end

local gui = Instance.new("ScreenGui")
gui.Name = "BLRDiag"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.Parent = parent

local box = Instance.new("TextLabel")
box.Size = UDim2.fromOffset(460, 360)
box.Position = UDim2.fromOffset(20, 120)
box.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
box.BackgroundTransparency = 0.05
box.BorderSizePixel = 0
box.TextColor3 = Color3.fromRGB(230, 230, 240)
box.Font = Enum.Font.Code
box.TextSize = 13
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.TextWrapped = true
box.Text = "diagnóstico iniciando..."
box.Parent = gui

local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 8)
pad.Parent = box

-- últimas chamadas de cooldown enviadas pelo cliente
local cdLog = {}
local function addLog(line)
	table.insert(cdLog, 1, line)
	if #cdLog > 5 then table.remove(cdLog) end
end

local wrap = newcclosure or function(f) return f end
local hookState = "indisponível"
if hookmetamethod and getnamecallmethod then
	local ok = pcall(function()
		local old
		old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
			local m = getnamecallmethod()
			if m == "FireServer" and typeof(self) == "Instance" and string.find(string.lower(self.Name), "cooldown") then
				addLog(self.Name .. " " .. tostring(select("#", ...)) .. " arg(s)")
			end
			return old(self, ...)
		end))
	end)
	hookState = ok and "ativo" or "falhou"
end

local function numsContaining(root, word)
	local out = {}
	if not root then return out end
	for name, val in pairs(root:GetAttributes()) do
		if string.find(string.lower(name), word, 1, true) then
			table.insert(out, "attr " .. name .. "=" .. tostring(val))
		end
	end
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("NumberValue") or d:IsA("IntValue")) and string.find(string.lower(d.Name), word, 1, true) then
			table.insert(out, d.Name .. "=" .. tostring(d.Value))
		end
	end
	return out
end

local function render()
	local lines = {}
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	table.insert(lines, "hook cooldown: " .. hookState)
	table.insert(lines, "")

	if hum then
		table.insert(lines, string.format("WalkSpeed: %.1f", hum.WalkSpeed))
		table.insert(lines, "rig: " .. hum.RigType.Name)
		for _, n in ipairs({ "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }) do
			local v = hum:FindFirstChild(n)
			table.insert(lines, n .. ": " .. (v and string.format("%.2f", v.Value) or "não existe"))
		end
	else
		table.insert(lines, "sem personagem")
	end

	table.insert(lines, "")
	table.insert(lines, "valores com 'speed':")
	local sp = {}
	for _, r in ipairs({ char, player, player:FindFirstChild("leaderstats") }) do
		for _, s in ipairs(numsContaining(r, "speed")) do table.insert(sp, s) end
	end
	if #sp == 0 then table.insert(lines, "  nenhum") end
	for i = 1, math.min(#sp, 6) do table.insert(lines, "  " .. sp[i]) end

	table.insert(lines, "")
	table.insert(lines, "valores com 'cool':")
	local cd = {}
	for _, r in ipairs({ char, player, player:FindFirstChild("leaderstats") }) do
		for _, s in ipairs(numsContaining(r, "cool")) do table.insert(cd, s) end
	end
	if #cd == 0 then table.insert(lines, "  nenhum") end
	for i = 1, math.min(#cd, 6) do table.insert(lines, "  " .. cd[i]) end

	table.insert(lines, "")
	table.insert(lines, "últimos envios de cooldown:")
	if #cdLog == 0 then table.insert(lines, "  nenhum ainda (use uma habilidade)") end
	for _, l in ipairs(cdLog) do table.insert(lines, "  " .. l) end

	box.Text = table.concat(lines, "\n")
end

local t = 0
RunService.Heartbeat:Connect(function(dt)
	t += dt
	if t >= 1 then
		t = 0
		pcall(render)
	end
end)
