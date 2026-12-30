-- GUI Dumper v2 (sem renderizar tudo de uma vez, copia só o filtrado)

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local lines = {}

local function dump(obj, depth)
	local indent = string.rep("  ", depth)
	local info = indent .. obj.Name .. " [" .. obj.ClassName .. "]"

	if obj:IsA("ScreenGui") then
		info = info .. " Enabled=" .. tostring(obj.Enabled)
	elseif obj:IsA("GuiObject") then
		info = info .. " Visible=" .. tostring(obj.Visible)
			.. " Active=" .. tostring(obj.Active)
	end

	table.insert(lines, info)

	for _, child in ipairs(obj:GetChildren()) do
		dump(child, depth + 1)
	end
end

for _, topLevel in ipairs(playerGui:GetChildren()) do
	dump(topLevel, 0)
end

----------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "GuiDumperUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.IgnoreGuiInset = true
gui.Parent = game:GetService("CoreGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0.6, 0, 0.7, 0)
frame.Position = UDim2.new(0.02, 0, 0.08, 0)
frame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0.06, 0)
title.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
title.Text = "GUI Dump — " .. #lines .. " objetos (digite um filtro)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.SourceSansBold
title.TextScaled = true
title.Parent = frame

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, 0, 0.06, 0)
searchBox.Position = UDim2.new(0, 0, 0.06, 0)
searchBox.PlaceholderText = "filtrar (ex: cc, lock, battlepass) — obrigatório"
searchBox.Text = ""
searchBox.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBox.Font = Enum.Font.SourceSans
searchBox.TextScaled = true
searchBox.Parent = frame

local matchLabel = Instance.new("TextLabel")
matchLabel.Size = UDim2.new(1, 0, 0.05, 0)
matchLabel.Position = UDim2.new(0, 0, 0.12, 0)
matchLabel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
matchLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
matchLabel.Font = Enum.Font.SourceSans
matchLabel.TextScaled = true
matchLabel.Text = "digite ao menos 2 letras pra filtrar"
matchLabel.Parent = frame

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 0.65, 0)
scroll.Position = UDim2.new(0, 0, 0.17, 0)
scroll.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 10
scroll.CanvasSize = UDim2.new(0, 0, 0, 1000)
scroll.Parent = frame

local logBox = Instance.new("TextLabel")
logBox.Size = UDim2.new(1, -8, 0, 1000)
logBox.Position = UDim2.new(0, 4, 0, 0)
logBox.BackgroundTransparency = 1
logBox.TextColor3 = Color3.fromRGB(80, 255, 140)
logBox.Font = Enum.Font.Code
logBox.TextSize = 16
logBox.TextWrapped = true
logBox.TextXAlignment = Enum.TextXAlignment.Left
logBox.TextYAlignment = Enum.TextYAlignment.Top
logBox.Text = ""
logBox.Parent = scroll

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(1, 0, 0.08, 0)
copyBtn.Position = UDim2.new(0, 0, 0.84, 0)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
copyBtn.Text = "Copiar filtrado"
copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyBtn.Font = Enum.Font.SourceSansBold
copyBtn.TextScaled = true
copyBtn.Parent = frame

local MAX_SHOWN = 300
local currentShown = {}

local function render(filter)
	filter = (filter or ""):lower()
	currentShown = {}

	if #filter < 2 then
		matchLabel.Text = "digite ao menos 2 letras pra filtrar"
		logBox.Text = ""
		scroll.CanvasSize = UDim2.new(0, 0, 0, 10)
		return
	end

	local matchCount = 0
	for _, line in ipairs(lines) do
		if line:lower():find(filter, 1, true) then
			matchCount += 1
			if #currentShown < MAX_SHOWN then
				table.insert(currentShown, line)
			end
		end
	end

	matchLabel.Text = matchCount .. " resultados" .. (matchCount > MAX_SHOWN and (" (mostrando " .. MAX_SHOWN .. ")") or "")
	logBox.Text = table.concat(currentShown, "\n")
	scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(400, #currentShown * 20))
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	render(searchBox.Text)
end)

local function tryClipboard(text)
	if setclipboard then
		local ok = pcall(setclipboard, text)
		if ok then return true end
	end
	if toclipboard then
		local ok = pcall(toclipboard, text)
		if ok then return true end
	end
	if Clipboard and Clipboard.set then
		local ok = pcall(Clipboard.set, text)
		if ok then return true end
	end
	return false
end

copyBtn.MouseButton1Click:Connect(function()
	if #currentShown == 0 then
		copyBtn.Text = "Nada filtrado pra copiar"
		task.delay(1.5, function() copyBtn.Text = "Copiar filtrado" end)
		return
	end
	local full = table.concat(currentShown, "\n")
	if tryClipboard(full) then
		copyBtn.Text = "Copiado! (" .. #currentShown .. " linhas)"
	else
		copyBtn.Text = "clipboard indisponível neste executor"
	end
	task.delay(1.8, function()
		copyBtn.Text = "Copiar filtrado"
	end)
end)
