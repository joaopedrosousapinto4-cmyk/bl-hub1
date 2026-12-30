-- Teste de conexão com os remotes confirmados nos logs
local RS = game:GetService("ReplicatedStorage")

local function log(msg)
    print("[Lunyx] " .. msg)
end

local function getRemote(path)
    local obj = RS
    for _, name in ipairs(path) do
        obj = obj:FindFirstChild(name)
        if not obj then
            log("NÃO ACHEI: " .. table.concat(path, ".") .. " (falhou em '" .. name .. "')")
            return nil
        end
    end
    log("OK: " .. table.concat(path, "."))
    return obj
end

local S = { "Packages", "Knit", "Services" }

local function svc(...)
    local p = table.clone(S)
    for _, v in ipairs({...}) do table.insert(p, v) end
    return p
end

local Emote   = getRemote(svc("EmoteService", "RE", "Emote"))
local Ability = getRemote(svc("AbilityService", "RE", "Ability"))
local Shoot   = getRemote(svc("BallService", "RE", "Shoot"))
local Flow    = getRemote(svc("FlowService", "RE", "Activate"))

task.wait(2)

-- Teste 1: emote (inofensivo, prova que o FireServer chega no servidor)
if Emote then
    Emote:FireServer("Helicopter")
    log("emote enviado. Seu personagem deve fazer o emote.")
end

task.wait(2)

-- Teste 2: ativar Flow
if Flow then
    Flow:FireServer()
    log("flow ativado")
end

task.wait(2)

-- Teste 3: habilidade (só funciona com a partida em andamento)
if Ability then
    Ability:FireServer("PerfectionShot")
    log("habilidade enviada: PerfectionShot")
end

log("teste concluído")
