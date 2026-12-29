-- CC Explorer: busca, executa remotes e copia o relatório
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local LP = Players.LocalPlayer

local output = {}

local function say(...)
    local t = {}
    for i = 1, select("#", ...) do
        t[i] = tostring((select(i, ...)))
    end
    table.insert(output, table.concat(t, " "))
end

local function dump(v, depth)
    depth = depth or 0
    if type(v) ~= "table" then return tostring(v) end
    if depth > 4 then return "{...}" end
    local parts = {}
    for k, val in pairs(v) do
        table.insert(parts, "[" .. tostring(k) .. "]=" .. dump(val, depth + 1))
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

-- Resolve "ReplicatedStorage.Packages.Knit..." ou "game.ReplicatedStorage..." até a instância
local function resolve(path)
    path = path:gsub("^game%.", "")
    local first, rest = path:match("^([^%.]+)%.?(.*)$")
    if not first then return nil end
    local node
    local ok, svc = pcall(game.GetService, game, first)
    if ok and svc then
        node = svc
    else
        node = game:FindFirstChild(first)
    end
    for part in rest:gmatch("[^%.]+") do
        if not node then return nil end
        node = node:FindFirstChild(part)
    end
    return node
end

local function search(term)
    term = string.lower(term or "")
    local hits = 0
    for _, d in ipairs(game:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("BindableFunction") then
            if term == "" or string.find(string.lower(d.Name), term, 1, true) then
                hits += 1
                say(d.ClassName, d:GetFullName())
                if hits >= 300 then
                    say("(limite de 300 atingido)")
                    break
                end
            end
        end
    end
    say("remotes encontrados:", hits)

    for k, v in pairs(LP:GetAttributes()) do
        if term == "" or string.find(string.lower(k), term, 1, true) then
            say("attr LocalPlayer:", k, "=", tostring(v))
        end
    end

    local pg = LP:FindFirstChild("PlayerGui")
    if pg and term ~= "" then
        local g = 0
        for _, d in ipairs(pg:GetDescendants()) do
            if string.find(string.lower(d.Name), term, 1, true) then
                g += 1
                if g <= 100 then
                    say("GUI", d.ClassName, d:GetFullName())
                end
            end
        end
        say("GUIs com o termo:", g)
    end
end

local function execute(path, argsText)
    local node = resolve(path)
    if not node then
        say("[ERR] não achei:", path)
        return
    end

    local args = {}
    if argsText and argsText ~= "" then
        local compile = loadstring or load
        local chunk = compile and compile("return {" .. argsText .. "}")
        if not chunk then
            say("[ERR] args inválidos:", argsText)
            return
        end
        local ok, res = pcall(chunk)
        if not ok then
            say("[ERR] erro nos args:", tostring(res))
            return
        end
        args = res
    end

    say("> " .. node:GetFullName(), "| args:", argsText ~= "" and argsText or "(nenhum)")

    local ok, res
    if node:IsA("RemoteFunction") then
        ok, res = pcall(node.InvokeServer, node, table.unpack(args))
    elseif node:IsA("RemoteEvent") then
        ok, res = pcall(node.FireServer, node, table.unpack(args))
        res = "(FireServer enviado, sem retorno)"
    else
        say("[ERR] não é RemoteFunction/RemoteEvent:", node.ClassName)
        return
    end

    if ok then
        local s = dump(res)
        if #s > 20000 then s = s:sub(1, 20000) .. "...[cortado]" end
        say("[OK]", s)
    else
        say("[ERR]", tostring(res))
    end
end

local presets = {
    { "ReplicatedStorage.Packages.Knit.Services.AdRewardsService.RF.GetEpochTimeRemaining", "" },
    { "ReplicatedStorage.AdRewardEvents.GetRewardList", "" },
    { "ReplicatedStorage.Packages.Knit.Services.AdRewardsService.RF.GetPlacementState", "689601838035453, 1" },
    { "ReplicatedStorage.Packages.Knit.Services.LeaderboardService.RF.GetCurrentBoard", '"Goals", "Lifetime"' },
}

-- GUI
local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do
        o[k] = v
    end
    o.Parent = parent
    return o
end

local gui = Instance.new("ScreenGui")
gui.Name = "CCExplorer"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local placed = pcall(function()
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not placed or not gui.Parent then
    gui.Parent = LP:WaitForChild("PlayerGui")
end

local main = make("Frame", {
    Size = UDim2.new(0, 520, 0, 430),
    Position = UDim2.new(0.5, -260, 0.5, -215),
    BackgroundColor3 = Color3.fromRGB(25, 25, 28),
    BorderSizePixel = 0,
}, gui)

local pathBox = make("TextBox", {
    Size = UDim2.new(1, -16, 0, 28),
    Position = UDim2.new(0, 8, 0, 8),
    BackgroundColor3 = Color3.fromRGB(40, 40, 45),
    TextColor3 = Color3.fromRGB(230, 230, 230),
    PlaceholderText = "termo de busca OU caminho do remote",
    PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
    Text = "",
    Font = Enum.Font.Code,
    TextSize = 14,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
}, main)

local argsBox = make("TextBox", {
    Size = UDim2.new(1, -16, 0, 28),
    Position = UDim2.new(0, 8, 0, 42),
    BackgroundColor3 = Color3.fromRGB(40, 40, 45),
    TextColor3 = Color3.fromRGB(230, 230, 230),
    PlaceholderText = 'args (ex: "Goals", "Lifetime")',
    PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
    Text = "",
    Font = Enum.Font.Code,
    TextSize = 14,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
}, main)

local function button(text, x, onClick)
    local b = make("TextButton", {
        Size = UDim2.new(0, 96, 0, 28),
        Position = UDim2.new(0, x, 0, 76),
        BackgroundColor3 = Color3.fromRGB(60, 90, 160),
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        AutoButtonColor = true,
    }, main)
    b.MouseButton1Click:Connect(onClick)
    return b
end

local outScroll = make("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -118),
    Position = UDim2.new(0, 8, 0, 112),
    BackgroundColor3 = Color3.fromRGB(15, 15, 18),
    BorderSizePixel = 0,
    ScrollBarThickness = 6,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)

local outBox = make("TextBox", {
    Size = UDim2.new(1, -8, 0, 20),
    Position = UDim2.new(0, 4, 0, 4),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(220, 220, 220),
    Text = "",
    Font = Enum.Font.Code,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true,
    MultiLine = true,
    ClearTextOnFocus = false,
    TextEditable = true,
}, outScroll)

local function render()
    local text = table.concat(output, "\n")
    outBox.Text = text
    local h = TextService:GetTextSize(text, outBox.TextSize, outBox.Font, Vector2.new(480, 1000000)).Y
    outBox.Size = UDim2.new(1, -8, 0, h + 12)
end

local copyBtn
copyBtn = button("Copiar tudo", 408, function()
    local txt = table.concat(output, "\n")
    if setclipboard then
        local ok = pcall(setclipboard, txt)
        copyBtn.Text = ok and "Copiado!" or "Falhou"
    else
        outBox:CaptureFocus()
        outBox.SelectionStart = 1
        outBox.CursorPosition = #outBox.Text + 1
        copyBtn.Text = "Ctrl+A / Ctrl+C"
    end
    task.delay(1.5, function()
        copyBtn.Text = "Copiar tudo"
    end)
end)

button("Buscar", 8, function()
    say("== buscar:", pathBox.Text)
    search(pathBox.Text)
    render()
end)

button("Executar", 108, function()
    say("== executar")
    execute(pathBox.Text, argsBox.Text)
    render()
end)

button("Rodar 4", 208, function()
    say("== preset (4 remotes)")
    for _, p in ipairs(presets) do
        execute(p[1], p[2])
    end
    render()
end)

button("Limpar", 308, function()
    output = {}
    render()
end)

make("TextButton", {
    Size = UDim2.new(0, 60, 0, 22),
    Position = UDim2.new(1, -68, 0, 6),
    BackgroundColor3 = Color3.fromRGB(150, 50, 50),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = "Fechar",
    Font = Enum.Font.GothamBold,
    TextSize = 11,
}, main).MouseButton1Click:Connect(function()
    gui:Destroy()
end)

say("CC Explorer pronto. Busque um termo (ex: test, cc, tester) ou digite um caminho e clique em Executar.")
render()
