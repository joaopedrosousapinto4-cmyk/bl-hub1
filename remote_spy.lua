-- Remote Spy | Lunyx
-- Executar: loadstring(game:HttpGet("SUA_URL_RAW"))()

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local lines = {}
local ignore = {} -- nomes de remotes barulhentos (ex: movimento/ping)

local function ser(v, d)
    d = d or 0
    local t = typeof(v)
    if t == "string" then return string.format("%q", v) end
    if t == "Instance" then return "<" .. v.ClassName .. ":" .. v:GetFullName() .. ">" end
    if t == "table" then
        if d >= 2 then return "{...}" end
        local out = {}
        for k, x in pairs(v) do out[#out + 1] = "[" .. ser(k, d + 1) .. "]=" .. ser(x, d + 1) end
        return "{" .. table.concat(out, ", ") .. "}"
    end
    return tostring(v)
end

local function push(s)
    lines[#lines + 1] = s
    print(s)
end

-- 1) lista todos os remotes
local function listRemotes()
    local n = 0
    for _, root in ipairs({RS, workspace, game:GetService("StarterPlayer")}) do
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
                n = n + 1
                push("[REMOTE] " .. d.ClassName .. " | " .. d:GetFullName())
            end
        end
    end
    push("-- total: " .. n)
end

-- 2) espiona FireServer / InvokeServer
local hooked = false
if hookmetamethod and getnamecallmethod then
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local m = getnamecallmethod()
        if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance"
            and not (checkcaller and checkcaller()) and not ignore[self.Name] then
            local args = table.pack(...)
            task.defer(function()
                local parts = {}
                for i = 1, args.n do parts[i] = ser(args[i]) end
                push(string.format("[%s] %s(%s)", m, self:GetFullName(), table.concat(parts, ", ")))
            end)
        end
        return old(self, ...)
    end))
    hooked = true
end

-- 3) reproduzir: Fire("ReplicatedStorage.Pasta.Remote", arg1, arg2)
local function resolve(path)
    local cur = game
    for part in string.gmatch(path, "[^%.]+") do
        cur = cur and cur:FindFirstChild(part)
    end
    return cur
end

getgenv().Fire = function(path, ...)
    local r = resolve(path)
    if not r then warn("remote nao encontrado: " .. path) return end
    if r:IsA("RemoteFunction") then return r:InvokeServer(...) end
    r:FireServer(...)
end
getgenv().IgnoreRemote = function(name) ignore[name] = true end

-- GUI minima
local gui = Instance.new("ScreenGui")
gui.Name = "LunyxSpy"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local f = Instance.new("Frame", gui)
f.Size = UDim2.fromOffset(260, 120)
f.Position = UDim2.fromOffset(230, 80)
f.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
f.Active = true
f.Draggable = true
Instance.new("UICorner", f)

local function btn(txt, x, cb)
    local b = Instance.new("TextButton", f)
    b.Size = UDim2.fromOffset(76, 30)
    b.Position = UDim2.fromOffset(x, 10)
    b.Text = txt
    b.TextSize = 12
    b.Font = Enum.Font.Gotham
    b.BackgroundColor3 = Color3.fromRGB(40, 40, 54)
    b.TextColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", b)
    b.MouseButton1Click:Connect(cb)
end

local status = Instance.new("TextLabel", f)
status.Size = UDim2.new(1, -16, 0, 60)
status.Position = UDim2.fromOffset(8, 50)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(170, 190, 255)
status.TextWrapped = true
status.TextSize = 12
status.Font = Enum.Font.Gotham
status.Text = hooked and "spy ativo. use o jogo normalmente; log no console (F9)."
    or "executor sem hookmetamethod: so a lista de remotes funciona."

btn("Listar", 8, listRemotes)
btn("Copiar", 92, function()
    if setclipboard then setclipboard(table.concat(lines, "\n")) status.Text = #lines .. " linhas copiadas." end
end)
btn("Limpar", 176, function() lines = {} status.Text = "log limpo." end)
