-- remote spy: FireServer / InvokeServer (cliente -> servidor, com retorno)
-- e OnClientEvent (servidor -> cliente). buffer em _G.RemoteSpy.
local Players = game:GetService("Players")

local CFG = {
    filter = nil,          -- substring do caminho do remote (ex: "cc", "panel"). nil = tudo
    maxDepth = 4,          -- profundidade de serialização de tabelas
    maxItems = 30,         -- itens por tabela
    traceLines = 3,        -- linhas de traceback por chamada (ajuda a achar quem chamou)
    logToFile = true,
    fileName = "remote_spy.log",
    maxBuffer = 2000,      -- entradas mantidas em memória
}

local buffer = {}
local stats = {}          -- contagem por remote + método
local hasAppend = typeof(appendfile) == "function"

local function serialize(v, depth, visited)
    depth = depth or 0
    visited = visited or {}
    local t = typeof(v)
    if t == "string" then
        return ("string(%q)"):format(v)
    elseif t == "number" or t == "boolean" then
        return t .. "(" .. tostring(v) .. ")"
    elseif t == "nil" then
        return "nil"
    elseif t == "Instance" then
        return "Instance(" .. v:GetFullName() .. ")"
    elseif t == "EnumItem" then
        return "Enum(" .. tostring(v) .. ")"
    elseif t == "table" then
        if visited[v] then return "<cycle>" end
        if depth >= CFG.maxDepth then return "{...}" end
        visited[v] = true
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n += 1
            if n > CFG.maxItems then
                table.insert(parts, "...")
                break
            end
            table.insert(parts, "[" .. serialize(k, depth + 1, visited) .. "]="
                .. serialize(val, depth + 1, visited))
        end
        visited[v] = nil
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return t .. "(" .. tostring(v) .. ")"
end

local function packArgs(...)
    local n = select("#", ...)
    local out = {}
    for i = 1, n do
        out[i] = serialize((select(i, ...)))
    end
    return out, n
end

local function shortTrace()
    local tb = debug.traceback("", 3) or ""
    local lines = {}
    for line in tb:gmatch("[^\n]+") do
        table.insert(lines, (line:gsub("^%s+", "")))
        if #lines >= CFG.traceLines then break end
    end
    return table.concat(lines, " <- ")
end

local function passesFilter(path)
    if not CFG.filter then return true end
    return path:lower():find(CFG.filter:lower(), 1, true) ~= nil
end

local function push(entry)
    table.insert(buffer, entry)
    if #buffer > CFG.maxBuffer then table.remove(buffer, 1) end

    local key = entry.dir .. " " .. entry.method .. " " .. entry.path
    stats[key] = (stats[key] or 0) + 1

    local line = ("[%0.3f] %s %s %s args=%d | %s%s"):format(
        entry.t, entry.dir, entry.method, entry.path, entry.n,
        table.concat(entry.args, " | "),
        entry.ret and (" => ret=" .. entry.ret) or ""
    )
    if entry.trace ~= "" then line = line .. "\n    trace: " .. entry.trace end

    print("[spy] " .. line)
    if CFG.logToFile and hasAppend then
        appendfile(CFG.fileName, line .. "\n")
    end
end

local function record(dir, method, remote, args, n, ret)
    local path = remote:GetFullName()
    if not passesFilter(path) then return end
    push({
        t = os.clock(),
        dir = dir,
        method = method,
        path = path,
        n = n,
        args = args,
        ret = ret,
        trace = shortTrace(),
    })
end

-- cliente -> servidor
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if not checkcaller()
        and (method == "FireServer" or method == "InvokeServer")
        and typeof(self) == "Instance"
        and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then

        local args, n = packArgs(...)
        if method == "FireServer" then
            record("C->S", method, self, args, n, nil)
            return oldNamecall(self, ...)
        else
            local res = table.pack(oldNamecall(self, ...))
            local retStr = {}
            for i = 1, res.n do retStr[i] = serialize(res[i]) end
            record("C->S", method, self, args, n, table.concat(retStr, ", "))
            return table.unpack(res, 1, res.n)
        end
    end
    return oldNamecall(self, ...)
end))

-- servidor -> cliente (OnClientEvent)
local watched = {}
local function watch(obj)
    if watched[obj] then return end
    if obj:IsA("RemoteEvent") then
        watched[obj] = true
        obj.OnClientEvent:Connect(function(...)
            local args, n = packArgs(...)
            record("S->C", "OnClientEvent", obj, args, n, nil)
        end)
    end
end

for _, obj in ipairs(game:GetDescendants()) do watch(obj) end
game.DescendantAdded:Connect(watch)

-- lista de remotes encontrados (pra mapear o que existe)
local function dumpRemotes()
    local out = {}
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            if passesFilter(obj:GetFullName()) then
                table.insert(out, obj.ClassName .. "  " .. obj:GetFullName())
            end
        end
    end
    table.sort(out)
    return out
end

-- API pra consultar depois
_G.RemoteSpy = {
    cfg = CFG,
    buffer = buffer,
    stats = stats,
    dumpRemotes = dumpRemotes,
    clear = function()
        table.clear(buffer)
        table.clear(stats)
    end,
    -- filtra o buffer: _G.RemoteSpy.find("cc") devolve as entradas que batem
    find = function(text)
        local res = {}
        for _, e in ipairs(buffer) do
            if e.path:lower():find(text:lower(), 1, true) then table.insert(res, e) end
        end
        return res
    end,
}

for _, line in ipairs(dumpRemotes()) do print("[remote] " .. line) end
print("[spy] ativo. filtro: " .. tostring(CFG.filter or "nenhum"))
