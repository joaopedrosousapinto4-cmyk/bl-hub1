-- lista RemoteEvents e RemoteFunctions do ReplicatedStorage, sem hook

local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local out = {}

for _, d in ipairs(RS:GetDescendants()) do
	if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
		table.insert(out, d.ClassName .. " " .. d:GetFullName())
	end
end

print("[REMOTES] " .. #out)
for _, s in ipairs(out) do print(s) end

pcall(function()
	StarterGui:SetCore("SendNotification", {Title = "Remotes", Text = #out .. " encontrados. veja o console", Duration = 6})
end)
