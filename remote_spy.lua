local Players = game:GetService("Players")
local p = Players.LocalPlayer
local char = p.Character or p.CharacterAdded:Wait()
local hum = char:WaitForChild("Humanoid")

print("[DIAG] rig:", hum.RigType.Name)
print("[DIAG] WalkSpeed:", hum.WalkSpeed)
for _, n in ipairs({"BodyHeightScale","BodyWidthScale","BodyDepthScale","HeadScale"}) do
	local v = hum:FindFirstChild(n)
	print("[DIAG]", n, v and v.Value or "não existe")
end

local function dumpAttrs(obj, label)
	for k, v in pairs(obj:GetAttributes()) do
		print("[DIAG]", label, k, "=", tostring(v))
	end
end
dumpAttrs(p, "player")
dumpAttrs(char, "char")

for _, d in ipairs(char:GetDescendants()) do
	if d:IsA("NumberValue") or d:IsA("IntValue") then
		print("[DIAG] valor:", d:GetFullName(), d.Value)
	end
end
local ls = p:FindFirstChild("leaderstats")
if ls then
	for _, d in ipairs(ls:GetDescendants()) do
		if d:IsA("NumberValue") or d:IsA("IntValue") then
			print("[DIAG] stat:", d:GetFullName(), d.Value)
		end
	end
end
print("[DIAG] fim")
