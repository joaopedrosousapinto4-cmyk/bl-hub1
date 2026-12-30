-- GUI Dumper (acha o painel CC e seu estado real)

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
		local ok, transparency = pcall(function() return obj.BackgroundTransparency end)
		if ok then
			info = info .. " BgTransp=" .. tostring(transparency)
		end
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
-- UI de exibição + copiar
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
title.Text = "GUI Dump — " .. #lines .. " objetos"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.SourceSansBold
title.TextScaled = true
title.Parent = frame

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, 0, 0.06, 0)
searchBox.Position = UDim2.new(0, 0, 0.06, 0)
searchBox.PlaceholderText = "filtrar (ex: cc, lock, battlepass)"
searchBox.Text = ""
searchBox.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBox.Font = Enum.Font.SourceSans
searchBox.TextScaled = true
searchBox.Parent = frame

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 0.78, 0)
scroll.Position = UDim2.new(0, 0, 0.12, 0)
scroll.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 10
scroll.CanvasSize = UDim2.new(0, 0, 0, 5000)
scroll.Parent = frame

local logBox = Instance.new("TextLabel")
logBox.Size = UDim2.new(1, -8, 0, 5000)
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
copyBtn.Position = UDim2.new(0, 0, 0.9, 0)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
copyBtn.Text = "Copiar tudo"
copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyBtn.Font = Enum.Font.SourceSansBold
copyBtn.TextScaled = true
copyBtn.Parent = frame

local function render(filter)
	local shown = {}
	filter = filter and filter:lower() or ""
	for _, line in ipairs(lines) do
		if filter == "" or line:lower():find(filter, 1, true) then
			table.insert(shown, line)
		end
	end
	logBox.Text = table.concat(shown, "\n")
	scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(400, #shown * 20))
end

render("")

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	render(searchBox.Text)
end)

copyBtn.MouseButton1Click:Connect(function()
	local full = table.concat(lines, "\n")
	if setclipboard then
		setclipboard(full)
		copyBtn.Text = "Copiado!"
	else
		copyBtn.Text = "setclipboard indisponível"
	end
	task.delay(1.2, function()
		copyBtn.Text = "Copiar tudo"
	end)
end)
