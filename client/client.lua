local Text = Config.Text
local Q = Config.Quartermaster
local busy = false
local zoneIds = {}
local peds = {}          -- [index] = ped handle (spawned near the quartermaster)
local useTarget = false

-- ─── helpers ────────────────────────────────────────────────────────────────

local function awaitServer(name, ...)
    local p = promise.new()
    exports.rps_lib:TriggerServerCallback(name, function(result) p:resolve(result) end, ...)
    return Citizen.Await(p)
end

local function notify(msg, kind)
    exports.rps_lib:Notify(msg, kind or 'info')
end

-- UI gating only — the server re-checks everything.
local function canUse(jobs, minGrade)
    if not jobs or #jobs == 0 then jobs = Config.Jobs end
    local player = exports.rps_lib:GetPlayerData()
    local job = player and player.job
    if not job or not job.name then return false end
    local grade = job.grade and tonumber(job.grade.level) or 0
    for _, name in ipairs(jobs) do
        if name == job.name then return grade >= (minGrade or 0) end
    end
    return false
end

local function loadDict(dict)
    if not DoesAnimDictExist(dict) then return false end
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do Wait(10) end
    return HasAnimDictLoaded(dict)
end

--- Blocks until the inventory UI opened and closed again (all inventories
--- rps_lib supports are NUIs that take focus while open).
local function waitForInventoryClose()
    local started = GetGameTimer()
    while not IsNuiFocused() do
        if GetGameTimer() - started > 3000 then return end
        Wait(50)
    end
    while IsNuiFocused() and not IsEntityDead(PlayerPedId()) do Wait(150) end
end

-- ─── storages ───────────────────────────────────────────────────────────────

local function openStorage(storage)
    if busy then return notify(Text.busy, 'error') end
    busy = true

    local prep = awaitServer('rps_armory:prepare', storage.id)
    if not prep or not prep.ok then
        notify(prep and prep.reason or Text.failed, 'error')
        busy = false
        return
    end

    local ped = PlayerPedId()
    local A = Config.OpenAnimation
    local animating = false
    if A.enabled and loadDict(A.dict) then
        TaskTurnPedToFaceCoord(ped, storage.coords.x, storage.coords.y, storage.coords.z, 600)
        Wait(600)
        TaskPlayAnim(ped, A.dict, A.clip, 3.0, 3.0, -1, 1, 0.0, false, false, false)
        animating = true
        Wait(A.delay)
    end

    local res = awaitServer('rps_armory:open', storage.id)
    if res and res.ok then
        if res.client then exports.rps_lib:OpenStash(res.client.id, res.client.slots, res.client.weight) end
        waitForInventoryClose()
    else
        notify(res and res.reason or Text.failed, 'error')
    end

    if animating then
        StopAnimTask(ped, A.dict, A.clip, 2.0)
        RemoveAnimDict(A.dict)
    end
    busy = false
end

-- ─── quartermaster ──────────────────────────────────────────────────────────

local function playHandover(qmPed)
    if not Q.handover or not qmPed or not loadDict('mp_common') then return end
    local player = PlayerPedId()
    TaskTurnPedToFaceEntity(player, qmPed, 800)
    Wait(800)
    ClearPedTasks(qmPed)
    TaskPlayAnim(qmPed, 'mp_common', 'givetake1_b', 8.0, -8.0, 2000, 0, 0.0, false, false, false)
    TaskPlayAnim(player, 'mp_common', 'givetake1_a', 8.0, -8.0, 2000, 0, 0.0, false, false, false)
    Wait(2000)
    RemoveAnimDict('mp_common')
end

local function collectLoadout(index)
    if busy then return end
    busy = true

    local qm = Config.Quartermasters[index]
    playHandover(peds[index])
    if peds[index] and qm.scenario then TaskStartScenarioInPlace(peds[index], qm.scenario, 0, true) end

    local res = awaitServer('rps_armory:loadout')
    if not res then
        notify(Text.failed, 'error')
    elseif res.error then
        notify(res.error, 'error')
    else
        if res.given then
            exports.rps_lib:ShowNotification({ title = 'Armory', description = Text.received:format(res.given), type = 'success', duration = 7000 })
        end
        if res.missing then
            exports.rps_lib:ShowNotification({ title = 'Armory', description = Text.outOfStock:format(res.missing), type = 'error', duration = 7000 })
        end
        if not res.given and not res.missing then
            exports.rps_lib:ShowNotification({ title = 'Quartermaster', description = Text.complete, type = 'info', duration = 6000 })
        end
    end
    busy = false
end

