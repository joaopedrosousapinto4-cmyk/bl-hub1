-- Lunyx | Remote Spy · Blue Lock Rivals · Delta (touch)
if getgenv().LunyxSpy then return end
getgenv().LunyxSpy = true

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local MAX_DEPTH = 6
local MAX_TABLE = 100
local MAX_LOG = 300

local recording = true
local autoCopy = false
local entries = {}
local seen = {}
local last

local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {Title = "Lunyx", Text = text, Duration = 2})
    end)
end

local function copy(text)
    if setclipboard then
        setclipboard(text)
        return true
    end
    notify("setclipboard indisponível")
    return false
end

-- Caminho do Instance. Serviços usam GetService, o resto usa WaitForChild.
local function instPath(inst)
    local chain = {}
    local cur = inst
    while cur and cur.Parent do
        table.insert(chain, 1, cur)
        cur = cur.Parent
    end
    if #chain == 0 then return "game" end

    local root = chain[1]
    local isService = pcall(function() return game:GetService(root.ClassName) end)
        and game:GetService(root.ClassName) == root
    local out
    if isService then
        out = string.format('game:GetService("%s")', root.ClassName)
    else
        out = string.format("game:WaitForChild(%q)", root.Name)
    end
    for i = 2, #chain do
        out ..= string.format(":WaitForChild(%q)", chain[i].Name)
    end
    return out
end

local ser
ser = function(v, depth, stack)
    depth = depth or 0
    stack = stack or {}
    local t = typeof(v)

    if t == "string" then
        return string.format("%q", v)
    elseif t == "number" or t == "boolean" or t == "nil" then
        return tostring(v)
    elseif t == "Instance" then
        return instPath(v)
    elseif t == "Vector3" then
        return string.format("Vector3.new(%s, %s, %s)", v.X, v.Y, v.Z)
    elseif t == "Vector2" then
        return string.format("Vector2.new(%s, %s)", v.X, v.Y)
    elseif t == "CFrame" then
        return "CFrame.new(" .. tostring(v) .. ")"
    elseif t == "Color3" then
        return string.format("Color3.new(%s, %s, %s)", v.R, v.G, v.B)
    elseif t == "UDim2" then
        return string.format("UDim2.new(%s, %s, %s, %s)", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
    elseif t == "EnumItem" then
        return tostring(v)
    elseif t == "table" then
        if depth >= MAX_DEPTH then return "{}" end
        if stack[v] then return "nil --[[cycle]]" end
        stack[v] = true
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n += 1
            if n > MAX_TABLE then
                table.insert(parts, "--[[truncado]]")
                break
            end
            table.insert(parts, string.format("[%s] = %s", ser(k, depth + 1, stack), ser(val, depth + 1, stack)))
        end
        stack[v] = nil
        return "{" .. table.concat(parts, ", ") .. "}"
    else
        return string.format("nil --[[%s]]", t)
    end
end

local function record(remote, method, args, n)
    local argStr = {}
    for i = 1, n do
        argStr[i] = ser(args[i])
    end
    local prefix = method == "InvokeServer" and "return " or ""
    local code = string.format("%s%s:%s(%s)", prefix, instPath(remote), method, table.concat(argStr, ", "))

    if seen[code] then
        seen[code] += 1
        return
    end
    seen[code] = 1

    table.insert(entries, code)
    if #entries > MAX_LOG then
        local old = table.remove(entries, 1)
        seen[old] = nil
    end
    last = code

    if autoCopy then
        if copy(code) then notify("Copiado") end
    end
end

if hookmetamethod and newcclosure and getnamecallmethod then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if recording and typeof(self) == "Instance" then
            local method = getnamecallmethod()
            if method == "FireServer" or method == "InvokeServer" then
                local cls = self.ClassName
                if cls == "RemoteEvent" or cls == "RemoteFunction" then
                    local args = table.pack(...)
                    pcall(record, self, method, args, args.n)
                end
            end
        end
        return oldNamecall(self, ...)
    end))
else
    notify("Executor sem hookmetamethod")
end

-- Controles touch
local gui = Instance.new("ScreenGui")
gui.Name = "LunyxSpyUI"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function btn(text, x, fn)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(70, 34)
    b.Position = UDim2.new(0, x, 0, 60)
    b.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = text
    b.TextScaled = true
    b.Parent = gui
    b.Activated:Connect(fn)
    return b
end

btn("Copiar", 6, function()
    if #entries > 0 and copy(table.concat(entries, "\n")) then
        notify("Log copiado (" .. #entries .. ")")
    end
end)

btn("Último", 80, function()
    if last and copy(last) then
        notify("Último copiado")
    end
end)

local pauseBtn
pauseBtn = btn("Pausar", 154, function()
    recording = not recording
    pauseBtn.Text = recording and "Pausar" or "Retomar"
end)

local autoBtn
autoBtn = btn("Auto: off", 228, function()
    autoCopy = not autoCopy
    autoBtn.Text = autoCopy and "Auto: on" or "Auto: off"
end)

btn("Limpar", 302, function()
    table.clear(entries)
    table.clear(seen)
    last = nil
    notify("Log limpo")
end)

notify("Lunyx Spy ativo")
