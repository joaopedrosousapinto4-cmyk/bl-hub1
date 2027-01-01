-- capturador de remotes de saída (FireServer / InvokeServer)
-- cola no executor antes de abrir o painel e clicar nos botões

local logs = {}
getgenv().CC_REMOTE_LOG = logs

local old
old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()

    if not checkcaller()
        and (method == "FireServer" or method == "InvokeServer")
        and (typeof(self) == "Instance")
    then
        local packed = table.pack(...)
        local parts = {}

        for i = 1, packed.n do
            local v = packed[i]
            parts[i] = typeof(v) .. ":" .. tostring(v)
        end

        local ok, path = pcall(function()
            return self:GetFullName()
        end)

        local line = string.format(
            "[%s] %s | %s | n=%d | %s",
            os.date("%H:%M:%S"),
            ok and path or tostring(self),
            method,
            packed.n,
            table.concat(parts, ", ")
        )

        table.insert(logs, line)
        print(line)
    end

    return old(self, ...)
end))

print("capturador ativo. clica em Freecam e Troll e depois manda o conteúdo de CC_REMOTE_LOG")
