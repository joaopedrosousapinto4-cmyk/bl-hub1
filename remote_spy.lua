-- Lunyx Remote Spy (leve + botão de cópia)
-- FireServer / InvokeServer do cliente. Botão "Copiar" ou F6 copia o resumo.

local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")

local MAX = 150
local entries = {}   -- key -> { remote, method, args, count }
local order = {}     -- keys na ordem de chegada

local function path(inst)
    local parts, cur = {}, inst
    while cur and cur ~= game do
        table.insert(parts, 1, cur.Name)
        cur = cur.Parent
    end
    local s = 'game:GetService("' .. (parts[1] or "") .. '")'
    for i = 2, #parts do
        s = s .. '[' .. string.format("%q", parts[i]) .. ']'
    end
    return s
end

local function ser(v, depth)
    local t = typeof(v)
    if t == "string" then return string.format("%q", v) end
    if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
    if t == "Instance" then return path(v) end
    if t == "table" then
        if depth and depth > 0 then return "{...}" end
        local out, n = {}, 0
        for k, x in pairs(v) do
            n += 1
            if n > 20 then break end
            table.insert(out, "[" .. ser(k, 1) .. "] = " .. ser(x, 1))
        end
        return "{" .. table.concat(out, ", ") .. "}"
    end
    return t .. "(" .. tostring(v) .. ")"
end

local function record(remote, method, args)
    local key = tostring(remote) .. "|" .. method
    local e = entries[key]
    if e then
        e.args = args
        e.count += 1
        return
    end
    if #order >= MAX then
        local old = table.remove(order, 1)
        entries[old] = nil
    end
    entries[key] = { remote = remote, method = method, args = args, count = 1 }
    table.insert(order, key)
end

local function dump()
    local out = {}
    for i, key in ipairs(order) do
        local e = entries[key]
        if e and e.remote.Parent then
            local argList = {}
            for j = 1, e.args.n do
                argList[j] = ser(e.args[j])
            end
            table.insert(out, ("-- #%d x%d\nlocal r = %s\nr:%s(%s)")
                :format(i, e.count, path(e.remote), e.method, table.concat(argList, ", ")))
        end
    end
    return table.concat(out, "\n\n")
end

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "LunyxSpy"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local okParent = pcall(function()
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not okParent or not gui.Parent then
    gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local btn = Instance.new("TextButton")
btn.Name = "CopyBtn"
btn.Size = UDim2.new(0, 140, 0, 36)
btn.Position = UDim2.new(0, 16, 0.5, -18)
btn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 14
btn.Text = "Copiar remotes (0)"
btn.BorderSizePixel = 0
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

local function refreshLabel()
    btn.Text = "Copiar remotes (" .. #order .. ")"
end

local function copyNow()
    if not setclipboard then
        btn.Text = "setclipboard indisponível"
        return
    end
    setclipboard(dump())
    btn.Text = "Copiado! (" .. #order .. ")"
    task.delay(1.5, refreshLabel)
end

btn.MouseButton1Click:Connect(copyNow)

-- Hook
local old
old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if (method == "FireServer" or method == "InvokeServer")
        and not checkcaller()
        and typeof(self) == "Instance"
        and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then
        record(self, method, table.pack(...))
        refreshLabel()
    end
    return old(self, ...)
end))

UIS.InputBegan:Connect(function(input, processed)
    if processed or input.KeyCode ~= Enum.KeyCode.F6 then return end
    copyNow()
end)

print("[SPY] leve ativo. Botão ou F6 copia os remotes.")
