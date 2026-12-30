-- Remote Spy v2 (hookfunction + canvas manual + contador)

local Players = game:GetService("Players")
local player = Players.LocalPlayer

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
	for i = 1, n do
		parts[i] = serialize(args[i])
	end
	return table.concat(parts, " | ")
end

local function remotePath(remote)
	local ok, path = pcall(function() return remote:GetFullName() end)
	return ok and path or tostring(remote)
end

----------------------------------------------------------------
local logLines = {}
local MAX_LINES = 500
local totalCalls = 0

local function pushLine(line)
	totalCalls += 1
	table.insert(logLines, line)
	if #logLines > MAX_LINES then
		table.remove(logLines, 1)
	end
	print(line) -- backup: aparece no console mesmo se a UI bugar
end

----------------------------------------------------------------
-- UI
----------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "RemoteSpyUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = game:GetService("CoreGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 340, 0, 420)
frame.Position = UDim2.new(0, 10, 0, 60)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 24)
title.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
title.Text = "Remote Spy — 0 calls"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.Code
title.TextSize = 14
title.Parent = frame

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -8, 1, -64)
scroll.Position = UDim2.new(0, 4, 0, 28)
scroll.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.CanvasSize = UDim2.new(0, 0, 0, 2000)
scroll.Parent = frame

local logBox = Instance.new("TextLabel")
logBox.Size = UDim2.new(1, -4, 0, 2000)
logBox.Position = UDim2.new(0, 2, 0, 0)
logBox.BackgroundTransparency = 1
logBox.TextColor3 = Color3.fromRGB(0, 255, 100)
logBox.Font = Enum.Font.Code
logBox.TextSize = 12
logBox.TextWrapped = true
logBox.TextXAlignment = Enum.TextXAlignment.Left
logBox.TextYAlignment = Enum.TextYAlignment.Top
logBox.Text = ""
logBox.Parent = scroll

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(1, -8, 0, 28)
copyBtn.Position = UDim2.new(0, 4, 1, -32)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
copyBtn.Text = "Copiar log"
copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyBtn.Font = Enum.Font.SourceSansBold
copyBtn.TextSize = 16
copyBtn.Parent = frame

local function refreshDisplay()
	title.Text = "Remote Spy — " .. totalCalls .. " calls"
	local shown = {}
	local total = #logLines
	local startIdx = math.max(1, total - 40)
	for i = startIdx, total do
		table.insert(shown, logLines[i])
	end
	logBox.Text = table.concat(shown, "\n")
	-- canvas manual: ~3 linhas de 14px por entrada (wrap), sobra de margem
	scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(400, #shown * 42))
	scroll.CanvasPosition = Vector2.new(0, math.huge)
end

copyBtn.MouseButton1Click:Connect(function()
	local full = table.concat(logLines, "\n")
	if setclipboard then
		setclipboard(full)
		copyBtn.Text = "Copiado!"
	else
		copyBtn.Text = "setclipboard indisponível"
	end
	task.delay(1.2, function()
		copyBtn.Text = "Copiar log"
	end)
end)

----------------------------------------------------------------
-- Hook de saída: FireServer / InvokeServer via hookfunction
-- (patch na função C compartilhada por todos os Remotes)
----------------------------------------------------------------
local probe = Instance.new("RemoteEvent")
local fireServerFn = probe.FireServer
local invokeServerFn = probe.InvokeServer
probe:Destroy()

local hookOk = false

if hookfunction then
	local oldFire
	local okFire, errFire = pcall(function()
		oldFire = hookfunction(fireServerFn, function(self, ...)
			local args = {...}
			local n = select("#", ...)
			local ok, isRemote = pcall(function() return self:IsA("RemoteEvent") or self:IsA("RemoteFunction") end)
			if ok and isRemote then
				pushLine(string.format("[C>S] %s.FireServer(%s)", remotePath(self), argsToStr(args, n)))
				task.defer(refreshDisplay)
			end
			return oldFire(self, ...)
		end)
	end)

	local oldInvoke
	local okInvoke, errInvoke = pcall(function()
		oldInvoke = hookfunction(invokeServerFn, function(self, ...)
			local args = {...}
			local n = select("#", ...)
			local ok, isRemote = pcall(function() return self:IsA("RemoteFunction") end)
			if ok and isRemote then
				pushLine(string.format("[C>S] %s.InvokeServer(%s)", remotePath(self), argsToStr(args, n)))
				task.defer(refreshDisplay)
			end
			return oldInvoke(self, ...)
		end)
	end)

	hookOk = okFire and okInvoke
	if not hookOk then
		print("[RemoteSpy] hookfunction falhou:", errFire, errInvoke)
	end
else
	print("[RemoteSpy] hookfunction indisponível neste executor")
end

----------------------------------------------------------------
-- Fallback: __namecall, só se hookfunction não pegou
----------------------------------------------------------------
if not hookOk and hookmetamethod then
	local oldNamecall
	local ok, err = pcall(function()
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			local okMethod, method = pcall(getnamecallmethod)
			if okMethod and (method == "FireServer" or method == "InvokeServer") then
				local okIs, isRemote = pcall(function() return self:IsA("RemoteEvent") or self:IsA("RemoteFunction") end)
				if okIs and isRemote then
					local args = {...}
					local n = select("#", ...)
					pushLine(string.format("[C>S] %s.%s(%s)", remotePath(self), method, argsToStr(args, n)))
					task.defer(refreshDisplay)
				end
			end
			return oldNamecall(self, ...)
		end)
	end)
	if ok then hookOk = true else print("[RemoteSpy] __namecall falhou:", err) end
end

if not hookOk then
	title.Text = "Remote Spy — HOOK FALHOU (ver console)"
end

----------------------------------------------------------------
-- Entrada: OnClientEvent / OnClientInvoke (normal, sem hook)
----------------------------------------------------------------
local hookedRemotes = {}

local function hookRemote(remote)
	if hookedRemotes[remote] then return end
	hookedRemotes[remote] = true

	if remote:IsA("RemoteEvent") then
		remote.OnClientEvent:Connect(function(...)
			local args = {...}
			local n = select("#", ...)
			pushLine(string.format("[S>C] %s.OnClientEvent(%s)", remotePath(remote), argsToStr(args, n)))
			task.defer(refreshDisplay)
		end)
	elseif remote:IsA("RemoteFunction") then
		local old = remote.OnClientInvoke
		remote.OnClientInvoke = function(...)
			local args = {...}
			local n = select("#", ...)
			pushLine(string.format("[S>C] %s.OnClientInvoke(%s)", remotePath(remote), argsToStr(args, n)))
			task.defer(refreshDisplay)
			if old then return old(...) end
		end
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
print("[RemoteSpy] remotes existentes hookados:", found, "| hookOk:", hookOk)

game:GetService("ReplicatedStorage").DescendantAdded:Connect(function(d)
	if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
		hookRemote(d)
	end
end)

refreshDisplay()