local function spawnPed(index)
    local qm = Config.Quartermasters[index]
    local hash = joaat(qm.model)
    RequestModel(hash)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > timeout then return end
        Wait(10)
    end
    local c = qm.coords
    local ped = CreatePed(4, hash, c.x, c.y, c.z - 1.0, c.w, false, false)
    SetModelAsNoLongerNeeded(hash)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    FreezeEntityPosition(ped, true)
    if qm.scenario then TaskStartScenarioInPlace(ped, qm.scenario, 0, true) end
    peds[index] = ped
end

local function deletePed(index)
    if peds[index] and DoesEntityExist(peds[index]) then DeleteEntity(peds[index]) end
    peds[index] = nil
end

-- ─── interaction setup ──────────────────────────────────────────────────────

local function addZones()
    for _, storage in ipairs(Config.Storages) do
        local s = storage.size or vec3(1.2, 1.2, 2.0)
        zoneIds[#zoneIds + 1] = exports.rps_lib:AddBoxZone('rps_armory_' .. storage.id, storage.coords.xyz, s.y, s.x, storage.coords.w, {
            {
                name = 'rps_armory_open_' .. storage.id,
                icon = 'fas fa-box-archive',
                label = Text.storageLabel:format(storage.label),
                canInteract = function() return not busy and canUse(storage.jobs, storage.minGrade) end,
                onSelect = function() CreateThread(function() openStorage(storage) end) end,
            },
        }, 2.0)
    end

    -- box zones (not entity targets): work with every target rps_lib supports,
    -- and the peds are local (no net id for tgiann-target)
    for index, qm in ipairs(Config.Quartermasters) do
        zoneIds[#zoneIds + 1] = exports.rps_lib:AddBoxZone('rps_armory_qm_' .. index, qm.coords.xyz, 1.0, 1.0, qm.coords.w, {
            {
                name = 'rps_armory_loadout_' .. index,
                icon = Q.icon,
                label = Q.label,
                canInteract = function() return not busy and canUse(Config.Jobs, 0) end,
                onSelect = function() CreateThread(function() collectLoadout(index) end) end,
            },
        }, Q.distance)
    end
end

-- nearest storage / quartermaster as 3D text + [E] (when not using target)
local function draw3dText(pos)
    local best, bestDist, bestPoint, bestAction
    for _, storage in ipairs(Config.Storages) do
        local d = #(pos - storage.coords.xyz)
        if d < 4.0 and (not bestDist or d < bestDist) and canUse(storage.jobs, storage.minGrade) then
            best, bestDist, bestPoint = storage.label, d, storage.coords.xyz
            bestAction = function() openStorage(storage) end
        end
    end
    for index, qm in ipairs(Config.Quartermasters) do
        local d = #(pos - qm.coords.xyz)
        if d < 4.0 and (not bestDist or d < bestDist) and canUse(Config.Jobs, 0) then
            best, bestDist, bestPoint = Q.label, d, qm.coords.xyz + vec3(0.0, 0.0, 1.0)
            bestAction = function() collectLoadout(index) end
        end
    end
    if not best then return false end

    local inRange = bestDist < 1.5
    exports.rps_lib:DrawText3D(bestPoint, inRange and (best .. '\n' .. Text.prompt) or best,
        { fancy = true, accentColor = { 90, 160, 255 }, maxDistance = 4.0, marker = inRange })
    if inRange and IsControlJustPressed(0, 38) then CreateThread(bestAction) end
    return true
end

CreateThread(function()
    Wait(1000)   -- rps_lib target detection is async
    useTarget = Config.Interaction == 'target' and exports.rps_lib:GetTargetName() ~= 'none'
    if useTarget then addZones() end

    while true do
        local wait = 1000
        local pos = GetEntityCoords(PlayerPedId())

        for index, qm in ipairs(Config.Quartermasters) do
            local d = #(pos - qm.coords.xyz)
            if d < Q.spawnDistance and not peds[index] then spawnPed(index)
            elseif d >= Q.spawnDistance and peds[index] then deletePed(index) end
        end

        if not useTarget and not busy and draw3dText(pos) then wait = 0 end
        Wait(wait)
    end
end)

-- /armorypos — stand where a storage / ped should be, paste the printed line
RegisterCommand('armorypos', function()
    local p = PlayerPedId()
    local c, h = GetEntityCoords(p), GetEntityHeading(p)
    local line = ('coords = vec4(%.2f, %.2f, %.2f, %.1f),'):format(c.x, c.y, c.z, h)
    print(line)
    notify('Printed to F8: ' .. line)
end, false)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    for _, id in ipairs(zoneIds) do exports.rps_lib:RemoveZone(id) end
    for index in pairs(peds) do deletePed(index) end
end)
