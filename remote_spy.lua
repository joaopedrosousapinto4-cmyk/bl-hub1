-- Spy + Liberador de CCPanel v8 (hookfunction + __namecall sempre juntos)

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

----------------------------------------------------------------
local function unlockCC()
	local screenGui = playerGui:FindFirstChild("CCPanel")
	if not screenGui or not screenGui:IsA("ScreenGui") then return false end
	screenGui.Enabled = true
	for _, child in ipairs(screenGui:GetDescendants()) do
		if child:IsA("GuiObject") and child.Name == "CCPanel" then
			child.Visible = true
			child.Active = true
		end
	end
	return true
end

unlockCC()
task.spawn(function()
	while task.wait(1) do unlockCC() end
end)

----------------------------------------------------------------
local function serialize(v, depth)
	depth = depth or 0
	if depth > 4 then return "..." end
	local t = typeof(v)
	if t == "string" then
		return string.format("%q", v)
	elseif t == "number" or t == "boolean" then
		return tostring(v)
	elseif t == "nil" then
		return "nil"
	elseif t == "Instance" then
		local ok, full = pcall(function() return v:GetFullName() end)
		return "<Instance:" .. (ok and full or tostring(v)) .. ">"
	elseif t == "table" then
		local parts = {}
		for k, val in pairs(v) do
			local key = (typeof(k) == "number") and ("[" .. k .. "]") or ("[" .. serialize(k, depth + 1) .. "]")
			table.insert(parts, key .. "=" .. serialize(val, depth + 1))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	elseif t == "EnumItem" then
		return tostring(v)
	else
		return "<" .. t .. ":" .. tostring(v) .. ">"
	end
end

local function argsToStr(args, n)
	local parts = {}
	for i = 1, n do parts[i] = serialize(args[i]) end
	return table.concat(parts, " | ")
end

local function remotePath(remote)
	local ok, path = pcall(function() return remote:GetFullName() end)
	return ok and path or tostring(remote)
end

local logLines = {}
local MAX_LINES = 500
local totalCalls = 0
local statusLines = { "status inicializado" }
local seenCalls = {} -- evita log duplicado se os dois hooks pegarem a mesma chamada

local function pushLine(key, line)
	if key and seenCalls[key] then return end
	if key then
		seenCalls[key] = true
		task.delay(0.05, function() seenCalls[key] = nil end)
	end
	totalCalls += 1
	table.insert(logLines, line)
	if #logLines > MAX_LINES then table.remove(logLines, 1) end
end

local function pushStatus(line)
	table.insert(statusLines, line)
end

local gui = Instance.new("ScreenGui")
gui.Name = "RemoteSpyUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.IgnoreGuiInset = true
gui.Parent = game:GetService("CoreGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0.5, 0, 0.5, 0)
frame.Position = UDim2.new(0.02, 0, 0.45, 0)
frame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0.08, 0)
title.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
title.Text = "Remote Spy — 0 calls"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.SourceSansBold
title.TextScaled = true
title.Parent = frame

local statusBox = Instance.new("TextLabel")
statusBox.Size = UDim2.new(1, 0, 0.12, 0)
statusBox.Position = UDim2.new(0, 0, 0.08, 0)
statusBox.BackgroundColor3 = Color3.fromRGB(80, 55, 0)
statusBox.BorderSizePixel = 0
statusBox.TextColor3 = Color3.fromRGB(255, 220, 100)
statusBox.Font = Enum.Font.SourceSansBold
statusBox.TextScaled = true
statusBox.TextWrapped = true
statusBox.Text = "iniciando..."
statusBox.Parent = frame

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 0.72, 0)
scroll.Position = UDim2.new(0, 0, 0.2, 0)
scroll.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 10
scroll.CanvasSize = UDim2.new(0, 0, 0, 3000)
scroll.Parent = frame

local logBox = Instance.new("TextLabel")
logBox.Size = UDim2.new(1, -8, 0, 3000)
logBox.Position = UDim2.new(0, 4, 0, 0)
logBox.BackgroundTransparency = 1
logBox.TextColor3 = Color3.fromRGB(80, 255, 140)
logBox.Font = Enum.Font.SourceSans
logBox.TextSize = 20
logBox.TextWrapped = true
logBox.TextXAlignment = Enum.TextXAlignment.Left
logBox.TextYAlignment = Enum.TextYAlignment.Top
logBox.Text = ""
logBox.Parent = scroll

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(1, 0, 0.08, 0)
copyBtn.Position = UDim2.new(0, 0, 0.92, 0)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
copyBtn.Text = "Copiar log"
copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyBtn.Font = Enum.Font.SourceSansBold
copyBtn.TextScaled = true
copyBtn.Parent = frame

