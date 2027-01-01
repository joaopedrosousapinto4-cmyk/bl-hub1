-- v15: libera só o ScreenGui e o Frame CCPanel. sem mexer nos filhos. leve pra mobile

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

-- log mínimo com copiar
local gui = Instance.new("ScreenGui")
gui.Name = "CCDiag_v15"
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
	if #lines > 60 then table.remove(lines, 1) end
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

-- estado do painel
local function state(sg, panel)
	local sc = panel and panel:FindFirstChildOfClass("UIScale")
	return string.format("Enabled=%s | Visible=%s | Scale=%s | AbsSize=%d,%d",
		tostring(sg.Enabled),
		panel and tostring(panel.Visible) or "sem frame",
		sc and tostring(sc.Scale) or "sem UIScale",
		panel and panel.AbsoluteSize.X or 0,
		panel and panel.AbsoluteSize.Y or 0)
end

local sg = playerGui:FindFirstChild("CCPanel")
if not sg or not sg:IsA("ScreenGui") then
	addLine("ScreenGui CCPanel não encontrado")
	notify("CCPanel não encontrado")
	return
end

local panel = sg:FindFirstChild("CCPanel")
if panel and not panel:IsA("GuiObject") then panel = nil end

addLine("antes: " .. state(sg, panel))

local function force()
	sg.Enabled = true
	if panel then
		panel.Visible = true
		local sc = panel:FindFirstChildOfClass("UIScale")
		if sc and sc.Scale < 0.5 then sc.Scale = 1 end
	end
end
force()

-- reabre se o jogo esconder de novo, sem loop
sg:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not sg.Enabled then sg.Enabled = true end
end)
if panel then
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible then panel.Visible = true end
	end)
end

task.defer(function()
	addLine("depois: " .. state(sg, panel))
	notify("CCPanel liberado")
end)
