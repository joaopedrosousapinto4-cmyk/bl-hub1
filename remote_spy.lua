-- v26: escuta passiva das respostas do servidor nos remotes dos botões. sem FireServer, leve pra mobile

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function notify(msg)
	pcall(function()
		StarterGui:SetCore("SendNotification", {Title = "Escuta", Text = msg, Duration = 4})
	end)
end

local function getParent()
	local ok, core = pcall(function() return game:GetService("CoreGui") end)
	if ok and core then
		local test = Instance.new("ScreenGui")
		local okParent = pcall(function() test.Parent = core end)
		test:Destroy()
		if okParent then return core end
	end
	return playerGui
end

local gui = Instance.new("ScreenGui")
gui.Name = "CCDiag_v26"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = getParent()

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 220)
frame.Position = UDim2.new(0, 10, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local logLabel = Instance.new("TextLabel")
logLabel.Size = UDim2.new(1, -8, 0, 150)
logLabel.Position = UDim2.new(0, 4, 0, 4)
logLabel.BackgroundTransparency = 1
logLabel.TextColor3 = Color3.fromRGB(80, 255, 140)
logLabel.TextSize = 11
logLabel.TextWrapped = true
logLabel.TextXAlignment = Enum.TextXAlignment.Left
logLabel.TextYAlignment = Enum.TextYAlignment.Top
logLabel.Text = ""
logLabel.Parent = frame

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(1, -8, 0, 30)
copyBtn.Position = UDim2.new(0, 4, 1, -34)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
copyBtn.BorderSizePixel = 0
copyBtn.TextColor3 = Color3.new(1, 1, 1)
copyBtn.TextSize = 14
copyBtn.Text = "Copiar log"
copyBtn.Parent = frame

local lines = {}
local function addLine(s)
	table.insert(lines, s)
	if #lines > 25 then table.remove(lines, 1) end
	logLabel.Text = table.concat(lines, "\n")
end

copyBtn.MouseButton1Click:Connect(function()
	local full = table.concat(lines, "\n")
	local copied = false
	if setclipboard then copied = pcall(setclipboard, full) end
	if not copied and toclipboard then copied = pcall(toclipboard, full) end
	copyBtn.Text = copied and "Copiado!" or "falhou"
	task.delay(1.5, function() copyBtn.Text = "Copiar log" end)
end)

-- nomes que batem com os botões
local watch = {
	PublicSecretAwakening = true, PublicInstantAwakening = true, FullFlow = true, SetFlow = true,
	SecretAwakening = true, InstantAwakening = true, SetSpeed = true, SetSize = true,
	SetStyle = true, ToggleCooldowns = true, ControlsInversed = true, ScreenBlind = true,
	Teleport = true, OpenPrivatePanel = true, ExecuteCommand = true,
	CmdrEvent = true, CmdrFunction = true,
}

local function short(v)
	local t = typeof(v)
	if t == "string" or t == "number" or t == "boolean" then return tostring(v) end
	if t == "Instance" then return v.ClassName .. ":" .. v.Name end
	return "<" .. t .. ">"
end

local function hook(r)
	if not r:IsA("RemoteEvent") then return end
	r.OnClientEvent:Connect(function(...)
		local args = {...}
		local parts = {}
		for i = 1, select("#", ...) do parts[i] = short(args[i]) end
		addLine("[" .. r.Name .. "] " .. table.concat(parts, ", "))
	end)
end

local count = 0
for _, d in ipairs(RS:GetDescendants()) do
	if watch[d.Name] and d:IsA("RemoteEvent") then
		hook(d)
		count += 1
	end
end

addLine("escutando " .. count .. " remotes")
addLine("use o painel e veja o que chega")
notify(count .. " remotes escutados")