local function refreshDisplay()
	title.Text = "Remote Spy — " .. totalCalls .. " calls"
	statusBox.Text = (#statusLines > 0) and table.concat(statusLines, " | ") or "(status vazio)"
	local shown = {}
	local total = #logLines
	local startIdx = math.max(1, total - 60)
	for i = startIdx, total do table.insert(shown, logLines[i]) end
	logBox.Text = table.concat(shown, "\n")
	scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(400, #shown * 30))
	scroll.CanvasPosition = Vector2.new(0, math.huge)
end

local function tryClipboard(text)
	if setclipboard then
		local ok = pcall(setclipboard, text)
		if ok then return true end
	end
	if toclipboard then
		local ok = pcall(toclipboard, text)
		if ok then return true end
	end
	return false
end

copyBtn.MouseButton1Click:Connect(function()
	local full = table.concat(statusLines, "\n") .. "\n----\n" .. table.concat(logLines, "\n")
	if tryClipboard(full) then
		copyBtn.Text = "Copiado!"
	else
		copyBtn.Text = "clipboard indisponível"
	end
	task.delay(1.5, function() copyBtn.Text = "Copiar log" end)
end)

refreshDisplay()

local setupOk, setupErr = pcall(function()
	local function safeWrap(fn)
		if newcclosure then return newcclosure(fn) end
		return fn
	end

	----------------------------------------------------------------
	-- Hook 1: hookfunction (pega chamadas indexadas remote.FireServer(remote, ...))
	----------------------------------------------------------------
	local probeEvent = Instance.new("RemoteEvent")
	local fireServerFn = probeEvent.FireServer
	probeEvent:Destroy()

	local probeFunc = Instance.new("RemoteFunction")
	local invokeServerFn = probeFunc.InvokeServer
	probeFunc:Destroy()

	if hookfunction then
		pcall(function()
			local oldFire = hookfunction(fireServerFn, safeWrap(function(self, ...)
				local n = select("#", ...)
				local args = {...}
				local ok, isRemote = pcall(function() return self:IsA("RemoteEvent") end)
				if ok and isRemote then
					local key = "F:" .. remotePath(self) .. ":" .. argsToStr(args, n)
					pushLine(key, string.format("[C>S][hookfn] %s.FireServer(%s)", remotePath(self), argsToStr(args, n)))
					task.defer(refreshDisplay)
				end
				return oldFire(self, ...)
			end))
			pushStatus("hookfunction FireServer OK")
		end)

		pcall(function()
			local oldInvoke = hookfunction(invokeServerFn, safeWrap(function(self, ...)
				local n = select("#", ...)
				local args = {...}
				local ok, isRemote = pcall(function() return self:IsA("RemoteFunction") end)
				if ok and isRemote then
					local key = "I:" .. remotePath(self) .. ":" .. argsToStr(args, n)
					pushLine(key, string.format("[C>S][hookfn] %s.InvokeServer(%s)", remotePath(self), argsToStr(args, n)))
					task.defer(refreshDisplay)
				end
				return oldInvoke(self, ...)
			end))
			pushStatus("hookfunction InvokeServer OK")
		end)
	else
		pushStatus("hookfunction não existe")
	end

	----------------------------------------------------------------
	-- Hook 2: __namecall (pega chamadas tipo remote:FireServer(...)) — SEMPRE ativo, não é fallback
	----------------------------------------------------------------
	if hookmetamethod then
		local ok, err = pcall(function()
			local oldNamecall = hookmetamethod(game, "__namecall", safeWrap(function(self, ...)
				local okMethod, method = pcall(getnamecallmethod)
				if okMethod and (method == "FireServer" or method == "InvokeServer") then
					local okIs, isRemote = pcall(function() return self:IsA("RemoteEvent") or self:IsA("RemoteFunction") end)
					if okIs and isRemote then
						local n = select("#", ...)
						local args = {...}
						local key = "N:" .. remotePath(self) .. ":" .. method .. ":" .. argsToStr(args, n)
						pushLine(key, string.format("[C>S][namecall] %s.%s(%s)", remotePath(self), method, argsToStr(args, n)))
						task.defer(refreshDisplay)
					end
				end
				return oldNamecall(self, ...)
			end))
		end)
		pushStatus(ok and "__namecall OK" or ("__namecall FALHOU: " .. tostring(err)))
	else
		pushStatus("hookmetamethod não existe")
	end

	----------------------------------------------------------------
	-- Entrada
	----------------------------------------------------------------
	local hookedRemotes = {}

	local function hookRemote(remote)
		if hookedRemotes[remote] then return end
		hookedRemotes[remote] = true

		if remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(function(...)
				local n = select("#", ...)
				local args = {...}
				pushLine(nil, string.format("[S>C] %s.OnClientEvent(%s)", remotePath(remote), argsToStr(args, n)))
				task.defer(refreshDisplay)
			end)
		elseif remote:IsA("RemoteFunction") then
			pcall(function()
				remote.OnClientInvoke = function(...)
					local n = select("#", ...)
					local args = {...}
					pushLine(nil, string.format("[S>C] %s.OnClientInvoke(%s)", remotePath(remote), argsToStr(args, n)))
					task.defer(refreshDisplay)
					return nil
				end
			end)
		end
	end

	local function scanExisting(root)
		local count = 0
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
				hookRemote(d)
				count += 1
			end
		end
		return count
	end

	local found = scanExisting(game:GetService("ReplicatedStorage"))
	pushStatus(found .. " remotes hookados (entrada)")

	game:GetService("ReplicatedStorage").DescendantAdded:Connect(function(d)
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then hookRemote(d) end
	end)
end)

if not setupOk then
	pushStatus("ERRO FATAL NO SETUP: " .. tostring(setupErr))
	title.Text = "Remote Spy — ERRO (ver status)"
end

refreshDisplay()
