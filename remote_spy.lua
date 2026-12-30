-- Blue Lock Rivals | diagnóstico na tela + copiar (não altera nada no jogo)
print("[DIAG] iniciando")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
repeat task.wait() until player

local eventLog = {}
local function addEvent(line)
	table.insert(eventLog, 1, os.date("%H:%M:%S") .. "  " .. line)
	if #eventLog > 12 then table.remove(eventLog) end
end

local function dumpArgs(...)
	local n = select("#", ...)
	local parts = {}
	for i = 1, math.min(n, 6) do
		local v = select(i, ...)
		local t = typeof(v)
		if t == "string" then
			table.insert(parts, '"' .. v .. '"')
		elseif t == "Instance" then
			table.insert(parts, v:GetFullName())
		elseif t == "table" then
			table.insert(parts, "{tabela}")
		else
			table.insert(parts, tostring(v))
		end
	end
	return table.concat(parts, ", ")
end

-- hook de envio: registra qualquer FireServer/InvokeServer com "cool" no nome do remote
local hookState = "indisponível"
local okHook, errHook = pcall(function()
	if not (hookmetamethod and getnamecallmethod) then
		error("hookmetamethod ausente")
	end
	local wrap = newcclosure or function(f) return f end
	local old
	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		local m = getnamecallmethod()
		if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance" then
			local nm = string.lower(self.Name)
			if string.find(nm, "cool") or string.find(nm, "ability") or string.find(nm, "stamina") then
				pcall(addEvent, "[" .. m .. "] " .. self.Name .. "(" .. dumpArgs(...) .. ")")
			end
		end
		return old(self, ...)
	end))
end)
hookState = okHook and "ativo" or ("falhou: " .. tostring(errHook))
print("[DIAG] hook: " .. hookState)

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

local function buildReport()
	local lines = {}
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local ls = player:FindFirstChild("leaderstats")

	table.insert(lines, "hook: " .. hookState)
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
	for _, r in ipairs({ char or false, player, ls or false }) do
		if r then for _, s in ipairs(numsContaining(r, "speed")) do table.insert(sp, s) end end
	end
	if #sp == 0 then table.insert(lines, "  nenhum") end
	for i = 1, math.min(#sp, 6) do table.insert(lines, "  " .. sp[i]) end

	table.insert(lines, "")
	table.insert(lines, "valores com 'cool':")
	local cd = {}
	for _, r in ipairs({ char or false, player, ls or false }) do
		if r then for _, s in ipairs(numsContaining(r, "cool")) do table.insert(cd, s) end end
	end
	if #cd == 0 then table.insert(lines, "  nenhum") end
	for i = 1, math.min(#cd, 6) do table.insert(lines, "  " .. cd[i]) end

	table.insert(lines, "")
	table.insert(lines, "eventos (cooldown/habilidade/estamina):")
	if #eventLog == 0 then table.insert(lines, "  nenhum ainda (use uma habilidade)") end
	for _, l in ipairs(eventLog) do table.insert(lines, "  " .. l) end

	return table.concat(lines, "\n")
end

-- ============ INTERFACE ============
local function guiParent()
	if gethui then
		local ok, p = pcall(gethui)
		if ok and p then return p end
	end
	local ok, cg = pcall(function() return CoreGui end)
	if ok and cg then return cg end
	return player:WaitForChild("PlayerGui")
end

local ok, err = xpcall(function()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BLRDiag"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000
	gui.Parent = guiParent()

	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(480, 400)
	box.Position = UDim2.fromOffset(20, 120)
	box.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	box.BorderSizePixel = 0
	box.Parent = gui
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 22)
	title.Position = UDim2.fromOffset(10, 6)
	title.BackgroundTransparency = 1
	title.Text = "BLR DIAGNÓSTICO"
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextColor3 = Color3.fromRGB(236, 236, 244)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = box

	local copyBtn = Instance.new("TextButton")
	copyBtn.Size = UDim2.fromOffset(110, 26)
	copyBtn.Position = UDim2.new(1, -120, 0, 6)
	copyBtn.BackgroundColor3 = Color3.fromRGB(0, 132, 255)
	copyBtn.BorderSizePixel = 0
	copyBtn.AutoButtonColor = false
	copyBtn.Text = "copiar"
	copyBtn.Font = Enum.Font.GothamBold
	copyBtn.TextSize = 12
	copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	copyBtn.Parent = box
	Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 8)

	local body = Instance.new("TextLabel")
	body.Size = UDim2.new(1, -20, 1, -44)
	body.Position = UDim2.fromOffset(10, 36)
	body.BackgroundTransparency = 1
	body.Text = "iniciando..."
	body.Font = Enum.Font.Code
	body.TextSize = 13
	body.TextColor3 = Color3.fromRGB(230, 230, 240)
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.TextWrapped = true
	body.Parent = box

	local lastReport = ""

	copyBtn.MouseButton1Click:Connect(function()
		local text = "[BLR DIAG]\n" .. lastReport
		if setclipboard then
			pcall(setclipboard, text)
			copyBtn.Text = "copiado"
		else
			print("[DIAG] setclipboard indisponível; texto:\n" .. text)
			copyBtn.Text = "sem clipboard"
		end
		task.delay(1.2, function() copyBtn.Text = "copiar" end)
	end)

	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		if t < 1 then return end
		t = 0
		local okR, rep = pcall(buildReport)
		if okR then
			lastReport = rep
			body.Text = rep
		else
			body.Text = "erro no relatório: " .. tostring(rep)
		end
	end)

	print("[DIAG] caixa criada")
end, debug.traceback)

if not ok then
	warn("[DIAG] erro na interface:\n" .. tostring(err))
end
