-- Libera CCPanel (ScreenGui + Frame internos)

local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function unlockCC()
	local screenGui = playerGui:FindFirstChild("CCPanel")
	if not screenGui or not screenGui:IsA("ScreenGui") then
		return false
	end

	screenGui.Enabled = true

	local innerFrame = screenGui:FindFirstChild("CCPanel")
	if innerFrame and innerFrame:IsA("GuiObject") then
		innerFrame.Visible = true
		innerFrame.Active = true
	end

	-- garante que qualquer outro Frame/Container direto também fique visível
	for _, child in ipairs(screenGui:GetDescendants()) do
		if child:IsA("GuiObject") and child.Name == "CCPanel" then
			child.Visible = true
			child.Active = true
		end
	end

	return true
end

local ok = unlockCC()
print("[CC] liberado na primeira tentativa:", ok)

-- reforça caso o jogo tente fechar de novo (polling leve, sem travar o client)
task.spawn(function()
	while task.wait(1) do
		local screenGui = playerGui:FindFirstChild("CCPanel")
		if screenGui and screenGui:IsA("ScreenGui") and not screenGui.Enabled then
			screenGui.Enabled = true
		end
		local innerFrame = screenGui and screenGui:FindFirstChild("CCPanel")
		if innerFrame and innerFrame:IsA("GuiObject") and not innerFrame.Visible then
			innerFrame.Visible = true
			innerFrame.Active = true
		end
	end
end)
