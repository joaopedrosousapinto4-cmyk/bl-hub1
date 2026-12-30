-- Módulo de partida: habilidades + chute + drible (esqueleto)
local RS = game:GetService("ReplicatedStorage")
local Services = RS.Packages.Knit.Services

local Ball    = Services.BallService.RE
local Ability = Services.AbilityService.RE
local Flow    = Services.FlowService.RE
local Stamina = Services.StaminaService.RE

local ABILITIES = { "PerfectionShot", "HeelFlick", "CelestialDestruction" }
local readyAt = {}  -- readyAt[nome] = os.clock() quando fica pronta

local function isReady(name)
    return (readyAt[name] or 0) <= os.clock()
end

local function useAbility(name, cd)
    if not isReady(name) then return false end
    Ability:FireServer(name)
    readyAt[name] = os.clock() + (cd or 30) -- FILL: cooldown real por habilidade
    return true
end

local function dribbleBall(ballId)
    Ball:FireServer(ballId, 3)
end

local function shoot(power, dir)
    Ball:FireServer(power, nil, nil, dir.X, dir.Y, dir.Z)
end

local function flickShot()
    Ball:FireServer(50, 25, "Flick")
end

return {
    useAbility = useAbility,
    dribbleBall = dribbleBall,
    shoot = shoot,
    flickShot = flickShot,
    isReady = isReady,
    activateFlow = function() Flow:FireServer() end,
}
