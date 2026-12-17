local Text = Config.Text
local Q = Config.Quartermaster
local StorageById = {}
local lastRequest = {}   -- [source] = os.time()

for _, s in ipairs(Config.Storages) do StorageById[s.id] = s end

local function debugPrint(...)
    if Config.Debug then print('^5[rps_armory]^7', ...) end
end

local function stashId(storage)
    return 'rps_armory_' .. storage.id
end

-- ─── access ─────────────────────────────────────────────────────────────────

local function hasAccess(source, jobs, minGrade)
    if not jobs or #jobs == 0 then jobs = Config.Jobs end
    local player = exports.rps_lib:GetPlayerData(source)
    local job = player and player.job
    if not job or not job.name then return false end

    local grade = job.grade and tonumber(job.grade.level) or 0
    for _, name in ipairs(jobs) do
        if name == job.name then return grade >= (minGrade or 0) end
    end
    return false
end

local function isNear(source, coords)
    return #(GetEntityCoords(GetPlayerPed(source)) - coords.xyz) <= Config.MaxDistance
end

-- ─── storages ───────────────────────────────────────────────────────────────

local function validateStorage(source, id)
    local storage = StorageById[id]
    if not storage then return nil, Text.failed end
    if not hasAccess(source, storage.jobs, storage.minGrade) then return nil, Text.noAccess end
    if not isNear(source, storage.coords) then return nil, Text.tooFar end
    return storage
end

-- access check before the client starts its animation
exports.rps_lib:RegisterServerCallback('rps_armory:prepare', function(source, id)
    local storage, reason = validateStorage(source, id)
    return { ok = storage ~= nil, reason = reason }
end)

-- re-validate and open (server-side if rps_lib can, else the client opens it)
exports.rps_lib:RegisterServerCallback('rps_armory:open', function(source, id)
    local storage, reason = validateStorage(source, id)
    if not storage then return { ok = false, reason = reason } end

    local sid = stashId(storage)
    if exports.rps_lib:ForceOpenStash(source, sid, storage.label, storage.slots, storage.weight) then
        return { ok = true }
    end
    return { ok = true, client = { id = sid, slots = storage.slots, weight = storage.weight } }
end)

-- ─── quartermaster loadout ──────────────────────────────────────────────────

local function nearQuartermaster(source)
    for _, qm in ipairs(Config.Quartermasters) do
        if isNear(source, qm.coords) then return true end
    end
    return false
end

local function itemLabel(name)
    local def = exports.rps_lib:GetItemDefinition(name)
    return (def and def.label) or name
end

local function formatList(list)
    local parts = {}
    for _, e in ipairs(list) do parts[#parts + 1] = ('%dx %s'):format(e.count, itemLabel(e.name)) end
    return table.concat(parts, ', ')
end

--- Moves up to `wanted` of `item` from a storage into the player, slot by slot
--- (keeps metadata like weapon serials). Verified by the player's item count,
--- whatever didn't arrive goes back into the storage. Returns amount moved.
local function takeFromStorage(storage, source, item, wanted)
    local sid = stashId(storage)
    local wantedName = item:lower()
    local moved = 0

    for _, s in ipairs(exports.rps_lib:GetStashItems(sid) or {}) do
        if moved >= wanted then break end
        if s.name and s.name:lower() == wantedName and (s.count or 0) > 0 then
            local take = math.min(s.count, wanted - moved)

            if exports.rps_lib:CanCarryItem(source, item, take)
                and exports.rps_lib:RemoveStashItem(sid, s.name, take, s.slot) then

                local before = exports.rps_lib:GetItemCount(source, item) or 0
                exports.rps_lib:AddItem(source, s.name, take, s.metadata)
                local received = math.max(0, math.min(take, (exports.rps_lib:GetItemCount(source, item) or 0) - before))

                moved = moved + received
                if received < take then
                    exports.rps_lib:AddStashItem(sid, s.name, take - received, s.metadata, s.slot)   -- rollback
                    break   -- player is full
                end
            end
        end
    end
    return moved
end

exports.rps_lib:RegisterServerCallback('rps_armory:loadout', function(source)
    if not hasAccess(source, Config.Jobs, 0) then return { error = Text.noAccess } end
    if not nearQuartermaster(source) then return { error = Text.tooFar } end
    if not exports.rps_lib:HasStashSupport() then return { error = Text.unsupported } end

    local now = os.time()
    if lastRequest[source] and now - lastRequest[source] < Q.cooldown then
        return { error = Text.cooldown:format(Q.cooldown - (now - lastRequest[source])) }
    end
    lastRequest[source] = now

    local player = exports.rps_lib:GetPlayerData(source)
    local grade = player and player.job and player.job.grade and tonumber(player.job.grade.level) or 0
    local given, missing = {}, {}

    for _, entry in ipairs(Config.Loadout) do
        if grade >= (entry.minGrade or 0) then
            local need = entry.count - (exports.rps_lib:GetItemCount(source, entry.name) or 0)
            if need > 0 then
                local moved = 0
                for _, id in ipairs(Config.LoadoutFrom) do
                    if moved >= need then break end
                    local storage = StorageById[id]
                    if storage then moved = moved + takeFromStorage(storage, source, entry.name, need - moved) end
                end
                if moved > 0 then given[#given + 1] = { name = entry.name, count = moved } end
                if moved < need then missing[#missing + 1] = { name = entry.name, count = need - moved } end
            end
        end
    end

    debugPrint(('%s loadout: given [%s] missing [%s]'):format(GetPlayerName(source), formatList(given), formatList(missing)))
    return {
        given   = #given > 0 and formatList(given) or nil,
        missing = #missing > 0 and formatList(missing) or nil,
    }
end)

AddEventHandler('playerDropped', function()
    lastRequest[source] = nil
end)

-- ─── startup: register the storages once rps_lib has detected the inventory ─

CreateThread(function()
    local timeout = GetGameTimer() + 15000
    while not exports.rps_lib:IsInventoryReady() and GetGameTimer() < timeout do Wait(250) end

    print(('^5[rps_armory]^7 inventory (via rps_lib): ^3%s^7, stash item support: %s'):format(
        exports.rps_lib:GetInventoryName(), tostring(exports.rps_lib:HasStashSupport())))

    for _, storage in ipairs(Config.Storages) do
        if not exports.rps_lib:RegisterStash(stashId(storage), storage.label, storage.slots, storage.weight) then
            print(('^3[rps_armory]^7 could not register storage "%s" — does your inventory support stashes?'):format(storage.id))
        end
    end
end)
