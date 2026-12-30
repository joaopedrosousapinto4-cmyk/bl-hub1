-- Remote Spy: Scan + Log + Copiar tudo (executor)
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local entries = {}     -- registros do log
local seen = {}        -- dedupe
local scanned = {}     -- Remotes encontrados no scan
local recording = true

local function serialize(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "string" then return string.format("%q", v)
    elseif t == "table" then
        if depth > 2 then return "{...}" end
        local parts = {}
        for k, val in pairs(v) do
            table.insert(parts, "[" .. tostring(k) .. "]=" .. serialize(val, depth + 1))
            if #parts > 20 then table.insert(parts, "...") break end
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    elseif t == "Instance" then return v:GetFullName()
    else return tostring(v) end
end

local function record(kind, remote, args)
    if not recording then return end
    local argStr = {}
    for i = 1, args.n or #args do
        table.insert(argStr, serialize(args[i]))
    end
    local line = string.format("[%s] %s(%s)", kind, remote:GetFullName(), table.concat(argStr, ", "))
    if not seen[line] then
        seen[line] = true
        table.insert(entries, line)
    end
end

-- Hook de chamadas do cliente para o servidor
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    if not checkcaller() and (method == "FireServer" or method == "InvokeServer") then
        if typeof(self) == "Instance" and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then
            record("C>S", self, table.pack(...))
        end
    end
    return oldNamecall(self, ...)
end)

-- Scan do jogo inteiro
local function scanGame()
    table.clear(scanned)
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            table.insert(scanned, obj:GetFullName() .. " [" .. obj.ClassName .. "]")
        end
    end
    table.sort(scanned)
    return #scanned
end

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "RemoteSpy"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.new(0, 340, 0, 190)
frame.Position = UDim2.new(0, 20, 0, 120)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.Active = true
frame.Draggable = true
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel", frame)
status.Size = UDim2.new(1, -20, 0, 30)
status.Position = UDim2.new(0, 10, 0, 8)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.new(1, 1, 1)
status.Font = Enum.Font.GothamBold
status.TextSize = 14
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Remote Spy"

local function makeButton(text, y, color)
    local b = Instance.new("TextButton", frame)
    b.Size = UDim2.new(1, -20, 0, 36)
    b.Position = UDim2.new(0, 10, 0, y)
    b.BackgroundColor3 = color
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.Text = text
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local scanBtn = makeButton("Scanear jogo", 44, Color3.fromRGB(60, 120, 220))
local copyBtn = makeButton("Copiar todos os registros", 88, Color3.fromRGB(60, 170, 90))
local toggleBtn = makeButton("Gravando: ON", 132, Color3.fromRGB(180, 80, 60))

scanBtn.MouseButton1Click:Connect(function()
    local n = scanGame()
    status.Text = "Scan: " .. n .. " Remotes"
    if setclipboard then
        setclipboard(table.concat(scanned, "\n"))
        status.Text = status.Text .. " (copiados)"
    end
end)

copyBtn.MouseButton1Click:Connect(function()
    local out = table.concat(entries, "\n")
    if setclipboard then setclipboard(out) end
    status.Text = "Copiados: " .. #entries .. " registros"
end)

toggleBtn.MouseButton1Click:Connect(function()
    recording = not recording
    toggleBtn.Text = "Gravando: " .. (recording and "ON" or "OFF")
end)
