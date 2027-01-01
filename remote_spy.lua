-- v13: leve pra mobile. log arrastável, minimizável, fechável e reabrível

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function notify(msg)
	pcall(function()
		StarterGui:SetCore("SendNotification", {Title = "CC", Text = msg, Duration = 4})
	end)
end

local function isCC(name)
	return string.find(name, "%f[%w]CC%f[%W]") ~= nil or string.find(name, "CCPanel", 1, true) ~= nil
end

-- pai da UI: CoreGui se o executor deixar, senão PlayerGui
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

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "CCLog_v13"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = getParent()

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 190)
frame.Position = UDim2.new(0, 10, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, 0, 0, 26)
header.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
header.BorderSizePixel = 0
header.Text = "CC log"
header.TextColor3 = Color3.new(1, 1, 1)
header.TextSize = 14
header.Parent = frame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.Position = UDim2.new(1, -26, 0, 0)
closeBtn.BackgroundColor3 = Color3.fromRGB(170, 40, 40)
closeBtn.BorderSizePixel = 0
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.TextSize = 14
closeBtn.Parent = frame

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 26, 0, 26)
minBtn.Position = UDim2.new(1, -52, 0, 0)
minBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
minBtn.BorderSizePixel = 0
minBtn.Text = "-"
minBtn.TextColor3 = Color3.new(1, 1, 1)
minBtn.TextSize = 14
minBtn.Parent = frame

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -26)
body.Position = UDim2.new(0, 0, 0, 26)
body.BackgroundTransparency = 1
body.Parent = frame

local logLabel = Instance.new("TextLabel")
logLabel.Size = UDim2.new(1, -8, 1, -44)
logLabel.Position = UDim2.new(0, 4, 0, 4)
logLabel.BackgroundTransparency = 1
logLabel.TextColor3 = Color3.fromRGB(80, 255, 140)
logLabel.TextSize = 12
logLabel.TextWrapped = true
logLabel.TextXAlignment = Enum.TextXAlignment.Left
logLabel.TextYAlignment = Enum.TextYAlignment.Top
logLabel.Text = "aguardando..."
logLabel.Parent = body

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(1, -8, 0, 30)
copyBtn.Position = UDim2.new(0, 4, 1, -34)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
copyBtn.BorderSizePixel = 0
copyBtn.TextColor3 = Color3.new(1, 1, 1)
copyBtn.TextSize = 14
copyBtn.Text = "Copiar log"
copyBtn.Parent = body

-- botão pra reabrir depois de fechar
local reopenBtn = Instance.new("TextButton")
reopenBtn.Size = UDim2.new(0, 50, 0, 30)
reopenBtn.Position = UDim2.new(0, 10, 0.4, 0)
reopenBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
reopenBtn.BorderSizePixel = 0
reopenBtn.TextColor3 = Color3.new(1, 1, 1)
reopenBtn.TextSize = 14
reopenBtn.Text = "CC"
reopenBtn.Visible = false
reopenBtn.Parent = gui

-- estado
local found = setmetatable({}, {__mode = "k"})
local lines = {}
local count = 0
local alive = true

local function addLine(line)
	table.insert(lines, line)
	if #lines > 100 then table.remove(lines, 1) end
	logLabel.Text = table.concat(lines, "\n")
end

-- controles
local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	frame.Size = minimized and UDim2.new(0, 260, 0, 26) or UDim2.new(0, 260, 0, 190)
	minBtn.Text = minimized and "+" or "-"
end)

closeBtn.MouseButton1Click:Connect(function()
	frame.Visible = false
	reopenBtn.Visible = true
end)

reopenBtn.MouseButton1Click:Connect(function()
	frame.Visible = true
	reopenBtn.Visible = false
end)

copyBtn.MouseButton1Click:Connect(function()
	local full = table.concat(lines, "\n")
	local copied = false
	if setclipboard then copied = pcall(setclipboard, full) end
	if not copied and toclipboard then copied = pcall(toclipboard, full) end
	copyBtn.Text = copied and "Copiado!" or "falhou"
	task.delay(1.5, function() copyBtn.Text = "Copiar log" end)
end)

-- liberação
local function watch(obj, prop, fix)
	local conn
	conn = obj:GetPropertyChangedSignal(prop):Connect(function()
		if not alive then conn:Disconnect() return end
		if obj.Parent and not obj[prop] then
			obj[prop] = fix
		end
	end)
end

local function track(d)
	if not alive then return end
	if not isCC(d.Name) then return end
	if found[d] then return end
	found[d] = true
	count += 1

	local path = d:GetFullName()
	if d:IsA("ScreenGui") then
		d.Enabled = true
		watch(d, "Enabled", true)
		addLine("[" .. count .. "] ScreenGui " .. path)
	elseif d:IsA("GuiObject") then
		d.Visible = true
		d.Active = true
		watch(d, "Visible", true)
		addLine("[" .. count .. "] " .. d.ClassName .. " " .. path)
	else
		addLine("[" .. count .. "] " .. d.ClassName .. " " .. path)
	end
end

for _, d in ipairs(playerGui:GetDescendants()) do
	track(d)
end
local conn = playerGui.DescendantAdded:Connect(track)

if count == 0 then addLine("nenhum objeto com 'cc' no nome") end
notify("CC: " .. count .. " objetos liberados")
