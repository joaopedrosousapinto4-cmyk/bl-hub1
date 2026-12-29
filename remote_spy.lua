-- Probe: chama os remotes capturados e lista candidatos a tester/CC
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Services = RS:WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services")

local function dump(v, depth)
    depth = depth or 0
    if type(v) ~= "table" then return tostring(v) end
    if depth > 3 then return "{...}" end
    local parts = {}
    for k, val in pairs(v) do
        table.insert(parts, tostring(k) .. "=" .. dump(val, depth + 1))
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

local function probe(label, fn)
    local ok, res = pcall(fn)
    if ok then
        print("[OK]", label, dump(res))
    else
        warn("[ERR]", label, res)
    end
end

probe("GetEpochTimeRemaining", function()
    return Services.AdRewardsService.RF.GetEpochTimeRemaining:InvokeServer()
end)

probe("GetRewardList", function()
    return RS:WaitForChild("AdRewardEvents"):WaitForChild("GetRewardList"):InvokeServer()
end)

probe("GetPlacementState", function()
    return Services.AdRewardsService.RF.GetPlacementState:InvokeServer(689601838035453, 1)
end)

probe("GetCurrentBoard", function()
    return Services.LeaderboardService.RF.GetCurrentBoard:InvokeServer("Goals", "Lifetime")
end)

-- Procura remotes com "test" no nome (candidatos a painel de tester)
print("--- candidatos tester/CC ---")
for _, d in ipairs(RS:GetDescendants()) do
    if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) then
        local n = string.lower(d.Name)
        if string.find(n, "test") or string.find(n, "cc") then
            print(d.ClassName, d:GetFullName())
        end
    end
end
