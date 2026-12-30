-- Libera painel CC (client-side). Delta mobile.
-- FILL: se souber o nome exato do frame/botão do CC, coloque aqui. Ex: "CCFrame"
local TARGET_NAME = "CC"

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function isTarget(obj)
	return obj.Name:lower():find(TARGET_NAME:lower(), 1, true) ~= nil
end

local function unlockGui(obj)
	if obj:IsA("ScreenGui") then
		obj.Enabled = true
	elseif obj:IsA("GuiObject") then
		obj.Visible = true
		obj.Active = true
		obj.Interactable = true
	end
end

local function hideLocks(root)
	for _, d in ipairs(root:GetDescendants()) do
		local n = d.Name:lower()
		if (n:find("lock") or n:find("locked")) and d:IsA("GuiObject") then
			d.Visible = false
		end
	end
end

local function unlockAll()
	local found = 0
	for _, obj in ipairs(playerGui:GetDescendants()) do
		if isTarget(obj) then
			unlockGui(obj)
			local parent = obj.Parent
			while parent and parent ~= playerGui do
				unlockGui(parent)
				parent = parent.Parent
			end
			found += 1
		end
	end
	hideLocks(playerGui)
	return found
end

local count = unlockAll()
print("[CC] elementos encontrados:", count)

-- Reaplica se a UI for recarregada
playerGui.DescendantAdded:Connect(function(obj)
	if isTarget(obj) then
		task.wait()
		unlockGui(obj)
	end
end)
