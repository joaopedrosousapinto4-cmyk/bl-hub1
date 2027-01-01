-- v14: diagnóstico leve do CCPanel. loga propriedades e força o frame a aparecer

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function notify(msg)
	pcall(function()
		StarterGui:SetCore("SendNotification", {Title = "CC", Text = msg, Duration = 4})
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

-- UI de log
local gui = Instance.new("ScreenGui")
gui.Name = "CCDiag_v14"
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

local logLabel = Instance.new("TextLabel")
logLabel.Size = UDim2.new(1, -8, 1, -44)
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

-- acha o CCPanel
local panel = playerGui:FindFirstChild("CCPanel")
if not panel then
	addLine("CCPanel não encontrado")
	notify("CCPanel não encontrado")
	return
end

-- despeja propriedades de visibilidade
local function dump(obj)
	local p = {obj.ClassName, obj:GetFullName():match("[^%.]+$") or obj.Name}
	if obj:IsA("ScreenGui") then
		table.insert(p, "Enabled=" .. tostring(obj.Enabled))
	end
	if obj:IsA("GuiObject") then
		table.insert(p, "Visible=" .. tostring(obj.Visible))
		table.insert(p, "Size=" .. tostring(obj.Size))
		table.insert(p, "Pos=" .. tostring(obj.Position))
		table.insert(p, "AbsSize=" .. tostring(obj.AbsoluteSize))
		table.insert(p, "BgT=" .. tostring(obj.BackgroundTransparency))
		table.insert(p, "ZIndex=" .. tostring(obj.ZIndex))
	end
	addLine(table.concat(p, " | "))
end

addLine("-- antes")
dump(panel)
for _, d in ipairs(panel:GetDescendants()) do dump(d) end

-- força o que estiver escondido
panel.Enabled = true
for _, d in ipairs(panel:GetDescendants()) do
	if d:IsA("GuiObject") then
		d.Visible = true
		d.Active = true
		if d.BackgroundTransparency >= 1 and d:IsA("Frame") then
			d.BackgroundTransparency = 0
		end
		if d.Size.X.Scale == 0 and d.Size.X.Offset == 0 then
			d.Size = UDim2.new(0, 300, 0, 200)
		end
		if d.Parent == panel or d.Parent:IsA("ScreenGui") then
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Position = UDim2.new(0.5, 0, 0.5, 0)
		end
		d.ZIndex = math.max(d.ZIndex, 10)
	end
end

addLine("-- depois")
dump(panel)
notify("CCPanel forçado. veja o log")
