-- v23: alterna entre Público e Completo, liga Enabled e Visible, loga o estado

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

local gui = Instance.new("ScreenGui")
gui.Name = "CCDiag_v23"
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
logLabel.Size = UDim2.new(1, -8, 0, 90)
logLabel.Position = UDim2.new(0, 4, 0, 4)
logLabel.BackgroundTransparency = 1
logLabel.TextColor3 = Color3.fromRGB(80, 255, 140)
logLabel.TextSize = 11
logLabel.TextWrapped = true
logLabel.TextXAlignment = Enum.TextXAlignment.Left
logLabel.TextYAlignment = Enum.TextYAlignment.Top
logLabel.Text = ""
logLabel.Parent = frame

local function makeBtn(text, x, y, w, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 30)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextSize = 13
	b.Text = text
	b.Parent = frame
	return b
end

local pubBtn = makeBtn("Público", 4, 100, 120, Color3.fromRGB(0, 120, 215))
local fullBtn = makeBtn("Completo", 132, 100, 120, Color3.fromRGB(0, 120, 215))
local closeBtn = makeBtn("Fechar tudo", 4, 136, 248, Color3.fromRGB(170, 40, 40))
local copyBtn = makeBtn("Copiar log", 4, 180, 248, Color3.fromRGB(60, 60, 60))

local lines = {}
local function addLine(s)
	table.insert(lines, s)
	if #lines > 20 then table.remove(lines, 1) end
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

local fullSg = playerGui:FindFirstChild("CCPanel")
local pubSg
for _, sg in ipairs(playerGui:GetChildren()) do
	if sg:IsA("ScreenGui") and sg ~= fullSg then
		for _, d in ipairs(sg:GetDescendants()) do
			if d:IsA("TextLabel") and string.find(d.Text, "Público") then
				pubSg = sg
				break
			end
		end
	end
	if pubSg then break end
end

-- o frame de cada painel: o filho de mesmo nome do ScreenGui, ou o primeiro GuiObject grande
local function panelFrame(sg, preferred)
	if not sg then return nil end
	local f = preferred and sg:FindFirstChild(preferred)
	if f and f:IsA("GuiObject") then return f end
	for _, d in ipairs(sg:GetChildren()) do
		if d:IsA("Frame") and d.Size.X.Scale > 0.3 then return d end
	end
	return nil
end

local fullFrame = panelFrame(fullSg, "CCPanel")
local pubFrame = panelFrame(pubSg, nil)

local function state(label, sg, f)
	if not sg then return label .. ": não achou" end
	return label .. ": Enabled=" .. tostring(sg.Enabled)
		.. " Visible=" .. (f and tostring(f.Visible) or "sem frame")
		.. " Abs=" .. (f and (f.AbsoluteSize.X .. "," .. f.AbsoluteSize.Y) or "-")
end

local function show(which)
	local sgOn, fOn, sgOff, fOff
	if which == "full" then
		sgOn, fOn, sgOff, fOff = fullSg, fullFrame, pubSg, pubFrame
	else
		sgOn, fOn, sgOff, fOff = pubSg, pubFrame, fullSg, fullFrame
	end
	if sgOff then sgOff.Enabled = false end
	if fOff then fOff.Visible = false end
	if sgOn then
		sgOn.Enabled = true
		sgOn.DisplayOrder = 1000
	end
	if fOn then fOn.Visible = true end
	addLine("ativo: " .. which)
	addLine(state("público", pubSg, pubFrame))
	addLine(state("completo", fullSg, fullFrame))
end

pubBtn.MouseButton1Click:Connect(function() show("pub") end)
fullBtn.MouseButton1Click:Connect(function() show("full") end)
closeBtn.MouseButton1Click:Connect(function()
	if fullSg then fullSg.Enabled = false end
	if pubSg then pubSg.Enabled = false end
	addLine("tudo fechado")
end)

addLine("completo: " .. (fullSg and "ok" or "não achou"))
addLine("público: " .. (pubSg and pubSg.Name or "não achou"))
notify("CC: toque em Público ou Completo")
