-- Remote Spy c/ UI + botão copiar (Delta, mobile ok)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

----------------------------------------------------------------
-- Serializador de args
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
		return "<Instance:" .. v:GetFullName() .. ">"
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

local function argsToStr(args)
	local parts = {}
	for i, v in ipairs(args) do
		parts[i] = serialize(v)
	end
	return table.concat(parts, " | ")
end

local function remotePath(remote)
	local ok, path = pcall(function() return remote:GetFullName() end)
	return ok and path or tostring(remote)
end

----------------------------------------------------------------
-- Buffer de log
----------------------------------------------------------------
local logLines = {}
local MAX_LINES = 500

local function pushLine(line)
	table.insert(logLines, line)
	if #logLines > MAX_LINES then
		table.remove(logLines, 1)
	end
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
title.Text = "Remote Spy"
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
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = frame

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = scroll
listLayout.SortOrder = Enum.SortOrder.LayoutOrder

local logBox = Instance.new("TextLabel")
logBox.Size = UDim2.new(1, 0, 0, 0)
logBox.AutomaticSize = Enum.AutomaticSize.Y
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
	-- mostra só as últimas ~40 linhas na tela (performance), copiar pega tudo
	local shown = {}
	local total = #logLines
	local startIdx = math.max(1, total - 40)
	for i = startIdx, total do
		table.insert(shown, logLines[i])
	end
	logBox.Text = table.concat(shown, "\n")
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
-- Hook de chamadas (FireServer / InvokeServer)
----------------------------------------------------------------
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
	local method = getnamecallmethod()
	local args = {...}

	if (method == "FireServer" or method == "InvokeServer")
		and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then
		local line = string.format("[C>S] %s.%s(%s)", remotePath(self), method, argsToStr(args))
		pushLine(line)
		task.defer(refreshDisplay)
	end

	return oldNamecall(self, ...)
end)

----------------------------------------------------------------
-- Hook de recebimento (OnClientEvent / OnClientInvoke)
----------------------------------------------------------------
local hookedRemotes = {}

local function hookRemote(remote)
	if hookedRemotes[remote] then return end
	hookedRemotes[remote] = true

	if remote:IsA("RemoteEvent") then
		remote.OnClientEvent:Connect(function(...)
			local args = {...}
			pushLine(string.format("[S>C] %s.OnClientEvent(%s)", remotePath(remote), argsToStr(args)))
			task.defer(refreshDisplay)
		end)
	elseif remote:IsA("RemoteFunction") then
		local old = remote.OnClientInvoke
		remote.OnClientInvoke = function(...)
			local args = {...}
			pushLine(string.format("[S>C] %s.OnClientInvoke(%s)", remotePath(remote), argsToStr(args)))
			task.defer(refreshDisplay)
			if old then return old(...) end
		end
	end
end

local function scanExisting(root)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
			hookRemote(d)
		end
	end
end

scanExisting(game:GetService("ReplicatedStorage"))

game:GetService("ReplicatedStorage").DescendantAdded:Connect(function(d)
	if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
		hookRemote(d)
	end
end)

print("[RemoteSpy] ativo. Mexe no painel CC agora.")
