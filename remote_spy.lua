-- Diagnóstico mínimo: não depende da UI custom pra reportar erro

local StarterGui = game:GetService("StarterGui")

local function notify(msg)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "Debug",
			Text = msg,
			Duration = 10,
		})
	end)
	warn("[DEBUG] " .. msg)
end

notify("script iniciou")

local okGui, errGui = pcall(function()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TesteSimples_" .. tostring(math.random(1000,9999))
	gui.ResetOnSpawn = false
	gui.Parent = game:GetService("CoreGui")

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.8, 0, 0.1, 0)
	label.Position = UDim2.new(0.1, 0, 0.3, 0)
	label.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
	label.Text = "TESTE — SE VOCÊ VÊ ISSO, O PARENTING FUNCIONA"
	label.TextScaled = true
	label.TextColor3 = Color3.new(1,1,1)
	label.Parent = gui
end)

if okGui then
	notify("GUI criada com sucesso em CoreGui")
else
	notify("FALHA ao criar GUI: " .. tostring(errGui))
end

local okHook, errHook = pcall(function()
	return hookfunction ~= nil, hookmetamethod ~= nil, setclipboard ~= nil
end)
notify("hookfunction=" .. tostring(hookfunction ~= nil) .. " hookmetamethod=" .. tostring(hookmetamethod ~= nil) .. " setclipboard=" .. tostring(setclipboard ~= nil))

local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local cc = playerGui:FindFirstChild("CCPanel")
notify("CCPanel existe? " .. tostring(cc ~= nil) .. (cc and (" Enabled=" .. tostring(cc.Enabled)) or ""))
