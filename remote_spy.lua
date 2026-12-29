-- remote spy leve (delta)
local CoreGui = game:GetService("CoreGui")

local FILTER = ""      -- substring do caminho do remote. vazio = tudo
local MAX_LINES = 150
local MAX_ITEMS = 6
local DEPTH = 2

local lines = {}       -- { p = caminho, s = linha }
local dirty = false

local function ser(v, d)
    d = d or 0
    local t = typeof(v)
    if t == "string" then
        return ("%q"):format(v:sub(1, 100))
    elseif t == "Instance" then
        return v:GetFullName()
    elseif t == "table" then
        if d >= DEPTH then return "{..}" end
        local p, n = {}, 0
        for k, x in pairs(v) do
            n += 1
            if n > MAX_ITEMS then p[#p + 1] = ".." break end
            p[#p + 1] = tostring(k) .. "=" .. ser(x, d + 1)
        end
        return "{" .. table.concat(p, ",") .. "}"
    end
    return tostring(v)
end

local function pack(...)
    local out = {}
    for i = 1, select("#", ...) do
        out[i] = ser((select(i, ...)))
    end
    return out
end

local function push(dir, method, path, args, ret)
    local s = ("%s %s %s (%s)%s"):format(
        dir, method, path, table.concat(args, " | "),
        ret and (" => " .. ret) or ""
    )
    lines[#lines + 1] = { p = path, s = s }
    if #lines > MAX_LINES then table.remove(lines, 1) end
    dirty = true
end

local function render()
    local out, f = {}, FILTER:lower()
    for _, e in ipairs(lines) do
        if f == "" or e.p:lower():find(f, 1, true) then
            out[#out + 1] = e.s
        end
    end
    return table.concat(out, "\n")
end

-- cliente -> servidor
local oldNC
oldNC = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local m = getnamecallmethod()
    if (m == "FireServer" or m == "InvokeServer")
        and not checkcaller()
        and typeof(self) == "Instance"
        and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then

        local args = pack(...)
        if m == "FireServer" then
            push("C>S", m, self:GetFullName(), args)
            return oldNC(self, ...)
        end
        local res = table.pack(oldNC(self, ...))
        push("C>S", m, self:GetFullName(), args, ser(res[1]))
        return table.unpack(res, 1, res.n)
    end
    return oldNC(self, ...)
end))

-- servidor -> cliente
local seen = {}
local function watch(o)
    if seen[o] or not o:IsA("RemoteEvent") then return end
    seen[o] = true
    o.OnClientEvent:Connect(function(...)
        push("S>C", "OnClientEvent", o:GetFullName(), pack(...))
    end)
end
for _, o in ipairs(game:GetDescendants()) do watch(o) end
game.DescendantAdded:Connect(watch)

-- gui
local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local gui = mk("ScreenGui", { Name = "LiteSpy", ResetOnSpawn = false },
    (gethui and gethui()) or CoreGui)

local main = mk("Frame", {
    Size = UDim2.fromOffset(460, 300),
    Position = UDim2.fromOffset(20, 120),
    BackgroundColor3 = Color3.fromRGB(25, 25, 25),
    BorderSizePixel = 0,
    Active = true,
    Draggable = true,
}, gui)

local filterBox = mk("TextBox", {
    Size = UDim2.fromOffset(240, 26),
    Position = UDim2.fromOffset(6, 4),
    BackgroundColor3 = Color3.fromRGB(40, 40, 40),
    TextColor3 = Color3.new(1, 1, 1),
    PlaceholderText = "filtro (ex: cc)",
    Text = "",
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    BorderSizePixel = 0,
    Font = Enum.Font.Code,
    TextSize = 14,
}, main)

local function btn(text, x, w, cb)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(w, 26),
        Position = UDim2.fromOffset(x, 4),
        BackgroundColor3 = Color3.fromRGB(55, 55, 55),
        TextColor3 = Color3.new(1, 1, 1),
        Text = text,
        BorderSizePixel = 0,
        Font = Enum.Font.Code,
        TextSize = 14,
    }, main)
    b.MouseButton1Click:Connect(cb)
    return b
end

btn("copiar", 252, 100, function()
    if setclipboard then setclipboard(render()) end
end)
btn("limpar", 358, 96, function()
    lines = {}
    dirty = true
end)

local scroll = mk("ScrollingFrame", {
    Size = UDim2.new(1, -12, 1, -42),
    Position = UDim2.fromOffset(6, 36),
    BackgroundColor3 = Color3.fromRGB(15, 15, 15),
    BorderSizePixel = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarThickness = 6,
}, main)

local log = mk("TextLabel", {
    Size = UDim2.new(1, -8, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(200, 255, 200),
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true,
    Text = "",
    Font = Enum.Font.Code,
    TextSize = 13,
}, scroll)

filterBox:GetPropertyChangedSignal("Text"):Connect(function()
    FILTER = filterBox.Text
    dirty = true
end)

-- atualiza a janela no máximo a cada 0.4s (evita pesar)
task.spawn(function()
    while task.wait(0.4) do
        if dirty then
            dirty = false
            log.Text = render()
        end
    end
end)
